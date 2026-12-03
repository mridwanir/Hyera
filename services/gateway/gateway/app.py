"""Aplikasi FastAPI gateway-v0.1.0 (design §6–§8).

Jalankan: uvicorn gateway.app:create_app --factory
"""

from __future__ import annotations

import dataclasses
import ipaddress
import json
import re
import secrets
import sys
import time
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Any, Callable, Literal

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, ValidationError, field_validator
from starlette.concurrency import run_in_threadpool
from starlette.exceptions import HTTPException as StarletteHTTPException

from . import API_CONTRACT_VERSION
from . import auth
from .db import Device, EnrollOutcome, NewDevice, PostgresStore, Store, StoreUnavailable
from .ratelimit import RateLimiter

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
}
RETRYABLE = {"rate_limited", "server_error"}


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def new_correlation_id() -> str:
    return "corr-" + secrets.token_hex(8)


class ApiError(Exception):
    def __init__(self, status: int, code: str, headers: dict[str, str] | None = None):
        self.status = status
        self.code = code
        self.headers = headers or {}


def error_body(code: str, correlation_id: str) -> dict[str, Any]:
    return {
        "code": code,
        "safe_message": SAFE_MESSAGES[code],
        "correlation_id": correlation_id,
        "retryable": code in RETRYABLE,
    }


def _headers(correlation_id: str, extra: dict[str, str] | None = None) -> dict[str, str]:
    h = {"Cache-Control": "no-store", "X-Correlation-ID": correlation_id}
    if extra:
        h.update(extra)
    return h


def error_response(
    status: int, code: str, correlation_id: str, headers: dict[str, str] | None = None
) -> JSONResponse:
    return JSONResponse(
        error_body(code, correlation_id),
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


def log_line(**fields: Any) -> None:
    sys.stdout.write(json.dumps(fields, separators=(",", ":"), default=str) + "\n")
    sys.stdout.flush()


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

        started = time.perf_counter()
        status_holder = {"status": 0, "started": False}

        async def send_wrapper(message):
            if message["type"] == "http.response.start":
                status_holder["status"] = message["status"]
                status_holder["started"] = True
            await send(message)

        async def respond(response: JSONResponse):
            await response(scope, receive, send_wrapper)

        try:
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
                route=scope.get("path"),
                status=status_holder["status"],
                duration_ms=round((time.perf_counter() - started) * 1000, 1),
                correlation_id=corr,
                device_id=state.get("device_id"),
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
) -> FastAPI:
    settings = settings or auth.Settings.from_env()
    limiter = limiter or RateLimiter()
    owns_store = store is None

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        nonlocal store
        if store is None:
            store = PostgresStore(settings.db_url)
        app.state.store = store
        try:
            await run_in_threadpool(store.purge, clock())
        except Exception as exc:  # noqa: BLE001
            log_line(at=_utcnow().isoformat(), level="warn", event="purge_failed", error=type(exc).__name__)
        try:
            yield
        finally:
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
        return error_response(exc.status, exc.code, request.state.correlation_id, exc.headers)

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
                    "text_chat": False,
                    "attachments": False,
                    "push_notifications": False,
                },
            },
        )

    @app.post("/api/v1/auth/logout")
    async def logout(request: Request):
        device = await require_device(request)
        await run_in_threadpool(_store(request).revoke_device, device.device_id, "logout", clock())
        await _audit(request, "logout", "ok", device.device_id)
        return ok_response(request, {"status": "logged_out"})

    app.add_middleware(GatewayMiddleware)
    return app
