-- =============================================================================
-- Rollback HYERA Core v0.3.13_002 — cabut 'log_investment' dari CHECK hyera_pending_confirmations.
-- Jalankan HANYA sesudah Cluster Finance dan PA dikembalikan ke versi rollback yang dicatat di
-- docs/alana/v0.3.13-design.md §15 (tanpa pratinjau beli/dividen dari dokumen).
-- Baris pending log_investment ikut dihapus (konfirmasi yang belum dijawab hilang; tidak ada yang tertulis ke sheet).
-- 'investment_sell' TETAP (milik core_v0.3.13_001). BARIS DI GOOGLE SHEET TIDAK TERSENTUH.
-- =============================================================================

BEGIN;

DELETE FROM public.hyera_pending_confirmations WHERE action_type = 'log_investment';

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

COMMIT;
