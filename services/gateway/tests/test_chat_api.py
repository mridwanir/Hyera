"""Uji endpoint chat gateway-v0.2 (design §4) terhadap fixture bersama `v1_*.json`."""

from __future__ import annotations

import json
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from conftest import TEST_PEPPER, Env, bearer, chat_settings
from gateway import auth
from gateway.app import create_app
from gateway.db import NewDevice

FIXTURES = Path(__file__).resolve().parent / "fixtures"
CONV_URL = "/api/v1/conversations/personal-default/messages"


def fixture(name: str):
    return json.loads((FIXTURES / name).read_text(encoding="utf-8"))


def shape(value):
    """Kunci dan tipe saja (nilai uuid/waktu boleh beda)."""
    if isinstance(value, dict):
        return {k: shape(v) for k, v in value.items()}
    if isinstance(value, list):
        return [shape(v) for v in value]
    return type(value).__name__


def assert_matches(actual, name: str):
    assert shape(actual) == shape(fixture(name)), f"{name}: {actual}"


def assert_error_matches(resp, name: str):
    """Error dibandingkan penuh (kode, safe_message, retryable) kecuali correlation_id."""
    expected = dict(fixture(name))
    got = resp.json()
    assert got.pop("correlation_id").startswith("corr-")
    expected.pop("correlation_id")
    assert got == expected


class Chat:
    def __init__(self, settings=None):
        self.env = Env(settings=settings or chat_settings())
        self.env.init_owner()
        assert self.env.cli("init-conversation")[0] == 0
        self.token = self.env.enrolled_token()
        self.h = bearer(self.token)
        self.c = self.env.client
        self.store = self.env.store
        self.clock = self.env.clock
        self._n = 0
        me = self.c.get("/api/v1/me", headers=self.h).json()
        self.device_id = uuid.UUID(me["device"]["device_id"])

    def key(self):
        self._n += 1
        return f"msg-{self._n:016x}"

    def send(self, text="Halo", key=None, headers=None, **extra):
        key = key or self.key()
        body = {
            "client_message_id": key,
            "conversation_id": "personal-default",
            "type": "text",
            "text": text,
        }
        body.update(extra)
        h = {**self.h, "Idempotency-Key": key, **(headers or {})}
        return self.c.post("/api/v1/messages", json=body, headers=h)

    def job(self, job_id):
        return self.c.get(f"/api/v1/jobs/{job_id}", headers=self.h)

    def cancel(self, job_id):
        return self.c.post(f"/api/v1/jobs/{job_id}/cancel", headers=self.h)

    def history(self, query=""):
        return self.c.get(CONV_URL + query, headers=self.h)

    # --- sisi "dispatcher" dan "n8n" ---
    def dispatch(self):
        d = self.store.claim_next_dispatch(self.clock())
        assert d is not None
        return d.job

    def finish(self, job_id, **kw):
        jid = uuid.UUID(job_id)
        assert self.store.n8n_claim(jid, "exec-1")
        return self.store.n8n_write_result(jid, self.clock(), **kw)

    def other_user_headers(self):
        owner = self.store.create_owner("Lain", self.clock())
        code = auth.hash_pairing_code(TEST_PEPPER, "LAINCODE")
        now = self.clock()
        self.store.create_pairing_code(owner.user_id, code, now, now + auth.PAIRING_TTL)
        token = auth.generate_token()
        idle, absolute = auth.initial_expiries(now)
        new = NewDevice("HP Lain", "android", "app-v0.2.0", auth.hash_token(TEST_PEPPER, token), idle, absolute)
        assert self.store.enroll(code, new, now, 2).device is not None
        return bearer(token)


@pytest.fixture
def chat() -> Chat:
    return Chat()


# --- kapabilitas dan kill switch ---------------------------------------------


