"""Uji unit pembacaan Finance (gateway-v0.4, Fase 1): klien, validator amplop,
kursor, cache TTL, single-flight, dan batas konkurensi. n8n palsu = MockTransport."""

from __future__ import annotations

import asyncio
import copy
import json

import httpx
import pytest

from conftest import N8N_HMAC_SECRET, N8N_TOKEN, FakeClock
from fake_read import READ_URL, FakeRead, n8n_body
from gateway import reads
from gateway.reads import ReadClient, ReadError, ReadService

SUMMARY = {"period": "this_month"}
TX = {"period": "this_month", "offset": 0, "limit": 2}


def run(coro):
    return asyncio.run(coro)


def make(fake: FakeRead, clock=None, ttl=300, total=4, per=2, timeout=2.0, entries=64):
    clock = clock or FakeClock()
    client = ReadClient(READ_URL, N8N_TOKEN, N8N_HMAC_SECRET, clock, timeout, transport=fake.transport())
    return ReadService(client, clock, ttl, total, per, entries), clock


# --- Klien -------------------------------------------------------------------


def test_client_signs_request_like_dispatch():
    fake = FakeRead()
    service, _ = make(fake)
    run(service.fetch("dev-1", "finance.summary", SUMMARY))
    assert fake.bad_auth == 0  # Bearer + X-Hyera-Timestamp + HMAC lolos pemeriksaan n8n palsu
    call = fake.calls[0]
    assert set(call) == {"op", "params", "request_id"}
    assert call["op"] == "finance.summary" and call["params"] == SUMMARY
    assert len(call["request_id"]) == 36


@pytest.mark.parametrize(
    "response,kind",
    [
        (httpx.Response(404, json={}), "not_found"),
        (httpx.Response(500, json={}), "unavailable"),
        (httpx.Response(401, json={}), "unauthorized"),
        (httpx.Response(403, json={}), "unauthorized"),
        (httpx.Response(302, headers={"location": "http://evil.test/"}), "unavailable"),
        (httpx.Response(200, content=b"bukan json"), "invalid"),
        (httpx.Response(200, content=b"x" * (reads.MAX_RESPONSE_BYTES + 1)), "invalid"),
    ],
)
def test_client_maps_transport_results(response, kind):
    client = ReadClient(
        READ_URL, N8N_TOKEN, N8N_HMAC_SECRET, FakeClock(), 2.0,
        transport=httpx.MockTransport(lambda request: response),
    )
    assert run(client.call("finance.summary", SUMMARY, "rid")).kind == kind


def test_client_timeout_is_total_and_never_raises():
    fake = FakeRead()
    fake.delay = 1.0
    client = ReadClient(READ_URL, N8N_TOKEN, N8N_HMAC_SECRET, FakeClock(), 0.05, transport=fake.transport())
    assert run(client.call("finance.summary", SUMMARY, "rid")).kind == "timeout"


def test_client_connection_error_is_unavailable():
    def boom(request):
        raise httpx.ConnectError("tidak tersambung")

    client = ReadClient(READ_URL, N8N_TOKEN, N8N_HMAC_SECRET, FakeClock(), 2.0, transport=httpx.MockTransport(boom))
    assert run(client.call("finance.summary", SUMMARY, "rid")).kind == "unavailable"


# --- Validator amplop --------------------------------------------------------


def good(op="finance.summary", fixture="v1_finance_summary_ok.json"):
    return n8n_body(fixture), op


def test_validator_accepts_valid_envelopes_and_forwards_object_unchanged():
    for fx, op in [
        ("v1_finance_summary_ok.json", "finance.summary"),
        ("v1_finance_portfolio_partial.json", "finance.portfolio"),
        ("v1_finance_transaction_ok.json", "finance.transaction"),
    ]:
        raw = n8n_body(fx)
        before = copy.deepcopy(raw)
        assert reads.validate_envelope(raw, op) is raw
        assert raw == before


