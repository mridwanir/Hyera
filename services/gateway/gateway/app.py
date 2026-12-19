"""Aplikasi FastAPI publik (design §6–§8 v0.1, §3–§11 v0.2, §4 v0.3).

Jalankan: python -m gateway serve (listener publik + internal, server.py).
"""

from __future__ import annotations

import asyncio
import base64
import dataclasses
import hashlib
import ipaddress
import json
import re
import secrets
import sys
import time
import uuid
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from typing import Any, Callable, Literal

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse, Response
from pydantic import BaseModel, ConfigDict, Field, ValidationError, field_validator
from starlette.requests import ClientDisconnect
from starlette.concurrency import run_in_threadpool
from starlette.exceptions import HTTPException as StarletteHTTPException

from . import API_CONTRACT_VERSION
from . import auth
from . import reads
from . import uploads as files
from .db import (
    MAX_IMAGES_PER_MESSAGE,
    PERSONAL_CONVERSATION,
    Attachment,
    Device,
    DiscardOutcome,
    EnrollOutcome,
    Job,
    NewDevice,
    NewMessage,
    NewUpload,
    PostgresStore,
    Store,
    StoreUnavailable,
    SubmitOutcome,
    Upload,
    UploadOutcome,
)
from .n8n import N8nClient
from .ratelimit import RateLimiter, SlidingWindow
from .workers import DISPATCH_POLL_S, SWEEP_INTERVAL_S, Dispatcher, Sweeper

MAX_BODY_BYTES = 16 * 1024
_CORR_RE = re.compile(r"^corr-[0-9a-f]{16}$")
_CONTROL_RE = re.compile(r"[\x00-\x1f\x7f]")

Clock = Callable[[], datetime]

SAFE_MESSAGES = {
    "unauthorized": "Sesi tidak valid. Pasangkan ulang perangkat.",
    "pairing_invalid": "Kode pairing tidak valid, kedaluwarsa, atau sudah dipakai.",
    "device_limit": "Batas perangkat tercapai. Cabut salah satu perangkat lewat server.",
    "invalid_request": "Permintaan tidak valid.",
    "payload_too_large": "Permintaan terlalu besar.",
    "rate_limited": "Terlalu banyak percobaan. Coba lagi nanti.",
    "not_found": "Alamat tidak ditemukan.",
    "server_error": "Terjadi gangguan di server. Coba lagi nanti.",
    "idempotency_conflict": "ID pesan sudah dipakai untuk isi yang berbeda.",
    "chat_unavailable": "Chat belum tersedia.",
    "uploads_unavailable": "Pengiriman berkas belum tersedia.",
    "unsupported_media_type": "Jenis berkas tidak didukung atau isinya tidak sesuai.",
    "upload_expired": "Berkas sudah kedaluwarsa. Pilih ulang berkasnya.",
    "upload_attached": "Berkas sudah dipakai di pesan lain.",
    # gateway-v0.4 (Finance baca-saja)
    "feature_disabled": "Fitur ini belum tersedia.",
    "read_unavailable": "Data belum dapat dibaca. Coba lagi nanti.",
    "read_timeout": "Pembacaan data terlalu lama. Coba lagi.",
    "stale_cursor": "Data sudah berubah. Muat ulang dari awal.",
    "invalid_period": "Periode tidak valid.",
}
RETRYABLE = {
    "rate_limited",
    "server_error",
    "uploads_unavailable",
    "read_unavailable",
    "read_timeout",
}
STORAGE_FULL_MESSAGE = "Penyimpanan sementara penuh. Coba lagi nanti."
QUOTA_MESSAGE = "Terlalu banyak berkas belum terkirim. Kirim atau buang dulu."
UPLOAD_RATE_MESSAGE = "Terlalu banyak unggahan. Coba lagi sebentar."
QUOTA_RETRY_AFTER_S = 60

# Kode error di dalam job (design §4.6): safe_message dan retryable ditetapkan
# gateway; n8n hanya mengirim error_code dari daftar tertutup.
JOB_ERRORS: dict[str, tuple[str, bool]] = {
    "core_unavailable": ("Core belum dapat menerima pesan.", True),
    "job_timeout": ("Waktu pemrosesan habis.", False),
    "core_error": ("Terjadi kesalahan saat memproses pesan.", True),
    "cancelled": ("Pesan dibatalkan.", False),
}
SOURCE_STATUSES = frozenset({"ok", "partial", "empty_source", "error"})
RETRY_AFTER_STEPS_MS = (800, 2000, 4000)  # naik per poll, dibatasi 5000 (§4.2)
MAX_TEXT_CHARS = 4000
MAX_ACTIVE_JOBS = 2
ACTIVE_RETRY_AFTER_S = 5
_KEY_RE = re.compile(r"^[A-Za-z0-9_-]{8,64}$")
_TEXT_CONTROL_RE = re.compile(r"[\x00-\x08\x0b-\x1f\x7f]")
_SEND_REQUIRED = {"client_message_id", "conversation_id", "type"}
_SEND_FIELDS = _SEND_REQUIRED | {"text", "reply_to_message_id", "attachments"}
_SEND_TYPES = ("text", "attachment", "voice")
MAX_AUDIO_DURATION_MS = 120_000
UPLOADS_PATH = "/api/v1/uploads"
HISTORY_DEFAULT_LIMIT = 30
HISTORY_MAX_LIMIT = 50
FINANCE_PREFIX = "/api/v1/finance"
FINANCE_TX_PREFIX = FINANCE_PREFIX + "/transactions/"
FINANCE_PERIODS = ("this_month", "last_month")
FINANCE_DEFAULT_PERIOD = "this_month"
FINANCE_DEFAULT_LIMIT = 30
FINANCE_MAX_LIMIT = 100
MAX_READ_CURSOR_CHARS = 512
_REF_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def new_correlation_id() -> str:
    return "corr-" + secrets.token_hex(8)


