"""Dispatcher dan sweeper (brief §3.1, §3.3, design §7).

Keduanya berjalan di proses gateway (lifespan FastAPI). Semua state ada di
database: tidak ada antrean di memori, jadi restart tidak kehilangan apa pun.
Jam dan `sleep` disuntikkan agar uji tidak memakai waktu nyata.
"""

from __future__ import annotations

import asyncio
import secrets
from datetime import datetime, timedelta
from typing import Any, Awaitable, Callable

from starlette.concurrency import run_in_threadpool

from .db import ATTACHMENT_RUNNING_TIMEOUT, Store
from .n8n import DispatchRequest, N8nClient
from .uploads import UploadArea

Clock = Callable[[], datetime]
Sleep = Callable[[float], Awaitable[None]]
LogFn = Callable[..., None]

DISPATCH_POLL_S = 1.0
RETRY_PAUSE_S = 1.0
SWEEP_INTERVAL_S = 15.0
PURGE_INTERVAL = timedelta(hours=1)
ERROR_PAUSE_S = 5.0


class Dispatcher:
    """Mengirim job `queued` ke n8n, FIFO, satu job berjalan per percakapan.

    Aturan "tanpa replay buta": paling banyak dua POST per job (sekali + satu
    retry hanya bila tidak ada ack), dan tidak ada POST bila job sudah punya
    `n8n_execution_id`, sudah tidak `running`, atau sudah dibatalkan.
    """

    def __init__(
        self,
        store: Store,
        client: N8nClient,
        clock: Clock,
        log: LogFn,
        sleep: Sleep = asyncio.sleep,
        poll_interval: float = DISPATCH_POLL_S,
        retry_pause: float = RETRY_PAUSE_S,
    ):
        self._store = store
        self._client = client
        self._clock = clock
        self._log = log
        self._sleep = sleep
        self._poll = poll_interval
        self._retry_pause = retry_pause

    async def tick(self) -> bool:
        """Proses satu job bila ada. True bila ada job yang diklaim."""
        claimed = await run_in_threadpool(self._store.claim_next_dispatch, self._clock())
        if claimed is None:
            return False
        job = claimed.job
        reply_ref = (
            f"app:{claimed.reply_to_assistant_message_id}"
            if claimed.reply_to_assistant_message_id
            else None
        )
        req = DispatchRequest(
            job_id=str(job.job_id),
            message_id=str(job.message_id),
            conversation_id=job.conversation_id,
            text=claimed.text,
            reply_to_ref=reply_ref,
            correlation_id=job.correlation_id or "corr-" + secrets.token_hex(8),
            attachments=tuple(
                {
                    "upload_id": str(a.upload_id),
                    "kind": a.kind,
                    "mime": a.mime,
                    "name": a.name,
                    "size": a.size,
                    "sha256": a.sha256.hex() if a.sha256 else None,
                }
                for a in claimed.attachments
            ),
        )
        if await self._client.send(req):
            self._log_event("dispatch_ack", job, attempt=1)
            return True

        # Tanpa ack. Retry hanya bila n8n jelas belum mengklaim dan job masih running.
        await self._sleep(self._retry_pause)
        if await self._n8n_may_have_it(job):
            self._log_event("dispatch_noack_stop", job, attempt=1)
            return True
        if await self._client.send(req):
            self._log_event("dispatch_ack", job, attempt=2)
            return True

        # Dua kali tanpa ack. Hanya ditandai gagal bila n8n masih belum mengklaim.
        failed = await run_in_threadpool(self._store.mark_dispatch_failed, job.job_id, self._clock())
        self._log_event("dispatch_failed" if failed else "dispatch_noack_stop", job, attempt=2)
        return True

    async def _n8n_may_have_it(self, job) -> bool:
        detail = await run_in_threadpool(self._store.get_job, job.user_id, job.job_id)
        if detail is None:
            return True
        current = detail.job
        return current.n8n_execution_id is not None or current.status != "running"

    def _log_event(self, event: str, job, **extra: Any) -> None:
        self._log(
            at=self._clock().isoformat(),
            level="info",
            event=event,
            job_id=str(job.job_id),
            correlation_id=job.correlation_id,
            **extra,
        )

    async def run(self) -> None:
        while True:
            try:
                worked = await self.tick()
            except asyncio.CancelledError:
                raise
            except Exception as exc:  # noqa: BLE001 - jangan matikan loop; hanya jenis error
                self._log(at=self._clock().isoformat(), level="warn", event="dispatcher_error", error=type(exc).__name__)
                await self._sleep(ERROR_PAUSE_S)
                continue
            if not worked:
                await self._sleep(self._poll)


def sweep_uploads(
    store: Store, area: UploadArea, now: datetime, log: LogFn, orphans: bool = True
) -> int:
    """Hapus byte titipan > 24 jam dan tandai `expired`; metadata tetap."""
    expired = store.expire_uploads(now)
    for upload_id in expired:
        area.remove(upload_id)  # gagal hapus -> disapu sebagai yatim
        log(at=now.isoformat(), level="info", event="upload_expired", upload_id=str(upload_id))
    if orphans:
        removed = area.sweep_orphans(store.live_upload_ids())
        if removed:
            log(at=now.isoformat(), level="info", event="upload_orphans_removed", count=removed)
    return len(expired)


class Sweeper:
    """Menutup job yang melewati batas waktu dan membersihkan retensi (brief §3.3)."""

    def __init__(
        self,
        store: Store,
        clock: Clock,
        log: LogFn,
        sleep: Sleep = asyncio.sleep,
        interval: float = SWEEP_INTERVAL_S,
        area: UploadArea | None = None,
        attachment_timeout: timedelta = ATTACHMENT_RUNNING_TIMEOUT,
    ):
        self._store = store
        self._clock = clock
        self._log = log
        self._sleep = sleep
        self._interval = interval
        self._area = area
        self._attachment_timeout = attachment_timeout
        # Lifespan sudah purge sekali saat start; purge berikutnya sejam kemudian.
        self._last_purge = clock()

    async def tick(self) -> int:
        now = self._clock()
        swept = await run_in_threadpool(self._store.sweep, now, self._attachment_timeout)
        for s in swept:
            self._log(at=now.isoformat(), level="info", event="job_swept", job_id=str(s.job_id), kind=s.kind)
            if s.kind == "job_timeout":
                await self._audit("job_timeout", now, s.device_id)
        purge_due = now - self._last_purge >= PURGE_INTERVAL
        if self._area is not None:
            # Terpisah: gangguan pada titipan tidak menghentikan timeout chat.
            try:
                await run_in_threadpool(
                    sweep_uploads, self._store, self._area, now, self._log, purge_due
                )
            except Exception as exc:  # noqa: BLE001
                self._log(
                    at=now.isoformat(), level="warn", event="upload_sweep_error",
                    error=type(exc).__name__,
                )
        if purge_due:
            self._last_purge = now
            await run_in_threadpool(self._store.purge, now)
        return len(swept)

    async def _audit(self, event: str, now: datetime, device_id) -> None:
        try:
            await run_in_threadpool(self._store.audit, event, "ok", now, device_id)
        except Exception as exc:  # noqa: BLE001 - audit best-effort
            self._log(at=now.isoformat(), level="warn", event="audit_failed", error=type(exc).__name__)

    async def run(self) -> None:
        while True:
            try:
                await self.tick()
            except asyncio.CancelledError:
                raise
            except Exception as exc:  # noqa: BLE001
                self._log(at=self._clock().isoformat(), level="warn", event="sweeper_error", error=type(exc).__name__)
            await self._sleep(self._interval)
