"""Pembacaan Finance baca-saja (gateway-v0.4, design §3, §4, §6).

Gateway memanggil webhook baca n8n secara sinkron, memvalidasi BENTUK amplop
(`ReadEnvelope`), lalu meneruskannya apa adanya. Gateway tidak menjumlah,
membulatkan, atau mengonversi angka, dan tidak menyimpan data finansial di
Postgres, disk, maupun log. Cache hanya di memori proses (satu proses, satu
event loop; lihat server.py) dan hilang saat restart.

Modul ini tidak mencatat isi jawaban, URL, token, atau secret. Pesan
exception pydantic/httpx memuat nilai masukan, jadi tidak pernah dicatat.
"""

from __future__ import annotations

import asyncio
import base64
import itertools
import json
import re
import uuid
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Callable, Literal

import httpx
from pydantic import BaseModel, ConfigDict, Field, ValidationError

from .n8n import sign

OP_SUMMARY = "finance.summary"
OP_TRANSACTIONS = "finance.transactions"
OP_TRANSACTION = "finance.transaction"
OP_PORTFOLIO = "finance.portfolio"
OPS = (OP_SUMMARY, OP_TRANSACTIONS, OP_TRANSACTION, OP_PORTFOLIO)

KNOWN_MAJOR = 1  # `schema_version` "<op>/<major>"
MAX_RESPONSE_BYTES = 2 * 1024 * 1024
MAX_DEPTH = 24
MAX_OFFSET = 10_000_000
MAX_SAFE_MESSAGE = 200

# Alasan (kosakata tertutup, aman dicatat) kenapa pembacaan tidak berhasil.
R_TIMEOUT = "timeout"
R_UPSTREAM = "upstream_error"
R_UPSTREAM_AUTH = "upstream_auth"  # n8n menolak Bearer (403) atau HMAC (401): salah konfigurasi gateway
R_ENVELOPE = "envelope_invalid"
R_CORE_ERROR = "core_error"
R_NOT_FOUND = "not_found"
R_BUSY = "busy"


class EnvelopeInvalid(Exception):
    """Amplop tidak lolos validasi bentuk. Tanpa detail: detail memuat data."""


class ReadError(Exception):
    """Kegagalan baca yang sudah dipetakan ke status dan kode API."""

    def __init__(
        self,
        status: int,
        code: str,
        reason: str,
        message: str | None = None,
        retry_after: int | None = None,
    ):
        super().__init__(code)
        self.status = status
        self.code = code
        self.reason = reason
        self.message = message
        self.retry_after = retry_after


# --- Validasi amplop ---------------------------------------------------------

_DECIMAL = re.compile(r"^-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?$")
_SCHEMA = re.compile(r"^([a-z]+\.[a-z]+)/([0-9]+)$")
_CONTROL = re.compile(r"[\x00-\x1f\x7f]")


class _SafeError(BaseModel):
    model_config = ConfigDict(strict=True, extra="allow")
    code: str
    message: str


class _Envelope(BaseModel):
    model_config = ConfigDict(strict=True, extra="allow")
    schema_version: str
    generated_at: str
    source_as_of: dict[str, str | None]
    freshness: Literal["fresh", "stale", "unknown"]
    status: Literal["ok", "empty", "partial", "error"]
    partial_reasons: list[str]
    safe_error: _SafeError | None
    revision: str = Field(max_length=256)  # kosong hanya sah saat status=error
    payload: dict[str, Any] | None


