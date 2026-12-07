"""Uji klien n8n, dispatcher, dan sweeper dengan n8n palsu (brief §3.1-§3.3).

n8n palsu = httpx.MockTransport. Jam disuntikkan (FakeClock) dan `sleep`
diganti pencatat, jadi tidak ada penantian nyata di suite ini.
"""

from __future__ import annotations

import asyncio
import hashlib
import hmac
import json
import time
import uuid

import httpx
import pytest
from fastapi.testclient import TestClient

from conftest import N8N_HMAC_SECRET, N8N_TOKEN, chat_settings
from gateway.app import create_app, log_line
from gateway.db import QUEUED_TIMEOUT, RUNNING_TIMEOUT
from gateway.n8n import DispatchRequest, N8nClient, is_ack, sign
from gateway.workers import Dispatcher, Sweeper
from test_chat_api import Chat

URL = "http://hyera-n8n.invalid:5678/webhook/hyera-app-intake"
BODY_KEYS = {"job_id", "message_id", "conversation_id", "text", "reply_to_ref", "correlation_id"}


def ack(_request):
    return httpx.Response(200, json={"accepted": True})


def duplicate(_request):
    return httpx.Response(200, json={"accepted": False, "reason": "duplicate"})


def status(code):
    return lambda _request: httpx.Response(code, json={"message": "x"})


def timeout(request):
    raise httpx.ReadTimeout("timeout", request=request)


def unreachable(request):
    raise httpx.ConnectError("down", request=request)


class Rig:
    """Dispatcher + n8n palsu berskrip. `script` dipakai urut; habis -> ack."""

    def __init__(self, chat: Chat, script=()):
        self.chat = chat
        self.script = list(script)
        self.requests: list[httpx.Request] = []
        self.sleeps: list[float] = []
        self.hooks = []
        self.client = N8nClient(URL, N8N_TOKEN, N8N_HMAC_SECRET, chat.clock, transport=httpx.MockTransport(self._handle))

        async def fake_sleep(seconds):
            self.sleeps.append(seconds)

        self.dispatcher = Dispatcher(chat.store, self.client, chat.clock, log_line, sleep=fake_sleep)

    def _handle(self, request: httpx.Request):
        self.requests.append(request)
        n = len(self.requests)
        for hook in self.hooks:
            hook(n, request)
        step = self.script.pop(0) if self.script else ack
        return step(request)

    def tick(self):
        return asyncio.run(self.dispatcher.tick())

    def bodies(self):
        return [json.loads(r.content) for r in self.requests]


def job_status(chat: Chat, job_id: str) -> dict:
    return chat.job(job_id).json()


@pytest.fixture
def chat():
    return Chat()


# --- klien: tanda tangan dan bentuk permintaan --------------------------------


def test_sign_matches_independent_hmac_computation():
    body = b'{"a":1}'
    expected = hmac.new(b"rahasia-uji", b"1765000000." + body, hashlib.sha256).hexdigest()
    assert sign("rahasia-uji", 1765000000, body) == "v1=" + expected


def test_request_shape_headers_body_and_signature(chat: Chat):
    job_id = chat.send("Catat pengeluaran Contoh 10 ribu", headers={"X-Correlation-ID": "corr-00000000000000bb"}).json()["job_id"]
    rig = Rig(chat)
    assert rig.tick() is True
    (request,) = rig.requests
    assert str(request.url) == URL and request.method == "POST"
    h = request.headers
    assert h["authorization"] == f"Bearer {N8N_TOKEN}"
    assert h["content-type"] == "application/json"
    assert h["x-correlation-id"] == "corr-00000000000000bb"
    ts = h["x-hyera-timestamp"]
    assert ts.isdigit() and int(ts) == int(chat.clock().timestamp())
    # Hitung ulang HMAC dari byte persis yang diterima n8n.
    expected = "v1=" + hmac.new(N8N_HMAC_SECRET.encode(), f"{ts}.".encode() + request.content, hashlib.sha256).hexdigest()
    assert hmac.compare_digest(h["x-hyera-signature"], expected)
    body = json.loads(request.content)
    assert set(body) == BODY_KEYS
    d = chat.store.get_job(chat.env.store.get_owner().user_id, uuid.UUID(job_id))
    assert body == {
        "job_id": job_id,
        "message_id": str(d.job.message_id),
        "conversation_id": "personal-default",
        "text": "Catat pengeluaran Contoh 10 ribu",
        "reply_to_ref": None,
        "correlation_id": "corr-00000000000000bb",
    }
    assert job_status(chat, job_id)["status"] == "running"


