-- Rollback HYERA Core v0.3.2 (Alana) — Spreadsheet Intelligence.
-- Hapus log spreadsheet lebih dulu agar constraint lama bisa dipasang kembali.

BEGIN;

DROP TABLE IF EXISTS public.hyera_document_sheets;

DELETE FROM public.hyera_document_logs WHERE doc_kind = 'spreadsheet' OR status = 'rejected_macro';

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_status_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_status_check CHECK (status IN (
    'processed',
    'empty_or_scanned',
    'rejected_mime',
    'rejected_size',
    'encrypted',
    'corrupt_or_error',
    'download_failed',
    'timeout'
  ));

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_doc_kind_check;
ALTER TABLE public.hyera_document_logs
  DROP COLUMN IF EXISTS sheet_count,
  DROP COLUMN IF EXISTS doc_kind;

COMMIT;
