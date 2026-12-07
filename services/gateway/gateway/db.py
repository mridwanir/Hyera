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
# Retensi chat (design §8.4, GW15).
JOB_RETENTION = timedelta(days=30)
MESSAGE_RETENTION = timedelta(days=90)
# Batas waktu job (brief §3.3, design §7, GW14).
QUEUED_TIMEOUT = timedelta(seconds=60)
RUNNING_TIMEOUT = timedelta(seconds=180)
CANCEL_UNCLAIMED_GRACE = timedelta(seconds=10)
PERSONAL_CONVERSATION = "personal-default"
LEGACY_BINDING = "telegram-owner"
ACTIVE_STATUSES = ("queued", "running", "cancel_requested")
FINAL_STATUSES = ("succeeded", "awaiting_confirmation", "partial", "failed", "cancelled")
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


@dataclass(frozen=True)
class Job:
    job_id: uuid.UUID
    user_id: uuid.UUID
    device_id: uuid.UUID
    conversation_id: str
    message_id: uuid.UUID
    idempotency_key: str
    payload_hash: bytes
    request_id: str
    correlation_id: str | None
    status: str
    error_code: str | None
    outcome_unknown: bool
    confirmation: dict | None
    source_status: str | None
    n8n_execution_id: str | None
    assistant_message_id: uuid.UUID | None
    created_at: datetime
    dispatched_at: datetime | None
    finished_at: datetime | None
    cancel_requested_at: datetime | None


@dataclass(frozen=True)
class JobDetail:
    """Job + teks jawaban asisten (bila n8n sudah menulisnya)."""

    job: Job
    assistant_text: str | None


@dataclass(frozen=True)
class NewMessage:
    device_id: uuid.UUID
    user_id: uuid.UUID
    conversation_id: str
    idempotency_key: str
    payload_hash: bytes
    text: str
    reply_to_message_id: uuid.UUID | None
    request_id: str
    correlation_id: str | None


class SubmitOutcome(Enum):
    CREATED = "created"
    REPLAY = "replay"
    CONFLICT = "conflict"
    CONVERSATION_NOT_FOUND = "conversation_not_found"
    REPLY_NOT_FOUND = "reply_not_found"
    TOO_MANY_ACTIVE = "too_many_active"


@dataclass(frozen=True)
class SubmitResult:
    outcome: SubmitOutcome
    job: Job | None = None


@dataclass(frozen=True)
class HistoryItem:
    seq: int
    message_id: uuid.UUID
    role: str
    text: str
    created_at: datetime
    job_id: uuid.UUID | None
    reply_to_message_id: uuid.UUID | None
    # Hanya summary, expires_at, action_type (tanpa confirmation_id, §4.7).
    confirmation: dict | None


@dataclass(frozen=True)
class DispatchJob:
    """Yang dibutuhkan dispatcher untuk membentuk permintaan ke n8n."""

    job: Job
    text: str
    reply_to_assistant_message_id: uuid.UUID | None


@dataclass(frozen=True)
class SweptJob:
    job_id: uuid.UUID
    device_id: uuid.UUID
    # queued_timeout | job_timeout | cancel_unclaimed | cancel_claimed
    kind: str