def _is_int(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _ts_ok(value: str) -> bool:
    try:
        parsed = datetime.fromisoformat(value[:-1] + "+00:00" if value.endswith("Z") else value)
    except ValueError:
        return False
    return parsed.tzinfo is not None


def _check_money(node: Any, depth: int = 0) -> None:
    """Setiap objek bercirikan Money (`amount` + `currency`) wajib berbentuk
    {amount: decimal string, currency: IDR|USD, scale: int}. Bentuk saja."""
    if depth > MAX_DEPTH:
        raise EnvelopeInvalid
    if isinstance(node, dict):
        if "amount" in node and "currency" in node:
            if set(node) != {"amount", "currency", "scale"}:
                raise EnvelopeInvalid
            amount, scale = node["amount"], node["scale"]
            if not isinstance(amount, str) or not _DECIMAL.fullmatch(amount):
                raise EnvelopeInvalid
            if node["currency"] not in ("IDR", "USD"):
                raise EnvelopeInvalid
            if not _is_int(scale) or not 0 <= scale <= 8:
                raise EnvelopeInvalid
        for value in node.values():
            _check_money(value, depth + 1)
    elif isinstance(node, list):
        for value in node:
            _check_money(value, depth + 1)


def validate_envelope(raw: Any, op: str, limit: int | None = None) -> dict[str, Any]:
    """Kembalikan `raw` yang sama (tidak diubah) bila bentuknya sah."""
    if not isinstance(raw, dict):
        raise EnvelopeInvalid
    try:
        env = _Envelope.model_validate(raw)
    except ValidationError:
        raise EnvelopeInvalid from None
    match = _SCHEMA.fullmatch(env.schema_version)
    if not match or match.group(1) != op or int(match.group(2)) != KNOWN_MAJOR:
        raise EnvelopeInvalid
    if not _ts_ok(env.generated_at):
        raise EnvelopeInvalid
    if any(v is not None and not _ts_ok(v) for v in env.source_as_of.values()):
        raise EnvelopeInvalid
    if env.status == "error":
        # Core mengirim revision "" dan payload null saat error: itu sah.
        if env.safe_error is None:
            raise EnvelopeInvalid
        return raw
    if not env.revision:
        raise EnvelopeInvalid
    if env.status in ("ok", "partial") and env.payload is None:
        raise EnvelopeInvalid
    if env.payload is not None:
        _check_money(env.payload)
    if op == OP_TRANSACTIONS:
        _check_page(env.payload, limit)
    return raw


def _check_page(payload: dict[str, Any] | None, limit: int | None) -> None:
    if payload is None:
        raise EnvelopeInvalid
    items, next_offset = payload.get("items"), payload.get("next_offset", object())
    if not isinstance(items, list) or not all(isinstance(i, dict) for i in items):
        raise EnvelopeInvalid
    if limit is not None and len(items) > limit:  # jangan memotong diam-diam
        raise EnvelopeInvalid
    if next_offset is not None and (not _is_int(next_offset) or not 0 < next_offset <= MAX_OFFSET):
        raise EnvelopeInvalid


def safe_error_message(env: dict[str, Any]) -> str | None:
    """`safe_error.message` dari n8n, dibersihkan; None bila tidak layak."""
    message = (env.get("safe_error") or {}).get("message")
    if not isinstance(message, str):
        return None
    message = _CONTROL.sub(" ", message).strip()[:MAX_SAFE_MESSAGE]
    return message or None


# --- Kursor ------------------------------------------------------------------


def encode_cursor(revision: str, offset: int) -> str:
    raw = json.dumps({"v": 1, "rev": revision, "o": offset}, separators=(",", ":")).encode()
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def decode_cursor(cursor: str) -> tuple[str, int]:
    """(revision, offset). ValueError bila rusak."""
    try:
        data = json.loads(base64.urlsafe_b64decode(cursor + "=" * (-len(cursor) % 4)))
    except (ValueError, UnicodeDecodeError):
        raise ValueError from None
    if not isinstance(data, dict) or data.get("v") != 1:
        raise ValueError
    rev, offset = data.get("rev"), data.get("o")
    if not isinstance(rev, str) or not 0 < len(rev) <= 256:
        raise ValueError
    if not _is_int(offset) or not 0 <= offset <= MAX_OFFSET:
        raise ValueError
    return rev, offset


def to_app_envelope(op: str, env: dict[str, Any]) -> dict[str, Any]:
    """Badan untuk App. Hanya `transactions` yang diubah: `next_offset` diganti
    `next_cursor`. Selebihnya amplop dan payload diteruskan apa adanya."""
    if op != OP_TRANSACTIONS:
        return env
    payload = dict(env["payload"])
    next_offset = payload.pop("next_offset")
    payload["next_cursor"] = (
        None if next_offset is None else encode_cursor(env["revision"], next_offset)
    )
    return {**env, "payload": payload}


# --- Klien n8n ---------------------------------------------------------------


@dataclass(frozen=True)
class ReadReply:
    kind: Literal["ok", "not_found", "unauthorized", "timeout", "unavailable", "invalid"]
    body: Any = None


class ReadClient:
    """Satu POST sinkron ke webhook baca. Tanpa retry. Tidak pernah melempar."""

    def __init__(
        self,
        url: str,
        token: str,
        hmac_secret: str,
        clock: Callable[[], datetime],
        timeout_s: float,
        transport: httpx.AsyncBaseTransport | None = None,
    ):
        self._url = url
        self._token = token
        self._secret = hmac_secret
        self._clock = clock
        self._timeout = timeout_s
        self._http = httpx.AsyncClient(transport=transport, timeout=timeout_s, follow_redirects=False)

    async def call(self, op: str, params: dict[str, Any], request_id: str) -> ReadReply:
        raw = json.dumps(
            {"op": op, "params": params, "request_id": request_id},
            separators=(",", ":"),
            ensure_ascii=False,
        ).encode("utf-8")
        ts = int(self._clock().timestamp())
        headers = {
            "Authorization": f"Bearer {self._token}",
            "Content-Type": "application/json",
            "X-Hyera-Timestamp": str(ts),
            "X-Hyera-Signature": sign(self._secret, ts, raw),
        }
        try:
            async with asyncio.timeout(self._timeout):  # batas total, bukan per tahap
                response = await self._http.post(self._url, content=raw, headers=headers)
        except (TimeoutError, httpx.TimeoutException):
            return ReadReply("timeout")
        except httpx.HTTPError:
            return ReadReply("unavailable")
        if response.status_code == 404:
            return ReadReply("not_found")
        if response.status_code in (401, 403):
            return ReadReply("unauthorized")
        if not 200 <= response.status_code < 300:
            return ReadReply("unavailable")
        if len(response.content) > MAX_RESPONSE_BYTES:
            return ReadReply("invalid")
        try:
            return ReadReply("ok", response.json())
        except ValueError:
            return ReadReply("invalid")

    async def aclose(self) -> None:
        await self._http.aclose()


# --- Cache memori ------------------------------------------------------------


class ReadCache:
    """TTL absolut sejak jawaban diambil (hit tidak memperpanjang), berbatas
    jumlah entri. Jawaban dari permintaan yang lebih lama tidak menimpa entri
    dari permintaan yang lebih baru (bandingkan `seq` saat mulai)."""

    def __init__(self, ttl_s: float, max_entries: int = 64):
        self._ttl = ttl_s
        self._max = max_entries
        self._entries: dict[Any, tuple[float, int, dict[str, Any]]] = {}

    def __len__(self) -> int:
        return len(self._entries)

    def get(self, key: Any, now: float) -> dict[str, Any] | None:
        entry = self._entries.get(key)
        if entry is None:
            return None
        if entry[0] <= now:
            del self._entries[key]
            return None
        return entry[2]

    def put(self, key: Any, seq: int, envelope: dict[str, Any], now: float) -> None:
        if self._ttl <= 0:
            return
        current = self._entries.get(key)
        if current is not None and current[0] > now and current[1] > seq:
            return
        if current is None and len(self._entries) >= self._max:
            self._make_room(now)
        self._entries[key] = (now + self._ttl, seq, envelope)

    def _make_room(self, now: float) -> None:
        for k in [k for k, v in self._entries.items() if v[0] <= now]:
            del self._entries[k]
        while len(self._entries) >= self._max:
            del self._entries[min(self._entries, key=lambda k: self._entries[k][0])]


# --- Layanan: cache + single-flight + batas konkurensi -----------------------


@dataclass(frozen=True)
class Fetched:
    envelope: dict[str, Any]
    cache: Literal["hit", "miss", "bypass"]


class ReadService:
    """Hanya dipakai dari satu event loop, jadi counter dan dict tidak butuh
    lock. Bila gateway kelak dijalankan multi-proses, cache, single-flight,
    dan batas konkurensi menjadi per-proses (lihat runbook)."""

    def __init__(
        self,
        client: ReadClient,
        clock: Callable[[], datetime],
        cache_ttl_s: float,
        max_total: int,
        max_per_device: int,
        max_entries: int = 64,
    ):
        self._client = client
        self._clock = clock
        self._cache = ReadCache(cache_ttl_s, max_entries)
        self._max_total = max_total
        self._max_per_device = max_per_device
        self._seq = itertools.count(1)
        self._flights: dict[Any, asyncio.Task] = {}
        self._total = 0
        self._per_device: dict[str, int] = {}

    @property
    def cache_size(self) -> int:
        return len(self._cache)

    async def aclose(self) -> None:
        await self._client.aclose()

    async def fetch(
        self,
        device_id: str,
        op: str,
        params: dict[str, Any],
        *,
        bypass: bool = False,
    ) -> Fetched:
        key = (device_id, op, json.dumps(params, sort_keys=True, separators=(",", ":")))
        if not bypass:
            hit = self._cache.get(key, self._clock().timestamp())
            if hit is not None:
                return Fetched(hit, "hit")
        seq = next(self._seq)
        flight = None if bypass else self._flights.get(key)
        # Bypass selalu memulai flight baru: flight yang sudah jalan dimulai
        # SEBELUM permintaannya datang (CNO-016-SUP-02 Q5).
        if flight is None:
            flight = asyncio.ensure_future(self._run(key, device_id, op, params, seq))
            flight.add_done_callback(lambda t: t.cancelled() or t.exception())
            self._flights[key] = flight
        envelope = await asyncio.shield(flight)
        return Fetched(envelope, "bypass" if bypass else "miss")

    async def _run(
        self, key: Any, device_id: str, op: str, params: dict[str, Any], seq: int
    ) -> dict[str, Any]:
        me = asyncio.current_task()
        try:
            if (
                self._total >= self._max_total
                or self._per_device.get(device_id, 0) >= self._max_per_device
            ):
                raise ReadError(503, "read_unavailable", R_BUSY, retry_after=1)
            self._total += 1
            self._per_device[device_id] = self._per_device.get(device_id, 0) + 1
            try:
                reply = await self._client.call(op, params, str(uuid.uuid4()))
            finally:
                self._total -= 1
                left = self._per_device[device_id] - 1
                if left:
                    self._per_device[device_id] = left
                else:
                    del self._per_device[device_id]
            return self._resolve(key, seq, op, params, reply)
        finally:
            if self._flights.get(key) is me:
                del self._flights[key]

    def _resolve(
        self, key: Any, seq: int, op: str, params: dict[str, Any], reply: ReadReply
    ) -> dict[str, Any]:
        if reply.kind == "timeout":
            raise ReadError(504, "read_timeout", R_TIMEOUT)
        if reply.kind == "not_found" and op == OP_TRANSACTION:
            raise ReadError(404, "not_found", R_NOT_FOUND)
        if reply.kind == "unauthorized":
            # Kredensial gateway ke n8n salah. Ke App tetap 503, BUKAN 401:
            # 401 membuat App logout padahal perangkat pengguna sah.
            raise ReadError(503, "read_unavailable", R_UPSTREAM_AUTH)
        if reply.kind in ("not_found", "unavailable"):
            raise ReadError(503, "read_unavailable", R_UPSTREAM)
        if reply.kind == "invalid":
            raise ReadError(503, "read_unavailable", R_ENVELOPE)
        try:
            envelope = validate_envelope(reply.body, op, params.get("limit"))
        except EnvelopeInvalid:
            raise ReadError(503, "read_unavailable", R_ENVELOPE) from None
        if envelope["status"] == "error":
            raise ReadError(503, "read_unavailable", R_CORE_ERROR, safe_error_message(envelope))
        if op == OP_TRANSACTION and envelope["status"] == "empty":
            raise ReadError(404, "not_found", R_NOT_FOUND)
        self._cache.put(key, seq, envelope, self._clock().timestamp())
        return envelope
