-- =============================================================================
-- Rollback HYERA Core v0.3.6_001 — hapus pengikat konfirmasi App.
-- Jalankan HANYA sesudah PA dikembalikan ke versi tanpa pintu App
-- (rollback PA tercatat di docs/alana/v0.3.6-design.md bagian B).
-- =============================================================================

BEGIN;

DROP INDEX IF EXISTS public.hyera_pending_confirmations_app_ref_idx;
ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_app_ref_check;
ALTER TABLE public.hyera_pending_confirmations
  DROP COLUMN IF EXISTS app_message_ref;

COMMIT;
