"""Uji endpoint Finance baca-saja gateway-v0.4 (Fase 2): kontrak terhadap fixture
`v1_finance_*.json`, kursor, kill switch, header privasi, rate limit, dan log
bebas angka. n8n palsu = MockTransport (fake_read.py)."""

from __future__ import annotations

import json

import pytest
from fastapi.testclient import TestClient

from conftest import N8N_HMAC_SECRET, N8N_TOKEN, TEST_PEPPER, Env, bearer
from fake_read import (
    MARK_AMOUNT, MARK_MESSAGE, MARK_NAME, MARK_REF, READ_URL, FakeRead, fixture, money, n8n_body, tx_item,
)
from gateway import reads
from gateway.app import create_app
from gateway.auth import Settings
from test_chat_api import assert_error_matches, assert_matches

SUMMARY = "/api/v1/finance/summary"
TXS = "/api/v1/finance/transactions"
PORTFOLIO = "/api/v1/finance/portfolio"
ALL_GET = [SUMMARY, TXS, TXS + "/tx-0001", PORTFOLIO]


def fin_settings(**overrides) -> Settings:
    base = dict(
        db_url="postgresql://fake",
        token_pepper=TEST_PEPPER,
        n8n_token=N8N_TOKEN,
        n8n_hmac_secret=N8N_HMAC_SECRET,
        finance_read_enabled=True,
        n8n_read_url=READ_URL,
    )
    base.update(overrides)
    return Settings(**base)


class Fin:
    def __init__(self, settings: Settings | None = None, fake: FakeRead | None = None):
        self.fake = fake or FakeRead()
        self.settings = settings or fin_settings()
        self.env = Env(settings=self.settings)
        self.env.app = create_app(
            store=self.env.store, settings=self.settings, clock=self.env.clock,
            read_transport=self.fake.transport(),
        )
        self.env.client = TestClient(self.env.app, client=("127.0.0.1", 50000))
        self.c = self.env.client
        self.clock = self.env.clock
        self.h = bearer(self.env.enrolled_token())

    def get(self, url, headers=None, **kw):
        return self.c.get(url, headers={**self.h, **(headers or {})}, **kw)


@pytest.fixture
def fin() -> Fin:
    return Fin()


# --- Kill switch dan capabilities -------------------------------------------


def test_disabled_by_default_returns_feature_disabled_on_every_endpoint():
    f = Fin(settings=Settings(db_url="postgresql://fake", token_pepper=TEST_PEPPER))
    for url in ALL_GET:
        r = f.get(url)
        assert r.status_code == 503, url
        assert_error_matches(r, "v1_finance_error_503_feature_disabled.json")
    assert f.fake.calls == []
    assert f.get("/api/v1/me").json()["capabilities"]["finance_read"] is False


@pytest.mark.parametrize(
    "overrides",
    [
        {"n8n_token": "pendek"},
        {"n8n_hmac_secret": ""},
        {"n8n_read_url": ""},
        {"finance_read_enabled": False},
    ],
)
def test_incomplete_config_stays_off_not_open(overrides):
    f = Fin(settings=fin_settings(**overrides))
    assert f.get(SUMMARY).status_code == 503
    assert f.get(SUMMARY).json()["code"] == "feature_disabled"
    assert f.get("/api/v1/me").json()["capabilities"]["finance_read"] is False
    assert f.fake.calls == []


def test_me_reports_finance_read_true_when_ready(fin: Fin):
    caps = fin.get("/api/v1/me").json()["capabilities"]
    assert caps["finance_read"] is True
    assert caps["text_chat"] is False  # chat tidak ikut menyala


def test_finance_off_leaves_chat_capability_alone():
    f = Fin(settings=fin_settings(chat_enabled=True, finance_read_enabled=False))
    caps = f.get("/api/v1/me").json()["capabilities"]
    assert caps["text_chat"] is True and caps["finance_read"] is False


def test_finance_on_does_not_enable_chat_or_uploads(fin: Fin):
    caps = fin.get("/api/v1/me").json()["capabilities"]
    assert (caps["text_chat"], caps["attachments"], caps["voice_notes"]) == (False, False, False)


