"""Migrasi gateway_v0.2_001 terhadap Postgres SUNGGUHAN (opsional; lihat test_postgres_store.py)."""

from __future__ import annotations

import os

import pytest

from conftest import REPO_ROOT

DB_URL = os.environ.get("GATEWAY_TEST_DB_URL")
pytestmark = pytest.mark.skipif(not DB_URL, reason="GATEWAY_TEST_DB_URL tidak diisi")

MIGRATIONS = REPO_ROOT / "db" / "migrations"
TABLES = ("hyera_conversations", "hyera_messages", "hyera_jobs")


def _run(sql: str):
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        return conn.execute(sql)


def _file(name: str) -> None:
    _run((MIGRATIONS / name).read_text(encoding="utf-8"))


def _exists(table: str) -> bool:
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        return conn.execute("SELECT to_regclass(%s)", (f"public.{table}",)).fetchone()[0] is not None


@pytest.fixture
def migrated():
    for role in ("anon", "authenticated"):
        _run(
            f"DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{role}') "
            f"THEN CREATE ROLE {role} NOLOGIN; END IF; END $$;"
        )
    _file("gateway_v0.1_001_identity_devices.sql")
    _file("gateway_v0.2_001_conversations_jobs.sql")
    yield
    _file("gateway_v0.2_001_rollback.sql")
    _file("gateway_v0.1_001_rollback.sql")
    _run("DROP TABLE IF EXISTS public.hyera_chat_histories, public.hyera_pending_confirmations")


def test_migration_up_down_up_is_clean(migrated):
    assert all(_exists(t) for t in TABLES)
    _file("gateway_v0.2_001_conversations_jobs.sql")  # idempoten
    _file("gateway_v0.2_001_rollback.sql")
    assert not any(_exists(t) for t in TABLES)
    assert _exists("hyera_devices")  # identitas v0.1 tidak tersentuh
    _file("gateway_v0.2_001_rollback.sql")  # rollback juga idempoten
    _file("gateway_v0.2_001_conversations_jobs.sql")
    assert all(_exists(t) for t in TABLES)


def test_rls_enabled_and_no_conversation_seeded(migrated):
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        for t in TABLES:
            assert conn.execute(
                "SELECT relrowsecurity FROM pg_class WHERE oid = to_regclass(%s)", (f"public.{t}",)
            ).fetchone()[0] is True
        assert conn.execute("SELECT count(*) FROM public.hyera_conversations").fetchone()[0] == 0


def test_anon_and_authenticated_have_no_access(migrated):
    import psycopg

    for role in ("anon", "authenticated"):
        for t in TABLES:
            with psycopg.connect(DB_URL, autocommit=True) as conn:
                conn.execute(f"SET ROLE {role}")
                with pytest.raises(psycopg.errors.InsufficientPrivilege):
                    conn.execute(f"SELECT * FROM public.{t}")


def test_gateway_role_has_minimum_rights_only(migrated):
    import psycopg

    _run("CREATE TABLE IF NOT EXISTS public.hyera_chat_histories (id serial PRIMARY KEY, session_id text)")
    _run("CREATE TABLE IF NOT EXISTS public.hyera_pending_confirmations (id serial PRIMARY KEY)")
    _run("ALTER ROLE hyera_gateway WITH PASSWORD 'uji-lokal-saja'")
    from psycopg.conninfo import conninfo_to_dict, make_conninfo

    info = conninfo_to_dict(DB_URL)
    info.update(user="hyera_gateway", password="uji-lokal-saja")
    with psycopg.connect(make_conninfo(**info), autocommit=True) as conn:
        for t in ("hyera_chat_histories", "hyera_pending_confirmations"):
            with pytest.raises(psycopg.errors.InsufficientPrivilege):
                conn.execute(f"SELECT * FROM public.{t}")
        for t in TABLES:
            conn.execute(f"SELECT count(*) FROM public.{t}")
        # DELETE hanya untuk pembersihan retensi (jobs/messages), bukan percakapan.
        conn.execute("DELETE FROM public.hyera_jobs")
        conn.execute("DELETE FROM public.hyera_messages")
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("DELETE FROM public.hyera_conversations")
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("DROP TABLE public.hyera_jobs")


def test_check_constraints(migrated):
    import psycopg

    with psycopg.connect(DB_URL, autocommit=True) as conn:
        conn.execute("INSERT INTO public.hyera_users (user_id, display_name) VALUES (gen_random_uuid(), 'x')")
        uid = conn.execute("SELECT user_id FROM public.hyera_users").fetchone()[0]
        conn.execute(
            "INSERT INTO public.hyera_conversations (conversation_id, user_id, legacy_binding) "
            "VALUES ('personal-default', %s, 'telegram-owner')",
            (uid,),
        )
        with pytest.raises(psycopg.errors.CheckViolation):
            conn.execute(
                "INSERT INTO public.hyera_messages (message_id, conversation_id, user_id, role, text) "
                "VALUES (gen_random_uuid(), 'personal-default', %s, 'system', 'x')",
                (uid,),
            )
        with pytest.raises(psycopg.errors.CheckViolation):
            conn.execute(
                "INSERT INTO public.hyera_messages (message_id, conversation_id, user_id, role, text) "
                "VALUES (gen_random_uuid(), 'personal-default', %s, 'assistant', %s)",
                (uid, "x" * 16001),
            )
        conn.execute(
            "INSERT INTO public.hyera_messages (message_id, conversation_id, user_id, role, text) "
            "VALUES (gen_random_uuid(), 'personal-default', %s, 'assistant', %s)",
            (uid, "x" * 16000),
        )