class ApiError(Exception):
    def __init__(
        self,
        status: int,
        code: str,
        headers: dict[str, str] | None = None,
        message: str | None = None,
    ):
        self.status = status
        self.code = code
        self.headers = headers or {}
        self.message = message


def error_body(code: str, correlation_id: str, message: str | None = None) -> dict[str, Any]:
    return {
        "code": code,
        "safe_message": message or SAFE_MESSAGES[code],
        "correlation_id": correlation_id,
        "retryable": code in RETRYABLE,
    }


def _headers(correlation_id: str, extra: dict[str, str] | None = None) -> dict[str, str]:
    h = {"Cache-Control": "no-store", "X-Correlation-ID": correlation_id}
    if extra:
        h.update(extra)
    return h


def error_response(
    status: int,
    code: str,
    correlation_id: str,
    headers: dict[str, str] | None = None,
    message: str | None = None,
) -> JSONResponse:
    return JSONResponse(
        error_body(code, correlation_id, message),
        status_code=status,
        headers=_headers(correlation_id, headers),
    )


def ok_response(request: Request, payload: dict[str, Any], status: int = 200) -> JSONResponse:
    corr = request.state.correlation_id
    return JSONResponse(
        {"api_contract_version": API_CONTRACT_VERSION, **payload},
        status_code=status,
        headers=_headers(corr),
    )


def attachment_label(attachments: tuple[Attachment, ...]) -> str:
    """Label pengganti teks kosong di riwayat (R5): app-v0.2.2 menolak `text` kosong."""
    kind = attachments[0].kind
    if kind == "image":
        return f"Lampiran ({len(attachments)} gambar)"
    if kind == "audio":
        return "Pesan suara"
    return "Lampiran: " + ("PDF" if kind == "pdf" else "spreadsheet")


def attachment_payload(a: Attachment) -> dict[str, Any]:
    """Metadata saja; tanpa upload_id, sha256, atau isi."""
    out: dict[str, Any] = {"kind": a.kind, "name": a.name, "size": a.size, "mime": a.mime}
    if a.duration_ms is not None:
        out["duration_ms"] = a.duration_ms
    if a.transcript:
        out["transcript"] = a.transcript
    return out


def log_line(**fields: Any) -> None:
    sys.stdout.write(json.dumps(fields, separators=(",", ":"), default=str) + "\n")
    sys.stdout.flush()


def log_route(path: str | None) -> str | None:
    """Path untuk log. `ref` transaksi adalah data finansial: dicatat sebagai templat."""
    if path and path.startswith(FINANCE_TX_PREFIX):
        return FINANCE_TX_PREFIX + "{ref}"
    return path


def client_ip_from_scope(scope) -> str:
    """IP klien. Gateway hanya mendengar di 127.0.0.1 di depan Tailscale Serve,
    jadi X-Forwarded-For dipercaya hanya bila peer langsungnya alamat privat/loopback,
    dan yang dipakai entri paling kanan (ditambahkan oleh proxy)."""
    peer = (scope.get("client") or ("", 0))[0] or ""
    try:
        peer_ip = ipaddress.ip_address(peer)
        trusted_peer = peer_ip.is_private or peer_ip.is_loopback
    except ValueError:
        trusted_peer = False
    if trusted_peer:
        for name, value in scope.get("headers", []):
            if name == b"x-forwarded-for":
                last = value.decode("latin-1").split(",")[-1].strip()
                try:
                    return str(ipaddress.ip_address(last))
                except ValueError:
                    break
    return peer or "unknown"


class GatewayMiddleware:
    """ASGI murni: correlation ID, batas body 16 KB, log JSON, dan 500 teredaksi."""

    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        corr = None
        content_length = None
        for name, value in scope.get("headers", []):
            if name == b"x-correlation-id":
                candidate = value.decode("latin-1")
                if _CORR_RE.fullmatch(candidate):
                    corr = candidate
            elif name == b"content-length":
                try:
                    content_length = int(value)
                except ValueError:
                    content_length = -1
        corr = corr or new_correlation_id()
        state = scope.setdefault("state", {})
        state["correlation_id"] = corr
        state["client_ip"] = client_ip_from_scope(scope)
        state["device_id"] = None
        state["job_id"] = None

        started = time.perf_counter()
        status_holder = {"status": 0, "started": False}
        finance_path = (scope.get("path") or "").startswith(FINANCE_PREFIX)

        async def send_wrapper(message):
            if message["type"] == "http.response.start":
                status_holder["status"] = message["status"]
                status_holder["started"] = True
                if finance_path:
                    # Semua jawaban Finance, termasuk error, tidak boleh di-cache.
                    kept = [
                        (k, v)
                        for k, v in message.get("headers", [])
                        if k.lower() not in (b"cache-control", b"pragma")
                    ]
                    kept += [(b"cache-control", b"no-store"), (b"pragma", b"no-cache")]
                    message = {**message, "headers": kept}
            await send(message)

        async def respond(response: JSONResponse):
            await response(scope, receive, send_wrapper)

        try:
            if scope.get("method") == "POST" and scope.get("path") == UPLOADS_PATH:
                # Badan besar: diteruskan apa adanya, dibatasi dan ditulis streaming
                # oleh handler. Panjang yang rusak ditolak di sana.
                await self.app(scope, receive, send_wrapper)
                return

            if content_length is not None and (content_length < 0 or content_length > MAX_BODY_BYTES):
                code = "payload_too_large" if content_length > MAX_BODY_BYTES else "invalid_request"
                await respond(error_response(413 if code == "payload_too_large" else 400, code, corr))
                return

            # Baca body (maks 16 KB) lebih dulu, termasuk body chunked tanpa
            # Content-Length, lalu putar ulang untuk aplikasi.
            body = bytearray()
            more = True
            disconnected = False
            while more:
                message = await receive()
                if message["type"] == "http.disconnect":
                    disconnected = True
                    break
                body.extend(message.get("body", b""))
                more = message.get("more_body", False)
                if len(body) > MAX_BODY_BYTES:
                    await respond(error_response(413, "payload_too_large", corr))
                    return
            if disconnected:
                return

            replayed = False

            async def replay_receive():
                nonlocal replayed
                if not replayed:
                    replayed = True
                    return {"type": "http.request", "body": bytes(body), "more_body": False}
                return await receive()

            await self.app(scope, replay_receive, send_wrapper)
        except Exception as exc:  # noqa: BLE001 - jangan bocorkan stacktrace ke client
            log_line(
                at=_utcnow().isoformat(),
                level="error",
                error=type(exc).__name__,
                correlation_id=corr,
            )
            if not status_holder["started"]:
                await respond(error_response(500, "server_error", corr))
        finally:
            log_line(
                at=_utcnow().isoformat(),
                method=scope.get("method"),
                route=log_route(scope.get("path")),
                status=status_holder["status"],
                duration_ms=round((time.perf_counter() - started) * 1000, 1),
                correlation_id=corr,
                device_id=state.get("device_id"),
                job_id=state.get("job_id"),
            )


