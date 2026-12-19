from __future__ import annotations

import re
from datetime import timedelta

import pytest

from conftest import Env, bearer
from gateway import auth

ERROR_KEYS = {"code", "safe_message", "correlation_id", "retryable"}


def assert_error(r, status: int, code: str):
    assert r.status_code == status, r.text
    body = r.json()
    assert set(body) == ERROR_KEYS
    assert body["code"] == code
    assert re.fullmatch(r"corr-[0-9a-f]{16}", body["correlation_id"])
    assert r.headers["X-Correlation-ID"] == body["correlation_id"]
    return body


# --- health, correlation, routing -------------------------------------------


def test_health(env: Env):
    r = env.client.get("/api/v1/health")
    assert r.status_code == 200
    assert r.json() == {"api_contract_version": "v1", "status": "ok"}
    assert r.headers["Cache-Control"] == "no-store"


def test_health_does_not_touch_db(env: Env):
    env.store.down = True
    assert env.client.get("/api/v1/health").status_code == 200


def test_correlation_id_reused_when_valid(env: Env):
    r = env.client.get("/api/v1/health", headers={"X-Correlation-ID": "corr-0123456789abcdef"})
    assert r.headers["X-Correlation-ID"] == "corr-0123456789abcdef"


@pytest.mark.parametrize("bad", ["corr-XYZ", "abc", "corr-0123456789ABCDEF", "corr-0123456789abcdef0"])
def test_correlation_id_replaced_when_invalid(env: Env, bad):
    r = env.client.get("/api/v1/health", headers={"X-Correlation-ID": bad})
    cid = r.headers["X-Correlation-ID"]
    assert cid != bad and re.fullmatch(r"corr-[0-9a-f]{16}", cid)


@pytest.mark.parametrize("path", ["/docs", "/redoc", "/openapi.json", "/", "/api/v1/nope", "/api/v2/health"])
def test_unknown_routes_and_docs_are_404(env: Env, path):
    assert_error(env.client.get(path), 404, "not_found")


def test_wrong_method_is_404(env: Env):
    assert_error(env.client.post("/api/v1/health"), 404, "not_found")
    assert_error(env.client.get("/api/v1/auth/enroll"), 404, "not_found")


# --- enroll -----------------------------------------------------------------


def test_enroll_happy_path_canonical_code(env: Env):
    code = env.pair()
    assert re.fullmatch(r"[0-9A-HJKMNP-TV-Z]{8}", code)
    r = env.enroll(code)
    assert r.status_code == 200, r.text
    body = r.json()
    assert set(body) == {"api_contract_version", "access_token", "token_type", "device_id", "expires_at"}
    assert body["api_contract_version"] == "v1"
    assert body["token_type"] == "Bearer"
    assert auth.token_format_ok(body["access_token"])
    assert body["expires_at"] == auth.iso(env.clock.now + timedelta(days=30))
    # Token hanya disimpan sebagai hash.
    row = next(iter(env.store.devices.values()))
    assert row["token_hash"] == auth.hash_token(env.settings.token_pepper, body["access_token"])
    assert body["access_token"].encode() not in row["token_hash"]
    assert str(row["device_id"]) == body["device_id"]
    assert row["device_name"] == "HP Android" and row["app_version"] == "app-v0.1.3"


@pytest.mark.parametrize(
    "transform",
    [
        lambda c: f"{c[:4]}-{c[4:]}",
        lambda c: c.lower(),
        lambda c: f" {c[:4]} {c[4:]} ",
    ],
)
def test_enroll_accepts_manual_forms(env: Env, transform):
    code = env.pair()
    assert env.enroll(transform(code)).status_code == 200


def test_enroll_crockford_aliases(env: Env, monkeypatch):
    monkeypatch.setattr(auth, "generate_pairing_code", lambda: "0123ABCD")
    code = env.pair()
    assert code == "0123ABCD"
    assert env.enroll("OI23abcd").status_code == 200  # O->0, I->1


