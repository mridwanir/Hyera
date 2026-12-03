-- HYERA Gateway gateway-v0.1.0 — identitas, perangkat, kode pairing, audit.
-- Rancangan: docs/app/gateway-v0.1-design.md §4. Aditif dan aman dijalankan ulang.
-- Tanpa kurung kurawal ganda di teks SQL.
-- Rollback: gateway_v0.1_001_rollback.sql
--
-- Role hyera_gateway dibuat TANPA password. Setelah migrasi, owner mengisi
-- password sendiri di SQL editor Supabase (jangan di-commit):
--   ALTER ROLE hyera_gateway WITH PASSWORD '<password-acak>';

BEGIN;

-- 1. Tabel
CREATE TABLE IF NOT EXISTS public.hyera_users (
  user_id       UUID        PRIMARY KEY,
  display_name  TEXT        NOT NULL CHECK (char_length(display_name) BETWEEN 1 AND 40),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.hyera_devices (
  device_id            UUID        PRIMARY KEY,
  user_id              UUID        NOT NULL REFERENCES public.hyera_users (user_id) ON DELETE CASCADE,
  device_name          TEXT        NOT NULL CHECK (char_length(device_name) BETWEEN 1 AND 40),
  platform             TEXT        NOT NULL CHECK (platform IN ('android')),
  app_version          TEXT        NOT NULL CHECK (char_length(app_version) BETWEEN 1 AND 40),
  token_hash           BYTEA       NOT NULL UNIQUE CHECK (octet_length(token_hash) = 32),
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_seen_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  idle_expires_at      TIMESTAMPTZ NOT NULL,
  absolute_expires_at  TIMESTAMPTZ NOT NULL,
  revoked_at           TIMESTAMPTZ,
  revoke_reason        TEXT        CHECK (revoke_reason IS NULL OR char_length(revoke_reason) <= 64),
  CONSTRAINT hyera_devices_expiry_check CHECK (idle_expires_at <= absolute_expires_at)
);

CREATE INDEX IF NOT EXISTS hyera_devices_user_idx
  ON public.hyera_devices (user_id);

CREATE TABLE IF NOT EXISTS public.hyera_pairing_codes (
  code_hash       BYTEA       PRIMARY KEY CHECK (octet_length(code_hash) = 32),
  user_id         UUID        NOT NULL REFERENCES public.hyera_users (user_id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at      TIMESTAMPTZ NOT NULL,
  used_at         TIMESTAMPTZ,
  attempts        INTEGER     NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  used_by_device  UUID        REFERENCES public.hyera_devices (device_id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS hyera_pairing_codes_active_idx
  ON public.hyera_pairing_codes (expires_at) WHERE used_at IS NULL;

-- Tanpa token, kode pairing, atau isi body. Dibersihkan gateway setelah 90 hari.
CREATE TABLE IF NOT EXISTS public.hyera_gateway_audit (
  id              BIGSERIAL   PRIMARY KEY,
  at              TIMESTAMPTZ NOT NULL DEFAULT now(),
  event           TEXT        NOT NULL CHECK (char_length(event) <= 32),
  device_id       UUID,
  client_ip       TEXT        CHECK (client_ip IS NULL OR char_length(client_ip) <= 64),
  correlation_id  TEXT        CHECK (correlation_id IS NULL OR char_length(correlation_id) <= 64),
  outcome         TEXT        NOT NULL CHECK (char_length(outcome) <= 32)
);

CREATE INDEX IF NOT EXISTS hyera_gateway_audit_at_idx
  ON public.hyera_gateway_audit (at);

COMMENT ON TABLE public.hyera_users IS 'gateway-v0.1.0: user HYERA App (satu baris owner).';
COMMENT ON TABLE public.hyera_devices IS 'gateway-v0.1.0: perangkat terdaftar; token hanya disimpan sebagai hash.';
COMMENT ON TABLE public.hyera_pairing_codes IS 'gateway-v0.1.0: kode pairing sekali pakai (hash), 10 menit, maks 5 percobaan salah.';
COMMENT ON TABLE public.hyera_gateway_audit IS 'gateway-v0.1.0: audit gateway tanpa token/kode/body, retensi 90 hari.';

-- 2. Security hardening identik tabel HYERA lain
ALTER TABLE public.hyera_users          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_devices        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_pairing_codes  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_gateway_audit  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.hyera_users, public.hyera_devices,
              public.hyera_pairing_codes, public.hyera_gateway_audit
  FROM anon, authenticated;
REVOKE ALL ON SEQUENCE public.hyera_gateway_audit_id_seq FROM anon, authenticated;

-- 3. Role khusus gateway (hak minimum, tanpa password)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hyera_gateway') THEN
    CREATE ROLE hyera_gateway LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS
      CONNECTION LIMIT 8;
  END IF;
END
$$;

GRANT USAGE ON SCHEMA public TO hyera_gateway;
GRANT SELECT, INSERT, UPDATE ON public.hyera_users, public.hyera_devices,
                                public.hyera_pairing_codes, public.hyera_gateway_audit
  TO hyera_gateway;
GRANT DELETE ON public.hyera_pairing_codes, public.hyera_gateway_audit TO hyera_gateway;
GRANT USAGE ON SEQUENCE public.hyera_gateway_audit_id_seq TO hyera_gateway;

-- RLS aktif dan hyera_gateway bukan pemilik tabel, jadi aksesnya lewat policy
-- yang hanya berlaku untuk role ini.
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_users;
CREATE POLICY hyera_gateway_all ON public.hyera_users
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_devices;
CREATE POLICY hyera_gateway_all ON public.hyera_devices
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_pairing_codes;
CREATE POLICY hyera_gateway_all ON public.hyera_pairing_codes
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_gateway_audit;
CREATE POLICY hyera_gateway_all ON public.hyera_gateway_audit
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);

COMMIT;
