-- =============================================================================
-- HYERA Core v0.3.13_002 — izinkan 'log_investment' di hyera_pending_confirmations (docs/alana/v0.3.13-design.md §15)
--   Beli/dividen dari screenshot atau dokumen kini ditahan sebagai pratinjau menunggu "ya"
--   (sebelumnya ditolak: blocked_untrusted_doc; F-ALANA-97).
-- Daftar nilai lama = definisi LIVE sesudah core_v0.3.13_001 (13 nilai, termasuk 'investment_sell'); hasil 14 nilai.
-- hyera_action_log TIDAK berubah ('log_investment' sudah ada sejak core_v0.3.13_001).
-- Aditif, aman dijalankan ulang (DROP IF EXISTS), satu transaksi. Tidak menyentuh data.
-- Dijalankan OWNER (agen workflow tidak menjalankan migrasi). Rollback: core_v0.3.13_002_rollback.sql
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
    'investment_sell',
    'log_investment'
  ));

COMMIT;

-- Verifikasi (SELECT):
-- SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint WHERE conname = 'hyera_pending_confirmations_action_type_check';
--   -- memuat 'investment_sell' dan 'log_investment' (14 nilai)