# --- Model request -----------------------------------------------------------


class EnrollRequest(BaseModel):
    # Field tambahan (termasuk user_id/chat_id/effective_session_key) ditolak 422.
    model_config = ConfigDict(extra="forbid", strict=True)

    pairing_code: str = Field(min_length=1, max_length=32)
    device_name: str = Field(min_length=1, max_length=40)
    platform: Literal["android"]
    app_version: str = Field(min_length=1, max_length=40)

    @field_validator("device_name", "app_version")
    @classmethod
    def _clean(cls, v: str) -> str:
        v = v.strip()
        if not v or _CONTROL_RE.search(v):
            raise ValueError("invalid text")
        return v


# --- Aplikasi ----------------------------------------------------------------


def create_app(
    store: Store | None = None,
    settings: auth.Settings | None = None,
    clock: Clock = _utcnow,
    limiter: RateLimiter | None = None,
    *,
    background: bool = True,
    n8n_transport=None,
    read_transport=None,
    dispatch_poll_s: float = DISPATCH_POLL_S,
    sweep_interval_s: float = SWEEP_INTERVAL_S,
) -> FastAPI:
    settings = settings or auth.Settings.from_env()
    limiter = limiter or RateLimiter(
        reads_minute=SlidingWindow(settings.read_rate_per_min, 60)
    )
    owns_store = store is None

    area = files.UploadArea(settings.upload_dir)
    # Folder tidak bisa ditulis = fitur mati, bukan error saat unggah.
    uploads_ready = settings.uploads_configured and area.prepare()
    attachment_timeout = timedelta(seconds=settings.attachment_job_timeout_s)
    # Finance baca-saja: tanpa flag + kredensial, layanan tidak dibuat (fitur mati).
    read_service: reads.ReadService | None = None
    if settings.finance_read_ready:
        read_service = reads.ReadService(
            reads.ReadClient(
                settings.n8n_read_url,
                settings.n8n_token,
                settings.n8n_hmac_secret,
                clock,
                settings.read_timeout_s,
                transport=read_transport,
            ),
            clock,
            settings.read_cache_ttl_s,
            settings.read_max_concurrency,
            settings.read_max_per_device,
            settings.read_cache_max_entries,
        )

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        nonlocal store
        if store is None:
            store = PostgresStore(settings.db_url)
        app.state.store = store
        if settings.chat_enabled and not settings.n8n_configured:
            # Tanpa nilai apa pun: hanya fakta bahwa chat tetap mati.
            log_line(at=_utcnow().isoformat(), level="warn", event="chat_config_incomplete")
        try:
            await run_in_threadpool(store.purge, clock())
        except Exception as exc:  # noqa: BLE001
            log_line(at=_utcnow().isoformat(), level="warn", event="purge_failed", error=type(exc).__name__)
        if settings.finance_read_enabled and read_service is None:
            log_line(at=_utcnow().isoformat(), level="warn", event="finance_read_config_incomplete")
        if settings.uploads_enabled and not uploads_ready:
            log_line(at=_utcnow().isoformat(), level="warn", event="uploads_config_incomplete")
        tasks: list[asyncio.Task] = []
        n8n_client: N8nClient | None = None
        if background:
            # Sweeper selalu jalan (menutup job lama walau chat dimatikan);
            # dispatcher hanya bila chat aktif dan transport n8n terisi.
            sweeper = Sweeper(
                store,
                clock,
                log_line,
                interval=sweep_interval_s,
                area=area,
                attachment_timeout=attachment_timeout,
            )
            tasks.append(asyncio.create_task(sweeper.run()))
            if settings.chat_ready:
                n8n_client = N8nClient(
                    settings.n8n_url,
                    settings.n8n_token,
                    settings.n8n_hmac_secret,
                    clock,
                    transport=n8n_transport,
                )
                tasks.append(
                    asyncio.create_task(
                        Dispatcher(store, n8n_client, clock, log_line, poll_interval=dispatch_poll_s).run()
                    )
                )
        try:
            yield
        finally:
            for task in tasks:
                task.cancel()
            await asyncio.gather(*tasks, return_exceptions=True)
            if n8n_client is not None:
                await n8n_client.aclose()
            if read_service is not None:
                await read_service.aclose()
            if owns_store:
                store.close()

    app = FastAPI(
        docs_url=None,
        redoc_url=None,
        openapi_url=None,
        lifespan=lifespan,
    )
    if store is not None:
        app.state.store = store
    pepper = settings.token_pepper

    def _store(request: Request) -> Store:
        return request.app.state.store

    def _now_s() -> float:
        return clock().timestamp()

    def _rate_limit(key: str) -> None:
        retry = limiter.check_default(key, _now_s())
        if retry:
            raise ApiError(429, "rate_limited", {"Retry-After": str(retry)})

    async def _audit(request: Request, event: str, outcome: str, device_id=None) -> None:
        try:
            await run_in_threadpool(
                _store(request).audit,
                event,
                outcome,
                clock(),
                device_id,
                request.state.client_ip,
                request.state.correlation_id,
            )
        except Exception as exc:  # noqa: BLE001 - audit best-effort, jangan gagalkan request
            log_line(at=_utcnow().isoformat(), level="warn", event="audit_failed", error=type(exc).__name__)

    async def require_device(request: Request) -> Device:
        _rate_limit("ip:" + request.state.client_ip)
        token = auth.parse_bearer(request.headers.get("authorization"))
        if token is None:
            raise ApiError(401, "unauthorized")
        device = await run_in_threadpool(
            _store(request).get_device_by_token, auth.hash_token(pepper, token)
        )
        now = clock()
        if device is None or not device.is_active(now):
            raise ApiError(401, "unauthorized")
        request.state.device_id = str(device.device_id)
        _rate_limit("dev:" + str(device.device_id))
        if now - device.last_seen_at >= auth.TOUCH_INTERVAL:
            idle = auth.next_idle_expiry(now, device.absolute_expires_at)
            await run_in_threadpool(_store(request).touch_device, device.device_id, now, idle)
            device = dataclasses.replace(device, last_seen_at=now, idle_expires_at=idle)
        return device

    # --- Handler error ---

    @app.exception_handler(ApiError)
    async def _api_error(request: Request, exc: ApiError):
        return error_response(
            exc.status, exc.code, request.state.correlation_id, exc.headers, exc.message
        )

    @app.exception_handler(StoreUnavailable)
    async def _store_down(request: Request, exc: StoreUnavailable):
        return error_response(503, "server_error", request.state.correlation_id)

    @app.exception_handler(RequestValidationError)
    async def _validation(request: Request, exc: RequestValidationError):
        return error_response(422, "invalid_request", request.state.correlation_id)

    @app.exception_handler(StarletteHTTPException)
    async def _http(request: Request, exc: StarletteHTTPException):
        # Route atau method tidak dikenal: jangan beri petunjuk route yang ada.
        if exc.status_code in (404, 405):
            return error_response(404, "not_found", request.state.correlation_id)
        if exc.status_code == 413:
            return error_response(413, "payload_too_large", request.state.correlation_id)
        if exc.status_code < 500:
            return error_response(422 if exc.status_code == 422 else 400, "invalid_request", request.state.correlation_id)
        return error_response(500, "server_error", request.state.correlation_id)

    # --- Endpoint ---

    @app.get("/api/v1/health")
    async def health(request: Request):
        _rate_limit("ip:" + request.state.client_ip)
        return ok_response(request, {"status": "ok"})

    @app.post("/api/v1/auth/enroll")
    async def enroll(request: Request):
        ip = request.state.client_ip
        retry = limiter.check_enroll(ip, _now_s())
        if retry:
            raise ApiError(429, "rate_limited", {"Retry-After": str(retry)})

        try:
            payload = json.loads(await request.body())
            body = EnrollRequest.model_validate(payload)
        except (ValueError, ValidationError):
            raise ApiError(422, "invalid_request") from None

        code = auth.normalize_pairing_code(body.pairing_code)
        # Format salah tetap diperlakukan sebagai percobaan gagal.
        code_hash = auth.hash_pairing_code(pepper, code if code else "!invalid")
        token = auth.generate_token()
        now = clock()
        idle, absolute = auth.initial_expiries(now)
        result = await run_in_threadpool(
            _store(request).enroll,
            code_hash,
            NewDevice(
                device_name=body.device_name,
                platform=body.platform,
                app_version=body.app_version,
                token_hash=auth.hash_token(pepper, token),
                idle_expires_at=idle,
                absolute_expires_at=absolute,
            ),
            now,
            auth.MAX_ACTIVE_DEVICES,
        )

        if result.outcome is EnrollOutcome.PAIRING_INVALID:
            limiter.record_enroll_failure(_now_s())
            await _audit(request, "enroll", "pairing_invalid")
            raise ApiError(401, "pairing_invalid")
        if result.outcome is EnrollOutcome.DEVICE_LIMIT:
            await _audit(request, "enroll", "device_limit")
            raise ApiError(409, "device_limit")

        device = result.device
        request.state.device_id = str(device.device_id)
        await _audit(request, "enroll", "ok", device.device_id)
        return ok_response(
            request,
            {
                "access_token": token,
                "token_type": "Bearer",
                "device_id": str(device.device_id),
                "expires_at": auth.iso(
                    auth.effective_expiry(device.idle_expires_at, device.absolute_expires_at)
                ),
            },
        )

    @app.get("/api/v1/me")
    async def me(request: Request):
        device = await require_device(request)
        return ok_response(
            request,
            {
                "user": {"display_name": device.display_name},
                "device": {
                    "device_id": str(device.device_id),
                    "device_name": device.device_name,
                    "enrolled_at": auth.iso(device.created_at),
                    "expires_at": auth.iso(
                        auth.effective_expiry(device.idle_expires_at, device.absolute_expires_at)
                    ),
                },
                "capabilities": {
                    "text_chat": settings.chat_ready,
                    "attachments": uploads_ready,
                    "voice_notes": uploads_ready,
                    "push_notifications": False,
                    "finance_read": read_service is not None,
                },
                "limits": {
                    "max_upload_bytes": settings.max_upload_bytes,
                    "max_images_per_message": MAX_IMAGES_PER_MESSAGE,
                },
            },
        )

    @app.post("/api/v1/auth/logout")
    async def logout(request: Request):
        device = await require_device(request)
        await run_in_threadpool(_store(request).revoke_device, device.device_id, "logout", clock())
        await _audit(request, "logout", "ok", device.device_id)
        return ok_response(request, {"status": "logged_out"})

    # --- Chat (gateway-v0.2, design §4) ---

    polls: dict[uuid.UUID, int] = {}  # hanya untuk retry_after_ms; kecil dan dibatasi

    def _retry_after_ms(job_id: uuid.UUID) -> int:
        n = polls.pop(job_id, 0)
        polls[job_id] = n + 1
        while len(polls) > 256:
            polls.pop(next(iter(polls)))
        return RETRY_AFTER_STEPS_MS[min(n, len(RETRY_AFTER_STEPS_MS) - 1)]

    def _parse_uuid(value: str) -> uuid.UUID:
        try:
            return uuid.UUID(value)
        except ValueError:
            raise ApiError(404, "not_found") from None

    def _job_error(job: Job, request: Request) -> dict[str, Any]:
        default = "cancelled" if job.status == "cancelled" else "core_error"
        code = job.error_code if job.error_code in JOB_ERRORS else default
        message, retryable = JOB_ERRORS[code]
        return {
            "code": code,
            "safe_message": message,
            "retryable": retryable,
            "correlation_id": job.correlation_id or request.state.correlation_id,
        }

    def _confirmation(job: Job) -> dict[str, Any]:
        c = job.confirmation or {}
        return {
            "confirmation_id": c.get("confirmation_id"),
            "summary": c.get("summary"),
            "expires_at": c.get("expires_at"),
            "action_type": c.get("action_type"),
        }

    def _job_payload(
        request: Request,
        job: Job,
        assistant_text: str | None,
        attachments: tuple[Attachment, ...] = (),
    ) -> dict[str, Any]:
        body: dict[str, Any] = {"job_id": str(job.job_id), "status": job.status}
        if job.status in ("queued", "running", "cancel_requested"):
            body["retry_after_ms"] = _retry_after_ms(job.job_id)
        if job.status in ("succeeded", "partial", "awaiting_confirmation"):
            source = job.source_status if job.source_status in SOURCE_STATUSES else None
            body["result"] = {
                "assistant_message_id": (
                    str(job.assistant_message_id) if job.assistant_message_id else None
                ),
                "text": assistant_text or "",
                "source_status": source,
            }
        if job.status == "awaiting_confirmation":
            body["confirmation"] = _confirmation(job)
        if job.status in ("failed", "cancelled"):
            body["error"] = _job_error(job, request)
        body["outcome_unknown"] = bool(job.outcome_unknown)
        if attachments:  # lampiran pesan owner; transcript diisi Core
            body["attachments"] = [attachment_payload(a) for a in attachments]
        return body

    def _parse_send(request_body: bytes, idempotency_key: str | None):
        try:
            payload = json.loads(request_body)
        except ValueError:
            raise ApiError(422, "invalid_request") from None
        if not isinstance(payload, dict):
            raise ApiError(422, "invalid_request")
        keys = set(payload)
        # Field identitas (user_id, chat_id, session key, channel, device_id, ...) ditolak.
        if not _SEND_REQUIRED <= keys or keys - _SEND_FIELDS:
            raise ApiError(422, "invalid_request")
        for name in _SEND_REQUIRED:
            if not isinstance(payload[name], str):
                raise ApiError(422, "invalid_request")
        raw_ids = payload.get("attachments")
        if raw_ids is None:
            raw_ids = []
        if (
            not isinstance(raw_ids, list)
            or len(raw_ids) > MAX_IMAGES_PER_MESSAGE
            or not all(isinstance(i, str) for i in raw_ids)
        ):
            raise ApiError(422, "invalid_request")
        upload_ids = tuple(_parse_uuid(i) for i in raw_ids)
        if len(set(upload_ids)) != len(upload_ids):
            raise ApiError(422, "invalid_request")
        msg_type = payload["type"]
        if msg_type not in _SEND_TYPES or (msg_type == "text") == bool(upload_ids):
            raise ApiError(422, "invalid_request")
        if msg_type == "voice" and len(upload_ids) != 1:
            raise ApiError(422, "invalid_request")
        # `text` wajib kecuali ada lampiran (seperti caption Telegram).
        raw_text = payload.get("text")
        if raw_text is None and upload_ids:
            raw_text = ""
        if not isinstance(raw_text, str):
            raise ApiError(422, "invalid_request")
        reply_to = payload.get("reply_to_message_id")
        if reply_to is not None and not isinstance(reply_to, str):
            raise ApiError(422, "invalid_request")
        client_id = payload["client_message_id"]
        if not _KEY_RE.fullmatch(client_id) or idempotency_key != client_id:
            raise ApiError(422, "invalid_request")
        if payload["conversation_id"] != PERSONAL_CONVERSATION:
            raise ApiError(404, "not_found")
        text = raw_text.strip()
        if _TEXT_CONTROL_RE.search(text) or not (text or upload_ids):
            raise ApiError(422, "invalid_request")
        if len(text) > MAX_TEXT_CHARS:
            raise ApiError(413, "payload_too_large", message="Pesan terlalu panjang.")
        reply_uuid = None
        if reply_to is not None:
            reply_uuid = _parse_uuid(reply_to)
        return client_id, text, reply_uuid, msg_type, upload_ids

    @app.post("/api/v1/messages", status_code=202)
    async def send_message(request: Request):
        device = await require_device(request)
        if not settings.chat_ready:
            raise ApiError(503, "chat_unavailable")
        client_id, text, reply_uuid, msg_type, upload_ids = _parse_send(
            await request.body(), request.headers.get("idempotency-key")
        )
        retry = limiter.check_message("msg:" + str(device.device_id), _now_s())
        if retry:
            raise ApiError(
                429, "rate_limited", {"Retry-After": str(retry)}, "Terlalu banyak pesan. Coba lagi sebentar."
            )
        if upload_ids and not uploads_ready:
            raise ApiError(503, "uploads_unavailable")
        hashed: dict[str, Any] = {
            "conversation_id": PERSONAL_CONVERSATION,
            "type": msg_type,
            "text": text,
            "reply_to_message_id": str(reply_uuid) if reply_uuid else None,
        }
        if upload_ids:  # hanya bila ada: hash pesan teks tidak berubah (R9)
            hashed["attachments"] = [str(i) for i in upload_ids]
        canonical = json.dumps(
            hashed,
            sort_keys=True,
            separators=(",", ":"),
            ensure_ascii=False,
        )
        now = clock()
        result = await run_in_threadpool(
            _store(request).submit_message,
            NewMessage(
                device_id=device.device_id,
                user_id=device.user_id,
                conversation_id=PERSONAL_CONVERSATION,
                idempotency_key=client_id,
                payload_hash=hashlib.sha256(canonical.encode("utf-8")).digest(),
                text=text,
                reply_to_message_id=reply_uuid,
                request_id="req-" + secrets.token_hex(8),
                correlation_id=request.state.correlation_id,
                msg_type=msg_type,
                upload_ids=upload_ids,
            ),
            now,
            MAX_ACTIVE_JOBS,
        )
        outcome = result.outcome
        if outcome is SubmitOutcome.CONFLICT:
            raise ApiError(409, "idempotency_conflict")
        if outcome in (
            SubmitOutcome.CONVERSATION_NOT_FOUND,
            SubmitOutcome.REPLY_NOT_FOUND,
            SubmitOutcome.UPLOAD_NOT_FOUND,
        ):
            raise ApiError(404, "not_found")
        if outcome is SubmitOutcome.UPLOAD_EXPIRED:
            raise ApiError(410, "upload_expired")
        if outcome is SubmitOutcome.UPLOAD_ATTACHED:
            raise ApiError(409, "upload_attached")
        if outcome is SubmitOutcome.UPLOAD_MIX:
            raise ApiError(
                422,
                "invalid_request",
                message="Kirim 1 dokumen, 1 sampai 5 gambar, atau 1 audio per pesan.",
            )
        if outcome is SubmitOutcome.TOO_MANY_ACTIVE:
            raise ApiError(
                429,
                "rate_limited",
                {"Retry-After": str(ACTIVE_RETRY_AFTER_S)},
                "Terlalu banyak pesan aktif. Tunggu sebentar.",
            )
        job = result.job
        request.state.job_id = str(job.job_id)
        if outcome is SubmitOutcome.CREATED:
            await _audit(request, "message_submit", "ok", device.device_id)
        return ok_response(
            request,
            {
                "request_id": job.request_id,
                "message_id": str(job.message_id),
                "job_id": str(job.job_id),
                "status": job.status,
                "status_url": f"/api/v1/jobs/{job.job_id}",
            },
            status=202,
        )

    @app.get("/api/v1/jobs/{job_id}")
    async def get_job(job_id: str, request: Request):
        device = await require_device(request)
        jid = _parse_uuid(job_id)
        request.state.job_id = str(jid)
        detail = await run_in_threadpool(_store(request).get_job, device.user_id, jid)
        if detail is None:
            raise ApiError(404, "not_found")
        return ok_response(
            request,
            _job_payload(request, detail.job, detail.assistant_text, detail.attachments),
        )

    @app.post("/api/v1/jobs/{job_id}/cancel")
    async def cancel_job(job_id: str, request: Request):
        device = await require_device(request)
        jid = _parse_uuid(job_id)
        request.state.job_id = str(jid)
        before = await run_in_threadpool(_store(request).get_job, device.user_id, jid)
        if before is None:
            raise ApiError(404, "not_found")
        job = await run_in_threadpool(_store(request).cancel_job, device.user_id, jid, clock())
        if job is None:
            raise ApiError(404, "not_found")
        if before.job.status in ("queued", "running"):  # cancel yang idempoten tidak diaudit
            await _audit(request, "job_cancel", "ok", device.device_id)
        return ok_response(request, {"job_id": str(job.job_id), "status": job.status})

    # --- Finance baca-saja (gateway-v0.4) ---
    # Gateway tidak menghitung, tidak memanggil LLM, dan tidak menyimpan data
    # finansial. Log hanya memuat op, hasil (kode tetap), cache, durasi, request_id.

    def _finance_enabled() -> reads.ReadService:
        if read_service is None:
            raise ApiError(503, "feature_disabled")
        return read_service

    def _period(request: Request) -> str:
        period = request.query_params.get("period", FINANCE_DEFAULT_PERIOD)
        if period not in FINANCE_PERIODS:
            raise ApiError(422, "invalid_period")
        return period

    def _page_limit(request: Request) -> int:
        raw = request.query_params.get("limit")
        if raw is None:
            return FINANCE_DEFAULT_LIMIT
        if not raw.isascii() or not raw.isdigit() or not 1 <= int(raw) <= FINANCE_MAX_LIMIT:
            raise ApiError(422, "invalid_request")
        return int(raw)

    def _read_cursor(request: Request) -> tuple[str, int] | None:
        raw = request.query_params.get("cursor")
        if raw is None:
            return None
        if not raw or len(raw) > MAX_READ_CURSOR_CHARS:
            raise ApiError(422, "invalid_request")
        try:
            return reads.decode_cursor(raw)
        except ValueError:
            raise ApiError(422, "invalid_request") from None

    def _wants_bypass(request: Request) -> bool:
        directives = request.headers.get("cache-control", "").lower().split(",")
        return any(d.strip().split("=")[0] == "no-cache" for d in directives)

    async def _finance_read(
        request: Request,
        device: Device,
        service: reads.ReadService,
        op: str,
        params: dict[str, Any],
        cursor_revision: str | None = None,
    ) -> JSONResponse:
        retry = limiter.check_read("dev:" + str(device.device_id), _now_s())
        if retry:
            raise ApiError(429, "rate_limited", {"Retry-After": str(retry)})
        started = time.perf_counter()
        outcome, cache = "ok", None
        try:
            fetched = await service.fetch(
                str(device.device_id), op, params, bypass=_wants_bypass(request)
            )
            cache = fetched.cache
            envelope = fetched.envelope
            if cursor_revision is not None and envelope["revision"] != cursor_revision:
                outcome = "stale_cursor"
                raise ApiError(409, "stale_cursor")
            return ok_response(request, reads.to_app_envelope(op, envelope))
        except reads.ReadError as exc:
            outcome = exc.reason
            headers = {"Retry-After": str(exc.retry_after)} if exc.retry_after else None
            raise ApiError(exc.status, exc.code, headers, exc.message) from None
        finally:
            log_line(
                at=_utcnow().isoformat(),
                event="finance_read",
                op=op,
                outcome=outcome,
                cache=cache,
                duration_ms=round((time.perf_counter() - started) * 1000, 1),
                request_id=request.state.correlation_id,
            )

    @app.get(FINANCE_PREFIX + "/summary")
    async def finance_summary(request: Request):
        device = await require_device(request)
        service = _finance_enabled()
        params = {"period": _period(request)}
        return await _finance_read(request, device, service, reads.OP_SUMMARY, params)

    @app.get(FINANCE_PREFIX + "/transactions")
    async def finance_transactions(request: Request):
        device = await require_device(request)
        service = _finance_enabled()
        period, limit, cursor = _period(request), _page_limit(request), _read_cursor(request)
        params = {"period": period, "offset": cursor[1] if cursor else 0, "limit": limit}
        return await _finance_read(
            request, device, service, reads.OP_TRANSACTIONS, params,
            cursor_revision=cursor[0] if cursor else None,
        )

    @app.get(FINANCE_PREFIX + "/transactions/{ref}")
    async def finance_transaction(ref: str, request: Request):
        device = await require_device(request)
        service = _finance_enabled()
        if not _REF_RE.fullmatch(ref):
            raise ApiError(404, "not_found")
        return await _finance_read(request, device, service, reads.OP_TRANSACTION, {"ref": ref})

    @app.get(FINANCE_PREFIX + "/portfolio")
    async def finance_portfolio(request: Request):
        device = await require_device(request)
        service = _finance_enabled()
        return await _finance_read(request, device, service, reads.OP_PORTFOLIO, {})

    def _encode_cursor(seq: int) -> str:
        return base64.urlsafe_b64encode(f"c1:{seq}".encode()).decode().rstrip("=")

    def _decode_cursor(cursor: str) -> int:
        try:
            raw = base64.urlsafe_b64decode(cursor + "=" * (-len(cursor) % 4)).decode()
            prefix, _, num = raw.partition(":")
            seq = int(num)
            if prefix != "c1" or seq < 1:
                raise ValueError
            return seq
        except (ValueError, UnicodeDecodeError):
            raise ApiError(422, "invalid_request") from None

    @app.get("/api/v1/conversations/{conversation_id}/messages")
    async def list_history(conversation_id: str, request: Request):
        device = await require_device(request)
        if conversation_id != PERSONAL_CONVERSATION:
            raise ApiError(404, "not_found")
        params = request.query_params
        if set(params) - {"limit", "before"}:
            raise ApiError(422, "invalid_request")
        limit = HISTORY_DEFAULT_LIMIT
        if "limit" in params:
            raw = params["limit"]
            if not raw.isascii() or not raw.isdigit() or not 1 <= int(raw) <= HISTORY_MAX_LIMIT:
                raise ApiError(422, "invalid_request")
            limit = int(raw)
        before = _decode_cursor(params["before"]) if "before" in params else None
        items, more = await run_in_threadpool(
            _store(request).list_messages, device.user_id, conversation_id, limit, before
        )
        def item(i) -> dict[str, Any]:
            text = i.text
            if not text and i.attachments:
                text = attachment_label(i.attachments)
            out = {
                "message_id": str(i.message_id),
                "role": i.role,
                "text": text,
                "created_at": auth.iso(i.created_at),
                "job_id": str(i.job_id) if i.job_id else None,
                "reply_to_message_id": (
                    str(i.reply_to_message_id) if i.reply_to_message_id else None
                ),
                "confirmation": i.confirmation,
            }
            if i.attachments:
                out["attachments"] = [attachment_payload(a) for a in i.attachments]
            return out

        return ok_response(
            request,
            {
                "items": [item(i) for i in items],
                "next_cursor": _encode_cursor(items[-1].seq) if more and items else None,
            },
        )

    # --- Titipan berkas (gateway-v0.3, design §4.1) ---

    # Unggahan yang sedang berjalan ikut dihitung dalam kuota (satu proses).
    reserved: dict[uuid.UUID, tuple[uuid.UUID, int, bool]] = {}

    def _upload_payload(u: Upload) -> dict[str, Any]:
        return {
            "upload_id": str(u.upload_id),
            "kind": u.kind,
            "mime": u.mime,
            "name": u.name,
            "size": u.size,
            "sha256": u.sha256.hex(),
            "expires_at": auth.iso(u.expires_at),
        }

    def _content_length(request: Request) -> int:
        raw = request.headers.get("content-length", "")
        if not raw.isascii() or not raw.isdigit() or int(raw) < 1:
            raise ApiError(422, "invalid_request")
        if int(raw) > settings.max_upload_bytes:
            raise ApiError(413, "payload_too_large", message="Berkas terlalu besar (maks 20 MB).")
        return int(raw)

    def _duration_ms(request: Request, group: str) -> int | None:
        raw = request.headers.get("x-audio-duration-ms")
        if group != "audio" or raw is None:
            return None
        if not raw.isascii() or not raw.isdigit() or not 1 <= int(raw) <= MAX_AUDIO_DURATION_MS:
            raise ApiError(422, "invalid_request")
        return int(raw)

    @app.post(UPLOADS_PATH, status_code=201)
    async def create_upload(request: Request):
        device = await require_device(request)
        if not uploads_ready:
            raise ApiError(503, "uploads_unavailable")
        retry = limiter.check_upload("up:" + str(device.device_id), _now_s())
        if retry:
            raise ApiError(429, "rate_limited", {"Retry-After": str(retry)}, UPLOAD_RATE_MESSAGE)

        length = _content_length(request)
        key = request.headers.get("idempotency-key", "")
        name = files.clean_name(request.headers.get("x-upload-name"))
        if not _KEY_RE.fullmatch(key) or name is None:
            raise ApiError(422, "invalid_request")
        group = files.claimed_group(request.headers.get("content-type"))
        if group is None:
            raise ApiError(415, "unsupported_media_type")
        duration = _duration_ms(request, group)

        # Kuota sebelum satu byte pun ditulis. Pengulangan key tidak kena kuota.
        known = await run_in_threadpool(_store(request).find_upload, device.device_id, key)
        usage = await run_in_threadpool(_store(request).upload_usage, device.device_id)
        if known is None:
            others = [r for r in reserved.values() if not r[2]]
            mine = sum(1 for r in others if r[0] == device.device_id)
            if usage.pending + mine >= settings.max_pending_uploads:
                raise ApiError(
                    429, "rate_limited", {"Retry-After": str(QUOTA_RETRY_AFTER_S)}, QUOTA_MESSAGE
                )
            if usage.total_bytes + sum(r[1] for r in others) + length > settings.max_total_upload_bytes:
                raise ApiError(503, "uploads_unavailable", message=STORAGE_FULL_MESSAGE)

        upload_id = uuid.uuid4()
        reserved[upload_id] = (device.device_id, length, known is not None)
        try:
            try:
                received = await area.receive(
                    request.stream(), upload_id, length, settings.upload_timeout_s
                )
            except files.TooLarge:
                raise ApiError(413, "payload_too_large", message="Berkas terlalu besar.") from None
            except (files.Incomplete, ClientDisconnect):
                raise ApiError(422, "invalid_request") from None
            try:
                return await _store_upload(request, device, key, name, group, duration, received, upload_id)
            finally:
                received.path.unlink(missing_ok=True)  # sudah dipindah bila disimpan
        finally:
            reserved.pop(upload_id, None)

    async def _store_upload(request, device, key, name, group, duration, received, upload_id):
        mime = await run_in_threadpool(files.sniff, received, group)
        if mime is None:
            log_line(
                at=_utcnow().isoformat(), level="info", event="upload_rejected",
                size=received.size, kind=group,
            )
            raise ApiError(415, "unsupported_media_type")
        # Byte dipindah dulu, baru baris dibuat: baris tidak pernah tanpa berkas.
        await run_in_threadpool(area.keep, received, upload_id)
        kept = False
        try:
            result = await run_in_threadpool(
                _store(request).create_upload,
                NewUpload(
                    upload_id=upload_id,
                    user_id=device.user_id,
                    device_id=device.device_id,
                    idempotency_key=key,
                    sha256=received.sha256,
                    size=received.size,
                    mime=mime,
                    kind=group,
                    name=name,
                    duration_ms=duration,
                ),
                clock(),
                settings.max_pending_uploads,
                settings.max_total_upload_bytes,
            )
            kept = result.outcome is UploadOutcome.CREATED
        finally:
            if not kept:
                area.remove(upload_id)

        outcome = result.outcome
        if outcome is UploadOutcome.CONFLICT:
            raise ApiError(409, "idempotency_conflict")
        if outcome is UploadOutcome.DEVICE_QUOTA:
            raise ApiError(
                429, "rate_limited", {"Retry-After": str(QUOTA_RETRY_AFTER_S)}, QUOTA_MESSAGE
            )
        if outcome is UploadOutcome.TOTAL_FULL:
            raise ApiError(503, "uploads_unavailable", message=STORAGE_FULL_MESSAGE)
        upload = result.upload
        created = outcome is UploadOutcome.CREATED
        log_line(
            at=_utcnow().isoformat(), level="info",
            event="upload_stored" if created else "upload_replay",
            upload_id=str(upload.upload_id), size=upload.size, kind=upload.kind,
        )
        return ok_response(request, _upload_payload(upload), status=201 if created else 200)

    @app.delete(UPLOADS_PATH + "/{upload_id}")
    async def discard_upload(upload_id: str, request: Request):
        """R3: buang titipan yang batal dikirim. Berlaku walau fitur dimatikan."""
        device = await require_device(request)
        uid = _parse_uuid(upload_id)
        outcome = await run_in_threadpool(
            _store(request).discard_upload, device.device_id, uid, clock()
        )
        if outcome is DiscardOutcome.NOT_FOUND:
            raise ApiError(404, "not_found")
        if outcome is DiscardOutcome.ATTACHED:
            raise ApiError(409, "upload_attached")
        area.remove(uid)
        return Response(status_code=204, headers=_headers(request.state.correlation_id))

    app.add_middleware(GatewayMiddleware)
    return app