def test_pairing_code_single_use(env: Env):
    code = env.pair()
    assert env.enroll(code).status_code == 200
    assert_error(env.enroll(code), 401, "pairing_invalid")


def test_pairing_code_expires_after_10_minutes(env: Env):
    code = env.pair()
    env.clock.advance(minutes=10)
    assert_error(env.enroll(code), 401, "pairing_invalid")


def test_pairing_code_valid_just_before_expiry(env: Env):
    code = env.pair()
    env.clock.advance(minutes=9, seconds=59)
    assert env.enroll(code).status_code == 200


def test_new_pair_invalidates_previous_code(env: Env):
    old = env.pair()
    new = env.pair()
    assert_error(env.enroll(old), 401, "pairing_invalid")
    assert env.enroll(new).status_code == 200


def test_four_wrong_attempts_then_correct_succeeds(env: Env):
    code = env.pair()
    for _ in range(4):
        assert_error(env.enroll("ZZZZZZZZ"), 401, "pairing_invalid")
    assert env.enroll(code).status_code == 200


def test_five_wrong_attempts_burn_code(env: Env):
    code = env.pair()
    for _ in range(5):
        assert_error(env.enroll("ZZZZZZZZ"), 401, "pairing_invalid")
    assert_error(env.enroll(code), 401, "pairing_invalid")
    assert next(iter(env.store.codes.values())).attempts == 5


def test_malformed_code_counts_as_failure(env: Env):
    code = env.pair()
    for bad in ["SHORT", "TOOLONGCODE1", "UUUUUUUU", "!!!!!!!!", "ZZZZ-ZZZ"]:
        assert_error(env.enroll(bad), 401, "pairing_invalid")
    assert_error(env.enroll(code), 401, "pairing_invalid")


def test_device_limit_and_revoke(env: Env):
    for _ in range(2):
        assert env.enroll(env.pair()).status_code == 200
    third = env.pair()
    assert_error(env.enroll(third), 409, "device_limit")
    # Kode tidak terpakai karena 409; setelah satu dicabut, kode yang sama bisa dipakai.
    first_id = str(next(iter(env.store.devices)))
    rc, out = env.cli("revoke", first_id)
    assert rc == 0, out
    assert env.enroll(third).status_code == 200


def test_expired_devices_do_not_count_toward_limit(env: Env):
    for _ in range(2):
        assert env.enroll(env.pair()).status_code == 200
    env.clock.advance(days=31)
    assert env.enroll(env.pair()).status_code == 200


# --- validasi body ----------------------------------------------------------


@pytest.mark.parametrize("field", ["user_id", "chat_id", "effective_session_key", "foo"])
def test_enroll_rejects_extra_fields(env: Env, field):
    code = env.pair()
    assert_error(env.enroll(code, **{field: "x"}), 422, "invalid_request")
    # Percobaan 422 tidak menghanguskan kode.
    assert env.enroll(code).status_code == 200


@pytest.mark.parametrize(
    "overrides",
    [
        {"platform": "ios"},
        {"device_name": ""},
        {"device_name": "   "},
        {"device_name": "x" * 41},
        {"device_name": "bad\nname"},
        {"app_version": ""},
        {"pairing_code": 12345678},
        {"pairing_code": ""},
        {"pairing_code": "A" * 33},
        {"device_name": None},
    ],
)
def test_enroll_invalid_body(env: Env, overrides):
    assert_error(env.enroll("ABCDEFGH", **overrides), 422, "invalid_request")


def test_enroll_device_name_40_chars_ok(env: Env):
    assert env.enroll(env.pair(), device_name="x" * 40).status_code == 200


@pytest.mark.parametrize("missing", ["pairing_code", "device_name", "platform", "app_version"])
def test_enroll_missing_field(env: Env, missing):
    body = {"pairing_code": "ABCDEFGH", "device_name": "a", "platform": "android", "app_version": "v"}
    del body[missing]
    assert_error(env.client.post("/api/v1/auth/enroll", json=body), 422, "invalid_request")


