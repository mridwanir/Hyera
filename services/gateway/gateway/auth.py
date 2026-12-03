"""Token sesi, kode pairing, dan kebijakan masa berlaku (design §5).

Token dan kode tidak pernah disimpan mentah: yang disimpan hanya
SHA-256(pepper || nilai). Pepper berasal dari env GATEWAY_TOKEN_PEPPER.
"""

from __future__ import annotations

import base64
import hashlib
import os
import re
import secrets
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone

# Alfabet Crockford base32 (tanpa I, L, O, U).
CROCKFORD = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
_CROCKFORD_SET = frozenset(CROCKFORD)
_CROCKFORD_ALIASES = str.maketrans({"I": "1", "L": "1", "O": "0"})

PAIRING_CODE_LEN = 8
PAIRING_QR_PREFIX = "hyera-pair:v1:"
PAIRING_TTL = timedelta(minutes=10)
PAIRING_MAX_FAILED_ATTEMPTS = 5

TOKEN_PREFIX = "hyr_"
TOKEN_RANDOM_BYTES = 32
# base64url tanpa padding dari 32 byte = 43 karakter.
_TOKEN_RE = re.compile(r"^hyr_[A-Za-z0-9_-]{43}$")

IDLE_TTL = timedelta(days=30)
ABSOLUTE_TTL = timedelta(days=90)
TOUCH_INTERVAL = timedelta(minutes=1)
MAX_ACTIVE_DEVICES = 2

MIN_PEPPER_LEN = 32


class ConfigError(RuntimeError):
    """Konfigurasi wajib tidak ada atau tidak valid."""


@dataclass(frozen=True)
class Settings:
    db_url: str
    token_pepper: bytes

    @classmethod
    def from_env(cls) -> "Settings":
        db_url = os.environ.get("GATEWAY_DB_URL", "").strip()
        pepper = os.environ.get("GATEWAY_TOKEN_PEPPER", "").strip()
        if not db_url:
            raise ConfigError("GATEWAY_DB_URL belum diisi di .env server")
        if len(pepper) < MIN_PEPPER_LEN:
            raise ConfigError(
                f"GATEWAY_TOKEN_PEPPER wajib minimal {MIN_PEPPER_LEN} karakter acak"
            )
        return cls(db_url=db_url, token_pepper=pepper.encode("utf-8"))


def _peppered_hash(pepper: bytes, value: str) -> bytes:
    return hashlib.sha256(pepper + value.encode("utf-8")).digest()


# --- Kode pairing -----------------------------------------------------------


def generate_pairing_code() -> str:
    return "".join(secrets.choice(CROCKFORD) for _ in range(PAIRING_CODE_LEN))


def normalize_pairing_code(raw: str) -> str | None:
    """Kembalikan kode kanonik 8 karakter, atau None bila formatnya salah.

    Menerima bentuk kanonik dari client (tanpa strip, F-APP-09) maupun
    ketikan manual `XXXX-XXXX`, huruf kecil, spasi, dan alias I/L -> 1, O -> 0.
    """
    if not isinstance(raw, str):
        return None
    cleaned = re.sub(r"[\s-]", "", raw).upper().translate(_CROCKFORD_ALIASES)
    if len(cleaned) != PAIRING_CODE_LEN or not set(cleaned) <= _CROCKFORD_SET:
        return None
    return cleaned


def format_pairing_code(code: str) -> str:
    return f"{code[:4]}-{code[4:]}"


def pairing_qr_payload(code: str) -> str:
    return PAIRING_QR_PREFIX + code


def hash_pairing_code(pepper: bytes, code: str) -> bytes:
    return _peppered_hash(pepper, "pair:" + code)


# --- Token sesi --------------------------------------------------------------


def generate_token() -> str:
    raw = secrets.token_bytes(TOKEN_RANDOM_BYTES)
    return TOKEN_PREFIX + base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def token_format_ok(token: str) -> bool:
    return bool(_TOKEN_RE.fullmatch(token))


def hash_token(pepper: bytes, token: str) -> bytes:
    return _peppered_hash(pepper, "token:" + token)


def parse_bearer(header_value: str | None) -> str | None:
    if not header_value:
        return None
    scheme, _, value = header_value.strip().partition(" ")
    if scheme.lower() != "bearer":
        return None
    value = value.strip()
    return value if token_format_ok(value) else None


# --- Masa berlaku ------------------------------------------------------------


def initial_expiries(now: datetime) -> tuple[datetime, datetime]:
    """(idle_expires_at, absolute_expires_at) untuk perangkat baru."""
    absolute = now + ABSOLUTE_TTL
    return min(now + IDLE_TTL, absolute), absolute


def next_idle_expiry(now: datetime, absolute_expires_at: datetime) -> datetime:
    return min(now + IDLE_TTL, absolute_expires_at)


def effective_expiry(idle_expires_at: datetime, absolute_expires_at: datetime) -> datetime:
    return min(idle_expires_at, absolute_expires_at)


def iso(dt: datetime) -> str:
    """ISO 8601 UTC dengan akhiran Z, presisi detik."""
    return dt.astimezone(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")