@pytest.mark.parametrize(
    "field",
    ["schema_version", "generated_at", "source_as_of", "freshness", "status",
     "partial_reasons", "safe_error", "revision", "payload"],
)
def test_validator_requires_every_envelope_field(field):
    raw, op = good()
    del raw[field]
    with pytest.raises(reads.EnvelopeInvalid):
        reads.validate_envelope(raw, op)


@pytest.mark.parametrize(
    "mutate",
    [
        lambda e: e.update(status="done"),
        lambda e: e.update(freshness="old"),
        lambda e: e.update(schema_version="finance.summary/2"),  # major tidak dikenal
        lambda e: e.update(schema_version="finance.portfolio/1"),  # bukan op ini
        lambda e: e.update(schema_version="summary"),
        lambda e: e.update(generated_at="kemarin"),
        lambda e: e.update(generated_at="2026-12-19T10:00:00"),  # tanpa zona waktu
        lambda e: e.update(source_as_of={"cashflow": "bukan-waktu"}),
        lambda e: e.update(revision=""),
        lambda e: e.update(partial_reasons="price_missing"),
        lambda e: e.update(payload=None),  # status ok wajib punya payload
        lambda e: e.update(payload=[]),
    ],
)
def test_validator_rejects_malformed_envelope(mutate):
    raw, op = good()
    mutate(raw)
    with pytest.raises(reads.EnvelopeInvalid):
        reads.validate_envelope(raw, op)


@pytest.mark.parametrize(
    "bad_money",
    [
        {"amount": 7391846520, "currency": "IDR", "scale": 0},  # angka, bukan string
        {"amount": 7391846520.5, "currency": "IDR", "scale": 0},
        {"amount": "1e3", "currency": "IDR", "scale": 0},
        {"amount": "1,000", "currency": "IDR", "scale": 0},
        {"amount": "", "currency": "IDR", "scale": 0},
        {"amount": "007", "currency": "IDR", "scale": 0},
        {"amount": "10", "currency": "EUR", "scale": 0},
        {"amount": "10", "currency": "IDR", "scale": "0"},
        {"amount": "10", "currency": "IDR", "scale": True},
        {"amount": "10", "currency": "IDR", "scale": -1},
        {"amount": "10", "currency": "IDR"},  # tanpa scale
        {"amount": "10", "currency": "IDR", "scale": 0, "extra": 1},
    ],
)
def test_validator_rejects_bad_money_anywhere_in_payload(bad_money):
    raw, op = good()
    raw["payload"]["by_category"][0]["income"] = bad_money
    with pytest.raises(reads.EnvelopeInvalid):
        reads.validate_envelope(raw, op)


def test_validator_accepts_null_money_and_signed_or_decimal_amounts():
    raw = n8n_body("v1_finance_portfolio_partial.json")  # value_now null
    raw["payload"]["overview"]["stocks"]["unrealized"] = reads_money("-250000")
    raw["payload"]["crypto"][0]["avg_price_usd"] = reads_money("0.5", "USD", 2)
    assert reads.validate_envelope(raw, "finance.portfolio") is raw


def reads_money(amount, currency="IDR", scale=0):
    return {"amount": amount, "currency": currency, "scale": scale}


def test_validator_error_status_needs_safe_error():
    raw, op = good()
    raw.update(status="error", payload=None, safe_error=None)
    with pytest.raises(reads.EnvelopeInvalid):
        reads.validate_envelope(raw, op)
    raw["safe_error"] = {"code": "sheet_down", "message": "Sheet belum bisa dibaca."}
    assert reads.validate_envelope(raw, op) is raw


# Amplop error persis seperti yang dikirim proyeksi Core (uji silang SUP, CNO-016-SUP-03):
# revision "" dan payload null saat error.
CORE_ERROR_ENVELOPE = {
    "schema_version": "finance.summary/1",
    "generated_at": "2026-12-19T10:00:00.000Z",
    "source_as_of": {},
    "freshness": "unknown",
    "status": "error",
    "partial_reasons": [],
    "safe_error": {"code": "read_unavailable", "message": "Data keuangan belum bisa dibaca. Coba lagi nanti."},
    "revision": "",
    "payload": None,
}


