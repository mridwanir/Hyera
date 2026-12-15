"""Uji Store chat (gateway-v0.2) pada FakeStore dan, bila tersedia, Postgres sungguhan.

Setiap uji berjalan dua kali: `fake` (selalu) dan `postgres` (hanya bila
GATEWAY_TEST_DB_URL diisi; lihat test_postgres_store.py). Hasil yang ditulis n8n
disimulasikan: FakeStore.n8n_* meniru SQL §3.2 brief, varian Postgres menjalankan
SQL-nya sungguhan memakai koneksi terpisah (setara kredensial n8n yang BYPASSRLS).
"""

from __future__ import annotations

import hashlib
import os
import threading
import uuid
from datetime import timedelta

import pytest

from conftest import REPO_ROOT, TEST_PEPPER, FakeClock
from fake_store import FakeStore
from gateway import auth
from gateway.db import (
    CANCEL_UNCLAIMED_GRACE,
    JOB_RETENTION,
    LEGACY_BINDING,
    MESSAGE_RETENTION,
    PERSONAL_CONVERSATION,
    QUEUED_TIMEOUT,
    RUNNING_TIMEOUT,
    NewDevice,
    NewMessage,
    SubmitOutcome,
)

DB_URL = os.environ.get("GATEWAY_TEST_DB_URL")
MIGRATIONS = REPO_ROOT / "db" / "migrations"
CONV = PERSONAL_CONVERSATION


def _hash(text: str) -> bytes:
    return hashlib.sha256(text.encode()).digest()


class Ctx:
    def __init__(self, store, clock, sim, owner, device):
        self.store = store
        self.clock = clock
        self.sim = sim
        self.owner = owner
        self.device = device
        self._n = 0

    @property
    def now(self):
        return self.clock()

    def make_device(self, owner=None, name="HP Android"):
        owner = owner or self.owner
        self._n += 1
        code = auth.hash_pairing_code(TEST_PEPPER, f"CODE{self._n:04d}")
        self.store.create_pairing_code(owner.user_id, code, self.now, self.now + auth.PAIRING_TTL)
        idle, absolute = auth.initial_expiries(self.now)
        new = NewDevice(
            name, "android", "app-v0.2.0", auth.hash_token(TEST_PEPPER, f"tok-{uuid.uuid4()}"),
            idle, absolute,
        )
        res = self.store.enroll(code, new, self.now, 8)
        assert res.device is not None
        return res.device

    def msg(self, key=None, text="halo", reply_to=None, device=None, owner=None):
        device = device or self.device
        owner = owner or self.owner
        key = key or f"msg-{uuid.uuid4().hex[:16]}"
        return NewMessage(
            device_id=device.device_id,
            user_id=owner.user_id,
            conversation_id=CONV,
            idempotency_key=key,
            payload_hash=_hash(f"{CONV}|text|{text}|{reply_to}"),
            text=text,
            reply_to_message_id=reply_to,
            request_id="req-" + uuid.uuid4().hex[:16],
            correlation_id="corr-" + uuid.uuid4().hex[:16],
        )

    def submit(self, **kw):
        max_active = kw.pop("max_active", 2)
        return self.store.submit_message(self.msg(**kw), self.now, max_active)

    def created(self, **kw):
        r = self.submit(**kw)
        assert r.outcome is SubmitOutcome.CREATED, r.outcome
        return r.job

    def dispatch_one(self):
        d = self.store.claim_next_dispatch(self.now)
        assert d is not None
        return d.job

    def job(self, job):
        d = self.store.get_job(self.owner.user_id, job.job_id)
        assert d is not None
        return d.job


class FakeSim:
    def __init__(self, store: FakeStore):
        self.store = store

    def claim(self, job_id, exec_id="exec-1"):
        return self.store.n8n_claim(job_id, exec_id)

    def write_result(self, job_id, now, **kw):
        return self.store.n8n_write_result(job_id, now, **kw)