def test_chat_disabled_by_default_keeps_v01_behaviour(env: Env):
    env.init_owner()
    token = env.enrolled_token()
    me = env.client.get("/api/v1/me", headers=bearer(token)).json()
    assert me["capabilities"]["text_chat"] is False


@pytest.mark.parametrize(
    "overrides",
    [
        dict(chat_enabled=False),
        dict(n8n_token=""),
        dict(n8n_hmac_secret=""),
        dict(n8n_token="pendek"),
        dict(n8n_hmac_secret="x" * 31),
        dict(n8n_url=""),
    ],
)
def test_text_chat_requires_flag_and_complete_n8n_config(overrides):
    chat = Chat(chat_settings(**overrides))
    me = chat.c.get("/api/v1/me", headers=chat.h).json()
    assert me["capabilities"]["text_chat"] is False
    r = chat.send()
    assert r.status_code == 503
    assert_error_matches(r, "v1_error_503_chat_unavailable.json")
    assert chat.store.jobs == {}


def test_text_chat_true_when_enabled_and_configured(chat: Chat):
    me = chat.c.get("/api/v1/me", headers=chat.h).json()
    assert me["capabilities"] == {
        "text_chat": True,
        "attachments": False,
        "voice_notes": False,
        "push_notifications": False,
        "finance_read": False,
    }


def test_kill_switch_still_serves_jobs_cancel_and_history(chat: Chat):
    first = chat.send("sebelum dimatikan").json()
    app = create_app(store=chat.store, settings=chat_settings(chat_enabled=False), clock=chat.clock)
    client = TestClient(app, client=("127.0.0.1", 50000))
    assert client.get(f"/api/v1/jobs/{first['job_id']}", headers=chat.h).status_code == 200
    assert client.get(CONV_URL, headers=chat.h).status_code == 200
    cancelled = client.post(f"/api/v1/jobs/{first['job_id']}/cancel", headers=chat.h)
    assert cancelled.json()["status"] == "cancelled"
    assert client.post("/api/v1/messages", json={}, headers=chat.h).status_code == 503


@pytest.mark.parametrize(
    "method,path",
    [
        ("post", "/api/v1/messages"),
        ("get", "/api/v1/jobs/" + str(uuid.uuid4())),
        ("post", "/api/v1/jobs/" + str(uuid.uuid4()) + "/cancel"),
        ("get", CONV_URL),
    ],
)
def test_chat_endpoints_require_bearer(chat: Chat, method, path):
    r = getattr(chat.c, method)(path)
    assert r.status_code == 401 and r.json()["code"] == "unauthorized"
    r = getattr(chat.c, method)(path, headers={"Authorization": "Bearer hyr_salah"})
    assert r.status_code == 401


# --- POST /messages ------------------------------------------------------------


def test_send_returns_202_matching_fixture(chat: Chat):
    r = chat.send("Catat pengeluaran Contoh 10 ribu")
    assert r.status_code == 202
    body = r.json()
    assert_matches(body, "v1_message_accepted.json")
    assert body["api_contract_version"] == "v1" and body["status"] == "queued"
    assert body["status_url"] == f"/api/v1/jobs/{body['job_id']}"
    assert r.headers["cache-control"] == "no-store"
    assert r.headers["x-correlation-id"].startswith("corr-")
    for k in ("message_id", "job_id"):
        assert uuid.UUID(body[k]).version == 4
    assert body["request_id"].startswith("req-")


def test_replay_is_identical_except_status(chat: Chat):
    first = chat.send("satu", key="msg-aaaaaaaaaaaaaaaa").json()
    chat.dispatch()
    again = chat.send("satu", key="msg-aaaaaaaaaaaaaaaa")
    assert again.status_code == 202
    body = again.json()
    assert_matches(body, "v1_message_replay_running.json")
    assert body["status"] == "running"
    assert {k: v for k, v in body.items() if k != "status"} == {
        k: v for k, v in first.items() if k != "status"
    }
    assert len(chat.store.jobs) == 1
    assert len([m for m in chat.store.messages if m["role"] == "user"]) == 1


