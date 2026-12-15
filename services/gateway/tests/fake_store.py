"""Postgres palsu dalam memori dengan semantik yang sama dengan PostgresStore."""

from __future__ import annotations

import dataclasses
import threading
import uuid
from datetime import datetime

from gateway.auth import PAIRING_MAX_FAILED_ATTEMPTS
from gateway.db import (
    ATTACHMENT_RUNNING_TIMEOUT,
    AUDIT_RETENTION,
    CANCEL_UNCLAIMED_GRACE,
    JOB_RETENTION,
    MESSAGE_RETENTION,
    PAIRING_RETENTION,
    QUEUED_TIMEOUT,
    RUNNING_TIMEOUT,
    UPLOAD_TTL,
    Attachment,
    Device,
    DiscardOutcome,
    DispatchJob,
    EnrollOutcome,
    EnrollResult,
    HistoryItem,
    Job,
    JobDetail,
    NewDevice,
    NewMessage,
    NewUpload,
    Owner,
    StoreUnavailable,
    SubmitOutcome,
    SubmitResult,
    SweptJob,
    Upload,
    UploadOutcome,
    UploadResult,
    UploadUsage,
    check_attachable,
    confirmation_projection,
)


@dataclasses.dataclass
class _Code:
    code_hash: bytes
    user_id: uuid.UUID
    created_at: datetime
    expires_at: datetime
    used_at: datetime | None = None
    attempts: int = 0
    used_by_device: uuid.UUID | None = None