def test_from_env_reads_finance_settings(monkeypatch):
    for k, v in {
        "GATEWAY_DB_URL": "postgresql://x", "GATEWAY_TOKEN_PEPPER": "p" * 40,
        "GATEWAY_FINANCE_READ_ENABLED": "1", "GATEWAY_N8N_READ_URL": "http://n8n/hook",
        "GATEWAY_READ_TIMEOUT_S": "9", "GATEWAY_READ_CACHE_TTL_S": "0",
        "GATEWAY_READ_RATE_PER_MIN": "12", "GATEWAY_READ_MAX_CONCURRENCY": "3",
        "GATEWAY_READ_MAX_CONCURRENCY_PER_DEVICE": "1",
    }.items():
        monkeypatch.setenv(k, v)
    s = Settings.from_env()
    assert (s.finance_read_enabled, s.n8n_read_url, s.read_timeout_s, s.read_cache_ttl_s) == (True, "http://n8n/hook", 9, 0)
    assert (s.read_rate_per_min, s.read_max_concurrency, s.read_max_per_device) == (12, 3, 1)
    monkeypatch.setenv("GATEWAY_READ_TIMEOUT_S", "99")  # di luar rentang -> bawaan
    monkeypatch.delenv("GATEWAY_FINANCE_READ_ENABLED")
    s = Settings.from_env()
    assert (s.read_timeout_s, s.finance_read_enabled) == (5, False)


# --- Auth --------------------------------------------------------------------


@pytest.mark.parametrize("url", ALL_GET)
def test_requires_device_token(fin: Fin, url):
    assert fin.c.get(url).status_code == 401
    assert fin.c.get(url, headers=bearer("hyr_" + "x" * 43)).status_code == 401
    assert fin.fake.calls == []


def test_cache_hit_still_requires_valid_token(fin: Fin):
    assert fin.get(SUMMARY).status_code == 200
    assert fin.c.get(SUMMARY, headers=bearer("hyr_" + "x" * 43)).status_code == 401
    assert fin.c.get(SUMMARY).status_code == 401
    assert len(fin.fake.calls) == 1


# --- Bentuk jawaban ----------------------------------------------------------


def test_summary_ok_matches_fixture_and_forwards_envelope_as_is(fin: Fin):
    r = fin.get(SUMMARY)
    assert r.status_code == 200
    assert_matches(r.json(), "v1_finance_summary_ok.json")
    body = r.json()
    assert body.pop("api_contract_version") == "v1"
    assert body == n8n_body("v1_finance_summary_ok.json")  # payload tidak disentuh
    assert fin.fake.calls[0]["op"] == "finance.summary"
    assert fin.fake.calls[0]["params"] == {"period": "this_month"}  # bawaan


def test_summary_last_month_is_forwarded(fin: Fin):
    fin.get(SUMMARY + "?period=last_month")
    assert fin.fake.calls[0]["params"] == {"period": "last_month"}


@pytest.mark.parametrize("url", [SUMMARY, TXS])
@pytest.mark.parametrize("query", ["?period=this_week", "?period=", "?period=THIS_MONTH", "?period=2026-12"])
def test_invalid_period_is_422(fin: Fin, url, query):
    r = fin.get(url + query)
    assert r.status_code == 422 and r.json()["code"] == "invalid_period"
    assert fin.fake.calls == []


def test_portfolio_partial_matches_fixture(fin: Fin):
    r = fin.get(PORTFOLIO)
    assert r.status_code == 200
    assert_matches(r.json(), "v1_finance_portfolio_partial.json")
    body = r.json()
    assert body["status"] == "partial" and body["payload"]["coverage"] == {"total_positions": 3, "valued_positions": 2}
    assert body["payload"]["crypto"][0]["price_usd"] is None  # null tetap null, bukan 0
    assert fin.fake.calls[0]["params"] == {}


def test_transactions_empty_matches_fixture(fin: Fin):
    fin.fake.total = 0
    r = fin.get(TXS)
    assert r.status_code == 200
    assert_matches(r.json(), "v1_finance_transactions_empty.json")
    assert r.json()["status"] == "empty" and r.json()["payload"]["items"] == []