def test_validator_accepts_core_error_envelope_with_empty_revision():
    raw = copy.deepcopy(CORE_ERROR_ENVELOPE)
    assert reads.validate_envelope(raw, "finance.summary") is raw


@pytest.mark.parametrize("status", ["ok", "partial", "empty"])
def test_validator_still_requires_revision_when_not_error(status):
    raw, op = good()
    raw.update(status=status, revision="")
    with pytest.raises(reads.EnvelopeInvalid):
        reads.validate_envelope(raw, op)


def test_core_error_envelope_keeps_safe_message_through_service():
    fake = FakeRead()
    fake.status_map["finance.summary"] = (200, copy.deepcopy(CORE_ERROR_ENVELOPE))
    service, _ = make(fake)
    with pytest.raises(ReadError) as exc:
        run(service.fetch("dev-1", "finance.summary", SUMMARY))
    assert (exc.value.status, exc.value.reason) == (503, reads.R_CORE_ERROR)
    assert exc.value.message == "Data keuangan belum bisa dibaca. Coba lagi nanti."


def test_validator_empty_status_may_have_null_payload():
    raw, op = good()
    raw.update(status="empty", payload=None)
    assert reads.validate_envelope(raw, op) is raw


@pytest.mark.parametrize(
    "mutate",
    [
        lambda p: p.pop("items"),
        lambda p: p.update(items="x"),
        lambda p: p.update(items=[1]),
        lambda p: p.update(items=[{}] * 3),  # lebih banyak dari limit=2: jangan dipotong diam-diam
        lambda p: p.pop("next_offset"),
        lambda p: p.update(next_offset="2"),
        lambda p: p.update(next_offset=True),
        lambda p: p.update(next_offset=0),
        lambda p: p.update(next_offset=-1),
    ],
)
def test_validator_checks_transactions_page_shape(mutate):
    fake = FakeRead()
    raw = fake.envelope("finance.transactions", TX)
    mutate(raw["payload"])
    with pytest.raises(reads.EnvelopeInvalid):
        reads.validate_envelope(raw, "finance.transactions", 2)


def test_safe_error_message_is_cleaned():
    assert reads.safe_error_message({"safe_error": {"code": "x", "message": "  Gagal\x00baca \n"}}) == "Gagal baca"
    assert reads.safe_error_message({"safe_error": {"code": "x", "message": " "}}) is None
    assert len(reads.safe_error_message({"safe_error": {"code": "x", "message": "a" * 999}})) == reads.MAX_SAFE_MESSAGE


# --- Kursor ------------------------------------------------------------------


def test_cursor_roundtrip_and_to_app_envelope():
    cursor = reads.encode_cursor("rev-tx-0001", 30)
    assert "=" not in cursor and "+" not in cursor and "/" not in cursor
    assert reads.decode_cursor(cursor) == ("rev-tx-0001", 30)
    env = FakeRead().envelope("finance.transactions", TX)
    out = reads.to_app_envelope("finance.transactions", env)
    assert "next_offset" not in out["payload"]
    assert reads.decode_cursor(out["payload"]["next_cursor"]) == ("rev-tx-0001", 2)
    assert env["payload"]["next_offset"] == 2  # amplop asli tidak diubah


def test_to_app_envelope_last_page_has_null_cursor_and_other_ops_untouched():
    fake = FakeRead(total=2)
    env = fake.envelope("finance.transactions", TX)
    assert reads.to_app_envelope("finance.transactions", env)["payload"]["next_cursor"] is None
    summary = n8n_body("v1_finance_summary_ok.json")
    assert reads.to_app_envelope("finance.summary", summary) is summary