class FakeStore:
    def __init__(self):
        self.users: dict[uuid.UUID, tuple[str, datetime]] = {}
        self.devices: dict[uuid.UUID, dict] = {}
        self.codes: dict[bytes, _Code] = {}
        self.audit_rows: list[dict] = []
        self.conversations: dict[str, dict] = {}
        self.jobs: dict[uuid.UUID, Job] = {}
        self.messages: list[dict] = []
        self.uploads: dict[uuid.UUID, Upload] = {}
        self.attachments: dict[uuid.UUID, list[Attachment]] = {}  # per message_id
        self._seq = 0
        self.down = False
        self.closed = False
        self._lock = threading.Lock()

    def _check(self):
        if self.down:
            raise StoreUnavailable("OperationalError")

    def _device(self, row: dict) -> Device:
        return Device(
            display_name=self.users[row["user_id"]][0],
            **{k: v for k, v in row.items() if k != "token_hash"},
        )

    def ping(self):
        self._check()

    def close(self):
        self.closed = True

    def get_owner(self):
        self._check()
        if not self.users:
            return None
        uid, (name, _) = min(self.users.items(), key=lambda kv: kv[1][1])
        return Owner(uid, name)

    def create_owner(self, display_name, now):
        self._check()
        uid = uuid.uuid4()
        self.users[uid] = (display_name, now)
        return Owner(uid, display_name)

    def create_pairing_code(self, user_id, code_hash, now, expires_at):
        self._check()
        with self._lock:
            for c in self.codes.values():
                if c.user_id == user_id and c.used_at is None and c.expires_at > now:
                    c.expires_at = now
            self.codes[code_hash] = _Code(code_hash, user_id, now, expires_at)

    def enroll(self, code_hash, new_device: NewDevice, now, max_devices):
        self._check()
        with self._lock:
            c = self.codes.get(code_hash)
            valid = (
                c is not None
                and c.used_at is None
                and c.expires_at > now
                and c.attempts < PAIRING_MAX_FAILED_ATTEMPTS
            )
            if not valid:
                for other in self.codes.values():
                    if (
                        other.used_at is None
                        and other.expires_at > now
                        and other.attempts < PAIRING_MAX_FAILED_ATTEMPTS
                    ):
                        other.attempts += 1
                return EnrollResult(EnrollOutcome.PAIRING_INVALID)
            active = sum(
                1
                for d in self.devices.values()
                if d["user_id"] == c.user_id
                and d["revoked_at"] is None
                and d["idle_expires_at"] > now
                and d["absolute_expires_at"] > now
            )
            if active >= max_devices:
                return EnrollResult(EnrollOutcome.DEVICE_LIMIT)
            if any(d["token_hash"] == new_device.token_hash for d in self.devices.values()):
                raise RuntimeError("unique violation token_hash")
            device_id = uuid.uuid4()
            row = dict(
                device_id=device_id,
                user_id=c.user_id,
                device_name=new_device.device_name,
                platform=new_device.platform,
                app_version=new_device.app_version,
                token_hash=new_device.token_hash,
                created_at=now,
                last_seen_at=now,
                idle_expires_at=new_device.idle_expires_at,
                absolute_expires_at=new_device.absolute_expires_at,
                revoked_at=None,
                revoke_reason=None,
            )
            self.devices[device_id] = row
            c.used_at = now
            c.used_by_device = device_id
            return EnrollResult(EnrollOutcome.OK, self._device(row))

    def get_device_by_token(self, token_hash):
        self._check()
        for row in self.devices.values():
            if row["token_hash"] == token_hash:
                return self._device(row)
        return None

    def touch_device(self, device_id, now, idle_expires_at):
        self._check()
        row = self.devices.get(device_id)
        if row and row["revoked_at"] is None:
            row["last_seen_at"] = now
            row["idle_expires_at"] = idle_expires_at

    def revoke_device(self, device_id, reason, now):
        self._check()
        row = self.devices.get(device_id)
        if row is None or row["revoked_at"] is not None:
            return False
        row["revoked_at"] = now
        row["revoke_reason"] = reason
        return True

    def list_devices(self):
        self._check()
        return [self._device(r) for r in sorted(self.devices.values(), key=lambda r: r["created_at"])]

    def audit(self, event, outcome, now, device_id=None, client_ip=None, correlation_id=None):
        self._check()
        self.audit_rows.append(
            dict(
                at=now,
                event=event,
                outcome=outcome,
                device_id=device_id,
                client_ip=client_ip,
                correlation_id=correlation_id,
            )
        )

    def purge(self, now):
        self._check()
        self.audit_rows = [r for r in self.audit_rows if r["at"] >= now - AUDIT_RETENTION]
        self.codes = {
            h: c
            for h, c in self.codes.items()
            if not (c.used_at is None and c.expires_at < now - PAIRING_RETENTION)
        }
        self.jobs = {
            k: j for k, j in self.jobs.items() if j.created_at >= now - JOB_RETENTION
        }
        for m in self.messages:
            if m["job_id"] is not None and m["job_id"] not in self.jobs:
                m["job_id"] = None  # ON DELETE SET NULL
        self.messages = [m for m in self.messages if m["created_at"] >= now - MESSAGE_RETENTION]
        kept = {m["message_id"] for m in self.messages}
        self.attachments = {k: v for k, v in self.attachments.items() if k in kept}
        self.uploads = {
            k: (
                u
                if u.message_id is None or u.message_id in kept
                else dataclasses.replace(u, message_id=None)
            )
            for k, u in self.uploads.items()
            if not (u.status in ("deleted", "expired") and u.created_at < now - MESSAGE_RETENTION)
        }

    # --- chat (gateway-v0.2) ---

    def _replace(self, job: Job, **changes) -> Job:
        new = dataclasses.replace(job, **changes)
        self.jobs[job.job_id] = new
        return new

    def create_conversation(self, user_id, conversation_id, legacy_binding, now):
        self._check()
        with self._lock:
            if conversation_id in self.conversations:
                return False
            self.conversations[conversation_id] = dict(
                user_id=user_id, legacy_binding=legacy_binding, created_at=now
            )
            return True

    def conversation_exists(self, user_id, conversation_id):
        self._check()
        c = self.conversations.get(conversation_id)
        return c is not None and c["user_id"] == user_id

    def _add_message(self, **fields) -> dict:
        self._seq += 1
        row = dict(seq=self._seq, **fields)
        self.messages.append(row)
        return row

    def submit_message(self, msg: NewMessage, now, max_active):
        self._check()
        with self._lock:  # setara kunci baris user + UNIQUE di Postgres
            for job in self.jobs.values():
                if job.device_id == msg.device_id and job.idempotency_key == msg.idempotency_key:
                    same = job.payload_hash == msg.payload_hash
                    return SubmitResult(
                        SubmitOutcome.REPLAY if same else SubmitOutcome.CONFLICT, job
                    )
            if not self.conversation_exists(msg.user_id, msg.conversation_id):
                return SubmitResult(SubmitOutcome.CONVERSATION_NOT_FOUND)
            if msg.reply_to_message_id is not None and not any(
                m["message_id"] == msg.reply_to_message_id
                and m["user_id"] == msg.user_id
                and m["conversation_id"] == msg.conversation_id
                and m["role"] == "assistant"
                for m in self.messages
            ):
                return SubmitResult(SubmitOutcome.REPLY_NOT_FOUND)
            if self._active(msg.user_id) >= max_active:
                return SubmitResult(SubmitOutcome.TOO_MANY_ACTIVE)
            uploads = []
            if msg.upload_ids:
                mine = {k: u for k, u in self.uploads.items() if u.device_id == msg.device_id}
                rejected = check_attachable(msg, mine, now)
                if rejected is not None:
                    return SubmitResult(rejected)
                uploads = [mine[i] for i in msg.upload_ids]
            job = Job(
                job_id=uuid.uuid4(),
                user_id=msg.user_id,
                device_id=msg.device_id,
                conversation_id=msg.conversation_id,
                message_id=uuid.uuid4(),
                idempotency_key=msg.idempotency_key,
                payload_hash=msg.payload_hash,
                request_id=msg.request_id,
                correlation_id=msg.correlation_id,
                status="queued",
                error_code=None,
                outcome_unknown=False,
                confirmation=None,
                source_status=None,
                n8n_execution_id=None,
                assistant_message_id=None,
                created_at=now,
                dispatched_at=None,
                finished_at=None,
                cancel_requested_at=None,
            )
            self.jobs[job.job_id] = job
            self._add_message(
                message_id=job.message_id,
                conversation_id=msg.conversation_id,
                user_id=msg.user_id,
                role="user",
                text=msg.text,
                job_id=job.job_id,
                reply_to_message_id=msg.reply_to_message_id,
                created_at=now,
            )
            for position, u in enumerate(uploads):
                self.attachments.setdefault(job.message_id, []).append(
                    Attachment(
                        position, u.upload_id, u.kind, u.mime, u.name, u.size,
                        u.duration_ms, None, u.sha256,
                    )
                )
                self.uploads[u.upload_id] = dataclasses.replace(
                    u, status="attached", message_id=job.message_id
                )
            return SubmitResult(SubmitOutcome.CREATED, job)

    def _active(self, user_id) -> int:
        return sum(
            1
            for j in self.jobs.values()
            if j.user_id == user_id and j.status in ("queued", "running")
        )

    def count_active_jobs(self, user_id):
        self._check()
        with self._lock:
            return self._active(user_id)

    def get_job(self, user_id, job_id):
        self._check()
        with self._lock:
            job = self.jobs.get(job_id)
            if job is None or job.user_id != user_id:
                return None
            text = None
            if job.assistant_message_id is not None:
                for m in self.messages:
                    if m["message_id"] == job.assistant_message_id:
                        text = m["text"]
            return JobDetail(job, text, tuple(self.attachments.get(job.message_id, ())))

    def cancel_job(self, user_id, job_id, now):
        self._check()
        with self._lock:
            job = self.jobs.get(job_id)
            if job is None or job.user_id != user_id:
                return None
            if job.status == "queued":
                return self._replace(
                    job,
                    status="cancelled",
                    error_code="cancelled",
                    outcome_unknown=False,
                    cancel_requested_at=now,
                    finished_at=now,
                )
            if job.status == "running":
                return self._replace(job, status="cancel_requested", cancel_requested_at=now)
            return job

    def list_messages(self, user_id, conversation_id, limit, before_seq):
        self._check()
        with self._lock:
            rows = sorted(
                (
                    m
                    for m in self.messages
                    if m["user_id"] == user_id
                    and m["conversation_id"] == conversation_id
                    and (before_seq is None or m["seq"] < before_seq)
                ),
                key=lambda m: m["seq"],
                reverse=True,
            )
            items = []
            for m in rows[:limit]:
                conf = None
                if m["role"] == "assistant":
                    for j in self.jobs.values():
                        if (
                            j.assistant_message_id == m["message_id"]
                            and j.status == "awaiting_confirmation"
                        ):
                            conf = confirmation_projection(j.confirmation)
                items.append(
                    HistoryItem(
                        m["seq"],
                        m["message_id"],
                        m["role"],
                        m["text"],
                        m["created_at"],
                        m["job_id"],
                        m["reply_to_message_id"],
                        conf,
                        tuple(self.attachments.get(m["message_id"], ())),
                    )
                )
            return items, len(rows) > limit

    def claim_next_dispatch(self, now):
        self._check()
        with self._lock:
            busy = {
                j.conversation_id
                for j in self.jobs.values()
                if j.status in ("running", "cancel_requested")
            }
            seq = {m["message_id"]: m["seq"] for m in self.messages}
            queued = sorted(
                (j for j in self.jobs.values() if j.status == "queued" and j.conversation_id not in busy),
                key=lambda j: (j.created_at, seq[j.message_id]),
            )
            if not queued:
                return None
            job = self._replace(queued[0], status="running", dispatched_at=now)
            msg = next(m for m in self.messages if m["message_id"] == job.message_id)
            return DispatchJob(
                job,
                msg["text"],
                msg["reply_to_message_id"],
                tuple(self.attachments.get(job.message_id, ())),
            )

    def mark_dispatch_failed(self, job_id, now):
        self._check()
        with self._lock:
            job = self.jobs.get(job_id)
            if job is None or job.status != "running" or job.n8n_execution_id is not None:
                return False
            self._replace(
                job,
                status="failed",
                error_code="core_unavailable",
                outcome_unknown=False,
                finished_at=now,
            )
            return True

    def sweep(self, now, attachment_timeout=ATTACHMENT_RUNNING_TIMEOUT):
        self._check()
        swept: list[SweptJob] = []
        with self._lock:
            # Snapshot sebelum perubahan, setara satu pernyataan UPDATE di Postgres.
            busy = {
                j.conversation_id
                for j in self.jobs.values()
                if j.status in ("running", "cancel_requested")
            }
            finished = [(j.conversation_id, j.job_id, j.finished_at) for j in self.jobs.values() if j.finished_at]

            def turn_started(j: Job):
                others = [t for c, i, t in finished if c == j.conversation_id and i != j.job_id]
                return max([j.created_at, *others])

            for job in list(self.jobs.values()):
                kind = None
                limit = (
                    attachment_timeout if job.message_id in self.attachments else RUNNING_TIMEOUT
                )
                if (
                    job.status == "queued"
                    and job.conversation_id not in busy
                    and turn_started(job) < now - QUEUED_TIMEOUT
                ):
                    self._replace(
                        job,
                        status="failed",
                        error_code="core_unavailable",
                        outcome_unknown=False,
                        finished_at=now,
                    )
                    kind = "queued_timeout"
                elif job.status == "running" and job.dispatched_at < now - limit:
                    self._replace(
                        job,
                        status="failed",
                        error_code="job_timeout",
                        outcome_unknown=job.n8n_execution_id is not None,
                        finished_at=now,
                    )
                    kind = "job_timeout"
                elif job.status == "cancel_requested":
                    if job.n8n_execution_id is None:
                        if job.cancel_requested_at < now - CANCEL_UNCLAIMED_GRACE:
                            self._replace(
                                job,
                                status="cancelled",
                                error_code="cancelled",
                                outcome_unknown=False,
                                finished_at=now,
                            )
                            kind = "cancel_unclaimed"
                    else:
                        answered = any(
                            m["job_id"] == job.job_id and m["role"] == "assistant"
                            for m in self.messages
                        )
                        if answered or job.dispatched_at < now - limit:
                            self._replace(
                                job,
                                status="cancelled",
                                error_code="cancelled",
                                outcome_unknown=True,
                                finished_at=now,
                            )
                            kind = "cancel_claimed"
                if kind:
                    swept.append(SweptJob(job.job_id, job.device_id, kind))
        return swept

    # --- titipan berkas (gateway-v0.3) ---

    def _find_upload(self, device_id, idempotency_key):
        for u in self.uploads.values():
            if u.device_id == device_id and u.idempotency_key == idempotency_key:
                return u
        return None

    def find_upload(self, device_id, idempotency_key):
        self._check()
        with self._lock:
            return self._find_upload(device_id, idempotency_key)

    def _live(self):
        return [u for u in self.uploads.values() if u.status in ("stored", "attached", "fetched")]

    def _usage(self, device_id):
        live = self._live()
        pending = sum(1 for u in live if u.device_id == device_id and u.status == "stored")
        return UploadUsage(pending, sum(u.size for u in live))

    def upload_usage(self, device_id):
        self._check()
        with self._lock:
            return self._usage(device_id)

    def create_upload(self, new: NewUpload, now, max_pending, max_total):
        self._check()
        with self._lock:
            old = self._find_upload(new.device_id, new.idempotency_key)
            if old is not None:
                same = old.sha256 == new.sha256
                return UploadResult(UploadOutcome.REPLAY if same else UploadOutcome.CONFLICT, old)
            usage = self._usage(new.device_id)
            if usage.pending >= max_pending:
                return UploadResult(UploadOutcome.DEVICE_QUOTA)
            if usage.total_bytes + new.size > max_total:
                return UploadResult(UploadOutcome.TOTAL_FULL)
            u = Upload(
                **dataclasses.asdict(new), status="stored", message_id=None,
                created_at=now, expires_at=now + UPLOAD_TTL, deleted_at=None,
            )
            self.uploads[u.upload_id] = u
            return UploadResult(UploadOutcome.CREATED, u)

    def discard_upload(self, device_id, upload_id, now):
        self._check()
        with self._lock:
            u = self.uploads.get(upload_id)
            if u is None or u.device_id != device_id:
                return DiscardOutcome.NOT_FOUND
            if u.message_id is not None:
                return DiscardOutcome.ATTACHED
            if u.status == "stored":
                self.uploads[upload_id] = dataclasses.replace(u, status="deleted", deleted_at=now)
            return DiscardOutcome.DISCARDED

    def fetch_upload(self, upload_id, now):
        self._check()
        with self._lock:
            u = self.uploads.get(upload_id)
            if u is None or u.status not in ("attached", "fetched") or u.expires_at <= now:
                return None
            if not any(
                j.message_id == u.message_id and j.status == "running" for j in self.jobs.values()
            ):
                return None
            self.uploads[upload_id] = u = dataclasses.replace(u, status="fetched")
            return u

    def release_upload(self, upload_id, now):
        self._check()
        with self._lock:
            u = self.uploads.get(upload_id)
            if u is None or u.status not in ("attached", "fetched"):
                return False
            self.uploads[upload_id] = dataclasses.replace(u, status="deleted", deleted_at=now)
            return True

    def expire_uploads(self, now):
        self._check()
        with self._lock:
            done = []
            for u in self._live():
                if u.expires_at <= now:
                    self.uploads[u.upload_id] = dataclasses.replace(
                        u, status="expired", deleted_at=now
                    )
                    done.append(u.upload_id)
            return done

    def live_upload_ids(self):
        self._check()
        with self._lock:
            return {u.upload_id for u in self._live()}

    # --- penulisan sisi n8n (brief §3.1-§3.2). Hanya untuk uji; gateway
    # sendiri tidak pernah memanggil ini. ---

    def n8n_claim(self, job_id, execution_id: str) -> bool:
        """UPDATE ... WHERE status = 'running' AND n8n_execution_id IS NULL."""
        with self._lock:
            job = self.jobs.get(job_id)
            if job is None or job.status != "running" or job.n8n_execution_id is not None:
                return False
            self._replace(job, n8n_execution_id=execution_id)
            return True

    def n8n_write_transcript(self, message_id, transcript, position=0) -> None:
        with self._lock:
            items = self.attachments[message_id]
            items[position] = dataclasses.replace(items[position], transcript=transcript)

    def n8n_write_result(
        self,
        job_id,
        now,
        status="succeeded",
        text="Balasan sintetis untuk uji.",
        confirmation=None,
        source_status=None,
        error_code=None,
    ) -> uuid.UUID:
        """INSERT pesan asisten (selalu) + UPDATE job (hanya bila masih running)."""
        with self._lock:
            job = self.jobs[job_id]
            mid = uuid.uuid4()
            self._add_message(
                message_id=mid,
                conversation_id=job.conversation_id,
                user_id=job.user_id,
                role="assistant",
                text=text,
                job_id=job_id,
                reply_to_message_id=None,
                created_at=now,
            )
            if job.status == "running":
                self._replace(
                    job,
                    status=status,
                    assistant_message_id=mid,
                    confirmation=confirmation,
                    source_status=source_status,
                    error_code=error_code,
                    finished_at=now,
                )
            return mid