class PgSim:
    def __init__(self):
        import psycopg

        self.psycopg = psycopg

    def _conn(self):
        return self.psycopg.connect(DB_URL, autocommit=True)

    def claim(self, job_id, exec_id="exec-1"):
        with self._conn() as c:
            cur = c.execute(
                "UPDATE public.hyera_jobs SET n8n_execution_id = %s WHERE job_id = %s "
                "AND status = 'running' AND n8n_execution_id IS NULL",
                (exec_id, job_id),
            )
            return cur.rowcount == 1

    def write_result(
        self, job_id, now, status="succeeded", text="Balasan sintetis untuk uji.",
        confirmation=None, source_status=None, error_code=None,
    ):
        from psycopg.types.json import Jsonb

        with self._conn() as c:
            c.execute(
                "WITH ins AS (INSERT INTO public.hyera_messages (message_id, conversation_id, "
                "user_id, role, text, job_id, created_at) "
                "SELECT gen_random_uuid(), conversation_id, user_id, 'assistant', %s, job_id, %s "
                "FROM public.hyera_jobs WHERE job_id = %s RETURNING message_id) "
                "UPDATE public.hyera_jobs SET status = %s, "
                "assistant_message_id = (SELECT message_id FROM ins), confirmation = %s, "
                "source_status = %s, error_code = %s, finished_at = %s "
                "WHERE job_id = %s AND status = 'running'",
                (
                    text, now, job_id, status,
                    Jsonb(confirmation) if confirmation is not None else None,
                    source_status, error_code, now, job_id,
                ),
            )
            return c.execute(
                "SELECT message_id FROM public.hyera_messages WHERE job_id = %s "
                "AND role = 'assistant' ORDER BY seq DESC LIMIT 1",
                (job_id,),
            ).fetchone()[0]


def _exec_file(name: str) -> None:
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        conn.execute((MIGRATIONS / name).read_text(encoding="utf-8"))


def postgres_ctx(clock):
    """Generator: migrasi + store sebagai role hyera_gateway; rollback di akhir."""
    if not DB_URL:
        pytest.skip("GATEWAY_TEST_DB_URL tidak diisi")
    import psycopg
    from psycopg.conninfo import conninfo_to_dict, make_conninfo

    from gateway.db import PostgresStore

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        for role in ("anon", "authenticated"):
            conn.execute(
                f"DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{role}') "
                f"THEN CREATE ROLE {role} NOLOGIN; END IF; END $$;"
            )
    for name in (
        "gateway_v0.1_001_identity_devices.sql",
        "gateway_v0.2_001_conversations_jobs.sql",
        "gateway_v0.3_001_uploads.sql",
    ):
        _exec_file(name)
    with psycopg.connect(DB_URL, autocommit=True) as conn:
        conn.execute("ALTER ROLE hyera_gateway WITH PASSWORD 'uji-lokal-saja'")
    info = conninfo_to_dict(DB_URL)
    info.update(user="hyera_gateway", password="uji-lokal-saja")
    store = PostgresStore(make_conninfo(**info), min_size=2, max_size=8)
    store._pool.wait(timeout=10)
    owner = store.create_owner("Owner Uji", clock())
    c = Ctx(store, clock, PgSim(), owner, None)
    c.device = c.make_device()
    store.create_conversation(owner.user_id, CONV, LEGACY_BINDING, clock())
    yield c
    store.close()
    _exec_file("gateway_v0.3_001_rollback.sql")
    _exec_file("gateway_v0.2_001_rollback.sql")
    _exec_file("gateway_v0.1_001_rollback.sql")


@pytest.fixture(params=["fake", "postgres"])
def ctx(request):
    clock = FakeClock()
    if request.param == "fake":
        store = FakeStore()
        sim = FakeSim(store)
        owner = store.create_owner("Owner Uji", clock())
        c = Ctx(store, clock, sim, owner, None)
        c.device = c.make_device()
        store.create_conversation(owner.user_id, CONV, LEGACY_BINDING, clock())
        yield c
        return
    yield from postgres_ctx(clock)


# --- percakapan ------------------------------------------------------------


def test_create_conversation_is_idempotent(ctx):
    assert ctx.store.create_conversation(ctx.owner.user_id, CONV, LEGACY_BINDING, ctx.now) is False
    assert ctx.store.conversation_exists(ctx.owner.user_id, CONV)
    assert not ctx.store.conversation_exists(ctx.owner.user_id, "thread-lain")
    assert not ctx.store.conversation_exists(uuid.uuid4(), CONV)


# --- submit + idempotency ---------------------------------------------------


