-- Rollback HYERA Core v0.3.1_001_finance_dictionary
-- Catatan: hanya dijalankan bila tidak ada baris pending/log yang memakai action_type baru,
-- atau setelah baris uji tersebut dibersihkan.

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
    'create_email_draft'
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
    'create_email_draft'
  ));

ALTER TABLE public.hyera_pending_confirmations
  DROP COLUMN IF EXISTS attempts;

DROP TABLE IF EXISTS public.hyera_finance_dictionary;

COMMIT;
