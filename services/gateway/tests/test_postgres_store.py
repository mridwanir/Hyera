"""Uji integrasi PostgresStore + migrasi terhadap Postgres SUNGGUHAN (opsional).

Dilewati kecuali GATEWAY_TEST_DB_URL diisi dengan database uji KOSONG yang
boleh dirusak (mis. container postgres lokal). JANGAN arahkan ke Supabase
produksi: uji ini menjalankan migrasi lalu rollback.

    docker run --rm -d --name gw-pg -e POSTGRES_PASSWORD=uji -p 127.0.0.1:55432:5432 postgres:16-alpine
    GATEWAY_TEST_DB_URL=postgresql://postgres:uji@127.0.0.1:55432/postgres pytest tests/test_postgres_store.py
"""

from __future__ import annotations

import os
import uuid
from datetime import timedelta

import pytest

from conftest import REPO_ROOT, TEST_PEPPER, FakeClock
from gateway import auth
from gateway.db import EnrollOutcome, NewDevice

DB_URL = os.environ.get("GATEWAY_TEST_DB_URL")
pytestmark = pytest.mark.skipif(not DB_URL, reason="GATEWAY_TEST_DB_URL tidak diisi")

MIGRATIONS = REPO_ROOT / "db" / "migrations"


def _exec_file(name: str) -> None:
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        conn.execute((MIGRATIONS / name).read_text(encoding="utf-8"))


@pytest.fixture
def pg_store():
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        # Prasyarat Supabase yang dirujuk migrasi.
        for role in ("anon", "authenticated"):
            conn.execute(
                f"DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{role}') "
                f"THEN CREATE ROLE {role} NOLOGIN; END IF; END $$;"
            )
    _exec_file("gateway_v0.1_001_identity_devices.sql")
    _exec_file("gateway_v0.1_001_identity_devices.sql")  # idempoten
    # purge() sejak gateway-v0.2 juga membersihkan tabel chat.
    _exec_file("gateway_v0.2_001_conversations_jobs.sql")
    _exec_file("gateway_v0.3_001_uploads.sql")
    with psycopg.connect(DB_URL, autocommit=True) as conn:
        conn.execute("ALTER ROLE hyera_gateway WITH PASSWORD 'uji-lokal-saja'")
    from psycopg.conninfo import conninfo_to_dict, make_conninfo

    info = conninfo_to_dict(DB_URL)
    info.update(user="hyera_gateway", password="uji-lokal-saja")
    from gateway.db import PostgresStore

    store = PostgresStore(make_conninfo(**info))
    store._pool.wait(timeout=10)
    yield store
    store.close()
    _exec_file("gateway_v0.3_001_rollback.sql")
    _exec_file("gateway_v0.2_001_rollback.sql")
    _exec_file("gateway_v0.1_001_rollback.sql")
    with psycopg.connect(DB_URL, autocommit=True) as conn:
        assert conn.execute("SELECT to_regclass('public.hyera_devices')").fetchone()[0] is None
        assert conn.execute("SELECT 1 FROM pg_roles WHERE rolname = 'hyera_gateway'").fetchone() is None


def _new_device(clock, token="t"):
    idle, absolute = auth.initial_expiries(clock())
    return NewDevice("HP Android", "android", "app-v0.1.3", auth.hash_token(TEST_PEPPER, token), idle, absolute)


def test_full_flow_as_gateway_role(pg_store):
    clock = FakeClock()
    store = pg_store
    assert store.get_owner() is None
    owner = store.create_owner("Owner Uji", clock())
    assert store.get_owner() == owner

    h = auth.hash_pairing_code(TEST_PEPPER, "ABCDEFGH")
    store.create_pairing_code(owner.user_id, h, clock(), clock() + auth.PAIRING_TTL)
    bad = auth.hash_pairing_code(TEST_PEPPER, "ZZZZZZZZ")
    assert store.enroll(bad, _new_device(clock, "a"), clock(), 2).outcome is EnrollOutcome.PAIRING_INVALID
    res = store.enroll(h, _new_device(clock, "b"), clock(), 2)
    assert res.outcome is EnrollOutcome.OK and res.device.display_name == "Owner Uji"
    assert store.enroll(h, _new_device(clock, "c"), clock(), 2).outcome is EnrollOutcome.PAIRING_INVALID

    dev = store.get_device_by_token(auth.hash_token(TEST_PEPPER, "b"))
    assert dev.device_id == res.device.device_id and dev.is_active(clock())
    clock.advance(minutes=5)
    store.touch_device(dev.device_id, clock(), clock() + timedelta(days=30))
    assert store.get_device_by_token(auth.hash_token(TEST_PEPPER, "b")).last_seen_at == clock()

    # Batas perangkat.
    for tok in ("d", "e"):
        h2 = auth.hash_pairing_code(TEST_PEPPER, tok.upper() * 8)
        store.create_pairing_code(owner.user_id, h2, clock(), clock() + auth.PAIRING_TTL)
        out = store.enroll(h2, _new_device(clock, tok), clock(), 2).outcome
    assert out is EnrollOutcome.DEVICE_LIMIT

    assert store.revoke_device(dev.device_id, "logout", clock()) is True
    assert store.revoke_device(dev.device_id, "logout", clock()) is False
    assert store.revoke_device(uuid.uuid4(), "x", clock()) is False
    assert len(store.list_devices()) == 2

    store.audit("enroll", "ok", clock(), dev.device_id, "100.64.0.1", "corr-0123456789abcdef")
    store.purge(clock() + timedelta(days=91))
    store.ping()


def test_five_failures_burn_code(pg_store):
    clock = FakeClock()
    owner = pg_store.create_owner("Owner Uji", clock())
    h = auth.hash_pairing_code(TEST_PEPPER, "ABCDEFGH")
    pg_store.create_pairing_code(owner.user_id, h, clock(), clock() + auth.PAIRING_TTL)
    bad = auth.hash_pairing_code(TEST_PEPPER, "ZZZZZZZZ")
    for _ in range(5):
        pg_store.enroll(bad, _new_device(clock), clock(), 2)
    assert pg_store.enroll(h, _new_device(clock), clock(), 2).outcome is EnrollOutcome.PAIRING_INVALID


def test_anon_has_no_access(pg_store):
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        conn.execute("SET ROLE anon")
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("SELECT * FROM public.hyera_devices")
