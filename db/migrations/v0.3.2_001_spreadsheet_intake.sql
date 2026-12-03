-- HYERA Core v0.3.2 (Alana) — Spreadsheet Intelligence.
-- Aditif dan aman dijalankan ulang. Tanpa kurung kurawal ganda di teks SQL.
-- Rollback: v0.3.2_001_rollback.sql

BEGIN;

-- 1. Jenis dokumen + jumlah sheet di log dokumen
ALTER TABLE public.hyera_document_logs
  ADD COLUMN IF NOT EXISTS doc_kind TEXT NOT NULL DEFAULT 'pdf',
  ADD COLUMN IF NOT EXISTS sheet_count INTEGER;

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_doc_kind_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_doc_kind_check CHECK (doc_kind IN ('pdf', 'spreadsheet'));

-- 2. Status baru 'rejected_macro'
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

-- 3. Cache tabel per sheet (TTL 24 jam; dipurge cleanup 03:15 WIB)
CREATE TABLE IF NOT EXISTS public.hyera_document_sheets (
  doc_id        UUID        NOT NULL REFERENCES public.hyera_document_logs (doc_id) ON DELETE CASCADE,
  sheet_no      INTEGER     NOT NULL CHECK (sheet_no >= 1),
  sheet_name    TEXT        NOT NULL,
  header_row    INTEGER,
  columns       JSONB       NOT NULL DEFAULT '[]'::jsonb,
  row_count     INTEGER     NOT NULL DEFAULT 0 CHECK (row_count >= 0),
  rows_stored   INTEGER     NOT NULL DEFAULT 0 CHECK (rows_stored >= 0),
  rows          JSONB       NOT NULL DEFAULT '[]'::jsonb,
  data_range    TEXT,
  warnings      JSONB       NOT NULL DEFAULT '[]'::jsonb,
  truncated     BOOLEAN     NOT NULL DEFAULT false,
  expires_at    TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_document_sheets_pkey PRIMARY KEY (doc_id, sheet_no),
  CONSTRAINT hyera_document_sheets_expiry_check CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS hyera_document_sheets_expires_idx
  ON public.hyera_document_sheets (expires_at);

-- 4. Security hardening identik v0.3.0
ALTER TABLE public.hyera_document_sheets ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_document_sheets FROM anon, authenticated;

COMMENT ON TABLE public.hyera_document_sheets IS
  'v0.3.2 Alana: cache tabel spreadsheet ternormalisasi per sheet (data tidak tepercaya), TTL 24 jam.';

COMMIT;