def test_same_key_different_payload_is_409(chat: Chat):
    chat.send("satu", key="msg-aaaaaaaaaaaaaaaa")
    r = chat.send("dua", key="msg-aaaaaaaaaaaaaaaa")
    assert r.status_code == 409
    assert_error_matches(r, "v1_error_409_idempotency_conflict.json")


def test_same_text_different_keys_makes_two_jobs(chat: Chat):
    a = chat.send("sama").json()
    b = chat.send("sama").json()
    assert a["job_id"] != b["job_id"] and a["message_id"] != b["message_id"]


def test_missing_or_mismatched_idempotency_header_is_422(chat: Chat):
    body = {
        "client_message_id": "msg-aaaaaaaaaaaaaaaa",
        "conversation_id": "personal-default",
        "type": "text",
        "text": "x",
    }
    r = chat.c.post("/api/v1/messages", json=body, headers=chat.h)
    assert r.status_code == 422
    assert_error_matches(r, "v1_error_422_invalid_request.json")
    r = chat.c.post(
        "/api/v1/messages", json=body, headers={**chat.h, "Idempotency-Key": "msg-bbbbbbbbbbbbbbbb"}
    )
    assert r.status_code == 422
    assert chat.store.jobs == {}


@pytest.mark.parametrize("bad_key", ["pendek", "x" * 65, "msg aaaaaaaaaaaaaa", "msg-aaaaaaaaaaaaaa!!"])
def test_bad_client_message_id_is_422(chat: Chat, bad_key):
    assert chat.send("x", key=bad_key).status_code == 422


@pytest.mark.parametrize(
    "field,value",
    [
        ("user_id", str(uuid.uuid4())),
        ("chat_id", "123"),
        ("effective_session_key", "=session:personal:1"),
        ("channel", "telegram"),
        ("device_id", str(uuid.uuid4())),
        ("source_ref", "app:x"),
    ],
)
def test_identity_fields_are_rejected_not_ignored(chat: Chat, field, value):
    r = chat.send("halo", **{field: value})
    assert r.status_code == 422 and r.json()["code"] == "invalid_request"
    assert chat.store.jobs == {}


@pytest.mark.parametrize(
    "mutate",
    [
        lambda b: b.pop("text"),
        lambda b: b.pop("type"),
        lambda b: b.pop("conversation_id"),
        lambda b: b.update(text=123),
        lambda b: b.update(type="image"),
        lambda b: b.update(type=None),
        lambda b: b.update(reply_to_message_id=5),
        lambda b: b.update(text="   \n\t "),
        lambda b: b.update(text="ada\x00nul"),
        lambda b: b.update(text="ada\x07bel"),
        lambda b: b.update(text="ada\rcr"),
    ],
)
def test_invalid_bodies_are_422(chat: Chat, mutate):
    key = chat.key()
    body = {"client_message_id": key, "conversation_id": "personal-default", "type": "text", "text": "x"}
    mutate(body)
    r = chat.c.post("/api/v1/messages", json=body, headers={**chat.h, "Idempotency-Key": key})
    assert r.status_code == 422
    assert "traceback" not in r.text.lower()


@pytest.mark.parametrize("raw", [b"{rusak", b"[]", b'"teks"', b"null", b""])
def test_malformed_json_is_422(chat: Chat, raw):
    r = chat.c.post(
        "/api/v1/messages",
        content=raw,
        headers={**chat.h, "Idempotency-Key": "msg-aaaaaaaaaaaaaaaa", "Content-Type": "application/json"},
    )
    assert r.status_code == 422


def test_text_length_limits(chat: Chat):
    assert chat.send("a" * 4000).status_code == 202
    too_long = chat.send("a" * 4001)
    assert too_long.status_code == 413
    assert_error_matches(too_long, "v1_error_413_payload_too_large.json")
    # Spasi di tepi tidak dihitung (trim).
    assert chat.send("  " + "b" * 4000 + "  ").status_code == 202


