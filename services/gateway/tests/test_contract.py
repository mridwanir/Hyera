"""Uji kontrak: respons gateway harus lolos aturan parsing client.

Sumber: docs/app/api-v1-contract-draft.md (§1–§3, dan §5 app-v0.1.3 bila sudah
ada di cabang ini) dan gateway-v0.1-design.md §6. Tabel "Field respons" di
dokumen dibaca langsung agar uji ikut berubah bila dokumen berubah; aturan §5
yang belum ada di cabang ini dikodekan di CLIENT_REQUIRED.
"""

from __future__ import annotations

import re
from datetime import datetime

import pytest

from conftest import REPO_ROOT, Env, bearer

CONTRACT_DOC = REPO_ROOT / "docs" / "app" / "api-v1-contract-draft.md"

# Field wajib yang dibaca client app-v0.1.3 (§5), dengan tipe.
CLIENT_REQUIRED = {
    "GET /api/v1/health": {"api_contract_version": "string", "status": "string"},
    "POST /api/v1/auth/enroll": {
        "api_contract_version": "string",
        "access_token": "string",
        "token_type": "string",
        "device_id": "string",
        "expires_at": "iso8601",
    },
    "GET /api/v1/me": {
        "api_contract_version": "string",
        "user.display_name": "string",
        "device.device_id": "string",
        "device.device_name": "string",
        "device.enrolled_at": "iso8601",
        "device.expires_at": "iso8601",
        "capabilities.text_chat": "bool",
        "capabilities.attachments": "bool",
        "capabilities.push_notifications": "bool",
    },
    "POST /api/v1/auth/logout": {"api_contract_version": "string", "status": "string"},
}

# Kode error yang dipakai client dari body (§5 + design §6).
GATEWAY_ERROR_CODES = {
    401: {"unauthorized", "pairing_invalid"},
    404: {"not_found"},
    409: {"device_limit"},
    413: {"payload_too_large"},
    422: {"invalid_request"},
    429: {"rate_limited"},
    500: {"server_error"},
    503: {"server_error"},
}


def doc_required_fields() -> dict[str, dict[str, str]]:
    """Baca baris `| `field` | tipe | ✅ |` per endpoint dari dokumen kontrak."""
    text = CONTRACT_DOC.read_text(encoding="utf-8")
    result: dict[str, dict[str, str]] = {}
    current = None
    in_response_table = False
    for line in text.splitlines():
        h = re.match(r"^###\s+`(GET|POST)\s+(/api/v1/[^`\s]+)`", line)
        if h:
            current = f"{h.group(1)} {h.group(2)}"
            in_response_table = False
            continue
        if line.startswith("#"):
            current = None
            continue
        if current and line.startswith("| Field respons"):
            in_response_table = True
            continue
        if current and in_response_table:
            if not line.startswith("|"):
                in_response_table = False
                continue
            cells = [c.strip() for c in line.strip("|").split("|")]
            m = re.fullmatch(r"`([a-z_.]+)`", cells[0])
            if m and len(cells) >= 3 and cells[2] == "✅":
                result.setdefault(current, {})[m.group(1)] = cells[1]
    return result


def get_path(obj, dotted: str):
    for part in dotted.split("."):
        assert isinstance(obj, dict), f"{dotted}: induk bukan object"
        assert part in obj, f"field wajib hilang: {dotted}"
        obj = obj[part]
    return obj


def check_type(value, kind: str, name: str):
    kind = kind.lower()
    if kind.startswith("string iso") or kind == "iso8601":
        assert isinstance(value, str)
        datetime.fromisoformat(value.replace("Z", "+00:00"))
    elif kind.startswith("string"):
        assert isinstance(value, str) and value, f"{name} harus string non-kosong"
    elif kind.startswith("bool"):
        assert isinstance(value, bool), f"{name} harus bool"
    elif kind.startswith("int"):
        assert isinstance(value, int) and not isinstance(value, bool)
    else:
        pytest.fail(f"tipe tak dikenal di dokumen: {kind} ({name})")


@pytest.fixture
def responses(env: Env):
    env.init_owner()
    enroll = env.enroll(env.pair())
    token = enroll.json()["access_token"]
    return {
        "GET /api/v1/health": env.client.get("/api/v1/health"),
        "POST /api/v1/auth/enroll": enroll,
        "GET /api/v1/me": env.client.get("/api/v1/me", headers=bearer(token)),
        "POST /api/v1/auth/logout": env.client.post("/api/v1/auth/logout", headers=bearer(token)),
    }


def test_contract_doc_is_parsed():
    fields = doc_required_fields()
    assert "api_contract_version" in fields["GET /api/v1/health"]
    assert "user.display_name" in fields["GET /api/v1/me"]


@pytest.mark.parametrize("endpoint", sorted(CLIENT_REQUIRED))
def test_required_fields_and_types(responses, endpoint):
    r = responses[endpoint]
    assert r.status_code == 200
    assert r.headers["content-type"].startswith("application/json")
    body = r.json()
    assert isinstance(body, dict)
    assert body["api_contract_version"] == "v1"
    required = dict(CLIENT_REQUIRED[endpoint])
    required.update(doc_required_fields().get(endpoint, {}))
    for name, kind in required.items():
        check_type(get_path(body, name), kind, name)


def test_specific_values_client_checks(responses):
    assert responses["POST /api/v1/auth/enroll"].json()["token_type"] == "Bearer"
    assert responses["POST /api/v1/auth/logout"].json()["status"] == "logged_out"
    assert responses["GET /api/v1/health"].json()["status"] == "ok"
    # Health tanpa versi sensitif/konfigurasi.
    assert set(responses["GET /api/v1/health"].json()) == {"api_contract_version", "status"}


def test_responses_never_contain_identity_fields(responses):
    for r in responses.values():
        for forbidden in ("user_id", "chat_id", "effective_session_key", "token_hash"):
            assert forbidden not in r.text


def _error_cases(env: Env):
    code = env.pair()
    cases = [
        env.client.get("/api/v1/me"),
        env.enroll("ZZZZZZZZ"),
        env.client.get("/api/v1/nothing"),
        env.enroll(code, user_id="u1"),
        env.client.post("/api/v1/auth/enroll", content=b"x" * 20000),
    ]
    env.enroll(code)
    env.enroll(env.pair())
    cases.append(env.enroll(env.pair()))  # 409
    env.store.down = True
    cases.append(env.enroll(code))  # 503
    env.store.down = False
    for _ in range(12):
        last = env.enroll("ZZZZZZZZ")
    cases.append(last)  # 429
    return cases


def test_error_bodies_match_client_rules(env: Env):
    statuses = set()
    for r in _error_cases(env):
        statuses.add(r.status_code)
        body = r.json()
        assert set(body) == {"code", "safe_message", "correlation_id", "retryable"}
        assert body["code"] in GATEWAY_ERROR_CODES[r.status_code], (r.status_code, body)
        msg = body["safe_message"]
        assert isinstance(msg, str) and 1 <= len(msg) <= 200 and "\n" not in msg
        assert isinstance(body["retryable"], bool)
        assert body["retryable"] == (r.status_code in (429, 500, 503))
        assert re.fullmatch(r"corr-[0-9a-f]{16}", body["correlation_id"])
        if r.status_code == 429:
            assert 0 <= int(r.headers["Retry-After"]) <= 86400
    assert statuses == {401, 404, 409, 413, 422, 429, 503}
