"""Akses data gateway (design §4).

`Store` adalah antarmuka yang dipakai app dan CLI. `PostgresStore` memakai
psycopg + pool terhadap role `hyera_gateway`. Uji di laptop memakai
implementasi palsu dalam memori (tests/fake_store.py) dengan perilaku sama.

Semua waktu dikirim dari Python (`now`) agar perilaku dapat diuji dengan jam
palsu dan konsisten antara gateway dan database.
"""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import datetime, timedelta
from enum import Enum
from typing import Protocol

from .auth import PAIRING_MAX_FAILED_ATTEMPTS

AUDIT_RETENTION = timedelta(days=90)
# Kode pairing kedaluwarsa disimpan sebentar untuk audit, lalu dihapus.
PAIRING_RETENTION = timedelta(days=1)


class StoreUnavailable(RuntimeError):
    """Database tidak terjangkau (dipetakan ke 503 server_error)."""


@dataclass(frozen=True)
class Owner:
    user_id: uuid.UUID
    display_name: str


@dataclass(frozen=True)
class Device:
    device_id: uuid.UUID
    user_id: uuid.UUID
    display_name: str
    device_name: str
    platform: str
    app_version: str
    created_at: datetime
    last_seen_at: datetime
    idle_expires_at: datetime
    absolute_expires_at: datetime
    revoked_at: datetime | None
    revoke_reason: str | None

    def is_active(self, now: datetime) -> bool:
        return (
            self.revoked_at is None
            and self.idle_expires_at > now
            and self.absolute_expires_at > now
        )


@dataclass(frozen=True)
class NewDevice:
    device_name: str
    platform: str
    app_version: str
    token_hash: bytes
    idle_expires_at: datetime
    absolute_expires_at: datetime


class EnrollOutcome(Enum):
    OK = "ok"
    PAIRING_INVALID = "pairing_invalid"
    DEVICE_LIMIT = "device_limit"


@dataclass(frozen=True)
class EnrollResult:
    outcome: EnrollOutcome
    device: Device | None = None


class Store(Protocol):
    def ping(self) -> None: ...

    def get_owner(self) -> Owner | None: ...

    def create_owner(self, display_name: str, now: datetime) -> Owner: ...

    def create_pairing_code(
        self, user_id: uuid.UUID, code_hash: bytes, now: datetime, expires_at: datetime
    ) -> None: ...

    def enroll(
        self, code_hash: bytes, new_device: NewDevice, now: datetime, max_devices: int
    ) -> EnrollResult: ...

    def get_device_by_token(self, token_hash: bytes) -> Device | None: ...

    def touch_device(
        self, device_id: uuid.UUID, now: datetime, idle_expires_at: datetime
    ) -> None: ...

    def revoke_device(self, device_id: uuid.UUID, reason: str, now: datetime) -> bool: ...

    def list_devices(self) -> list[Device]: ...

    def audit(
        self,
        event: str,
        outcome: str,
        now: datetime,
        device_id: uuid.UUID | None = None,
        client_ip: str | None = None,
        correlation_id: str | None = None,
    ) -> None: ...

    def purge(self, now: datetime) -> None: ...

    def close(self) -> None: ...


# --- PostgreSQL -------------------------------------------------------------

_DEVICE_COLUMNS = """
    d.device_id, d.user_id, u.display_name, d.device_name, d.platform,
    d.app_version, d.created_at, d.last_seen_at, d.idle_expires_at,
    d.absolute_expires_at, d.revoked_at, d.revoke_reason
"""


def _device_from_row(row) -> Device:
    return Device(*row)


