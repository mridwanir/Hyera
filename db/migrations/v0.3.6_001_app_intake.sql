-- =============================================================================
-- HYERA Core v0.3.6_001 — adapter intake App (gateway-v0.2-design §8.3, §9)
-- Additive. Jalankan SEBELUM PA v0.3.6 langkah 2 dipublikasikan, karena query
-- "Resolve Pending Confirmation" baru merujuk kolom app_message_ref.
-- Rollback: v0.3.6_001_rollback.sql
-- =============================================================================

BEGIN;

-- Pengikat konfirmasi yang lahir di App: 'app:<assistant_message_id>' (uuid pesan
-- pratinjau asisten di hyera_messages). Konfirmasi App tidak punya
-- telegram_message_id, sehingga tidak terlihat dari Telegram (GW12).
ALTER TABLE public.hyera_pending_confirmations
  ADD COLUMN IF NOT EXISTS app_message_ref TEXT;

ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_app_ref_check;
ALTER TABLE public.hyera_pending_confirmations
  ADD CONSTRAINT hyera_pending_confirmations_app_ref_check
  CHECK (app_message_ref IS NULL
         OR app_message_ref ~ '^app:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');

-- Satu pesan pratinjau App hanya milik satu konfirmasi (reply "ya" ke pesan itu).
CREATE UNIQUE INDEX IF NOT EXISTS hyera_pending_confirmations_app_ref_idx
  ON public.hyera_pending_confirmations (chat_id, app_message_ref)
  WHERE app_message_ref IS NOT NULL;

COMMIT;
