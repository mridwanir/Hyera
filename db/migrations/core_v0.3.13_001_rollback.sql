-- =============================================================================
-- Rollback HYERA Core v0.3.13_001 — cabut 'log_investment' dan 'investment_sell' dari CHECK action_type.
-- Jalankan HANYA sesudah Cluster Finance dan PA dikembalikan ke versi rollback yang dicatat di
-- docs/alana/v0.3.13-design.md §1 (tanpa tool Log Investment dan tanpa 'investment_sell' di FIN).
-- Baris pending investment_sell dan baris audit idempotency log_investment ikut dihapus.
-- BARIS DI GOOGLE SHEET TIDAK TERSENTUH (hapus manual oleh owner bila perlu).
-- Daftar action_type = definisi live sebelum migrasi (dibaca supervisor 19 Des 2026).
-- =============================================================================

BEGIN;

DELETE FROM public.hyera_pending_confirmations WHERE action_type = 'investment_sell';
DELETE FROM public.hyera_action_log WHERE action_type = 'log_investment';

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
    'registry_write'
  ));

COMMIT;