@pytest.mark.parametrize(
    "cursor",
    ["", "!!!", "bukan-base64-json", "e30", "eyJ2IjoyLCJyZXYiOiJhIiwibyI6MX0",
     reads.encode_cursor("r", 1)[:-3]],
)
def test_decode_cursor_rejects_garbage(cursor):
    with pytest.raises(ValueError):
        reads.decode_cursor(cursor)


# --- Cache TTL ---------------------------------------------------------------


def test_cache_hit_keeps_original_generated_at_and_single_call():
    fake = FakeRead()
    service, clock = make(fake)
    first = run(service.fetch("dev-1", "finance.summary", SUMMARY))
    clock.advance(seconds=100)
    second = run(service.fetch("dev-1", "finance.summary", SUMMARY))
    assert (first.cache, second.cache) == ("miss", "hit")
    assert second.envelope["generated_at"] == first.envelope["generated_at"]
    assert second.envelope["source_as_of"] == first.envelope["source_as_of"]
    assert len(fake.calls) == 1


def test_cache_ttl_is_absolute_and_not_extended_by_hits():
    fake = FakeRead()
    service, clock = make(fake, ttl=300)
    run(service.fetch("dev-1", "finance.summary", SUMMARY))
    for _ in range(3):  # hit di detik 100, 200, 299
        clock.advance(seconds=100 if _ < 2 else 99)
        assert run(service.fetch("dev-1", "finance.summary", SUMMARY)).cache == "hit"
    clock.advance(seconds=2)  # detik 301 sejak diambil
    assert run(service.fetch("dev-1", "finance.summary", SUMMARY)).cache == "miss"
    assert len(fake.calls) == 2


def test_cache_ttl_zero_disables_cache():
    fake = FakeRead()
    service, _ = make(fake, ttl=0)
    run(service.fetch("dev-1", "finance.summary", SUMMARY))
    run(service.fetch("dev-1", "finance.summary", SUMMARY))
    assert len(fake.calls) == 2 and service.cache_size == 0


def test_cache_keys_are_per_device_op_and_params():
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        await service.fetch("dev-1", "finance.summary", {"period": "this_month"})
        await service.fetch("dev-2", "finance.summary", {"period": "this_month"})
        await service.fetch("dev-1", "finance.summary", {"period": "last_month"})
        await service.fetch("dev-1", "finance.portfolio", {})
        again = await service.fetch("dev-1", "finance.summary", {"period": "this_month"})
        assert again.cache == "hit"

    run(go())
    assert len(fake.calls) == 4


def test_cache_is_bounded_and_drops_expired_first():
    fake = FakeRead()
    service, clock = make(fake, entries=3)

    async def go():
        for i in range(5):
            await service.fetch(f"dev-{i}", "finance.portfolio", {})
            clock.advance(seconds=10)

    run(go())
    assert service.cache_size == 3


def test_cache_does_not_store_errors():
    fake = FakeRead()
    fake.status_map["finance.summary"] = (500, {})
    service, _ = make(fake)
    with pytest.raises(ReadError):
        run(service.fetch("dev-1", "finance.summary", SUMMARY))
    assert service.cache_size == 0


# --- Bypass dan balapan ------------------------------------------------------


def test_bypass_success_replaces_entry():
    fake = FakeRead()
    service, clock = make(fake)

    async def go():
        await service.fetch("dev-1", "finance.transactions", TX)
        fake.tx_revision = "rev-tx-0002"
        fresh = await service.fetch("dev-1", "finance.transactions", TX, bypass=True)
        assert fresh.cache == "bypass" and fresh.envelope["revision"] == "rev-tx-0002"
        hit = await service.fetch("dev-1", "finance.transactions", TX)
        assert hit.cache == "hit" and hit.envelope["revision"] == "rev-tx-0002"

    run(go())