def test_core_error_maps_to_503_with_safe_message(fin: Fin):
    err = n8n_body("v1_finance_summary_ok.json")
    err.update(status="error", payload=None, safe_error={"code": "sheet", "message": "Sheet belum bisa dibaca."})
    fin.fake.status_map["finance.summary"] = (200, err)
    r = fin.get(SUMMARY)
    assert r.status_code == 503
    body = r.json()
    assert body["code"] == "read_unavailable" and body["safe_message"] == "Sheet belum bisa dibaca."
    assert body["retryable"] is True
    fin.fake.status_map.clear()
    fin.fake.status_map["finance.summary"] = (500, {})
    assert_error_matches(fin.get(SUMMARY, headers={"Cache-Control": "no-cache"}), "v1_finance_error_503_read_unavailable.json")


@pytest.mark.parametrize(
    "mutate",
    [
        lambda e: e.update(schema_version="finance.summary/2"),
        lambda e: e["payload"].update(income={"amount": 1000, "currency": "IDR", "scale": 0}),
        lambda e: e.pop("revision"),
    ],
)
def test_invalid_envelope_is_503_read_unavailable(fin: Fin, mutate):
    env = n8n_body("v1_finance_summary_ok.json")
    mutate(env)
    fin.fake.status_map["finance.summary"] = (200, env)
    r = fin.get(SUMMARY)
    assert r.status_code == 503 and r.json()["code"] == "read_unavailable"
    assert "payload" not in r.text and "7391846520" not in r.text  # isi tidak bocor di error


@pytest.mark.parametrize("status", [401, 403])
def test_n8n_auth_rejection_is_503_not_401_and_logged_as_upstream_auth(fin: Fin, status, capsys):
    """Bearer salah = 403, HMAC salah = 401 di n8n: salah konfigurasi gateway.
    App tidak boleh menerima 401 (akan logout), dan token perangkat tetap sah."""
    fin.fake.status_map["finance.summary"] = (status, {"message": "Forbidden"})
    capsys.readouterr()
    r = fin.get(SUMMARY)
    assert r.status_code == 503 and r.json()["code"] == "read_unavailable"
    assert "Forbidden" not in r.text
    logged = [json.loads(x) for x in capsys.readouterr().out.splitlines() if "finance_read" in x]
    assert [x["outcome"] for x in logged] == ["upstream_auth"]
    assert fin.get("/api/v1/me").status_code == 200  # sesi perangkat tidak terpengaruh


def test_timeout_is_504_read_timeout():
    f = Fin(settings=fin_settings(read_timeout_s=0.05))
    f.fake.delay = 1.0
    r = f.get(SUMMARY)
    assert r.status_code == 504
    assert (r.json()["code"], r.json()["retryable"]) == ("read_timeout", True)


# --- Transaksi: halaman, kursor, detail --------------------------------------


def test_transactions_paging_with_cursor(fin: Fin):
    first = fin.get(TXS + "?limit=2").json()
    assert_matches(first, "v1_finance_transactions_page.json")
    assert [i["ref"] for i in first["payload"]["items"]] == ["tx-0001", "tx-0002"]
    assert "next_offset" not in first["payload"]
    assert fin.fake.calls[0]["params"] == {"period": "this_month", "offset": 0, "limit": 2}

    second = fin.get(TXS + "?limit=2&cursor=" + first["payload"]["next_cursor"]).json()
    assert [i["ref"] for i in second["payload"]["items"]] == ["tx-0003", "tx-0004"]
    assert fin.fake.calls[1]["params"]["offset"] == 2

    last = fin.get(TXS + "?limit=2&cursor=" + second["payload"]["next_cursor"]).json()
    assert [i["ref"] for i in last["payload"]["items"]] == ["tx-0005"]
    assert last["payload"]["next_cursor"] is None
    assert fin.fake.calls[2]["params"]["offset"] == 4


def test_transactions_default_limit_is_30(fin: Fin):
    fin.get(TXS)
    assert fin.fake.calls[0]["params"]["limit"] == 30


@pytest.mark.parametrize("limit", ["0", "101", "-1", "abc", "", "2.5", "１０"])
def test_transactions_limit_out_of_range_is_422(fin: Fin, limit):
    r = fin.get(TXS + "?limit=" + limit)
    assert r.status_code == 422 and r.json()["code"] == "invalid_request"
    assert fin.fake.calls == []


