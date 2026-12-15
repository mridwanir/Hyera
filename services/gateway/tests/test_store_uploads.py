"""Store titipan pada FakeStore dan (bila GATEWAY_TEST_DB_URL diisi) Postgres,
plus migrasi gateway_v0.3_001. Fixture `ctx` dari test_store_chat."""

from __future__ import annotations

import dataclasses
import hashlib
import uuid
from datetime import timedelta

import pytest

from conftest import FakeClock
from gateway.db import (
    ATTACHMENT_RUNNING_TIMEOUT,
    MESSAGE_RETENTION,
    UPLOAD_TTL,
    DiscardOutcome,
    NewUpload,
    SubmitOutcome,
    UploadOutcome,
)
from test_store_chat import DB_URL, _exec_file, ctx, postgres_ctx  # noqa: F401 - fixture


def new_upload(c, key=None, kind="pdf", size=100, device=None, content=b"a"):
    device = device or c.device
    return NewUpload(
        upload_id=uuid.uuid4(),
        user_id=c.owner.user_id,
        device_id=device.device_id,
        idempotency_key=key or f"up-{uuid.uuid4().hex[:16]}",
        sha256=hashlib.sha256(content).digest(),
        size=size,
        mime="application/pdf",
        kind=kind,
        name="contoh.pdf",
        duration_ms=None,
    )


def stored(c, **kw):
    r = c.store.create_upload(new_upload(c, **kw), c.now, 10, 10_000)
    assert r.outcome is UploadOutcome.CREATED, r.outcome
    return r.upload


def send(c, uploads, msg_type="attachment", key=None, text=""):
    msg = dataclasses.replace(
        c.msg(key=key, text=text), msg_type=msg_type, upload_ids=tuple(u.upload_id for u in uploads)
    )
    return c.store.submit_message(msg, c.now, 2)


def test_create_replay_conflict_and_usage(ctx):
    a = stored(ctx, key="up-000000000001", size=100)
    assert a.status == "stored" and a.expires_at == ctx.now + UPLOAD_TTL
    again = ctx.store.create_upload(new_upload(ctx, key="up-000000000001"), ctx.now, 10, 10_000)
    assert again.outcome is UploadOutcome.REPLAY and again.upload.upload_id == a.upload_id
    other = new_upload(ctx, key="up-000000000001", content=b"b")
    assert ctx.store.create_upload(other, ctx.now, 10, 10_000).outcome is UploadOutcome.CONFLICT
    assert ctx.store.find_upload(ctx.device.device_id, "up-000000000001") == a
    assert ctx.store.find_upload(ctx.device.device_id, "up-tidak-ada-01") is None
    usage = ctx.store.upload_usage(ctx.device.device_id)
    assert (usage.pending, usage.total_bytes) == (1, 100)


def test_quotas(ctx):
    stored(ctx, size=600)
    over_device = ctx.store.create_upload(new_upload(ctx), ctx.now, 1, 10_000)
    assert over_device.outcome is UploadOutcome.DEVICE_QUOTA
    over_total = ctx.store.create_upload(new_upload(ctx, size=401), ctx.now, 10, 1000)
    assert over_total.outcome is UploadOutcome.TOTAL_FULL
    assert ctx.store.create_upload(new_upload(ctx, size=400), ctx.now, 10, 1000).outcome is UploadOutcome.CREATED


def test_attach_history_job_and_dispatch(ctx):
    ups = [stored(ctx, kind="image"), stored(ctx, kind="image")]
    r = send(ctx, ups)
    assert r.outcome is SubmitOutcome.CREATED
    detail = ctx.store.get_job(ctx.owner.user_id, r.job.job_id)
    assert [a.upload_id for a in detail.attachments] == [u.upload_id for u in ups]
    items, _ = ctx.store.list_messages(ctx.owner.user_id, "personal-default", 10, None)
    assert len(items[0].attachments) == 2 and items[0].text == ""
    d = ctx.store.claim_next_dispatch(ctx.now)
    assert [a.sha256 for a in d.attachments] == [u.sha256 for u in ups]
    assert ctx.store.upload_usage(ctx.device.device_id).pending == 0


def test_submit_rejections_write_nothing(ctx):
    pdf, img = stored(ctx), stored(ctx, kind="image")
    foreign = stored(ctx, device=ctx.make_device(name="HP Kedua"))
    gone = stored(ctx)
    assert ctx.store.discard_upload(ctx.device.device_id, gone.upload_id, ctx.now) is DiscardOutcome.DISCARDED
    ghost = dataclasses.replace(pdf, upload_id=uuid.uuid4())
    assert send(ctx, [ghost]).outcome is SubmitOutcome.UPLOAD_NOT_FOUND
    assert send(ctx, [foreign]).outcome is SubmitOutcome.UPLOAD_NOT_FOUND
    assert send(ctx, [gone]).outcome is SubmitOutcome.UPLOAD_EXPIRED
    assert send(ctx, [pdf, img]).outcome is SubmitOutcome.UPLOAD_MIX
    assert send(ctx, [img], msg_type="voice").outcome is SubmitOutcome.UPLOAD_MIX
    assert ctx.store.count_active_jobs(ctx.owner.user_id) == 0
    assert send(ctx, [pdf]).outcome is SubmitOutcome.CREATED
    assert send(ctx, [pdf]).outcome is SubmitOutcome.UPLOAD_ATTACHED


