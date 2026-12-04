-- Rollback HYERA Core v0.3.3 (Alana) — OCR & Image Understanding.
-- Hapus data v0.3.3 lebih dulu agar constraint lama bisa dipasang kembali.
-- PDF scan yang sudah di-OCR dikembalikan ke status lama 'empty_or_scanned' (halaman OCR dihapus).

BEGIN;

DROP FUNCTION IF EXISTS public.hyera_claim_album_slot(BIGINT, TEXT, TEXT);
DROP TABLE IF EXISTS public.hyera_document_album_claims;
DROP TABLE IF EXISTS public.hyera_document_extractions;

DELETE FROM public.hyera_document_logs WHERE doc_kind = 'image';
UPDATE public.hyera_document_logs d
  SET status = 'empty_or_scanned', error_code = 'NO_TEXT_LAYER'
  WHERE d.status IN ('unreadable', 'ocr_failed')
     OR EXISTS (SELECT 1 FROM public.hyera_document_pages p WHERE p.doc_id = d.doc_id AND p.text_source = 'ocr');
DELETE FROM public.hyera_document_pages WHERE text_source = 'ocr';

ALTER TABLE public.hyera_document_pages
  DROP CONSTRAINT IF EXISTS hyera_document_pages_ocr_confidence_check,
  DROP CONSTRAINT IF EXISTS hyera_document_pages_text_source_check;
ALTER TABLE public.hyera_document_pages
  DROP COLUMN IF EXISTS ocr_confidence,
  DROP COLUMN IF EXISTS text_source;

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_status_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_status_check CHECK (status IN (
    'processed',
    'empty_or_scanned',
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
  ADD CONSTRAINT hyera_document_logs_doc_kind_check CHECK (doc_kind IN ('pdf', 'spreadsheet'));

DROP INDEX IF EXISTS public.hyera_document_logs_media_group_idx;
ALTER TABLE public.hyera_document_logs
  DROP COLUMN IF EXISTS media_group_id;

COMMIT;