def test_submit_creates_one_job_and_one_user_message(ctx):
    r = ctx.submit(key="msg-aaaaaaaaaaaaaaaa", text="Catat pengeluaran")
    assert r.outcome is SubmitOutcome.CREATED
    assert r.job.status == "queued" and r.job.dispatched_at is None
    items, more = ctx.store.list_messages(ctx.owner.user_id, CONV, 30, None)
    assert more is False and len(items) == 1
    assert items[0].role == "user" and items[0].text == "Catat pengeluaran"
    assert items[0].message_id == r.job.message_id and items[0].job_id == r.job.job_id
    assert items[0].confirmation is None


def test_replay_returns_same_identifiers_and_current_status(ctx):
    first = ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="satu")
    ctx.dispatch_one()
    again = ctx.submit(key="msg-aaaaaaaaaaaaaaaa", text="satu")
    assert again.outcome is SubmitOutcome.REPLAY
    assert (again.job.job_id, again.job.message_id, again.job.request_id) == (
        first.job_id, first.message_id, first.request_id,
    )
    assert again.job.status == "running"
    items, _ = ctx.store.list_messages(ctx.owner.user_id, CONV, 30, None)
    assert len(items) == 1


def test_same_key_different_payload_conflicts(ctx):
    ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="satu")
    r = ctx.submit(key="msg-aaaaaaaaaaaaaaaa", text="dua")
    assert r.outcome is SubmitOutcome.CONFLICT


def test_same_text_different_key_makes_two_jobs(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="sama")
    b = ctx.created(key="msg-bbbbbbbbbbbbbbbb", text="sama")
    assert a.job_id != b.job_id and a.message_id != b.message_id


def test_idempotency_key_is_per_device(ctx):
    other = ctx.make_device(name="Tablet")
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="x")
    b = ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="x", device=other)
    assert a.job_id != b.job_id


def test_unknown_conversation_and_reply_target(ctx):
    msg = ctx.msg()
    other_conv = NewMessage(**{**msg.__dict__, "conversation_id": "thread-lain"})
    assert ctx.store.submit_message(other_conv, ctx.now, 2).outcome is SubmitOutcome.CONVERSATION_NOT_FOUND
    user_job = ctx.created(text="pesan user")
    # Balasan ke pesan user (bukan asisten) dan ke ID acak ditolak.
    assert ctx.submit(reply_to=user_job.message_id).outcome is SubmitOutcome.REPLY_NOT_FOUND
    assert ctx.submit(reply_to=uuid.uuid4()).outcome is SubmitOutcome.REPLY_NOT_FOUND


def test_reply_to_assistant_message_is_accepted_and_forwarded(ctx):
    job = ctx.created(text="catat")
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    amid = ctx.sim.write_result(job.job_id, ctx.now, status="awaiting_confirmation",
                                confirmation={"confirmation_id": "c1", "summary": "s",
                                              "expires_at": "2026-12-04T03:10:00Z",
                                              "action_type": "cashflow_write"})
    r = ctx.submit(text="ya", reply_to=amid)
    assert r.outcome is SubmitOutcome.CREATED
    d = ctx.store.claim_next_dispatch(ctx.now)
    assert d.reply_to_assistant_message_id == amid and d.text == "ya"


def test_reply_to_other_users_message_is_rejected(ctx):
    job = ctx.created(text="catat")
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    amid = ctx.sim.write_result(job.job_id, ctx.now)
    other_owner = ctx.store.create_owner("Lain", ctx.now)
    other_dev = ctx.make_device(other_owner)
    r = ctx.store.submit_message(
        ctx.msg(reply_to=amid, device=other_dev, owner=other_owner), ctx.now, 2
    )
    assert r.outcome in (SubmitOutcome.CONVERSATION_NOT_FOUND, SubmitOutcome.REPLY_NOT_FOUND)