@pytest.mark.parametrize("limit", ["1", "100"])
def test_transactions_limit_bounds_are_accepted(fin: Fin, limit):
    assert fin.get(TXS + "?limit=" + limit).status_code == 200


@pytest.mark.parametrize("cursor", ["!!!", "abc", "e30", "a" * 600])
def test_transactions_bad_cursor_is_422(fin: Fin, cursor):
    r = fin.get(TXS + "?cursor=" + cursor)
    assert r.status_code == 422 and r.json()["code"] == "invalid_request"
    assert fin.fake.calls == []


def test_stale_cursor_is_409_when_revision_changed(fin: Fin):
    first = fin.get(TXS + "?limit=2").json()
    fin.fake.tx_revision = "rev-tx-0002"  # owner mencatat transaksi di antara halaman
    r = fin.get(TXS + "?limit=2&cursor=" + first["payload"]["next_cursor"])
    assert r.status_code == 409
    assert_error_matches(r, "v1_finance_error_409_stale_cursor.json")
    # Muat ulang dari awal berhasil dengan revision baru.
    again = fin.get(TXS + "?limit=2", headers={"Cache-Control": "no-cache"}).json()
    assert reads.decode_cursor(again["payload"]["next_cursor"])[0] == "rev-tx-0002"


def test_transaction_detail_ok_and_not_found(fin: Fin):
    r = fin.get(TXS + "/tx-0003")
    assert r.status_code == 200
    assert_matches(r.json(), "v1_finance_transaction_ok.json")
    assert r.json()["payload"]["ref"] == "tx-0003"
    assert fin.fake.calls[0]["params"] == {"ref": "tx-0003"}
    missing = fin.get(TXS + "/tx-9999")
    assert missing.status_code == 404 and missing.json()["code"] == "not_found"


def test_transaction_detail_empty_status_is_404(fin: Fin):
    env = n8n_body("v1_finance_transaction_ok.json")
    env.update(status="empty", payload=None)
    fin.fake.status_map["finance.transaction"] = (200, env)
    assert fin.get(TXS + "/tx-0001").status_code == 404


@pytest.mark.parametrize("ref", ["a%20b", "x" * 65, "a%2Fb", "..%2F..", "a.b", "%3Cscript%3E"])
def test_transaction_ref_with_odd_shape_is_404_without_calling_n8n(fin: Fin, ref):
    assert fin.get(TXS + "/" + ref).status_code == 404
    assert fin.fake.calls == []


# --- Cache, bypass, rate limit ----------------------------------------------


def test_second_request_is_served_from_cache(fin: Fin):
    first, second = fin.get(SUMMARY).json(), fin.get(SUMMARY).json()
    assert first == second and len(fin.fake.calls) == 1
    fin.clock.advance(seconds=301)
    fin.get(SUMMARY)
    assert len(fin.fake.calls) == 2


def test_no_cache_header_bypasses_cache(fin: Fin):
    fin.get(SUMMARY)
    fin.get(SUMMARY, headers={"Cache-Control": "no-cache"})
    fin.get(SUMMARY, headers={"Cache-Control": "max-age=0, No-Cache"})
    assert len(fin.fake.calls) == 3
    fin.get(SUMMARY, headers={"Cache-Control": "max-age=60"})  # bukan no-cache: tetap hit
    assert len(fin.fake.calls) == 3


def test_cache_is_per_device(fin: Fin):
    other = bearer(fin.env.enroll(fin.env.pair()).json()["access_token"])
    fin.get(SUMMARY)
    assert fin.c.get(SUMMARY, headers=other).status_code == 200
    assert len(fin.fake.calls) == 2  # perangkat lain tidak memakai entri ini


def test_failed_bypass_keeps_old_entry(fin: Fin):
    first = fin.get(SUMMARY).json()
    fin.fake.status_map["finance.summary"] = (500, {})
    assert fin.get(SUMMARY, headers={"Cache-Control": "no-cache"}).status_code == 503
    fin.fake.status_map.clear()
    again = fin.get(SUMMARY)
    assert again.json() == first and len(fin.fake.calls) == 2  # hit: tidak ada panggilan ketiga


