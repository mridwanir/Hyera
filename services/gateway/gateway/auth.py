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


DEFAULT_N8N_URL = "http://hyera-n8n:5678/webhook/hyera-app-intake"
MIN_N8N_SECRET_LEN = 32

# Titipan berkas (gateway-v0.3, brief §4).
DEFAULT_UPLOAD_DIR = "/data/uploads"
MIN_INTERNAL_TOKEN_LEN = 32
DEFAULT_INTERNAL_PORT = 8081
DEFAULT_ATTACHMENT_JOB_TIMEOUT_S = 420

# Finance baca-saja (gateway-v0.4, brief §4).
DEFAULT_N8N_READ_URL = "http://hyera-n8n:5678/webhook/hyera-app-read"


def _env_int(name: str, default: int, low: int, high: int) -> int:
    """Nilai di luar rentang atau bukan angka -> bawaan."""
    raw = os.environ.get(name, "").strip()
    if not raw.isascii() or not raw.isdigit() or not low <= int(raw) <= high:
        return default
    return int(raw)


@dataclass(frozen=True)
class Settings:
    db_url: str
    token_pepper: bytes
    # Chat (gateway-v0.2, brief §4). Default mati: kill switch GW18.
    chat_enabled: bool = False
    n8n_url: str = DEFAULT_N8N_URL
    n8n_token: str = ""
    n8n_hmac_secret: str = ""
    # Titipan berkas. Default mati: kill switch GW27.
    uploads_enabled: bool = False
    upload_dir: str = DEFAULT_UPLOAD_DIR
    internal_token: str = ""
    internal_port: int = DEFAULT_INTERNAL_PORT
    attachment_job_timeout_s: int = DEFAULT_ATTACHMENT_JOB_TIMEOUT_S
    # Finance baca-saja (gateway-v0.4). Default mati: kill switch. Token dan HMAC
    # memakai kredensial n8n yang sama dengan dispatch chat.
    finance_read_enabled: bool = False
    n8n_read_url: str = DEFAULT_N8N_READ_URL
    read_timeout_s: float = 5
    read_cache_ttl_s: float = 300
    read_rate_per_min: int = 30
    read_max_concurrency: int = 4
    read_max_per_device: int = 2
    read_cache_max_entries: int = 64
    # Batas (GW22); tidak dibaca dari env, hanya diubah test.
    max_upload_bytes: int = 20 * 1024 * 1024
    max_pending_uploads: int = 10
    max_total_upload_bytes: int = 500 * 1024 * 1024
    upload_timeout_s: float = 300.0

    @property
    def internal_token_ok(self) -> bool:
        return len(self.internal_token) >= MIN_INTERNAL_TOKEN_LEN

    @property
    def uploads_configured(self) -> bool:
        """Flag menyala, token internal terisi, dan chat hidup. Folder titipan
        diperiksa terpisah oleh aplikasi."""
        return self.uploads_enabled and self.internal_token_ok and self.chat_ready

    @property
    def n8n_configured(self) -> bool:
        return (
            bool(self.n8n_url)
            and len(self.n8n_token) >= MIN_N8N_SECRET_LEN
            and len(self.n8n_hmac_secret) >= MIN_N8N_SECRET_LEN
        )

    @property
    def finance_read_ready(self) -> bool:
        """finance_read hanya true bila flag menyala DAN URL baca serta kredensial
        n8n terisi (kredensial pendek = tetap mati, bukan terbuka)."""
        return (
            self.finance_read_enabled
            and bool(self.n8n_read_url)
            and len(self.n8n_token) >= MIN_N8N_SECRET_LEN
            and len(self.n8n_hmac_secret) >= MIN_N8N_SECRET_LEN
        )

    @property
    def chat_ready(self) -> bool:
        """text_chat hanya true bila flag menyala DAN transport n8n terisi."""
        return self.chat_enabled and self.n8n_configured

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
        return cls(
            db_url=db_url,
            token_pepper=pepper.encode("utf-8"),
            chat_enabled=os.environ.get("GATEWAY_CHAT_ENABLED", "0").strip() == "1",
            n8n_url=os.environ.get("GATEWAY_N8N_URL", "").strip() or DEFAULT_N8N_URL,
            n8n_token=os.environ.get("GATEWAY_N8N_TOKEN", "").strip(),
            n8n_hmac_secret=os.environ.get("GATEWAY_N8N_HMAC_SECRET", "").strip(),
            uploads_enabled=os.environ.get("GATEWAY_UPLOADS_ENABLED", "0").strip() == "1",
            upload_dir=os.environ.get("GATEWAY_UPLOAD_DIR", "").strip() or DEFAULT_UPLOAD_DIR,
            internal_token=os.environ.get("GATEWAY_INTERNAL_TOKEN", "").strip(),
            internal_port=_env_int("GATEWAY_INTERNAL_PORT", DEFAULT_INTERNAL_PORT, 1, 65535),
            attachment_job_timeout_s=_env_int(
                "GATEWAY_ATTACHMENT_JOB_TIMEOUT_S", DEFAULT_ATTACHMENT_JOB_TIMEOUT_S, 180, 3600
            ),
            finance_read_enabled=os.environ.get("GATEWAY_FINANCE_READ_ENABLED", "0").strip() == "1",
            n8n_read_url=os.environ.get("GATEWAY_N8N_READ_URL", "").strip() or DEFAULT_N8N_READ_URL,
            read_timeout_s=_env_int("GATEWAY_READ_TIMEOUT_S", 5, 1, 15),
            read_cache_ttl_s=_env_int("GATEWAY_READ_CACHE_TTL_S", 300, 0, 3600),
            read_rate_per_min=_env_int("GATEWAY_READ_RATE_PER_MIN", 30, 1, 600),
            read_max_concurrency=_env_int("GATEWAY_READ_MAX_CONCURRENCY", 4, 1, 32),
            read_max_per_device=_env_int("GATEWAY_READ_MAX_CONCURRENCY_PER_DEVICE", 2, 1, 16),
        )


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