def test_active_limit_counts_queued_and_running_only(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa")
    ctx.created(key="msg-bbbbbbbbbbbbbbbb")
    assert ctx.store.count_active_jobs(ctx.owner.user_id) == 2
    assert ctx.submit(key="msg-cccccccccccccccc").outcome is SubmitOutcome.TOO_MANY_ACTIVE
    # Replay tetap dijawab walau batas penuh.
    assert ctx.submit(key="msg-aaaaaaaaaaaaaaaa", text="halo").outcome in (
        SubmitOutcome.REPLAY, SubmitOutcome.CONFLICT,
    )
    ctx.dispatch_one()
    ctx.sim.claim(a.job_id)
    ctx.sim.write_result(a.job_id, ctx.now)
    assert ctx.store.count_active_jobs(ctx.owner.user_id) == 1
    assert ctx.submit(key="msg-cccccccccccccccc").outcome is SubmitOutcome.CREATED


def test_concurrent_same_key_makes_one_message_and_one_job(ctx):
    n = 8
    barrier = threading.Barrier(n)
    results = []
    lock = threading.Lock()
    msg = ctx.msg(key="msg-racekeyracekey1", text="balapan")

    def worker():
        barrier.wait()
        r = ctx.store.submit_message(msg, ctx.now, 2)
        with lock:
            results.append(r)

    threads = [threading.Thread(target=worker) for _ in range(n)]
    [t.start() for t in threads]
    [t.join(timeout=30) for t in threads]
    assert len(results) == n
    outcomes = sorted(r.outcome.value for r in results)
    assert outcomes.count("created") == 1 and outcomes.count("replay") == n - 1
    assert len({r.job.job_id for r in results}) == 1
    assert len({r.job.message_id for r in results}) == 1
    items, _ = ctx.store.list_messages(ctx.owner.user_id, CONV, 50, None)
    assert len(items) == 1
    assert ctx.store.count_active_jobs(ctx.owner.user_id) == 1


def test_concurrent_distinct_keys_respect_active_limit(ctx):
    n = 8
    barrier = threading.Barrier(n)
    results = []
    lock = threading.Lock()

    def worker(i):
        barrier.wait()
        r = ctx.store.submit_message(ctx.msg(key=f"msg-distinct{i:08d}"), ctx.now, 2)
        with lock:
            results.append(r.outcome)

    threads = [threading.Thread(target=worker, args=(i,)) for i in range(n)]
    [t.start() for t in threads]
    [t.join(timeout=30) for t in threads]
    assert results.count(SubmitOutcome.CREATED) == 2
    assert results.count(SubmitOutcome.TOO_MANY_ACTIVE) == n - 2


# --- ambil job + IDOR -------------------------------------------------------


def test_get_job_is_scoped_to_owner(ctx):
    job = ctx.created()
    assert ctx.store.get_job(ctx.owner.user_id, job.job_id).job.job_id == job.job_id
    other = ctx.store.create_owner("Lain", ctx.now)
    assert ctx.store.get_job(other.user_id, job.job_id) is None
    assert ctx.store.get_job(ctx.owner.user_id, uuid.uuid4()) is None
    assert ctx.store.cancel_job(other.user_id, job.job_id, ctx.now) is None


def test_get_job_returns_assistant_text_after_n8n_write(ctx):
    job = ctx.created(text="halo")
    ctx.dispatch_one()
    assert ctx.sim.claim(job.job_id, "exec-77")
    amid = ctx.sim.write_result(job.job_id, ctx.now, text="Jawaban bersih", source_status="ok")
    d = ctx.store.get_job(ctx.owner.user_id, job.job_id)
    assert d.job.status == "succeeded" and d.job.assistant_message_id == amid
    assert d.job.n8n_execution_id == "exec-77" and d.assistant_text == "Jawaban bersih"
    assert d.job.source_status == "ok" and d.job.finished_at is not None


# --- cancel -----------------------------------------------------------------


def test_cancel_queued_is_final_and_never_dispatched(ctx):
    job = ctx.created()
    out = ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    assert out.status == "cancelled" and out.error_code == "cancelled"
    assert out.outcome_unknown is False and out.finished_at is not None
    assert ctx.store.claim_next_dispatch(ctx.now) is None


def test_cancel_running_requests_and_blocks_n8n_claim(ctx):
    job = ctx.created()
    ctx.dispatch_one()
    out = ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    assert out.status == "cancel_requested" and out.cancel_requested_at == ctx.now
    assert ctx.sim.claim(job.job_id) is False  # n8n tidak bisa mengklaim lagi


def test_cancel_final_is_idempotent(ctx):
    job = ctx.created()
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    ctx.sim.write_result(job.job_id, ctx.now)
    out = ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    assert out.status == "succeeded"
    again = ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    assert again.status == "succeeded"


# --- dispatch ---------------------------------------------------------------


def test_dispatch_is_fifo_with_one_running_per_conversation(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="pertama")
    b = ctx.created(key="msg-bbbbbbbbbbbbbbbb", text="kedua")
    d = ctx.store.claim_next_dispatch(ctx.now)
    assert d.job.job_id == a.job_id and d.text == "pertama" and d.job.status == "running"
    assert d.job.dispatched_at == ctx.now
    assert d.reply_to_assistant_message_id is None
    assert ctx.store.claim_next_dispatch(ctx.now) is None  # a masih running
    ctx.sim.claim(a.job_id)
    ctx.sim.write_result(a.job_id, ctx.now)
    d2 = ctx.store.claim_next_dispatch(ctx.now)
    assert d2.job.job_id == b.job_id
    assert ctx.store.claim_next_dispatch(ctx.now) is None


def test_dispatch_waits_while_cancel_requested(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa")
    ctx.created(key="msg-bbbbbbbbbbbbbbbb")
    ctx.dispatch_one()
    ctx.store.cancel_job(ctx.owner.user_id, a.job_id, ctx.now)
    assert ctx.store.claim_next_dispatch(ctx.now) is None
    ctx.clock.advance(seconds=11)
    ctx.store.sweep(ctx.now)  # cancel tanpa klaim -> cancelled
    assert ctx.store.claim_next_dispatch(ctx.now) is not None


def test_dispatch_claim_is_atomic_across_threads(ctx):
    for i in range(2):
        ctx.created(key=f"msg-atomic{i:010d}")
    n = 6
    barrier = threading.Barrier(n)
    got = []
    lock = threading.Lock()

    def worker():
        barrier.wait()
        d = ctx.store.claim_next_dispatch(ctx.now)
        with lock:
            got.append(d)

    threads = [threading.Thread(target=worker) for _ in range(n)]
    [t.start() for t in threads]
    [t.join(timeout=30) for t in threads]
    assert sum(1 for d in got if d is not None) == 1


def test_mark_dispatch_failed_only_without_execution_id(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa")
    ctx.dispatch_one()
    assert ctx.store.mark_dispatch_failed(a.job_id, ctx.now) is True
    j = ctx.job(a)
    assert (j.status, j.error_code, j.outcome_unknown) == ("failed", "core_unavailable", False)
    assert j.finished_at == ctx.now
    b = ctx.created(key="msg-bbbbbbbbbbbbbbbb")
    ctx.dispatch_one()
    assert ctx.sim.claim(b.job_id)
    assert ctx.store.mark_dispatch_failed(b.job_id, ctx.now) is False
    assert ctx.job(b).status == "running"
    assert ctx.store.mark_dispatch_failed(a.job_id, ctx.now) is False  # sudah final


# --- sweeper ----------------------------------------------------------------


def test_sweep_fails_old_queued_jobs(ctx):
    job = ctx.created()
    ctx.clock.advance(seconds=QUEUED_TIMEOUT.seconds - 1)
    assert ctx.store.sweep(ctx.now) == []
    ctx.clock.advance(seconds=2)
    swept = ctx.store.sweep(ctx.now)
    assert [(s.job_id, s.kind) for s in swept] == [(job.job_id, "queued_timeout")]
    j = ctx.job(job)
    assert (j.status, j.error_code, j.outcome_unknown) == ("failed", "core_unavailable", False)


def test_sweep_running_timeout_outcome_unknown_depends_on_claim(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa")
    ctx.dispatch_one()
    ctx.sim.claim(a.job_id)
    ctx.clock.advance(seconds=RUNNING_TIMEOUT.seconds - 1)
    assert ctx.store.sweep(ctx.now) == []
    ctx.clock.advance(seconds=2)
    swept = ctx.store.sweep(ctx.now)
    assert [(s.job_id, s.kind, s.device_id) for s in swept] == [
        (a.job_id, "job_timeout", ctx.device.device_id)
    ]
    ja = ctx.job(a)
    assert (ja.status, ja.error_code, ja.outcome_unknown) == ("failed", "job_timeout", True)

    b = ctx.created(key="msg-bbbbbbbbbbbbbbbb")
    ctx.dispatch_one()  # tanpa klaim n8n
    ctx.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 1)
    ctx.store.sweep(ctx.now)
    jb = ctx.job(b)
    assert (jb.status, jb.error_code, jb.outcome_unknown) == ("failed", "job_timeout", False)


def test_late_answer_after_timeout_lands_in_history_without_changing_job(ctx):
    job = ctx.created(text="lambat")
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    ctx.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 1)
    ctx.store.sweep(ctx.now)
    amid = ctx.sim.write_result(job.job_id, ctx.now, text="Jawaban terlambat")
    j = ctx.job(job)
    assert j.status == "failed" and j.assistant_message_id is None
    items, _ = ctx.store.list_messages(ctx.owner.user_id, CONV, 30, None)
    assert items[0].message_id == amid and items[0].text == "Jawaban terlambat"


def test_sweep_never_overwrites_n8n_result(ctx):
    job = ctx.created()
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    ctx.sim.write_result(job.job_id, ctx.now)
    ctx.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 100)
    assert ctx.store.sweep(ctx.now) == []
    assert ctx.job(job).status == "succeeded"


def test_sweep_cancel_requested_without_claim_after_grace(ctx):
    job = ctx.created()
    ctx.dispatch_one()
    ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    ctx.clock.advance(seconds=CANCEL_UNCLAIMED_GRACE.seconds - 1)
    assert ctx.store.sweep(ctx.now) == []
    ctx.clock.advance(seconds=2)
    swept = ctx.store.sweep(ctx.now)
    assert [s.kind for s in swept] == ["cancel_unclaimed"]
    j = ctx.job(job)
    assert (j.status, j.error_code, j.outcome_unknown) == ("cancelled", "cancelled", False)


def test_sweep_cancel_requested_with_claim(ctx):
    job = ctx.created()
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    ctx.clock.advance(seconds=60)
    assert ctx.store.sweep(ctx.now) == []  # menunggu jawaban atau batas 180 dtk
    assert ctx.job(job).status == "cancel_requested"
    ctx.sim.write_result(job.job_id, ctx.now)  # pesan asisten tercatat, job tidak berubah
    swept = ctx.store.sweep(ctx.now)
    assert [s.kind for s in swept] == ["cancel_claimed"]
    j = ctx.job(job)
    assert (j.status, j.outcome_unknown) == ("cancelled", True)
    assert j.assistant_message_id is None  # jawaban hanya di riwayat


def test_sweep_cancel_requested_with_claim_hits_180s_limit(ctx):
    job = ctx.created()
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    ctx.store.cancel_job(ctx.owner.user_id, job.job_id, ctx.now)
    ctx.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 1)
    swept = ctx.store.sweep(ctx.now)
    assert [s.kind for s in swept] == ["cancel_claimed"]
    assert ctx.job(job).outcome_unknown is True


