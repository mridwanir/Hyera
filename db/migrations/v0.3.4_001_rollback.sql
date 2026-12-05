-- Rollback HYERA Core v0.3.4 (Alana) — Google Drive "Hyera".
-- Hapus data v0.3.4 lebih dulu agar constraint lama bisa dipasang kembali.
-- File yang sudah diarsip/dipindah di Drive TIDAK disentuh (tetap di folder Hyera).

BEGIN;

DROP TABLE IF EXISTS public.hyera_drive_search_results;
DROP TABLE IF EXISTS public.hyera_drive_category_folders;
DROP TABLE IF EXISTS public.hyera_drive_categories;
DROP TABLE IF EXISTS public.hyera_drive_folders;

DELETE FROM public.hyera_action_log WHERE action_type = 'save_drive_file';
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
    'create_category'
  ));

DELETE FROM public.hyera_document_logs
  WHERE doc_kind LIKE 'drive_%' OR status IN ('not_allowed', 'not_found', 'access_error');

DROP INDEX IF EXISTS public.hyera_document_logs_archive_sha_idx;

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_status_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_status_check CHECK (status IN (
    'processed',
    'empty_or_scanned',
    'unreadable',
    'ocr_failed',
    'rejected_mime',
    'rejected_size',
    'rejected_macro',
    'encrypted',
    'corrupt_or_error',
    'download_failed',
    'timeout'
  ));

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_doc_kind_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_doc_kind_check CHECK (doc_kind IN ('pdf', 'spreadsheet', 'image'));

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_archive_status_check,
  DROP CONSTRAINT IF EXISTS hyera_document_logs_source_channel_check;
ALTER TABLE public.hyera_document_logs
  DROP COLUMN IF EXISTS archive_status,
  DROP COLUMN IF EXISTS source_channel;

-- archive_drive_file_id dibiarkan (kolom v0.3.0); kosongkan agar kembali ke perilaku v0.3.3.
UPDATE public.hyera_document_logs SET archive_drive_file_id = NULL WHERE archive_drive_file_id IS NOT NULL;

COMMIT;