def confirmation_projection(confirmation: dict | None) -> dict | None:
    """Proyeksi riwayat §4.7: tanpa confirmation_id."""
    if not confirmation:
        return None
    return {
        "summary": confirmation.get("summary"),
        "expires_at": confirmation.get("expires_at"),
        "action_type": confirmation.get("action_type"),
    }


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

    # --- chat (gateway-v0.2) ---

    def create_conversation(
        self, user_id: uuid.UUID, conversation_id: str, legacy_binding: str, now: datetime
    ) -> bool:
        """Idempoten. True bila baris baru dibuat."""
        ...

    def conversation_exists(self, user_id: uuid.UUID, conversation_id: str) -> bool: ...

    def submit_message(
        self, msg: NewMessage, now: datetime, max_active: int
    ) -> SubmitResult: ...

    def get_job(self, user_id: uuid.UUID, job_id: uuid.UUID) -> JobDetail | None: ...

    def cancel_job(self, user_id: uuid.UUID, job_id: uuid.UUID, now: datetime) -> Job | None:
        """queued -> cancelled; running -> cancel_requested; lainnya apa adanya.
        None bila job bukan milik user."""
        ...

    def list_messages(
        self,
        user_id: uuid.UUID,
        conversation_id: str,
        limit: int,
        before_seq: int | None,
    ) -> tuple[list[HistoryItem], bool]:
        """Terbaru dulu. Elemen kedua: masih ada halaman berikutnya."""
        ...

    def count_active_jobs(self, user_id: uuid.UUID) -> int: ...

    def claim_next_dispatch(self, now: datetime) -> DispatchJob | None:
        """queued tertua (FIFO) yang percakapannya tanpa job running/cancel_requested
        -> running + dispatched_at. Satu UPDATE atomik."""
        ...

    def mark_dispatch_failed(self, job_id: uuid.UUID, now: datetime) -> bool:
        """running tanpa n8n_execution_id -> failed core_unavailable."""
        ...

    def sweep(self, now: datetime) -> list[SweptJob]: ...

    def close(self) -> None: ...


# --- PostgreSQL -------------------------------------------------------------

_DEVICE_COLUMNS = """
    d.device_id, d.user_id, u.display_name, d.device_name, d.platform,
    d.app_version, d.created_at, d.last_seen_at, d.idle_expires_at,
    d.absolute_expires_at, d.revoked_at, d.revoke_reason
"""


def _device_from_row(row) -> Device:
    return Device(*row)


_JOB_FIELDS = (
    "job_id, user_id, device_id, conversation_id, message_id, idempotency_key, "
    "payload_hash, request_id, correlation_id, status, error_code, outcome_unknown, "
    "confirmation, source_status, n8n_execution_id, assistant_message_id, "
    "created_at, dispatched_at, finished_at, cancel_requested_at"
)


def _jobcols(alias: str = "") -> str:
    prefix = f"{alias}." if alias else ""
    return ", ".join(prefix + c.strip() for c in _JOB_FIELDS.split(","))