def test_signature_with_wrong_secret_or_tampered_body_does_not_verify(chat: Chat):
    chat.send("halo")
    rig = Rig(chat)
    rig.tick()
    r = rig.requests[0]
    ts = r.headers["x-hyera-timestamp"]
    good = r.headers["x-hyera-signature"]
    assert good != sign("secret-lain-" + "x" * 32, int(ts), r.content)
    assert good != sign(N8N_HMAC_SECRET, int(ts), r.content + b" ")
    assert good != sign(N8N_HMAC_SECRET, int(ts) + 1, r.content)


def test_reply_to_ref_is_app_prefixed_assistant_message_id(chat: Chat):
    first = chat.send("catat").json()
    chat.dispatch()
    assistant_id = chat.finish(first["job_id"], status="awaiting_confirmation", confirmation={
        "confirmation_id": "c", "summary": "s", "expires_at": "2026-12-04T03:10:00Z", "action_type": "a"})
    chat.send("ya", reply_to_message_id=str(assistant_id))
    rig = Rig(chat)
    rig.tick()
    assert rig.bodies()[0]["reply_to_ref"] == f"app:{assistant_id}"
    assert rig.bodies()[0]["text"] == "ya"


def test_utf8_text_is_signed_over_the_exact_bytes_sent(chat: Chat):
    chat.send("Bayar kopi ☕ Rp15.000 — “lunas”")
    rig = Rig(chat)
    rig.tick()
    r = rig.requests[0]
    ts = r.headers["x-hyera-timestamp"]
    assert r.headers["x-hyera-signature"] == sign(N8N_HMAC_SECRET, int(ts), r.content)
    assert json.loads(r.content)["text"] == "Bayar kopi ☕ Rp15.000 — “lunas”"


@pytest.mark.parametrize(
    "response,expected",
    [
        (httpx.Response(200, json={"accepted": True}), True),
        (httpx.Response(200, json={"accepted": False, "reason": "duplicate"}), True),
        (httpx.Response(200, json={"accepted": False, "reason": "invalid"}), False),
        (httpx.Response(200, json={"accepted": False}), False),
        (httpx.Response(200, json={}), False),
        (httpx.Response(200, text="bukan json"), False),
        (httpx.Response(200, json=[True]), False),
        (httpx.Response(401, json={"accepted": True}), False),
        (httpx.Response(500), False),
        (httpx.Response(302, headers={"location": "http://x"}), False),
    ],
)
def test_ack_rules(response, expected):
    assert is_ack(response) is expected


# --- dispatcher: ack, retry, gagal ---------------------------------------------


def test_nothing_to_dispatch_returns_false(chat: Chat):
    rig = Rig(chat)
    assert rig.tick() is False and rig.requests == []


def test_ack_keeps_job_running_and_sends_once(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.tick()
    assert len(rig.requests) == 1 and rig.sleeps == []
    assert job_status(chat, job_id)["status"] == "running"
    assert rig.tick() is False and len(rig.requests) == 1


def test_duplicate_ack_is_not_retried(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat, [duplicate])
    rig.tick()
    assert len(rig.requests) == 1
    assert job_status(chat, job_id)["status"] == "running"


@pytest.mark.parametrize("failure", [timeout, unreachable, status(500), status(401)], ids=["timeout", "network", "500", "401"])
def test_no_ack_then_ack_on_single_retry(chat: Chat, failure):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat, [failure, ack])
    rig.tick()
    assert len(rig.requests) == 2
    assert rig.requests[0].content == rig.requests[1].content  # body sama, ditandatangani ulang
    assert rig.sleeps == [1.0]
    assert job_status(chat, job_id)["status"] == "running"