# --- riwayat ----------------------------------------------------------------


def test_history_pagination_newest_first(ctx):
    ids = []
    for i in range(5):
        j = ctx.created(key=f"msg-hist{i:011d}", text=f"p{i}")
        ids.append(j.message_id)
        ctx.dispatch_one()
        ctx.sim.claim(j.job_id)
        ctx.sim.write_result(j.job_id, ctx.now, text=f"a{i}")
    page1, more1 = ctx.store.list_messages(ctx.owner.user_id, CONV, 4, None)
    assert [i.text for i in page1] == ["a4", "p4", "a3", "p3"] and more1 is True
    page2, more2 = ctx.store.list_messages(ctx.owner.user_id, CONV, 4, page1[-1].seq)
    assert [i.text for i in page2] == ["a2", "p2", "a1", "p1"] and more2 is True
    page3, more3 = ctx.store.list_messages(ctx.owner.user_id, CONV, 4, page2[-1].seq)
    assert [i.text for i in page3] == ["a0", "p0"] and more3 is False
    empty, more = ctx.store.list_messages(ctx.owner.user_id, CONV, 4, page3[-1].seq)
    assert empty == [] and more is False
    other = ctx.store.create_owner("Lain", ctx.now)
    assert ctx.store.list_messages(other.user_id, CONV, 30, None) == ([], False)


