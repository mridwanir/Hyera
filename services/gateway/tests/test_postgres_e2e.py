"""Aplikasi lengkap di atas Postgres SUNGGUHAN dengan n8n palsu (opsional).

Dispatcher dan sweeper berjalan di lifespan; "n8n" mengklaim job dan menulis
hasil dengan SQL §3.2 brief lewat koneksi terpisah. Dilewati tanpa
GATEWAY_TEST_DB_URL (lihat test_postgres_store.py).
"""

from __future__ import annotations

import json
import time
import uuid

import httpx
import pytest
from fastapi.testclient import TestClient

from conftest import TEST_PEPPER, FakeClock, bearer, chat_settings
from gateway import auth
from gateway.app import create_app
from gateway.db import NewDevice
from test_store_chat import DB_URL, postgres_ctx

pytestmark = pytest.mark.skipif(not DB_URL, reason="GATEWAY_TEST_DB_URL tidak diisi")


@pytest.fixture
def pg():
    clock = FakeClock()
    yield from postgres_ctx(clock)


def _wait(predicate, seconds=10.0):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if predicate():
            return True
        time.sleep(0.02)
    return False


def test_full_chat_cycle_on_real_postgres(pg):
    token = auth.generate_token()
    code = auth.hash_pairing_code(TEST_PEPPER, "E2ECODE1")
    idle, absolute = auth.initial_expiries(pg.now)
    pg.store.create_pairing_code(pg.owner.user_id, code, pg.now, pg.now + auth.PAIRING_TTL)
    new = NewDevice("HP E2E", "android", "app-v0.2.0", auth.hash_token(TEST_PEPPER, token), idle, absolute)
    assert pg.store.enroll(code, new, pg.now, 8).device is not None
    h = bearer(token)

    received = []

    def n8n(request: httpx.Request):
        body = json.loads(request.content)
        # Klaim atomik dulu; baru dicatat (test menunggu `received` sebelum menulis hasil).
        assert pg.sim.claim(uuid.UUID(body["job_id"]), f"exec-{len(received) + 1}")
        received.append(body)
        return httpx.Response(200, json={"accepted": True})

    app = create_app(
        store=pg.store, settings=chat_settings(), clock=pg.clock,
        n8n_transport=httpx.MockTransport(n8n), dispatch_poll_s=0.02, sweep_interval_s=0.02,
    )
    with TestClient(app, client=("127.0.0.1", 50000)) as c:
        def send(key, text, reply_to=None):
            body = {"client_message_id": key, "conversation_id": "personal-default", "type": "text", "text": text}
            if reply_to:
                body["reply_to_message_id"] = reply_to
            return c.post("/api/v1/messages", headers={**h, "Idempotency-Key": key}, json=body)

        def status(job_id):
            return c.get(f"/api/v1/jobs/{job_id}", headers=h).json()["status"]

        assert c.get("/api/v1/me", headers=h).json()["capabilities"]["text_chat"] is True
        first = send("msg-e2e0000000000001", "Catat pengeluaran Contoh 10 ribu")
        assert first.status_code == 202
        replay = send("msg-e2e0000000000001", "Catat pengeluaran Contoh 10 ribu")
        assert replay.json()["job_id"] == first.json()["job_id"]
        job_id = first.json()["job_id"]
        assert _wait(lambda: status(job_id) == "running" and len(received) == 1)
        # n8n menulis hasil konfirmasi (SQL §3.2)
        amid = pg.sim.write_result(
            uuid.UUID(job_id), pg.now, status="awaiting_confirmation", text="Catat? Balas ya atau batal.",
            confirmation={"confirmation_id": "c-1", "summary": "Pengeluaran Contoh Rp10.000",
                          "expires_at": "2026-12-04T03:10:00Z", "action_type": "cashflow_write"})
        job = c.get(f"/api/v1/jobs/{job_id}", headers=h).json()
        assert job["status"] == "awaiting_confirmation" and job["confirmation"]["confirmation_id"] == "c-1"
        # Jawaban "ya" mengikat ke pesan asisten
        second = send("msg-e2e0000000000002", "ya", reply_to=str(amid))
        assert second.status_code == 202
        assert _wait(lambda: len(received) == 2)
        assert received[1]["reply_to_ref"] == f"app:{amid}" and received[1]["text"] == "ya"
        pg.sim.write_result(uuid.UUID(second.json()["job_id"]), pg.now, text="Tercatat.", source_status="ok")
        assert status(second.json()["job_id"]) == "succeeded"
        hist = c.get("/api/v1/conversations/personal-default/messages", headers=h).json()
        assert [i["text"] for i in hist["items"]] == ["Tercatat.", "ya", "Catat? Balas ya atau batal.", "Catat pengeluaran Contoh 10 ribu"]
        assert hist["items"][2]["confirmation"] == {
            "summary": "Pengeluaran Contoh Rp10.000", "expires_at": "2026-12-04T03:10:00Z", "action_type": "cashflow_write"}
        # Timeout 180 dtk lewat sweeper nyata (jam suntikan)
        third = send("msg-e2e0000000000003", "lambat")
        t_id = third.json()["job_id"]
        assert _wait(lambda: len(received) == 3)
        pg.clock.advance(seconds=181)
        assert _wait(lambda: status(t_id) == "failed")
        failed = c.get(f"/api/v1/jobs/{t_id}", headers=h).json()
        assert failed["error"]["code"] == "job_timeout" and failed["outcome_unknown"] is True
    assert len(received) == 3  # tidak ada kirim ulang