@pytest.mark.parametrize("failure", ["timeout", "http500", "badbody", "coreerror"])
def test_failed_bypass_leaves_old_entry_untouched(failure):
    fake = FakeRead()
    service, clock = make(fake, timeout=0.05)

    async def go():
        first = await service.fetch("dev-1", "finance.summary", SUMMARY)
        clock.advance(seconds=60)
        if failure == "timeout":
            fake.delay = 1.0
        elif failure == "http500":
            fake.status_map["finance.summary"] = (500, {})
        elif failure == "badbody":
            fake.status_map["finance.summary"] = (200, {"hanya": "sebagian"})
        else:
            err = n8n_body("v1_finance_summary_ok.json")
            err.update(status="error", payload=None, safe_error={"code": "x", "message": "Gagal."})
            fake.status_map["finance.summary"] = (200, err)
        with pytest.raises(ReadError):
            await service.fetch("dev-1", "finance.summary", SUMMARY, bypass=True)
        fake.delay = 0
        fake.status_map.clear()
        clock.advance(seconds=100)  # masih dalam TTL 300 sejak jawaban pertama
        hit = await service.fetch("dev-1", "finance.summary", SUMMARY)
        assert hit.cache == "hit" and hit.envelope == first.envelope

    run(go())


def test_older_request_cannot_overwrite_newer_cache_put():
    """Uji deterministik aturan 'jawaban lama tidak menimpa yang baru' di cache."""
    cache = reads.ReadCache(300, 64)
    new_env, old_env = {"revision": "baru"}, {"revision": "lama"}
    cache.put("k", 2, new_env, 100.0)  # permintaan seq 2 selesai lebih dulu
    cache.put("k", 1, old_env, 101.0)  # permintaan seq 1 (lebih lama) menyusul
    assert cache.get("k", 102.0) is new_env
    cache.put("k", 3, {"revision": "lebih-baru"}, 103.0)  # yang lebih baru tetap boleh menimpa
    assert cache.get("k", 104.0)["revision"] == "lebih-baru"


def test_race_between_two_refreshes_keeps_newer_answer():
    """Dua refresh berlomba lewat service: yang dimulai lebih awal selesai terakhir."""
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        release_old = asyncio.Event()
        n = {"i": 0}

        async def handler(request):
            body = json.loads(request.content)
            n["i"] += 1
            mine = n["i"]
            if mine == 1:  # panggilan pertama (lama) ditahan sampai yang kedua selesai
                await release_old.wait()
            env = fake.envelope(body["op"], body["params"])
            env["revision"] = "rev-lama" if mine == 1 else "rev-baru"
            return httpx.Response(200, json=env)

        client = ReadClient(READ_URL, N8N_TOKEN, N8N_HMAC_SECRET, FakeClock(), 2.0,
                            transport=httpx.MockTransport(handler))
        svc = ReadService(client, FakeClock(), 300, 4, 2)
        old = asyncio.create_task(svc.fetch("dev-1", "finance.transactions", TX))
        await asyncio.sleep(0.01)
        new = await svc.fetch("dev-1", "finance.transactions", TX, bypass=True)
        assert new.envelope["revision"] == "rev-baru"
        release_old.set()
        assert (await old).envelope["revision"] == "rev-lama"  # pemanggil lama tetap dapat jawabannya
        hit = await svc.fetch("dev-1", "finance.transactions", TX)
        assert hit.cache == "hit" and hit.envelope["revision"] == "rev-baru"

    run(go())


# --- Single-flight -----------------------------------------------------------


def test_single_flight_two_concurrent_requests_make_one_call():
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        fake.gate = asyncio.Event()
        a = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        b = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        await asyncio.sleep(0.02)
        fake.gate.set()
        ra, rb = await asyncio.gather(a, b)
        assert ra.envelope == rb.envelope

    run(go())
    assert len(fake.calls) == 1