@pytest.mark.parametrize("raw", [b"not json", b"[]", b"", b'"x"', b"{"])
def test_enroll_non_object_json(env: Env, raw):
    r = env.client.post("/api/v1/auth/enroll", content=raw, headers={"Content-Type": "application/json"})
    assert_error(r, 422, "invalid_request")


def test_body_too_large_with_content_length(env: Env):
    r = env.client.post(
        "/api/v1/auth/enroll",
        content=b"{" + b" " * (16 * 1024) + b"}",
        headers={"Content-Type": "application/json"},
    )
    assert_error(r, 413, "payload_too_large")


def test_body_too_large_chunked(env: Env):
    def gen():
        for _ in range(20):
            yield b" " * 1024

    r = env.client.post("/api/v1/auth/enroll", content=gen(), headers={"Content-Type": "application/json"})
    assert "content-length" not in {k.lower() for k in r.request.headers}
    assert_error(r, 413, "payload_too_large")


def test_body_exactly_16kb_is_not_413(env: Env):
    body = b'{"pairing_code":"ABCDEFGH","device_name":"a","platform":"android","app_version":"v"}'
    body = body + b" " * (16 * 1024 - len(body))
    r = env.client.post("/api/v1/auth/enroll", content=body, headers={"Content-Type": "application/json"})
    assert r.status_code != 413


# --- me / logout / token ----------------------------------------------------


def test_me(env: Env):
    env.init_owner("Owner Uji")
    token = env.enrolled_token()
    r = env.client.get("/api/v1/me", headers=bearer(token))
    assert r.status_code == 200, r.text
    body = r.json()
    dev = next(iter(env.store.devices.values()))
    assert body == {
        "api_contract_version": "v1",
        "user": {"display_name": "Owner Uji"},
        "device": {
            "device_id": str(dev["device_id"]),
            "device_name": "HP Android",
            "enrolled_at": auth.iso(env.clock.now),
            "expires_at": auth.iso(env.clock.now + timedelta(days=30)),
        },
        "capabilities": {
            "text_chat": False,
            "attachments": False,
            "voice_notes": False,
            "push_notifications": False,
            "finance_read": False,
        },
        "limits": {"max_upload_bytes": 20 * 1024 * 1024, "max_images_per_message": 5},
    }


@pytest.mark.parametrize(
    "header",
    [
        None,
        "",
        "Bearer",
        "Bearer ",
        "Basic abc",
        "Bearer hyr_short",
        "Bearer hyr_" + "A" * 43,  # format benar tetapi tidak terdaftar
        "Token hyr_" + "A" * 43,
    ],
)
def test_me_unauthorized(env: Env, header):
    env.enrolled_token()
    headers = {"Authorization": header} if header is not None else {}
    body = assert_error(env.client.get("/api/v1/me", headers=headers), 401, "unauthorized")
    assert body["retryable"] is False


def test_unauthorized_message_identical_for_all_reasons(env: Env):
    token = env.enrolled_token()
    msgs = set()
    msgs.add(env.client.get("/api/v1/me").json()["safe_message"])
    msgs.add(env.client.get("/api/v1/me", headers=bearer("hyr_" + "B" * 43)).json()["safe_message"])
    env.client.post("/api/v1/auth/logout", headers=bearer(token))
    msgs.add(env.client.get("/api/v1/me", headers=bearer(token)).json()["safe_message"])
    assert len(msgs) == 1


def test_bearer_scheme_case_insensitive(env: Env):
    token = env.enrolled_token()
    assert env.client.get("/api/v1/me", headers={"Authorization": f"bearer {token}"}).status_code == 200