def _job_from_row(row) -> Job:
    values = list(row)
    values[6] = bytes(values[6])
    return Job(*values)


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
                # F-GW-08: pooler Supabase mode transaksi tidak mendukung prepared
                # statement sisi server; psycopg menyiapkan query yang diulang >= 5 kali
                # (dispatcher/sweeper) lalu gagal DuplicatePreparedStatement /
                # InvalidSqlStatementName. Matikan prepare otomatis.
                "prepare_threshold": None,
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
                # Retensi chat (§8.4). Pesan yang job-nya terhapus lebih dulu
                # kehilangan job_id (ON DELETE SET NULL), bukan ikut terhapus.
                conn.execute(
                    "DELETE FROM public.hyera_jobs WHERE created_at < %s",
                    (now - JOB_RETENTION,),
                )
                conn.execute(
                    "DELETE FROM public.hyera_messages WHERE created_at < %s",
                    (now - MESSAGE_RETENTION,),
                )

        self._run(q)

    # --- chat (gateway-v0.2) ---

    def create_conversation(self, user_id, conversation_id, legacy_binding, now) -> bool:
        def q(conn):
            cur = conn.execute(
                "INSERT INTO public.hyera_conversations "
                "(conversation_id, user_id, legacy_binding, created_at) "
                "VALUES (%s, %s, %s, %s) ON CONFLICT (conversation_id) DO NOTHING",
                (conversation_id, user_id, legacy_binding, now),
            )
            return cur.rowcount == 1

        return self._run(q)

    def conversation_exists(self, user_id, conversation_id) -> bool:
        return self._run(
            lambda c: c.execute(
                "SELECT 1 FROM public.hyera_conversations "
                "WHERE conversation_id = %s AND user_id = %s",
                (conversation_id, user_id),
            ).fetchone()
            is not None
        )

    def submit_message(self, msg: NewMessage, now, max_active) -> SubmitResult:
        def existing(conn) -> SubmitResult | None:
            row = conn.execute(
                f"SELECT {_jobcols()} FROM public.hyera_jobs "
                "WHERE device_id = %s AND idempotency_key = %s",
                (msg.device_id, msg.idempotency_key),
            ).fetchone()
            if row is None:
                return None
            job = _job_from_row(row)
            same = job.payload_hash == msg.payload_hash
            return SubmitResult(SubmitOutcome.REPLAY if same else SubmitOutcome.CONFLICT, job)

        def q(conn):
            with conn.transaction():
                # Serialkan kirim per user: hitung job aktif + insert tidak berlomba.
                conn.execute(
                    "SELECT 1 FROM public.hyera_users WHERE user_id = %s FOR UPDATE",
                    (msg.user_id,),
                )
                found = existing(conn)
                if found is not None:
                    return found
                if conn.execute(
                    "SELECT 1 FROM public.hyera_conversations "
                    "WHERE conversation_id = %s AND user_id = %s",
                    (msg.conversation_id, msg.user_id),
                ).fetchone() is None:
                    return SubmitResult(SubmitOutcome.CONVERSATION_NOT_FOUND)
                if msg.reply_to_message_id is not None and conn.execute(
                    "SELECT 1 FROM public.hyera_messages WHERE message_id = %s "
                    "AND user_id = %s AND conversation_id = %s AND role = 'assistant'",
                    (msg.reply_to_message_id, msg.user_id, msg.conversation_id),
                ).fetchone() is None:
                    return SubmitResult(SubmitOutcome.REPLY_NOT_FOUND)
                active = conn.execute(
                    "SELECT count(*) FROM public.hyera_jobs "
                    "WHERE user_id = %s AND status IN ('queued', 'running')",
                    (msg.user_id,),
                ).fetchone()[0]
                if active >= max_active:
                    return SubmitResult(SubmitOutcome.TOO_MANY_ACTIVE)

                job_id = uuid.uuid4()
                message_id = uuid.uuid4()
                row = conn.execute(
                    "INSERT INTO public.hyera_jobs (job_id, user_id, device_id, conversation_id, "
                    "message_id, idempotency_key, payload_hash, request_id, correlation_id, "
                    "status, created_at) "
                    "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, 'queued', %s) "
                    "ON CONFLICT (device_id, idempotency_key) DO NOTHING "
                    f"RETURNING {_jobcols()}",
                    (
                        job_id,
                        msg.user_id,
                        msg.device_id,
                        msg.conversation_id,
                        message_id,
                        msg.idempotency_key,
                        msg.payload_hash,
                        msg.request_id,
                        msg.correlation_id,
                        now,
                    ),
                ).fetchone()
                if row is None:  # pemenang lain (sabuk pengaman; kunci user sudah menyerialkan)
                    found = existing(conn)
                    assert found is not None
                    return found
                conn.execute(
                    "INSERT INTO public.hyera_messages (message_id, conversation_id, user_id, "
                    "role, text, job_id, reply_to_message_id, created_at) "
                    "VALUES (%s, %s, %s, 'user', %s, %s, %s, %s)",
                    (
                        message_id,
                        msg.conversation_id,
                        msg.user_id,
                        msg.text,
                        job_id,
                        msg.reply_to_message_id,
                        now,
                    ),
                )
                return SubmitResult(SubmitOutcome.CREATED, _job_from_row(row))

        return self._run(q)

    def get_job(self, user_id, job_id) -> JobDetail | None:
        def q(conn):
            row = conn.execute(
                f"SELECT {_jobcols('j')}, m.text FROM public.hyera_jobs j "
                "LEFT JOIN public.hyera_messages m ON m.message_id = j.assistant_message_id "
                "WHERE j.job_id = %s AND j.user_id = %s",
                (job_id, user_id),
            ).fetchone()
            if row is None:
                return None
            return JobDetail(_job_from_row(row[:-1]), row[-1])

        return self._run(q)

    def cancel_job(self, user_id, job_id, now) -> Job | None:
        def q(conn):
            with conn.transaction():
                row = conn.execute(
                    "SELECT status FROM public.hyera_jobs "
                    "WHERE job_id = %s AND user_id = %s FOR UPDATE",
                    (job_id, user_id),
                ).fetchone()
                if row is None:
                    return None
                if row[0] == "queued":
                    conn.execute(
                        "UPDATE public.hyera_jobs SET status = 'cancelled', "
                        "error_code = 'cancelled', outcome_unknown = false, "
                        "cancel_requested_at = %s, finished_at = %s WHERE job_id = %s",
                        (now, now, job_id),
                    )
                elif row[0] == "running":
                    conn.execute(
                        "UPDATE public.hyera_jobs SET status = 'cancel_requested', "
                        "cancel_requested_at = %s WHERE job_id = %s",
                        (now, job_id),
                    )
                return _job_from_row(
                    conn.execute(
                        f"SELECT {_jobcols()} FROM public.hyera_jobs WHERE job_id = %s",
                        (job_id,),
                    ).fetchone()
                )

        return self._run(q)

    def list_messages(self, user_id, conversation_id, limit, before_seq):
        def q(conn):
            rows = conn.execute(
                "SELECT m.seq, m.message_id, m.role, m.text, m.created_at, m.job_id, "
                "m.reply_to_message_id, j.confirmation "
                "FROM public.hyera_messages m "
                "LEFT JOIN public.hyera_jobs j ON m.role = 'assistant' "
                "AND j.assistant_message_id = m.message_id "
                "AND j.status = 'awaiting_confirmation' "
                "WHERE m.user_id = %s AND m.conversation_id = %s "
                "AND (%s::bigint IS NULL OR m.seq < %s::bigint) "
                "ORDER BY m.seq DESC LIMIT %s",
                (user_id, conversation_id, before_seq, before_seq, limit + 1),
            ).fetchall()
            items = [
                HistoryItem(r[0], r[1], r[2], r[3], r[4], r[5], r[6], confirmation_projection(r[7]))
                for r in rows[:limit]
            ]
            return items, len(rows) > limit

        return self._run(q)

    def count_active_jobs(self, user_id) -> int:
        return self._run(
            lambda c: c.execute(
                "SELECT count(*) FROM public.hyera_jobs "
                "WHERE user_id = %s AND status IN ('queued', 'running')",
                (user_id,),
            ).fetchone()[0]
        )

    def claim_next_dispatch(self, now) -> DispatchJob | None:
        def q(conn):
            with conn.transaction():
                # Serialkan klaim: tanpa ini dua klaim bersamaan sama-sama melihat
                # "belum ada job running" dan menjalankan dua job satu percakapan.
                conn.execute("SELECT pg_advisory_xact_lock(hashtext('hyera_gateway_dispatch'))")
                row = conn.execute(
                    "WITH nxt AS ("
                    " SELECT j.job_id FROM public.hyera_jobs j"
                    " WHERE j.status = 'queued' AND NOT EXISTS ("
                    "  SELECT 1 FROM public.hyera_jobs r WHERE r.conversation_id = j.conversation_id"
                    "  AND r.status IN ('running', 'cancel_requested'))"
                    " ORDER BY j.created_at,"
                    "  (SELECT m.seq FROM public.hyera_messages m WHERE m.message_id = j.message_id)"
                    " LIMIT 1 FOR UPDATE OF j SKIP LOCKED) "
                    "UPDATE public.hyera_jobs u SET status = 'running', dispatched_at = %s "
                    "FROM nxt WHERE u.job_id = nxt.job_id AND u.status = 'queued' "
                    f"RETURNING {_jobcols('u')}",
                    (now,),
                ).fetchone()
                if row is None:
                    return None
                job = _job_from_row(row)
                text, reply_to = conn.execute(
                    "SELECT text, reply_to_message_id FROM public.hyera_messages "
                    "WHERE message_id = %s",
                    (job.message_id,),
                ).fetchone()
                return DispatchJob(job, text, reply_to)

        return self._run(q)

    def mark_dispatch_failed(self, job_id, now) -> bool:
        def q(conn):
            cur = conn.execute(
                "UPDATE public.hyera_jobs SET status = 'failed', error_code = 'core_unavailable', "
                "outcome_unknown = false, finished_at = %s "
                "WHERE job_id = %s AND status = 'running' AND n8n_execution_id IS NULL",
                (now, job_id),
            )
            return cur.rowcount == 1

        return self._run(q)

    def sweep(self, now) -> list[SweptJob]:
        def q(conn):
            swept: list[SweptJob] = []
            with conn.transaction():
                # Setiap UPDATE menyaring status lama agar tidak menimpa hasil n8n.
                for kind, sql, params in (
                    (
                        "queued_timeout",
                        # Antre 60 dtk dihitung sejak job menjadi giliran berikutnya:
                        # hanya bila percakapan tidak sedang menjalankan job, dan sejak
                        # yang lebih akhir antara created_at dan selesainya job lain.
                        "UPDATE public.hyera_jobs j SET status = 'failed', "
                        "error_code = 'core_unavailable', outcome_unknown = false, "
                        "finished_at = %s WHERE j.status = 'queued' "
                        "AND NOT EXISTS (SELECT 1 FROM public.hyera_jobs r "
                        "WHERE r.conversation_id = j.conversation_id "
                        "AND r.status IN ('running', 'cancel_requested')) "
                        "AND GREATEST(j.created_at, COALESCE((SELECT max(f.finished_at) "
                        "FROM public.hyera_jobs f WHERE f.conversation_id = j.conversation_id "
                        "AND f.job_id <> j.job_id), '-infinity'::timestamptz)) < %s "
                        "RETURNING j.job_id, j.device_id",
                        (now, now - QUEUED_TIMEOUT),
                    ),
                    (
                        "job_timeout",
                        "UPDATE public.hyera_jobs SET status = 'failed', "
                        "error_code = 'job_timeout', "
                        "outcome_unknown = (n8n_execution_id IS NOT NULL), "
                        "finished_at = %s WHERE status = 'running' AND dispatched_at < %s "
                        "RETURNING job_id, device_id",
                        (now, now - RUNNING_TIMEOUT),
                    ),
                    (
                        "cancel_unclaimed",
                        "UPDATE public.hyera_jobs SET status = 'cancelled', "
                        "error_code = 'cancelled', outcome_unknown = false, finished_at = %s "
                        "WHERE status = 'cancel_requested' AND n8n_execution_id IS NULL "
                        "AND cancel_requested_at < %s RETURNING job_id, device_id",
                        (now, now - CANCEL_UNCLAIMED_GRACE),
                    ),
                    (
                        "cancel_claimed",
                        "UPDATE public.hyera_jobs j SET status = 'cancelled', "
                        "error_code = 'cancelled', outcome_unknown = true, finished_at = %s "
                        "WHERE j.status = 'cancel_requested' AND j.n8n_execution_id IS NOT NULL "
                        "AND (j.dispatched_at < %s OR EXISTS (SELECT 1 FROM public.hyera_messages m "
                        "WHERE m.job_id = j.job_id AND m.role = 'assistant')) "
                        "RETURNING j.job_id, j.device_id",
                        (now, now - RUNNING_TIMEOUT),
                    ),
                ):
                    for r in conn.execute(sql, params).fetchall():
                        swept.append(SweptJob(r[0], r[1], kind))
            return swept

        return self._run(q)
