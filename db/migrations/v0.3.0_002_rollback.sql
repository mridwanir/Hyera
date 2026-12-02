-- Rollback v0.3.0_002 (F-ALANA-08). Kembalikan juga query guard 6 write tool ke versi rollback-nya.
BEGIN;
DROP INDEX IF EXISTS public.hyera_document_logs_chat_activity_idx;
ALTER TABLE public.hyera_document_logs DROP COLUMN IF EXISTS last_read_at;
COMMIT;