def test_read_rate_limit_counts_hits_and_bypass_but_leaves_cache(fin: Fin):
    fin.get(SUMMARY)
    for _ in range(29):
        assert fin.get(SUMMARY).status_code == 200  # hit cache tetap dihitung
    r = fin.get(SUMMARY, headers={"Cache-Control": "no-cache"})
    assert r.status_code == 429 and r.json()["code"] == "rate_limited"
    assert int(r.headers["retry-after"]) >= 1
    assert len(fin.fake.calls) == 1  # bypass yang kena rate limit tidak memanggil n8n
    fin.clock.advance(seconds=61)
    assert fin.get(SUMMARY).status_code == 200


def test_read_rate_limit_is_configurable_and_per_device():
    f = Fin(settings=fin_settings(read_rate_per_min=2))
    other = bearer(f.env.enroll(f.env.pair()).json()["access_token"])
    assert [f.get(SUMMARY).status_code for _ in range(3)] == [200, 200, 429]
    assert f.c.get(SUMMARY, headers=other).status_code == 200


# --- Header privasi ----------------------------------------------------------


def assert_private(r):
    assert r.headers["cache-control"] == "no-store", r.status_code
    assert r.headers["pragma"] == "no-cache", r.status_code


def test_privacy_headers_on_success_and_every_error_path(fin: Fin):
    responses = [fin.get(u) for u in ALL_GET]  # 200
    responses.append(fin.c.get(SUMMARY))  # 401
    responses.append(fin.get(SUMMARY + "?period=x"))  # 422
    responses.append(fin.get(TXS + "?limit=0"))  # 422
    responses.append(fin.get(TXS + "/tx-9999"))  # 404 dari n8n
    responses.append(fin.get(TXS + "/a%20b"))  # 404 lokal
    responses.append(fin.get("/api/v1/finance/tidak-ada"))  # 404 router
    responses.append(fin.c.post(SUMMARY, headers=fin.h))  # 405 -> 404
    fin.fake.status_map["finance.portfolio"] = (500, {})
    responses.append(fin.get(PORTFOLIO, headers={"Cache-Control": "no-cache"}))  # 503
    first = fin.get(TXS + "?limit=2").json()
    fin.fake.tx_revision = "baru"
    responses.append(fin.get(TXS + "?limit=2&cursor=" + first["payload"]["next_cursor"], headers={"Cache-Control": "no-cache"}))  # 409
    codes = {r.status_code for r in responses}
    assert {200, 401, 404, 409, 422, 503} <= codes
    for r in responses:
        assert_private(r)


def test_privacy_headers_on_504_429_and_disabled():
    f = Fin(settings=fin_settings(read_timeout_s=0.05, read_rate_per_min=1))
    f.fake.delay = 1.0
    assert_private(f.get(SUMMARY))  # 504
    assert_private(f.get(SUMMARY))  # 429
    d = Fin(settings=Settings(db_url="postgresql://fake", token_pepper=TEST_PEPPER))
    assert_private(d.get(SUMMARY))  # 503 feature_disabled


def test_non_finance_responses_keep_their_headers(fin: Fin):
    r = fin.get("/api/v1/me")
    assert r.headers["cache-control"] == "no-store" and "pragma" not in r.headers


# --- Log bebas angka ---------------------------------------------------------


def marked_envelope(op: str, params: dict) -> dict | None:
    """Jawaban n8n berisi penanda unik di setiap tempat yang bisa bocor ke log."""
    f = FakeRead()
    env = f.envelope(op, params)
    if env is None:
        return None
    text = json.dumps(env)
    text = text.replace("7391846520", MARK_AMOUNT).replace("DEMO-Gaji", MARK_NAME)
    env = json.loads(text)
    if op == "finance.transactions":
        env["payload"]["items"] = [
            {**tx_item(1, MARK_REF), "category": MARK_NAME, "amount": money(MARK_AMOUNT)},
            tx_item(2),
        ]
        env["payload"]["next_offset"] = 2
    if op == "finance.transaction":
        env["payload"] = {**tx_item(1, MARK_REF), "amount": money(MARK_AMOUNT), "category": MARK_NAME}
    if op == "finance.summary":
        env["payload"]["income"] = money(MARK_AMOUNT)
    return env