def test_logout_revokes_token(env: Env):
    token = env.enrolled_token()
    r = env.client.post("/api/v1/auth/logout", headers=bearer(token))
    assert r.status_code == 200
    assert r.json() == {"api_contract_version": "v1", "status": "logged_out"}
    assert_error(env.client.get("/api/v1/me", headers=bearer(token)), 401, "unauthorized")
    assert_error(env.client.post("/api/v1/auth/logout", headers=bearer(token)), 401, "unauthorized")
    row = next(iter(env.store.devices.values()))
    assert row["revoked_at"] == env.clock.now and row["revoke_reason"] == "logout"


def test_logout_requires_auth(env: Env):
    assert_error(env.client.post("/api/v1/auth/logout"), 401, "unauthorized")


def test_logout_frees_device_slot(env: Env):
    t1 = env.enrolled_token()
    env.enrolled_token()
    env.client.post("/api/v1/auth/logout", headers=bearer(t1))
    assert env.enroll(env.pair()).status_code == 200


def test_cli_revoke_makes_token_401(env: Env):
    token = env.enrolled_token()
    device_id = env.client.get("/api/v1/me", headers=bearer(token)).json()["device"]["device_id"]
    rc, _ = env.cli("revoke", device_id)
    assert rc == 0
    assert_error(env.client.get("/api/v1/me", headers=bearer(token)), 401, "unauthorized")


def test_idle_expiry_30_days(env: Env):
    token = env.enrolled_token()
    env.clock.advance(days=30)
    assert_error(env.client.get("/api/v1/me", headers=bearer(token)), 401, "unauthorized")


def test_activity_extends_idle_window(env: Env):
    token = env.enrolled_token()
    env.clock.advance(days=20)
    r = env.client.get("/api/v1/me", headers=bearer(token))
    assert r.json()["device"]["expires_at"] == auth.iso(env.clock.now + timedelta(days=30))
    env.clock.advance(days=25)  # 45 hari sejak pairing, 25 hari sejak terakhir dipakai
    assert env.client.get("/api/v1/me", headers=bearer(token)).status_code == 200


def test_absolute_expiry_90_days(env: Env):
    token = env.enrolled_token()
    enrolled = env.clock.now
    for _ in range(4):
        env.clock.advance(days=20)
        assert env.client.get("/api/v1/me", headers=bearer(token)).status_code == 200
    env.clock.advance(days=5)  # hari ke-85: idle dibatasi absolut 90 hari
    r = env.client.get("/api/v1/me", headers=bearer(token))
    assert r.json()["device"]["expires_at"] == auth.iso(enrolled + timedelta(days=90))
    env.clock.advance(days=5)
    assert_error(env.client.get("/api/v1/me", headers=bearer(token)), 401, "unauthorized")


def test_last_seen_updated_at_most_once_per_minute(env: Env):
    token = env.enrolled_token()
    row = next(iter(env.store.devices.values()))
    enrolled = row["last_seen_at"]
    env.clock.advance(seconds=30)
    env.client.get("/api/v1/me", headers=bearer(token))
    assert row["last_seen_at"] == enrolled
    env.clock.advance(seconds=30)
    env.client.get("/api/v1/me", headers=bearer(token))
    assert row["last_seen_at"] == env.clock.now


# --- rate limit -------------------------------------------------------------


def test_enroll_rate_limit_per_ip():
    env = Env(peer="172.18.0.1")
    for _ in range(10):
        assert env.enroll("ZZZZZZZZ", ip="100.64.0.10").status_code == 401
    r = env.enroll("ZZZZZZZZ", ip="100.64.0.10")
    assert_error(r, 429, "rate_limited")
    assert r.json()["retryable"] is True
    assert 1 <= int(r.headers["Retry-After"]) <= 15 * 60
    # IP tailnet lain masih boleh.
    assert env.enroll("ZZZZZZZZ", ip="100.64.0.11").status_code == 401
    env.clock.advance(minutes=15)
    assert env.enroll("ZZZZZZZZ", ip="100.64.0.10").status_code == 401


