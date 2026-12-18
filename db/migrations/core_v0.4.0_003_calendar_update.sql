-- =============================================================================
-- HYERA Core v0.4.0_003 — izinkan action_type 'update_calendar_event' (F-ALANA-81)
-- Tool "Hyera Tool - Update Calendar Event" menahan perubahan Calendar (ubah jam / hapus
-- blok HYERA) di hyera_pending_confirmations sampai owner membalas ya.
-- Daftar action_type = definisi live sesudah core_v0.4.0_001 (registry_write) ditambah satu nilai.
-- Aman diulang (DROP IF EXISTS). Tidak menyentuh data. hyera_action_log TIDAK diubah.
-- Dijalankan OWNER (agen workflow tidak menjalankan migrasi).
-- =============================================================================

BEGIN;

ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_action_type_check;
ALTER TABLE public.hyera_pending_confirmations
  ADD CONSTRAINT hyera_pending_confirmations_action_type_check
  CHECK (action_type IN (
    'update_task_batch',
    'update_task_single',
    'create_task',
    'create_calendar_event',
    'log_cashflow',
    'quick_brain_dump',
    'create_email_draft',
    'update_cashflow',
    'delete_cashflow',
    'log_cashflow_category',
    'registry_write',
    'update_calendar_event'
  ));

COMMIT;

-- Verifikasi (SELECT):
-- SELECT pg_get_constraintdef(oid) FROM pg_constraint
--  WHERE conname = 'hyera_pending_confirmations_action_type_check';   -- memuat 'update_calendar_event'