def test_single_flight_failure_is_shared_and_not_cached():
    fake = FakeRead()
    fake.status_map["finance.summary"] = (500, {})
    service, _ = make(fake)

    async def go():
        fake.gate = asyncio.Event()
        tasks = [asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY)) for _ in range(2)]
        await asyncio.sleep(0.02)
        fake.gate.set()
        results = await asyncio.gather(*tasks, return_exceptions=True)
        assert all(isinstance(r, ReadError) and r.code == "read_unavailable" for r in results)
        fake.status_map.clear()
        again = await service.fetch("dev-1", "finance.summary", SUMMARY)
        assert again.cache == "miss"

    run(go())
    assert len(fake.calls) == 2  # satu gagal bersama + satu ulang


def test_single_flight_is_per_device():
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        fake.gate = asyncio.Event()
        a = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        b = asyncio.create_task(service.fetch("dev-2", "finance.summary", SUMMARY))
        await asyncio.sleep(0.02)
        fake.gate.set()
        await asyncio.gather(a, b)

    run(go())
    assert len(fake.calls) == 2


def test_bypass_does_not_join_an_older_flight():
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        fake.gate = asyncio.Event()
        a = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        await asyncio.sleep(0.01)
        b = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY, bypass=True))
        await asyncio.sleep(0.01)
        assert len(fake.calls) == 2  # flight baru, bukan ikut yang lama
        fake.gate.set()
        await asyncio.gather(a, b)

    run(go())


def test_request_after_bypass_joins_the_bypass_flight():
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        fake.gate = asyncio.Event()
        b = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY, bypass=True))
        await asyncio.sleep(0.01)
        c = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        await asyncio.sleep(0.01)
        fake.gate.set()
        await asyncio.gather(b, c)

    run(go())
    assert len(fake.calls) == 1


def test_cancelled_waiter_does_not_cancel_the_shared_flight():
    fake = FakeRead()
    service, _ = make(fake)

    async def go():
        fake.gate = asyncio.Event()
        a = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        b = asyncio.create_task(service.fetch("dev-1", "finance.summary", SUMMARY))
        await asyncio.sleep(0.01)
        a.cancel()
        fake.gate.set()
        assert (await b).envelope["status"] == "ok"
        with pytest.raises(asyncio.CancelledError):
            await a

    run(go())
    assert len(fake.calls) == 1


# --- Batas konkurensi --------------------------------------------------------


def test_total_concurrency_limit_returns_busy_and_releases_slots():
    fake = FakeRead()
    service, _ = make(fake, total=4, per=2)

    async def go():
        fake.gate = asyncio.Event()
        running = [
            asyncio.create_task(service.fetch(f"dev-{i}", "finance.summary", SUMMARY)) for i in range(4)
        ]
        await asyncio.sleep(0.02)
        with pytest.raises(ReadError) as exc:
            await service.fetch("dev-9", "finance.summary", SUMMARY)
        assert (exc.value.status, exc.value.code, exc.value.retry_after) == (503, "read_unavailable", 1)
        fake.gate.set()
        await asyncio.gather(*running)
        ok = await service.fetch("dev-9", "finance.summary", SUMMARY)  # slot sudah lepas
        assert ok.cache == "miss"

    run(go())


def test_per_device_concurrency_limit():
    fake = FakeRead()
    service, _ = make(fake, total=4, per=2)

    async def go():
        fake.gate = asyncio.Event()
        running = [
            asyncio.create_task(service.fetch("dev-1", "finance.transactions", {**TX, "offset": i}))
            for i in range(2)
        ]
        await asyncio.sleep(0.02)
        with pytest.raises(ReadError):
            await service.fetch("dev-1", "finance.portfolio", {})
        other = asyncio.create_task(service.fetch("dev-2", "finance.portfolio", {}))  # perangkat lain tetap jalan
        await asyncio.sleep(0.01)
        fake.gate.set()
        await asyncio.gather(*running, other)

    run(go())