def test_fetch_release_and_discard(ctx):
    up = stored(ctx)
    assert ctx.store.fetch_upload(up.upload_id, ctx.now) is None
    assert ctx.store.release_upload(up.upload_id, ctx.now) is False  # belum terikat
    job = send(ctx, [up]).job
    assert ctx.store.discard_upload(ctx.device.device_id, up.upload_id, ctx.now) is DiscardOutcome.ATTACHED
    assert ctx.store.fetch_upload(up.upload_id, ctx.now) is None  # queued
    assert ctx.dispatch_one().job_id == job.job_id
    assert ctx.store.fetch_upload(up.upload_id, ctx.now).status == "fetched"
    assert ctx.store.release_upload(up.upload_id, ctx.now) is True
    assert ctx.store.release_upload(up.upload_id, ctx.now) is False
    assert ctx.store.fetch_upload(up.upload_id, ctx.now) is None
    assert ctx.store.live_upload_ids() == set()


def test_expire_and_purge(ctx):
    draft, bound = stored(ctx), stored(ctx)
    send(ctx, [bound])
    assert ctx.store.expire_uploads(ctx.now + UPLOAD_TTL - timedelta(seconds=1)) == []
    ctx.clock.advance(hours=24)
    assert set(ctx.store.expire_uploads(ctx.now)) == {draft.upload_id, bound.upload_id}
    assert ctx.store.expire_uploads(ctx.now) == []
    ctx.clock.advance(seconds=MESSAGE_RETENTION.total_seconds() + 1)
    ctx.store.purge(ctx.now)
    assert ctx.store.find_upload(ctx.device.device_id, draft.idempotency_key) is None
    items, _ = ctx.store.list_messages(ctx.owner.user_id, "personal-default", 10, None)
    assert items == []


def test_sweep_uses_longer_limit_only_for_attachments(ctx):
    job = send(ctx, [stored(ctx)]).job
    ctx.dispatch_one()
    assert ctx.store.sweep(ctx.now + timedelta(seconds=181)) == []
    swept = ctx.store.sweep(ctx.now + ATTACHMENT_RUNNING_TIMEOUT + timedelta(seconds=1))
    assert [(s.job_id, s.kind) for s in swept] == [(job.job_id, "job_timeout")]


def test_sweep_cancel_claimed_attachment_job(ctx):
    job = send(ctx, [stored(ctx)]).job
    ctx.dispatch_one()
    assert ctx.sim.claim(job.job_id)
    ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    assert ctx.store.sweep(ctx.now + timedelta(seconds=181)) == []
    swept = ctx.store.sweep(ctx.now + ATTACHMENT_RUNNING_TIMEOUT + timedelta(seconds=1))
    assert [s.kind for s in swept] == ["cancel_claimed"]


# --- hanya Postgres ----------------------------------------------------------


@pytest.fixture
def pg():
    yield from postgres_ctx(FakeClock())


needs_pg = pytest.mark.skipif(not DB_URL, reason="GATEWAY_TEST_DB_URL tidak diisi")
NEW_TABLES = ("hyera_uploads", "hyera_message_attachments")


@needs_pg
def test_migration_idempotent_rls_and_minimum_rights(pg):
    import psycopg

    _exec_file("gateway_v0.3_001_uploads.sql")  # aman diulang
    with psycopg.connect(DB_URL, autocommit=True) as conn:
        for t in NEW_TABLES:
            assert conn.execute(
                "SELECT relrowsecurity FROM pg_class WHERE oid = to_regclass(%s)", (f"public.{t}",)
            ).fetchone()[0] is True
        grants = dict(
            conn.execute(
                "SELECT table_name, string_agg(privilege_type, ',' ORDER BY privilege_type) "
                "FROM information_schema.role_table_grants WHERE grantee = 'hyera_gateway' "
                "AND table_name = ANY(%s) GROUP BY table_name",
                (list(NEW_TABLES),),
            ).fetchall()
        )
        assert grants == {
            "hyera_uploads": "DELETE,INSERT,SELECT,UPDATE",
            "hyera_message_attachments": "INSERT,SELECT",
        }
        for role in ("anon", "authenticated"):
            conn.execute(f"SET ROLE {role}")
            for t in NEW_TABLES:
                with pytest.raises(psycopg.errors.InsufficientPrivilege):
                    conn.execute(f"SELECT * FROM public.{t}")
            conn.execute("RESET ROLE")


@needs_pg
def test_transcript_written_by_n8n_and_cascade_delete(pg):
    import psycopg

    c = pg
    c.store.create_conversation(c.owner.user_id, "personal-default", "telegram-owner", c.now)
    job = send(c, [stored(c, kind="audio")], msg_type="voice").job
    with psycopg.connect(DB_URL, autocommit=True) as conn:  # setara akun n8n
        conn.execute(
            "UPDATE public.hyera_message_attachments SET transcript = %s "
            "WHERE message_id = %s AND position = 0",
            ("catat kopi", job.message_id),
        )
    assert c.store.get_job(c.owner.user_id, job.job_id).attachments[0].transcript == "catat kopi"
    c.store.purge(c.now + MESSAGE_RETENTION + timedelta(days=1))
    with psycopg.connect(DB_URL, autocommit=True) as conn:
        assert conn.execute("SELECT count(*) FROM public.hyera_message_attachments").fetchone()[0] == 0


@needs_pg
def test_rollback_removes_only_new_tables(pg):
    import psycopg

    def exists(t):
        with psycopg.connect(DB_URL, autocommit=True) as conn:
            return conn.execute("SELECT to_regclass(%s)", (f"public.{t}",)).fetchone()[0] is not None

    _exec_file("gateway_v0.3_001_rollback.sql")
    _exec_file("gateway_v0.3_001_rollback.sql")  # idempoten
    assert not any(exists(t) for t in NEW_TABLES)
    assert exists("hyera_messages") and exists("hyera_jobs")
    _exec_file("gateway_v0.3_001_uploads.sql")
    assert all(exists(t) for t in NEW_TABLES)