def test_logs_never_contain_amounts_refs_names_or_messages(capsys):
    f = Fin(settings=fin_settings(read_timeout_s=0.2))
    f.fake.override = lambda body: marked_envelope(body["op"], body["params"])
    capsys.readouterr()  # buang log enroll

    nocache = {"Cache-Control": "no-cache"}
    results = []
    # sukses: miss, hit, bypass untuk semua op, termasuk ref berpenanda di path
    for _ in range(2):
        results += [f.get(SUMMARY), f.get(PORTFOLIO), f.get(TXS + "?limit=2")]
    results += [f.get(SUMMARY, headers=nocache), f.get(TXS + "/" + MARK_REF), f.get(TXS + "/" + MARK_REF, headers=nocache)]
    page = f.get(TXS + "?limit=2").json()
    # 409 stale_cursor
    f.fake.tx_revision = "rev-tx-baru"
    f.fake.override = lambda body: {**marked_envelope(body["op"], body["params"]), "revision": "rev-tx-baru"}
    results.append(f.get(TXS + "?limit=2&cursor=" + page["payload"]["next_cursor"], headers=nocache))
    # error dari core membawa pesan berpenanda
    err = n8n_body("v1_finance_summary_ok.json")
    err.update(status="error", payload=None, safe_error={"code": "x", "message": MARK_MESSAGE})
    f.fake.override = lambda body: err
    results.append(f.get(SUMMARY, headers=nocache))
    # amplop rusak yang membawa angka penanda
    bad = marked_envelope("finance.summary", {})
    bad["payload"]["income"] = {"amount": MARK_AMOUNT, "currency": "XXX", "scale": 0}
    f.fake.override = lambda body: bad
    results.append(f.get(SUMMARY, headers=nocache))
    # 404 dari n8n, 500, badan bukan JSON, timeout
    f.fake.override = lambda body: __import__("httpx").Response(404, json={"ref": MARK_REF})
    results.append(f.get(TXS + "/" + MARK_REF, headers=nocache))
    f.fake.override = lambda body: __import__("httpx").Response(500, text=MARK_AMOUNT)
    results.append(f.get(PORTFOLIO, headers=nocache))
    f.fake.override = lambda body: __import__("httpx").Response(200, text="bukan json " + MARK_AMOUNT)
    results.append(f.get(PORTFOLIO, headers=nocache))
    f.fake.override = lambda body: __import__("httpx").Response(403, text=MARK_AMOUNT)
    results.append(f.get(PORTFOLIO, headers=nocache))
    f.fake.override = None
    f.fake.delay = 1.0
    results.append(f.get(PORTFOLIO, headers=nocache))
    # 422, 401, 429
    results += [f.get(SUMMARY + "?period=" + MARK_AMOUNT), f.c.get(TXS + "/" + MARK_REF)]

    assert {r.status_code for r in results} >= {200, 401, 404, 409, 422, 503, 504}
    out = capsys.readouterr().out
    for marker in (MARK_AMOUNT, MARK_REF, MARK_NAME, MARK_MESSAGE, "DEMO-", N8N_TOKEN, N8N_HMAC_SECRET, "hyera-app-read", "n8n.test"):
        assert marker not in out, marker
    # Pastikan uji ini tidak kosong: log finance_read dan route bertemplat ada.
    lines = [json.loads(line) for line in out.splitlines() if line.startswith("{")]
    reads_log = [x for x in lines if x.get("event") == "finance_read"]
    assert {x["outcome"] for x in reads_log} >= {"ok", "stale_cursor", "core_error", "envelope_invalid", "not_found", "upstream_error", "upstream_auth", "timeout"}
    assert {x["cache"] for x in reads_log if x["cache"]} == {"miss", "hit", "bypass"}
    assert all(set(x) == {"at", "event", "op", "outcome", "cache", "duration_ms", "request_id"} for x in reads_log)
    routes = {x["route"] for x in lines if "route" in x}
    assert "/api/v1/finance/transactions/{ref}" in routes
    assert not any(MARK_REF in r for r in routes)


def test_log_route_template_applies_only_to_finance_transactions():
    from gateway.app import log_route

    assert log_route("/api/v1/finance/transactions/abc") == "/api/v1/finance/transactions/{ref}"
    assert log_route("/api/v1/finance/transactions") == "/api/v1/finance/transactions"
    assert log_route("/api/v1/jobs/xyz") == "/api/v1/jobs/xyz"
    assert log_route(None) is None