def test_body_over_16kb_is_413(chat: Chat):
    key = chat.key()
    r = chat.c.post(
        "/api/v1/messages",
        content=b"x" * (16 * 1024 + 1),
        headers={**chat.h, "Idempotency-Key": key, "Content-Type": "application/json"},
    )
    assert r.status_code == 413 and r.json()["code"] == "payload_too_large"


def test_text_is_trimmed_and_newline_tab_allowed(chat: Chat):
    r = chat.send("  baris satu\nbaris\tdua  ")
    assert r.status_code == 202
    user_msg = [m for m in chat.store.messages if m["role"] == "user"][0]
    assert user_msg["text"] == "baris satu\nbaris\tdua"


def test_other_conversation_is_404(chat: Chat):
    r = chat.send("halo", conversation_id="thread-lain")
    assert r.status_code == 404 and r.json()["code"] == "not_found"
    assert chat.store.jobs == {}


def test_reply_to_must_be_own_assistant_message(chat: Chat):
    first = chat.send("catat").json()
    chat.dispatch()
    confirmation = {
        "confirmation_id": "c-1",
        "summary": "s",
        "expires_at": "2026-12-04T03:10:00Z",
        "action_type": "x",
    }
    assistant_id = str(chat.finish(first["job_id"], status="awaiting_confirmation", confirmation=confirmation))
    # pesan user, acak, dan bukan-uuid ditolak sama seperti tidak ada
    for bad in (first["message_id"], str(uuid.uuid4()), "bukan-uuid"):
        r = chat.send("ya", reply_to_message_id=bad)
        assert r.status_code == 404 and r.json()["code"] == "not_found", bad
    # pesan asisten sendiri diterima
    r = chat.send("ya", reply_to_message_id=assistant_id)
    assert r.status_code == 202
    d = chat.store.claim_next_dispatch(chat.clock())
    assert str(d.reply_to_assistant_message_id) == assistant_id


def test_reply_to_other_users_assistant_message_is_404(chat: Chat):
    first = chat.send("catat").json()
    chat.dispatch()
    assistant_id = str(chat.finish(first["job_id"]))
    other = chat.other_user_headers()
    key = "msg-otheruser00000001"
    r = chat.c.post(
        "/api/v1/messages",
        headers={**other, "Idempotency-Key": key},
        json={
            "client_message_id": key,
            "conversation_id": "personal-default",
            "type": "text",
            "text": "ya",
            "reply_to_message_id": assistant_id,
        },
    )
    assert r.status_code == 404


def test_active_limit_is_429_with_retry_after_and_replay_still_works(chat: Chat):
    chat.send("satu", key="msg-aaaaaaaaaaaaaaaa")
    chat.send("dua", key="msg-bbbbbbbbbbbbbbbb")
    r = chat.send("tiga", key="msg-cccccccccccccccc")
    assert r.status_code == 429
    assert_error_matches(r, "v1_error_429_rate_limited.json")
    assert int(r.headers["retry-after"]) >= 1
    assert chat.send("satu", key="msg-aaaaaaaaaaaaaaaa").status_code == 202  # replay
    assert len(chat.store.jobs) == 2


def test_send_rate_limit_10_per_minute(chat: Chat):
    chat.send("x", key="msg-aaaaaaaaaaaaaaaa")
    for _ in range(9):
        assert chat.send("x", key="msg-aaaaaaaaaaaaaaaa").status_code == 202  # replay, tetap dihitung
    r = chat.send("x", key="msg-aaaaaaaaaaaaaaaa")
    assert r.status_code == 429 and r.json()["code"] == "rate_limited" and r.json()["retryable"] is True
    assert int(r.headers["retry-after"]) >= 1
    chat.clock.advance(seconds=61)
    assert chat.send("x", key="msg-aaaaaaaaaaaaaaaa").status_code == 202