def test_history_projects_confirmation_without_confirmation_id(ctx):
    job = ctx.created(text="Catat pengeluaran")
    ctx.dispatch_one()
    ctx.sim.claim(job.job_id)
    conf = {"confirmation_id": "rahasia-id", "summary": "Pengeluaran Contoh Rp10.000",
            "expires_at": "2026-12-04T03:10:00Z", "action_type": "cashflow_write"}
    amid = ctx.sim.write_result(job.job_id, ctx.now, status="awaiting_confirmation",
                                text="Catat? Balas ya atau batal.", confirmation=conf)
    items, _ = ctx.store.list_messages(ctx.owner.user_id, CONV, 30, None)
    assistant, user = items
    assert assistant.message_id == amid
    assert assistant.confirmation == {
        "summary": "Pengeluaran Contoh Rp10.000",
        "expires_at": "2026-12-04T03:10:00Z",
        "action_type": "cashflow_write",
    }
    assert user.confirmation is None
    d = ctx.store.get_job(ctx.owner.user_id, job.job_id)
    assert d.job.confirmation["confirmation_id"] == "rahasia-id"  # hanya untuk respons job


# --- purge ------------------------------------------------------------------


def test_purge_applies_chat_retention(ctx):
    old = ctx.created(key="msg-oldoldoldold0001", text="lama")
    ctx.dispatch_one()
    ctx.sim.claim(old.job_id)
    ctx.sim.write_result(old.job_id, ctx.now)
    ctx.clock.advance(days=JOB_RETENTION.days + 1)
    recent = ctx.created(key="msg-newnewnewnew0001", text="baru")
    ctx.store.purge(ctx.now)
    assert ctx.store.get_job(ctx.owner.user_id, old.job_id) is None
    assert ctx.store.get_job(ctx.owner.user_id, recent.job_id) is not None
    # Pesan lama (31 hari) masih ada: retensi pesan 90 hari.
    ids = [i.message_id for i in ctx.store.list_messages(ctx.owner.user_id, CONV, 30, None)[0]]
    assert old.message_id in ids and recent.message_id in ids
    # Setelah job dihapus, key lama dianggap pesan baru.
    again = ctx.submit(key="msg-oldoldoldold0001", text="lama")
    assert again.outcome is SubmitOutcome.CREATED
    ctx.clock.advance(days=MESSAGE_RETENTION.days)
    ctx.store.purge(ctx.now)
    items = ctx.store.list_messages(ctx.owner.user_id, CONV, 30, None)[0]
    assert old.message_id not in [i.message_id for i in items]
    assert again.job.message_id in [i.message_id for i in items]