def test_retry_uses_fresh_timestamp_and_valid_signature(chat: Chat):
    chat.send("halo")
    rig = Rig(chat, [timeout, ack])
    rig.hooks.append(lambda n, r: chat.clock.advance(seconds=3) if n == 1 else None)
    rig.tick()
    a, b = rig.requests
    assert int(b.headers["x-hyera-timestamp"]) == int(a.headers["x-hyera-timestamp"]) + 3
    assert b.headers["x-hyera-signature"] == sign(N8N_HMAC_SECRET, int(b.headers["x-hyera-timestamp"]), b.content)


@pytest.mark.parametrize("second", [timeout, status(502), unreachable], ids=["timeout", "502", "network"])
def test_two_failures_fail_job_as_core_unavailable(chat: Chat, second):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat, [timeout, second])
    rig.tick()
    assert len(rig.requests) == 2  # tidak pernah lebih dari dua
    body = job_status(chat, job_id)
    assert body["status"] == "failed" and body["outcome_unknown"] is False
    assert body["error"]["code"] == "core_unavailable" and body["error"]["retryable"] is True
    d = chat.store.jobs[uuid.UUID(job_id)]
    assert d.finished_at == chat.clock() and d.n8n_execution_id is None
    assert rig.tick() is False and len(rig.requests) == 2  # tidak dikirim lagi


def test_never_more_than_two_posts_even_with_many_ticks(chat: Chat):
    chat.send("halo")
    rig = Rig(chat, [timeout] * 10)
    for _ in range(5):
        rig.tick()
    assert len(rig.requests) == 2


def test_job_claimed_by_n8n_is_never_resent_and_not_failed(chat: Chat):
    """n8n sudah mengklaim tetapi ack hilang: tanpa retry, tanpa gagal."""
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat, [timeout, ack])
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1") if n == 1 else None)
    rig.tick()
    assert len(rig.requests) == 1
    d = chat.store.jobs[uuid.UUID(job_id)]
    assert d.status == "running" and d.n8n_execution_id == "exec-1"
    # Setelah dua kegagalan pun, job yang sudah diklaim tidak pernah ditandai gagal.
    assert chat.store.mark_dispatch_failed(d.job_id, chat.clock()) is False


def test_cancel_during_dispatch_stops_retry(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat, [timeout, ack])
    rig.hooks.append(lambda n, r: chat.cancel(job_id) if n == 1 else None)
    rig.tick()
    assert len(rig.requests) == 1
    assert chat.store.jobs[uuid.UUID(job_id)].status == "cancel_requested"


def test_fifo_one_running_job_per_conversation(chat: Chat):
    a = chat.send("pertama", key="msg-aaaaaaaaaaaaaaaa").json()["job_id"]
    b = chat.send("kedua", key="msg-bbbbbbbbbbbbbbbb").json()["job_id"]
    rig = Rig(chat)
    assert rig.tick() is True and rig.tick() is False
    assert [x["job_id"] for x in rig.bodies()] == [a]
    assert job_status(chat, b)["status"] == "queued"
    chat.finish(a)
    assert rig.tick() is True
    assert [x["job_id"] for x in rig.bodies()] == [a, b]


# --- hasil ditulis "n8n" lalu dibaca lewat API ------------------------------------


