from __future__ import annotations

import re

from conftest import Env
from gateway import auth, cli


def test_init_owner_is_idempotent(env: Env):
    rc, out = env.cli("init-owner", "--name", "Owner Uji")
    assert rc == 0 and "Owner dibuat" in out
    rc, out = env.cli("init-owner", "--name", "Lain")
    assert rc == 0 and "sudah ada" in out
    assert env.store.get_owner().display_name == "Owner Uji"
    assert len(env.store.users) == 1


def test_init_owner_rejects_long_name(env: Env):
    rc, _ = env.cli("init-owner", "--name", "x" * 41)
    assert rc == 2 and not env.store.users


def test_pair_requires_owner(env: Env):
    rc, out = env.cli("pair")
    assert rc == 1 and "init-owner" in out
    assert not env.store.codes


def test_pair_prints_qr_and_backup_code(env: Env, monkeypatch):
    env.init_owner()
    seen = []
    real = cli.render_qr

    def spy(text):
        seen.append(text)
        return real(text)

    monkeypatch.setattr(cli, "render_qr", spy)
    rc, out = env.cli("pair")
    assert rc == 0
    m = re.search(r"^\s+([0-9A-Z]{4})-([0-9A-Z]{4})\s*$", out, re.M)
    code = m.group(1) + m.group(2)
    assert seen == [f"hyera-pair:v1:{code}"]
    # QR ASCII tercetak (blok karakter) sebelum kode teks.
    assert out.index("█") < out.index(m.group(0).strip())
    assert "10 menit" in out
    # Disimpan hanya sebagai hash.
    stored = next(iter(env.store.codes))
    assert stored == auth.hash_pairing_code(env.settings.token_pepper, code)
    assert code.encode() not in stored


def test_pair_no_qr_does_not_mention_qr(env: Env):
    env.init_owner()
    rc, out = env.cli("pair", "--no-qr")
    assert rc == 0 and "QR" not in out and "█" not in out


def test_render_qr_is_scannable_text():
    qr = cli.render_qr("hyera-pair:v1:ABCDEFGH")
    lines = qr.strip("\n").splitlines()
    assert len(lines) >= 10 and all(len(l) == len(lines[0]) for l in lines)


def test_devices_lists_without_token(env: Env):
    token = env.enrolled_token()
    rc, out = env.cli("devices")
    assert rc == 0
    dev = next(iter(env.store.devices.values()))
    assert str(dev["device_id"]) in out and "aktif" in out and "Aktif: 1/2" in out
    assert token not in out and token[4:] not in out


def test_devices_shows_revoked_and_expired(env: Env):
    env.enrolled_token()
    second = env.enrolled_token()
    ids = list(env.store.devices)
    env.cli("revoke", str(ids[0]), "--reason", "hp_hilang")
    env.clock.advance(days=31)
    rc, out = env.cli("devices")
    assert "dicabut (hp_hilang)" in out and "kedaluwarsa" in out and "Aktif: 0/2" in out
    assert second not in out


def test_devices_empty(env: Env):
    rc, out = env.cli("devices")
    assert rc == 0 and "Belum ada" in out


def test_revoke_bad_and_unknown_ids(env: Env):
    rc, out = env.cli("revoke", "123")
    assert rc == 2
    rc, out = env.cli("revoke", "00000000-0000-0000-0000-000000000000")
    assert rc == 1


def test_revoke_twice(env: Env):
    env.enrolled_token()
    device_id = str(next(iter(env.store.devices)))
    assert env.cli("revoke", device_id)[0] == 0
    assert env.cli("revoke", device_id)[0] == 1
    assert ("revoke", "ok") in [(r["event"], r["outcome"]) for r in env.store.audit_rows]


def test_cli_db_down(env: Env):
    env.store.down = True
    rc, out = env.cli("devices")
    assert rc == 3 and "tidak terjangkau" in out


def test_cli_missing_config(monkeypatch):
    import io

    monkeypatch.delenv("GATEWAY_DB_URL", raising=False)
    monkeypatch.delenv("GATEWAY_TOKEN_PEPPER", raising=False)
    out = io.StringIO()
    assert cli.main(["devices"], out=out) == 2
    assert "GATEWAY_DB_URL" in out.getvalue()


def test_settings_require_long_pepper(monkeypatch):
    import pytest

    monkeypatch.setenv("GATEWAY_DB_URL", "postgresql://x")
    monkeypatch.setenv("GATEWAY_TOKEN_PEPPER", "short")
    with pytest.raises(auth.ConfigError):
        auth.Settings.from_env()
    monkeypatch.setenv("GATEWAY_TOKEN_PEPPER", "a" * 64)
    assert auth.Settings.from_env().token_pepper == b"a" * 64


def test_purge_removes_old_audit_and_stale_codes(env: Env):
    env.pair()
    env.store.audit("x", "ok", env.clock.now)
    env.clock.advance(days=91)
    env.pair()  # pair menjalankan purge lebih dulu
    assert all(r["event"] != "x" for r in env.store.audit_rows)
    assert len(env.store.codes) == 1


def test_generated_codes_and_tokens_are_well_formed():
    codes = {auth.generate_pairing_code() for _ in range(200)}
    assert len(codes) == 200
    assert all(auth.normalize_pairing_code(c) == c for c in codes)
    tokens = {auth.generate_token() for _ in range(200)}
    assert len(tokens) == 200 and all(auth.token_format_ok(t) for t in tokens)


def test_init_conversation_requires_owner(env: Env):
    rc, out = env.cli("init-conversation")
    assert rc == 1 and "init-owner" in out
    assert env.store.conversations == {}


def test_init_conversation_is_idempotent_and_stores_no_chat_id(env: Env):
    env.init_owner()
    rc, out = env.cli("init-conversation")
    assert rc == 0 and "dibuat" in out
    row = env.store.conversations["personal-default"]
    assert row["legacy_binding"] == "telegram-owner"
    assert row["user_id"] == env.store.get_owner().user_id
    assert set(row) == {"user_id", "legacy_binding", "created_at"}
    rc, out = env.cli("init-conversation")
    assert rc == 0 and "sudah ada" in out
    assert len(env.store.conversations) == 1
    assert [r["event"] for r in env.store.audit_rows if r["event"] == "init_conversation"] == [
        "init_conversation"
    ]