def test_send_rate_limit_300_per_day(chat: Chat):
    chat.send("x", key="msg-aaaaaaaaaaaaaaaa")  # job nyata; sisanya replay
    chat.clock.advance(seconds=61)
    sent = 0
    while sent < 299:  # 1 kirim awal + 299 replay = 300 hit
        for _ in range(min(10, 299 - sent)):
            assert chat.send("x", key="msg-aaaaaaaaaaaaaaaa").status_code == 202
            sent += 1
        chat.clock.advance(seconds=61)
    r = chat.send("x", key="msg-aaaaaaaaaaaaaaaa")
    assert r.status_code == 429
    assert int(r.headers["retry-after"]) > 3600


def test_concurrent_posts_with_same_key_make_one_job(chat: Chat):
    key = "msg-concurrent000001"

    def go(_):
        return chat.send("balapan", key=key)

    with ThreadPoolExecutor(max_workers=5) as pool:
        results = list(pool.map(go, range(5)))
    assert all(r.status_code == 202 for r in results)
    assert len({r.json()["job_id"] for r in results}) == 1
    assert len({r.json()["message_id"] for r in results}) == 1
    assert len(chat.store.jobs) == 1


def test_store_down_is_503_server_error(chat: Chat):
    chat.store.down = True
    r = chat.send("halo")
    assert r.status_code == 503 and r.json()["code"] == "server_error"


# --- GET /jobs/{id} --------------------------------------------------------------


