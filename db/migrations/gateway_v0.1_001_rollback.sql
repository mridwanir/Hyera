-- Rollback HYERA Gateway gateway-v0.1.0 — identitas, perangkat, kode pairing, audit.
-- Hentikan gateway lebih dulu: docker compose stop hyera-gateway && tailscale serve reset
-- Menghapus semua perangkat terdaftar; HP harus pairing ulang setelah migrasi dijalankan lagi.
-- Tidak menyentuh tabel n8n/Telegram (hyera_chat_histories dll.).

BEGIN;

DROP TABLE IF EXISTS public.hyera_gateway_audit;
DROP TABLE IF EXISTS public.hyera_pairing_codes;
DROP TABLE IF EXISTS public.hyera_devices;
DROP TABLE IF EXISTS public.hyera_users;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hyera_gateway') THEN
    REVOKE USAGE ON SCHEMA public FROM hyera_gateway;
    DROP ROLE hyera_gateway;
  END IF;
END
$$;

COMMIT;