def test_slot_is_released_after_failure():
    fake = FakeRead()
    fake.status_map["finance.summary"] = (500, {})
    service, _ = make(fake, total=1, per=1)

    async def go():
        for _ in range(3):
            with pytest.raises(ReadError) as exc:
                await service.fetch("dev-1", "finance.summary", SUMMARY)
            assert exc.value.reason == reads.R_UPSTREAM  # bukan "busy"

    run(go())


def test_cache_hit_does_not_use_a_slot():
    fake = FakeRead()
    service, _ = make(fake, total=1, per=1)

    async def go():
        await service.fetch("dev-1", "finance.summary", SUMMARY)
        fake.gate = asyncio.Event()
        busy = asyncio.create_task(service.fetch("dev-1", "finance.portfolio", {}))
        await asyncio.sleep(0.01)
        assert (await service.fetch("dev-1", "finance.summary", SUMMARY)).cache == "hit"
        fake.gate.set()
        await busy

    run(go())


# --- Pemetaan hasil ----------------------------------------------------------


def expect(fake_setup, op="finance.summary", params=SUMMARY, timeout=2.0):
    fake = FakeRead()
    fake_setup(fake)
    service, _ = make(fake, timeout=timeout)
    with pytest.raises(ReadError) as exc:
        run(service.fetch("dev-1", op, params))
    return exc.value


@pytest.mark.parametrize("status", [401, 403])
def test_mapping_n8n_auth_rejection_is_503_upstream_auth(status):
    e = expect(lambda f: f.status_map.update({"finance.summary": (status, {})}))
    assert (e.status, e.code, e.reason) == (503, "read_unavailable", reads.R_UPSTREAM_AUTH)


def test_mapping_timeout_is_504():
    def setup(f):
        f.delay = 1.0

    e = expect(setup, timeout=0.05)
    assert (e.status, e.code, e.reason) == (504, "read_timeout", reads.R_TIMEOUT)


def test_mapping_core_error_forwards_safe_message():
    def setup(f):
        err = n8n_body("v1_finance_summary_ok.json")
        err.update(status="error", payload=None, safe_error={"code": "sheet", "message": "Sheet belum bisa dibaca."})
        f.status_map["finance.summary"] = (200, err)

    e = expect(setup)
    assert (e.status, e.code, e.reason, e.message) == (503, "read_unavailable", reads.R_CORE_ERROR, "Sheet belum bisa dibaca.")


def test_mapping_invalid_envelope_and_unknown_major_are_503():
    def bad_major(f):
        env = n8n_body("v1_finance_summary_ok.json")
        env["schema_version"] = "finance.summary/2"
        f.status_map["finance.summary"] = (200, env)

    for setup in (bad_major, lambda f: f.status_map.update({"finance.summary": (200, [])})):
        e = expect(setup)
        assert (e.status, e.code, e.reason) == (503, "read_unavailable", reads.R_ENVELOPE)


def test_mapping_404_is_not_found_only_for_single_transaction():
    e = expect(lambda f: None, "finance.transaction", {"ref": "tx-9999"})
    assert (e.status, e.code) == (404, "not_found")
    e = expect(lambda f: f.status_map.update({"finance.summary": (404, {})}))
    assert (e.status, e.code) == (503, "read_unavailable")


def test_mapping_empty_single_transaction_is_not_found():
    def setup(f):
        env = n8n_body("v1_finance_transaction_ok.json")
        env.update(status="empty", payload=None)
        f.status_map["finance.transaction"] = (200, env)

    e = expect(setup, "finance.transaction", {"ref": "tx-0001"})
    assert (e.status, e.code, e.reason) == (404, "not_found", reads.R_NOT_FOUND)


def test_mapping_page_larger_than_limit_is_not_truncated():
    def setup(f):
        env = f.envelope("finance.transactions", {"offset": 0, "limit": 5})
        f.status_map["finance.transactions"] = (200, env)

    e = expect(setup, "finance.transactions", {**TX, "limit": 2})
    assert e.reason == reads.R_ENVELOPE
