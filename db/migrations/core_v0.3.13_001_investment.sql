-- =============================================================================
-- HYERA Core v0.3.13_001 — izinkan action_type jurnal investasi (docs/alana/v0.3.13-design.md §8)
--   hyera_action_log              : + 'log_investment'  (idempotency tool Log Investment)
--   hyera_pending_confirmations   : + 'investment_sell' (pratinjau penjualan menunggu "ya")
-- Daftar nilai lama = definisi LIVE yang dibaca supervisor 19 Des 2026
--   (pending 12 nilai sesudah core_v0.4.0_003; action_log 11 nilai sesudah core_v0.4.0_001).
-- Aditif, aman dijalankan ulang (DROP IF EXISTS), satu transaksi. Tidak menyentuh data.
-- Sheet investasi tidak butuh objek database baru (data tetap di Google Sheets).
-- Dijalankan OWNER (agen workflow tidak menjalankan migrasi). Rollback: core_v0.3.13_001_rollback.sql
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
    'update_calendar_event',
    'investment_sell'
  ));

ALTER TABLE public.hyera_action_log
  DROP CONSTRAINT IF EXISTS hyera_action_log_action_type_check;
ALTER TABLE public.hyera_action_log
  ADD CONSTRAINT hyera_action_log_action_type_check
  CHECK (action_type IN (
    'log_cashflow',
    'create_task',
    'create_event',
    'update_task',
    'quick_brain_dump',
    'create_email_draft',
    'update_cashflow',
    'delete_cashflow',
    'create_category',
    'save_drive_file',
    'registry_write',
    'log_investment'
  ));

COMMIT;

-- Verifikasi (SELECT):
-- SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint WHERE conname IN
--   ('hyera_pending_confirmations_action_type_check','hyera_action_log_action_type_check');
--   -- pending memuat 'investment_sell' (13 nilai); action_log memuat 'log_investment' (12 nilai)
