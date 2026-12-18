-- =============================================================================
-- Rollback HYERA Core v0.4.0_003 — cabut 'update_calendar_event' dari CHECK action_type.
-- Jalankan HANYA sesudah PA dikembalikan ke versi tanpa tool update_calendar_event
-- (rollback PA dicatat di docs/astrid/rencana-temuan-live-18-des.md bagian Tahap D).
-- Baris pending update_calendar_event (konfirmasi perubahan Calendar) ikut dihapus;
-- Calendar sendiri tidak tersentuh.
-- =============================================================================

BEGIN;

DELETE FROM public.hyera_pending_confirmations WHERE action_type = 'update_calendar_event';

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
    'registry_write'
  ));

COMMIT;
