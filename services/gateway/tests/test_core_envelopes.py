"""Uji silang: amplop yang dihasilkan proyeksi Core asli (workflow Hyera App Read,
tests/alana/app_read_core.js, fixture sintetis `DEMO*`) harus lolos validator gateway.

Fixture `core_envelopes_synthetic.json` = daftar {op, env}, disalin dari uji silang
supervisor (CNO-016-SUP-03). Satu entri bertanda op=null adalah error `finance.error/1`
(permintaan n8n tidak valid); gateway tidak pernah mengirim op semacam itu.
"""

from __future__ import annotations

import json
from pathlib import Path

import pytest

from gateway import reads

ENVELOPES = json.loads(
    (Path(__file__).resolve().parent / "fixtures" / "core_envelopes_synthetic.json").read_text(encoding="utf-8")
)
WITH_OP = [(i, e["op"], e["env"]) for i, e in enumerate(ENVELOPES) if e["op"] is not None]


def test_fixture_covers_all_ops_and_statuses():
    seen = {(op, env["status"]) for _, op, env in WITH_OP}
    for op in reads.OPS:
        assert (op, "ok") in seen or (op, "partial") in seen, op
    assert {s for _, s in seen} == {"ok", "partial", "empty", "error"}
    assert len(WITH_OP) == 47


@pytest.mark.parametrize("index,op,env", WITH_OP, ids=[f"{i}-{op}-{e['status']}" for i, op, e in WITH_OP])
def test_every_core_envelope_passes_validator_and_is_forwarded_unchanged(index, op, env):
    before = json.dumps(env, sort_keys=True)
    assert reads.validate_envelope(env, op, 100) is env
    assert json.dumps(env, sort_keys=True) == before
    if op == "finance.transactions" and env["status"] != "error":
        app_body = reads.to_app_envelope(op, env)
        assert "next_offset" not in app_body["payload"]
        assert app_body["payload"]["items"] == env["payload"]["items"]


def test_core_error_envelopes_carry_a_safe_message():
    errors = [env for _, _, env in WITH_OP if env["status"] == "error"]
    assert errors
    for env in errors:
        assert reads.safe_error_message(env)