class PostgresStore:
    def __init__(self, db_url: str, min_size: int = 1, max_size: int = 4):
        import psycopg
        from psycopg_pool import ConnectionPool, PoolTimeout

        self._errors = (PoolTimeout, psycopg.OperationalError, psycopg.InterfaceError)
        self._pool = ConnectionPool(
            db_url,
            min_size=min_size,
            max_size=max_size,
            timeout=5,
            open=False,
            kwargs={
                "connect_timeout": 5,
                "application_name": "hyera-gateway",
                "options": "-c statement_timeout=5000",
            },
        )
        self._pool.open(wait=False)

    def _conn(self):
        return self._pool.connection()

    def _run(self, fn):
        try:
            with self._conn() as conn:
                return fn(conn)
        except self._errors as exc:
            raise StoreUnavailable(type(exc).__name__) from None

    def close(self) -> None:
        self._pool.close()

    def ping(self) -> None:
        self._run(lambda c: c.execute("SELECT 1").fetchone())

    def get_owner(self) -> Owner | None:
        def q(conn):
            row = conn.execute(
                "SELECT user_id, display_name FROM public.hyera_users "
                "ORDER BY created_at LIMIT 1"
            ).fetchone()
            return Owner(*row) if row else None

        return self._run(q)

    def create_owner(self, display_name: str, now: datetime) -> Owner:
        def q(conn):
            row = conn.execute(
                "INSERT INTO public.hyera_users (user_id, display_name, created_at) "
                "VALUES (%s, %s, %s) RETURNING user_id, display_name",
                (uuid.uuid4(), display_name, now),
            ).fetchone()
            return Owner(*row)

        return self._run(q)

    def create_pairing_code(self, user_id, code_hash, now, expires_at) -> None:
        def q(conn):
            with conn.transaction():
                # Hanya satu kode aktif: kode lama yang belum terpakai dihanguskan.
                conn.execute(
                    "UPDATE public.hyera_pairing_codes SET expires_at = %s "
                    "WHERE user_id = %s AND used_at IS NULL AND expires_at > %s",
                    (now, user_id, now),
                )
                conn.execute(
                    "INSERT INTO public.hyera_pairing_codes "
                    "(code_hash, user_id, created_at, expires_at, attempts) "
                    "VALUES (%s, %s, %s, %s, 0)",
                    (code_hash, user_id, now, expires_at),
                )

        self._run(q)

    def enroll(self, code_hash, new_device, now, max_devices) -> EnrollResult:
        def q(conn):
            with conn.transaction():
                row = conn.execute(
                    "SELECT user_id, expires_at, used_at, attempts "
                    "FROM public.hyera_pairing_codes WHERE code_hash = %s FOR UPDATE",
                    (code_hash,),
                ).fetchone()
                valid = (
                    row is not None
                    and row[2] is None
                    and row[1] > now
                    and row[3] < PAIRING_MAX_FAILED_ATTEMPTS
                )
                if not valid:
                    # Kode salah tidak bisa dikaitkan ke satu kode (yang disimpan
                    # hanya hash), jadi setiap kegagalan menambah percobaan semua
                    # kode aktif. Setelah 5 kali, kode hangus (design §5).
                    conn.execute(
                        "UPDATE public.hyera_pairing_codes SET attempts = attempts + 1 "
                        "WHERE used_at IS NULL AND expires_at > %s AND attempts < %s",
                        (now, PAIRING_MAX_FAILED_ATTEMPTS),
                    )
                    return EnrollResult(EnrollOutcome.PAIRING_INVALID)

                user_id = row[0]
                # Kunci baris user agar hitung perangkat + insert tidak berlomba.
                conn.execute(
                    "SELECT 1 FROM public.hyera_users WHERE user_id = %s FOR UPDATE",
                    (user_id,),
                )
                active = conn.execute(
                    "SELECT count(*) FROM public.hyera_devices WHERE user_id = %s "
                    "AND revoked_at IS NULL AND idle_expires_at > %s "
                    "AND absolute_expires_at > %s",
                    (user_id, now, now),
                ).fetchone()[0]
                if active >= max_devices:
                    return EnrollResult(EnrollOutcome.DEVICE_LIMIT)

                device_id = uuid.uuid4()
                conn.execute(
                    "INSERT INTO public.hyera_devices (device_id, user_id, device_name, "
                    "platform, app_version, token_hash, created_at, last_seen_at, "
                    "idle_expires_at, absolute_expires_at) "
                    "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)",
                    (
                        device_id,
                        user_id,
                        new_device.device_name,
                        new_device.platform,
                        new_device.app_version,
                        new_device.token_hash,
                        now,
                        now,
                        new_device.idle_expires_at,
                        new_device.absolute_expires_at,
                    ),
                )
                conn.execute(
                    "UPDATE public.hyera_pairing_codes SET used_at = %s, "
                    "used_by_device = %s WHERE code_hash = %s",
                    (now, device_id, code_hash),
                )
                device = conn.execute(
                    f"SELECT {_DEVICE_COLUMNS} FROM public.hyera_devices d "
                    "JOIN public.hyera_users u ON u.user_id = d.user_id "
                    "WHERE d.device_id = %s",
                    (device_id,),
                ).fetchone()
                return EnrollResult(EnrollOutcome.OK, _device_from_row(device))

        return self._run(q)

    def get_device_by_token(self, token_hash) -> Device | None:
        def q(conn):
            row = conn.execute(
                f"SELECT {_DEVICE_COLUMNS} FROM public.hyera_devices d "
                "JOIN public.hyera_users u ON u.user_id = d.user_id "
                "WHERE d.token_hash = %s",
                (token_hash,),
            ).fetchone()
            return _device_from_row(row) if row else None

        return self._run(q)

    def touch_device(self, device_id, now, idle_expires_at) -> None:
        self._run(
            lambda c: c.execute(
                "UPDATE public.hyera_devices SET last_seen_at = %s, idle_expires_at = %s "
                "WHERE device_id = %s AND revoked_at IS NULL",
                (now, idle_expires_at, device_id),
            )
        )

    def revoke_device(self, device_id, reason, now) -> bool:
        def q(conn):
            cur = conn.execute(
                "UPDATE public.hyera_devices SET revoked_at = %s, revoke_reason = %s "
                "WHERE device_id = %s AND revoked_at IS NULL",
                (now, reason, device_id),
            )
            return cur.rowcount == 1

        return self._run(q)

    def list_devices(self) -> list[Device]:
        def q(conn):
            rows = conn.execute(
                f"SELECT {_DEVICE_COLUMNS} FROM public.hyera_devices d "
                "JOIN public.hyera_users u ON u.user_id = d.user_id "
                "ORDER BY d.created_at"
            ).fetchall()
            return [_device_from_row(r) for r in rows]

        return self._run(q)

    def audit(self, event, outcome, now, device_id=None, client_ip=None, correlation_id=None):
        self._run(
            lambda c: c.execute(
                "INSERT INTO public.hyera_gateway_audit "
                "(at, event, device_id, client_ip, correlation_id, outcome) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (now, event, device_id, client_ip, correlation_id, outcome),
            )
        )

    def purge(self, now) -> None:
        def q(conn):
            with conn.transaction():
                conn.execute(
                    "DELETE FROM public.hyera_gateway_audit WHERE at < %s",
                    (now - AUDIT_RETENTION,),
                )
                conn.execute(
                    "DELETE FROM public.hyera_pairing_codes "
                    "WHERE used_at IS NULL AND expires_at < %s",
                    (now - PAIRING_RETENTION,),
                )

        self._run(q)