def test_enroll_rate_limit_counts_valid_requests_too():
    env = Env(peer="172.18.0.1")
    for _ in range(10):
        env.enroll("ABC", ip="100.64.0.10", platform="ios")
    assert_error(env.enroll("ABC", ip="100.64.0.10"), 429, "rate_limited")


def test_enroll_global_failure_lockout():
    env = Env(peer="172.18.0.1")
    for i in range(20):
        assert env.enroll("ZZZZZZZZ", ip=f"100.64.1.{i}").status_code == 401
    code = env.pair()
    r = env.enroll(code, ip="100.64.2.1")
    assert_error(r, 429, "rate_limited")
    assert int(r.headers["Retry-After"]) == 3600
    env.clock.advance(hours=1)
    assert env.enroll(env.pair(), ip="100.64.2.1").status_code == 200


def test_xff_ignored_from_public_peer():
    env = Env(peer="8.8.8.8")
    for i in range(10):
        env.enroll("ZZZZZZZZ", ip=f"100.64.0.{i}")
    # Peer publik: X-Forwarded-For tidak dipercaya, semua dihitung sebagai satu IP.
    assert_error(env.enroll("ZZZZZZZZ", ip="100.64.0.99"), 429, "rate_limited")


def test_default_rate_limit_120_per_minute(env: Env):
    token = env.enrolled_token()
    for _ in range(120):
        assert env.client.get("/api/v1/me", headers=bearer(token)).status_code == 200
    r = env.client.get("/api/v1/me", headers=bearer(token))
    assert_error(r, 429, "rate_limited")
    assert "Retry-After" in r.headers
    env.clock.advance(seconds=61)
    assert env.client.get("/api/v1/me", headers=bearer(token)).status_code == 200


# --- error server -----------------------------------------------------------


def test_db_down_is_503(env: Env):
    token = env.enrolled_token()
    env.store.down = True
    body = assert_error(env.client.get("/api/v1/me", headers=bearer(token)), 503, "server_error")
    assert body["retryable"] is True
    assert_error(env.enroll("ABCDEFGH"), 503, "server_error")


def test_unexpected_exception_is_redacted_500(env: Env, monkeypatch, capsys):
    def boom(*a, **k):
        raise RuntimeError("SELECT secret FROM somewhere")

    monkeypatch.setattr(env.store, "get_device_by_token", boom)
    r = env.client.get("/api/v1/me", headers=bearer("hyr_" + "A" * 43))
    body = assert_error(r, 500, "server_error")
    assert "SELECT" not in r.text and "Traceback" not in r.text
    assert body["retryable"] is True
    assert "SELECT" not in capsys.readouterr().out


def test_audit_failure_does_not_break_enroll(env: Env, monkeypatch):
    code = env.pair()

    def boom(*a, **k):
        raise RuntimeError("audit down")

    monkeypatch.setattr(env.store, "audit", boom)
    assert env.enroll(code).status_code == 200


# --- log & audit tanpa rahasia ----------------------------------------------


def test_logs_and_audit_contain_no_secrets(env: Env, capsys):
    capsys.readouterr()
    code = env.pair()
    token = env.enroll(code).json()["access_token"]
    env.client.get("/api/v1/me", headers=bearer(token))
    env.client.post("/api/v1/auth/logout", headers=bearer(token))
    env.enroll("ZZZZZZZZ")
    out = capsys.readouterr().out
    assert token not in out and token[4:20] not in out
    assert code not in out
    assert "authorization" not in out.lower()
    assert "HP Android" not in out  # body tidak di-log
    lines = [l for l in out.splitlines() if l.startswith("{")]
    assert any('"route":"/api/v1/me"' in l for l in lines)
    audit_text = repr(env.store.audit_rows)
    assert token not in audit_text and code not in audit_text
    events = [(r["event"], r["outcome"]) for r in env.store.audit_rows]
    assert ("enroll", "ok") in events and ("logout", "ok") in events and ("enroll", "pairing_invalid") in events
