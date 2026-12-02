-- Rollback HYERA Core v0.3.0 (Alana) — hanya dijalankan bila v0.3.0 di-roll back penuh.
-- Peringatan: menghapus hyera_document_logs dan hyera_document_pages beserta datanya.

BEGIN;

DROP TABLE IF EXISTS public.hyera_document_pages;
DROP TABLE IF EXISTS public.hyera_document_logs;

ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_action_type_check;
ALTER TABLE public.hyera_pending_confirmations
  ADD CONSTRAINT hyera_pending_confirmations_action_type_check
  CHECK (action_type IN ('update_task_batch', 'update_task_single'));

ALTER TABLE public.hyera_action_log
  DROP CONSTRAINT IF EXISTS hyera_action_log_action_type_check;
ALTER TABLE public.hyera_action_log
  ADD CONSTRAINT hyera_action_log_action_type_check
  CHECK (action_type IN ('log_cashflow', 'create_task', 'create_event', 'update_task'));

COMMIT;