def test_n8n_result_succeeded(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1"))
    rig.tick()
    chat.store.n8n_write_result(uuid.UUID(job_id), chat.clock(), text="Halo juga.", source_status="ok")
    body = job_status(chat, job_id)
    assert body["status"] == "succeeded" and body["result"]["text"] == "Halo juga."


def test_n8n_result_awaiting_confirmation(chat: Chat):
    job_id = chat.send("Catat pengeluaran Contoh 10 ribu").json()["job_id"]
    rig = Rig(chat)
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1"))
    rig.tick()
    chat.store.n8n_write_result(
        uuid.UUID(job_id), chat.clock(), status="awaiting_confirmation", text="Catat? Balas ya atau batal.",
        confirmation={"confirmation_id": "c-1", "summary": "Pengeluaran Contoh Rp10.000",
                      "expires_at": "2026-12-04T03:10:00Z", "action_type": "cashflow_write"})
    body = job_status(chat, job_id)
    assert body["status"] == "awaiting_confirmation"
    assert body["confirmation"]["action_type"] == "cashflow_write"


def test_n8n_result_failed_core_error_maps_to_safe_message(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1"))
    rig.tick()
    chat.store.n8n_write_result(uuid.UUID(job_id), chat.clock(), status="failed", error_code="core_error", text="maaf")
    body = job_status(chat, job_id)
    assert body["status"] == "failed" and body["error"]["code"] == "core_error"
    assert body["error"]["safe_message"] == "Terjadi kesalahan saat memproses pesan."
    assert "maaf" not in json.dumps(body)  # teks mentah n8n tidak diteruskan sebagai error


# --- cancel ------------------------------------------------------------------------


def test_cancel_queued_never_reaches_n8n(chat: Chat):
    a = chat.send("pertama", key="msg-aaaaaaaaaaaaaaaa").json()["job_id"]
    b = chat.send("kedua", key="msg-bbbbbbbbbbbbbbbb").json()["job_id"]
    rig = Rig(chat)
    rig.tick()  # a berjalan
    assert chat.cancel(b).json()["status"] == "cancelled"
    chat.finish(a)
    assert rig.tick() is False
    assert [x["job_id"] for x in rig.bodies()] == [a]


def test_cancel_before_first_tick_sends_nothing(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.cancel(job_id)
    rig = Rig(chat)
    assert rig.tick() is False and rig.requests == []


def test_cancel_running_unclaimed_is_closed_by_sweeper_without_outcome_unknown(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.tick()
    assert chat.cancel(job_id).json()["status"] == "cancel_requested"
    sweeper = Sweeper(chat.store, chat.clock, log_line)
    chat.clock.advance(seconds=9)
    assert asyncio.run(sweeper.tick()) == 0
    chat.clock.advance(seconds=2)
    assert asyncio.run(sweeper.tick()) == 1
    body = job_status(chat, job_id)
    assert body["status"] == "cancelled" and body["outcome_unknown"] is False
    # n8n yang terlambat tidak bisa mengklaim: tidak ada eksekusi.
    assert chat.store.n8n_claim(uuid.UUID(job_id), "exec-telat") is False


def test_cancel_running_claimed_closes_with_outcome_unknown_once_answered(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1"))
    rig.tick()
    chat.cancel(job_id)
    sweeper = Sweeper(chat.store, chat.clock, log_line)
    chat.clock.advance(seconds=30)
    assert asyncio.run(sweeper.tick()) == 0  # masih menunggu jawaban
    chat.store.n8n_write_result(uuid.UUID(job_id), chat.clock(), text="jawaban terlambat")
    assert asyncio.run(sweeper.tick()) == 1
    body = job_status(chat, job_id)
    assert body["status"] == "cancelled" and body["outcome_unknown"] is True
    history = chat.history().json()["items"]
    assert history[0]["text"] == "jawaban terlambat"  # tetap ada di riwayat


# --- sweeper: timeout 180 dtk dengan jam suntikan -----------------------------------


def test_running_timeout_180s_uses_injected_clock_and_audits(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1"))
    rig.tick()
    sweeper = Sweeper(chat.store, chat.clock, log_line)
    started = time.monotonic()
    chat.clock.advance(seconds=RUNNING_TIMEOUT.seconds - 1)
    assert asyncio.run(sweeper.tick()) == 0
    chat.clock.advance(seconds=2)
    assert asyncio.run(sweeper.tick()) == 1
    assert time.monotonic() - started < 1  # jam palsu, bukan sleep nyata
    body = job_status(chat, job_id)
    assert body["status"] == "failed" and body["error"]["code"] == "job_timeout"
    assert body["outcome_unknown"] is True
    events = [r for r in chat.store.audit_rows if r["event"] == "job_timeout"]
    assert len(events) == 1 and events[0]["device_id"] == chat.device_id
    # Jawaban terlambat masuk riwayat tanpa mengubah status job.
    chat.store.n8n_write_result(uuid.UUID(job_id), chat.clock(), text="Jawaban terlambat")
    assert job_status(chat, job_id)["status"] == "failed"
    assert chat.history().json()["items"][0]["text"] == "Jawaban terlambat"


def test_running_timeout_without_claim_is_not_outcome_unknown(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    Rig(chat).tick()
    chat.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 1)
    asyncio.run(Sweeper(chat.store, chat.clock, log_line).tick())
    body = job_status(chat, job_id)
    assert body["error"]["code"] == "job_timeout" and body["outcome_unknown"] is False


def test_sweeper_closes_old_queued_job(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.clock.advance(seconds=QUEUED_TIMEOUT.seconds + 1)
    assert asyncio.run(Sweeper(chat.store, chat.clock, log_line).tick()) == 1
    body = job_status(chat, job_id)
    assert body["error"]["code"] == "core_unavailable" and body["outcome_unknown"] is False
    assert not [r for r in chat.store.audit_rows if r["event"] == "job_timeout"]


def test_sweeper_does_not_override_n8n_result(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    rig = Rig(chat)
    rig.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(job_id), "exec-1"))
    rig.tick()
    chat.store.n8n_write_result(uuid.UUID(job_id), chat.clock())
    chat.clock.advance(seconds=1000)
    assert asyncio.run(Sweeper(chat.store, chat.clock, log_line).tick()) == 0
    assert job_status(chat, job_id)["status"] == "succeeded"


def test_sweeper_purges_hourly_via_existing_purge(chat: Chat):
    calls = []
    real = chat.store.purge
    chat.store.purge = lambda now: (calls.append(now), real(now))[1]
    sweeper = Sweeper(chat.store, chat.clock, log_line)
    asyncio.run(sweeper.tick())
    assert calls == []
    chat.clock.advance(minutes=59)
    asyncio.run(sweeper.tick())
    assert calls == []
    chat.clock.advance(minutes=2)
    asyncio.run(sweeper.tick())
    assert len(calls) == 1
    chat.clock.advance(minutes=30)
    asyncio.run(sweeper.tick())
    assert len(calls) == 1
    chat.clock.advance(minutes=31)
    asyncio.run(sweeper.tick())
    assert len(calls) == 2


# --- restart ------------------------------------------------------------------------


def test_restart_with_running_job_does_not_resend_it(chat: Chat):
    a = chat.send("pertama", key="msg-aaaaaaaaaaaaaaaa").json()["job_id"]
    chat.send("kedua", key="msg-bbbbbbbbbbbbbbbb")
    first = Rig(chat)
    first.hooks.append(lambda n, r: chat.store.n8n_claim(uuid.UUID(a), "exec-1"))
    first.tick()
    assert len(first.requests) == 1
    # "Restart": dispatcher baru di atas store yang sama (state hanya di DB).
    second = Rig(chat)
    assert second.tick() is False  # a masih running -> b menunggu; a tidak dikirim ulang
    assert second.requests == []
    # n8n menulis hasil walau gateway sempat mati; setelah itu b berjalan, a tetap tidak dikirim lagi.
    chat.store.n8n_write_result(uuid.UUID(a), chat.clock(), text="selesai")
    assert job_status(chat, a)["status"] == "succeeded"
    assert second.tick() is True
    assert [x["text"] for x in second.bodies()] == ["kedua"]


def test_restart_resumes_queued_jobs(chat: Chat):
    chat.send("antre")
    rig = Rig(chat)
    assert rig.tick() is True and [x["text"] for x in rig.bodies()] == ["antre"]


# --- loop dan lifespan ---------------------------------------------------------------


def test_dispatcher_loop_survives_store_errors_and_logs_type_only(chat: Chat, capsys):
    sleeps = []

    async def fake_sleep(seconds):
        sleeps.append(seconds)
        chat.store.down = False
        if len(sleeps) >= 2:
            raise asyncio.CancelledError

    rig = Rig(chat)
    d = Dispatcher(chat.store, rig.client, chat.clock, log_line, sleep=fake_sleep)
    chat.store.down = True
    with pytest.raises(asyncio.CancelledError):
        asyncio.run(d.run())
    out = capsys.readouterr().out
    assert '"event":"dispatcher_error"' in out and "StoreUnavailable" in out
    assert N8N_TOKEN not in out


def test_logs_never_contain_secrets_urls_or_message_text(chat: Chat, capsys):
    chat.send("TEKS-RAHASIA-UJI-123")
    rig = Rig(chat, [timeout, timeout])
    rig.tick()
    chat.clock.advance(seconds=300)
    asyncio.run(Sweeper(chat.store, chat.clock, log_line).tick())
    out = capsys.readouterr().out
    for secret in (N8N_TOKEN, N8N_HMAC_SECRET, "hyera-n8n", "TEKS-RAHASIA-UJI-123", chat.token):
        assert secret not in out
    events = [json.loads(line).get("event") for line in out.splitlines() if line.startswith("{")]
    assert "dispatch_failed" in events


def _wait_for(predicate, seconds=5.0):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if predicate():
            return True
        time.sleep(0.01)
    return False


def test_lifespan_runs_dispatcher_and_sweeper_when_chat_enabled(chat: Chat):
    seen = []

    def handler(request):
        seen.append(json.loads(request.content))
        return httpx.Response(200, json={"accepted": True})

    app = create_app(
        store=chat.store, settings=chat_settings(), clock=chat.clock,
        n8n_transport=httpx.MockTransport(handler), dispatch_poll_s=0.01, sweep_interval_s=0.01,
    )
    with TestClient(app, client=("127.0.0.1", 50000)) as client:
        key = "msg-lifespan0000001"
        r = client.post("/api/v1/messages", headers={**chat.h, "Idempotency-Key": key}, json={
            "client_message_id": key, "conversation_id": "personal-default", "type": "text", "text": "halo"})
        job_id = r.json()["job_id"]
        assert _wait_for(lambda: len(seen) == 1)
        assert _wait_for(lambda: client.get(f"/api/v1/jobs/{job_id}", headers=chat.h).json()["status"] == "running")
        chat.clock.advance(seconds=RUNNING_TIMEOUT.seconds + 1)  # sweeper di lifespan menutupnya
        assert _wait_for(lambda: client.get(f"/api/v1/jobs/{job_id}", headers=chat.h).json()["status"] == "failed")
    assert len(seen) == 1  # tidak pernah dikirim ulang


def test_lifespan_with_chat_disabled_has_no_dispatcher_but_sweeper_still_closes_jobs(chat: Chat):
    seen = []
    first = chat.send("antre sebelum dimatikan").json()["job_id"]
    app = create_app(
        store=chat.store, settings=chat_settings(chat_enabled=False), clock=chat.clock,
        n8n_transport=httpx.MockTransport(lambda r: seen.append(r) or httpx.Response(200, json={"accepted": True})),
        dispatch_poll_s=0.01, sweep_interval_s=0.01,
    )
    with TestClient(app, client=("127.0.0.1", 50000)) as client:
        time.sleep(0.1)
        assert seen == []
        assert client.get(f"/api/v1/jobs/{first}", headers=chat.h).json()["status"] == "queued"
        chat.clock.advance(seconds=QUEUED_TIMEOUT.seconds + 1)
        assert _wait_for(lambda: client.get(f"/api/v1/jobs/{first}", headers=chat.h).json()["status"] == "failed")
    assert seen == []


def test_dispatch_request_body_is_exactly_the_six_contract_fields():
    req = DispatchRequest("j", "m", "personal-default", "t", None, "corr-0000000000000001")
    assert set(json.loads(req.body())) == BODY_KEYS