# --- antre 60 dtk dihitung sejak giliran (keputusan F-GW-04) ----------------------


def test_queued_behind_long_running_job_survives_and_is_dispatched_after(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa", text="panjang")
    b = ctx.created(key="msg-bbbbbbbbbbbbbbbb", text="menunggu")
    ctx.dispatch_one()
    ctx.sim.claim(a.job_id)
    ctx.clock.advance(seconds=150)
    assert ctx.store.sweep(ctx.now) == []  # a masih running (< 180), b tidak gagal
    assert ctx.job(b).status == "queued"
    ctx.sim.write_result(a.job_id, ctx.now)
    ctx.clock.advance(seconds=59)  # < 60 sejak a selesai
    assert ctx.store.sweep(ctx.now) == []
    d = ctx.store.claim_next_dispatch(ctx.now)
    assert d is not None and d.job.job_id == b.job_id


def test_queued_behind_timed_out_job_counts_from_that_job_finishing(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa")
    b = ctx.created(key="msg-bbbbbbbbbbbbbbbb")
    ctx.dispatch_one()
    ctx.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 1)
    assert [s.kind for s in ctx.store.sweep(ctx.now)] == ["job_timeout"]
    assert ctx.job(a).status == "failed" and ctx.job(b).status == "queued"
    ctx.clock.advance(seconds=59)
    assert ctx.store.sweep(ctx.now) == []
    ctx.clock.advance(seconds=2)
    assert [(s.job_id, s.kind) for s in ctx.store.sweep(ctx.now)] == [(b.job_id, "queued_timeout")]


def test_lone_undispatched_job_still_fails_after_60s(ctx):
    a = ctx.created(key="msg-aaaaaaaaaaaaaaaa")
    ctx.clock.advance(seconds=59)
    assert ctx.store.sweep(ctx.now) == []
    ctx.clock.advance(seconds=2)
    assert [(s.job_id, s.kind) for s in ctx.store.sweep(ctx.now)] == [(a.job_id, "queued_timeout")]