def test_job_states_match_fixtures(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    body = chat.job(job_id).json()
    assert_matches(body, "v1_job_queued.json")
    assert body["retry_after_ms"] == 800 and body["outcome_unknown"] is False
    chat.dispatch()
    body = chat.job(job_id).json()
    assert_matches(body, "v1_job_running.json")
    assert body["retry_after_ms"] == 2000
    chat.finish(job_id, source_status="ok", text="Balasan sintetis untuk uji.")
    body = chat.job(job_id).json()
    assert_matches(body, "v1_job_succeeded.json")
    assert body["result"]["text"] == "Balasan sintetis untuk uji."
    assert "retry_after_ms" not in body and "error" not in body and "confirmation" not in body
    uuid.UUID(body["result"]["assistant_message_id"])


def test_retry_after_ladder_800_2000_4000_and_capped(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    seen = [chat.job(job_id).json()["retry_after_ms"] for _ in range(6)]
    assert seen == [800, 2000, 4000, 4000, 4000, 4000]
    assert max(seen) <= 5000


def test_succeeded_with_null_and_unknown_source_status(chat: Chat):
    a = chat.send("a").json()["job_id"]
    chat.dispatch()
    chat.finish(a, source_status=None)
    assert_matches(chat.job(a).json(), "v1_job_succeeded_null_source.json")
    b = chat.send("b").json()["job_id"]
    chat.dispatch()
    chat.finish(b, source_status="dikarang-sendiri")
    assert chat.job(b).json()["result"]["source_status"] is None  # tidak pernah dikarang


def test_partial_job(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.dispatch()
    chat.finish(job_id, status="partial", source_status="partial", text="Sebagian data tersedia (sintetis).")
    assert_matches(chat.job(job_id).json(), "v1_job_partial.json")


def test_awaiting_confirmation_exposes_confirmation_id_only_in_job(chat: Chat):
    job_id = chat.send("Catat pengeluaran Contoh 10 ribu").json()["job_id"]
    chat.dispatch()
    chat.finish(
        job_id,
        status="awaiting_confirmation",
        text="Catat? Balas ya atau batal.",
        confirmation={
            "confirmation_id": "44444444-4444-4444-8444-444444444444",
            "summary": "Pengeluaran Contoh Rp10.000",
            "expires_at": "2026-12-07T10:30:00Z",
            "action_type": "cashflow_write",
        },
    )
    body = chat.job(job_id).json()
    assert_matches(body, "v1_job_awaiting_confirmation.json")
    assert body["confirmation"]["confirmation_id"] == "44444444-4444-4444-8444-444444444444"
    assert body["result"]["source_status"] is None


def test_failed_core_error_from_n8n(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.dispatch()
    chat.finish(job_id, status="failed", error_code="core_error", text="Maaf, terjadi kesalahan.")
    body = chat.job(job_id).json()
    expected = fixture("v1_job_failed_core_error.json")
    assert_matches(body, "v1_job_failed_core_error.json")
    for k in ("code", "safe_message", "retryable"):
        assert body["error"][k] == expected["error"][k]
    assert body["outcome_unknown"] is False
    assert "result" not in body


def test_unknown_error_code_from_n8n_is_mapped_to_core_error(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.dispatch()
    chat.finish(job_id, status="failed", error_code=None, text="x")
    body = chat.job(job_id).json()
    assert body["error"]["code"] == "core_error"


def test_failed_core_unavailable_and_timeout_from_gateway(chat: Chat):
    a = chat.send("a", key="msg-aaaaaaaaaaaaaaaa").json()["job_id"]
    b = chat.send("b", key="msg-bbbbbbbbbbbbbbbb").json()["job_id"]
    chat.dispatch()
    assert chat.store.mark_dispatch_failed(uuid.UUID(a), chat.clock())
    body = chat.job(a).json()
    assert_matches(body, "v1_job_failed_core_unavailable.json")
    expected = fixture("v1_job_failed_core_unavailable.json")["error"]
    assert {k: body["error"][k] for k in ("code", "safe_message", "retryable")} == {
        k: expected[k] for k in ("code", "safe_message", "retryable")
    }
    chat.dispatch()
    assert chat.store.n8n_claim(uuid.UUID(b), "exec-9")
    chat.clock.advance(seconds=181)
    chat.store.sweep(chat.clock())
    body = chat.job(b).json()
    assert_matches(body, "v1_job_failed_job_timeout.json")
    assert body["error"]["code"] == "job_timeout" and body["error"]["retryable"] is False
    assert body["error"]["safe_message"] == "Waktu pemrosesan habis."
    assert body["outcome_unknown"] is True


def test_job_error_correlation_id_is_the_submit_correlation_id(chat: Chat):
    r = chat.send("halo", headers={"X-Correlation-ID": "corr-00000000000000aa"})
    job_id = r.json()["job_id"]
    chat.dispatch()
    chat.store.mark_dispatch_failed(uuid.UUID(job_id), chat.clock())
    assert chat.job(job_id).json()["error"]["correlation_id"] == "corr-00000000000000aa"


def test_job_idor_returns_404_without_distinction(chat: Chat):
    job_id = chat.send("rahasia").json()["job_id"]
    other = chat.other_user_headers()
    mine = chat.c.get(f"/api/v1/jobs/{job_id}", headers=chat.h)
    theirs = chat.c.get(f"/api/v1/jobs/{job_id}", headers=other)
    random = chat.job(uuid.uuid4())
    garbage = chat.c.get("/api/v1/jobs/bukan-uuid", headers=chat.h)
    assert mine.status_code == 200
    for r in (theirs, random, garbage):
        assert r.status_code == 404 and r.json()["code"] == "not_found"
    assert theirs.json()["safe_message"] == random.json()["safe_message"]


# --- cancel ---------------------------------------------------------------------


def test_cancel_queued_is_cancelled_and_never_dispatched(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    r = chat.cancel(job_id)
    assert r.status_code == 200
    assert_matches(r.json(), "v1_cancel_cancelled.json")
    assert r.json()["status"] == "cancelled"
    assert chat.store.claim_next_dispatch(chat.clock()) is None
    body = chat.job(job_id).json()
    assert_matches(body, "v1_job_cancelled.json")
    assert body["error"]["code"] == "cancelled" and body["outcome_unknown"] is False


def test_cancel_running_requests_cancellation(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.dispatch()
    r = chat.cancel(job_id)
    assert_matches(r.json(), "v1_cancel_ok.json")
    assert r.json()["status"] == "cancel_requested"
    assert_matches(chat.job(job_id).json(), "v1_job_cancel_requested.json")
    # n8n sempat mengklaim sebelum cancel dan menjawab: sweeper menutup dengan outcome_unknown.
    jid = uuid.UUID(job_id)
    chat.store._replace(chat.store.jobs[jid], n8n_execution_id="exec-1")
    chat.store.n8n_write_result(jid, chat.clock())
    chat.store.sweep(chat.clock())
    body = chat.job(job_id).json()
    assert_matches(body, "v1_job_cancelled_outcome_unknown.json")
    assert body["status"] == "cancelled" and body["outcome_unknown"] is True


def test_cancel_final_job_is_idempotent(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    chat.dispatch()
    chat.finish(job_id)
    for _ in range(2):
        r = chat.cancel(job_id)
        assert r.status_code == 200 and r.json()["status"] == "succeeded"


def test_cancel_idor_and_garbage_ids_are_404(chat: Chat):
    job_id = chat.send("halo").json()["job_id"]
    other = chat.other_user_headers()
    assert chat.c.post(f"/api/v1/jobs/{job_id}/cancel", headers=other).status_code == 404
    assert chat.cancel(uuid.uuid4()).status_code == 404
    assert chat.c.post("/api/v1/jobs/xyz/cancel", headers=chat.h).status_code == 404
    assert chat.job(job_id).json()["status"] == "queued"


# --- GET riwayat -----------------------------------------------------------------


def test_history_empty_matches_fixture(chat: Chat):
    r = chat.history()
    assert r.status_code == 200
    assert r.json() == {"api_contract_version": "v1", "items": [], "next_cursor": None}
    assert_matches(r.json(), "v1_history_empty.json")


def _conversation(chat: Chat):
    a = chat.send("Halo", key="msg-aaaaaaaaaaaaaaaa").json()["job_id"]
    chat.dispatch()
    chat.finish(a, text="Halo, ini balasan sintetis.")
    b = chat.send("Catat pengeluaran Contoh 10 ribu", key="msg-bbbbbbbbbbbbbbbb").json()["job_id"]
    chat.dispatch()
    chat.finish(
        b,
        status="awaiting_confirmation",
        text="Catat pengeluaran Contoh 10 ribu? Balas ya atau batal.",
        confirmation={
            "confirmation_id": "c-rahasia",
            "summary": "Pengeluaran Contoh Rp10.000",
            "expires_at": "2026-12-07T10:30:00Z",
            "action_type": "cashflow_write",
        },
    )


def test_history_pages_match_fixtures_and_hide_confirmation_id(chat: Chat):
    _conversation(chat)
    p1 = chat.history("?limit=2").json()
    assert_matches(p1, "v1_history_page1.json")
    assert [i["role"] for i in p1["items"]] == ["assistant", "user"]
    assert p1["items"][0]["confirmation"] == {
        "summary": "Pengeluaran Contoh Rp10.000",
        "expires_at": "2026-12-07T10:30:00Z",
        "action_type": "cashflow_write",
    }
    assert p1["items"][1]["confirmation"] is None
    assert isinstance(p1["next_cursor"], str)
    assert "c-rahasia" not in json.dumps(p1)
    p2 = chat.history("?limit=2&before=" + p1["next_cursor"]).json()
    assert_matches(p2, "v1_history_page2.json")
    assert p2["next_cursor"] is None
    assert [i["text"] for i in p2["items"]] == ["Halo, ini balasan sintetis.", "Halo"]


def test_history_default_limit_and_bounds(chat: Chat):
    for i in range(35):
        job_id = chat.send(f"p{i}").json()["job_id"]
        chat.dispatch()
        chat.finish(job_id)
        chat.clock.advance(seconds=7)
    body = chat.history().json()
    assert len(body["items"]) == 30 and body["next_cursor"]
    assert len(chat.history("?limit=50").json()["items"]) == 50
    assert len(chat.history("?limit=1").json()["items"]) == 1
    bad_queries = ("?limit=0", "?limit=51", "?limit=abc", "?limit=-1", "?limit=", "?before=%25%25", "?before=Zm9v", "?foo=1")
    for bad in bad_queries:
        r = chat.history(bad)
        assert r.status_code == 422 and r.json()["code"] == "invalid_request", bad


def test_history_walks_every_message_exactly_once_newest_first(chat: Chat):
    for i in range(7):
        job_id = chat.send(f"p{i}").json()["job_id"]
        chat.dispatch()
        chat.finish(job_id, text=f"a{i}")
        chat.clock.advance(seconds=7)
    seen, cursor = [], None
    while True:
        r = chat.history("?limit=4" + (f"&before={cursor}" if cursor else "")).json()
        seen += [i["text"] for i in r["items"]]
        cursor = r["next_cursor"]
        if cursor is None:
            break
    expected = []
    for i in range(6, -1, -1):
        expected += [f"a{i}", f"p{i}"]
    assert seen == expected


def test_history_other_conversation_is_404_and_users_are_isolated(chat: Chat):
    chat.send("rahasia")
    r = chat.c.get("/api/v1/conversations/thread-lain/messages", headers=chat.h)
    assert r.status_code == 404
    other = chat.other_user_headers()
    assert chat.c.get(CONV_URL, headers=other).json()["items"] == []


def test_history_never_contains_internal_markers(chat: Chat):
    _conversation(chat)
    raw = json.dumps(chat.history("?limit=50").json())
    for marker in ("[Konteks balasan]", "[Konfirmasi tertunda]", "session:personal", "chat_id"):
        assert marker not in raw


# --- audit dan log -----------------------------------------------------------------


def test_audit_events_have_no_content(chat: Chat):
    r = chat.send("TEKS-RAHASIA-UJI-123").json()
    chat.cancel(r["job_id"])
    chat.cancel(r["job_id"])  # idempoten: tidak ada audit kedua
    events = [row for row in chat.store.audit_rows if row["event"] in ("message_submit", "job_cancel")]
    assert [e["event"] for e in events] == ["message_submit", "job_cancel"]
    assert all(e["outcome"] == "ok" and e["device_id"] == chat.device_id for e in events)
    assert "TEKS-RAHASIA-UJI-123" not in json.dumps(chat.store.audit_rows, default=str)


def test_request_log_has_job_id_but_no_text_or_token(chat: Chat, capsys):
    r = chat.send("TEKS-RAHASIA-UJI-123").json()
    chat.job(r["job_id"])
    out = capsys.readouterr().out
    assert "TEKS-RAHASIA-UJI-123" not in out
    assert chat.token not in out and "Bearer" not in out
    lines = [json.loads(line) for line in out.splitlines() if line.startswith("{")]
    post = [x for x in lines if x.get("method") == "POST" and x.get("route") == "/api/v1/messages"][0]
    assert post["job_id"] == r["job_id"] and post["device_id"] == str(chat.device_id)
    expected_keys = {"at", "method", "route", "status", "duration_ms", "correlation_id", "device_id", "job_id"}
    assert set(post) >= expected_keys


def test_incomplete_chat_config_logs_warning_without_values(capsys):
    cfg = chat_settings(n8n_token="pendek-rahasia")
    with TestClient(create_app(store=Chat().store, settings=cfg)):
        pass
    out = capsys.readouterr().out
    assert "chat_config_incomplete" in out and "pendek-rahasia" not in out
