-- HYERA Core v0.3.0 (Alana) — Document Intake & PDF Intelligence
-- Migrasi aditif + perluasan action_type guard.
-- Aman dijalankan ulang (idempotent). Tanpa kurung kurawal ganda di teks SQL.

BEGIN;

-- 1. Log & metadata dokumen (TTL 30 hari)
CREATE TABLE IF NOT EXISTS public.hyera_document_logs (
  doc_id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  source_ref              TEXT        NOT NULL,              -- tg:<chat_id>:<message_id>
  chat_id                 BIGINT      NOT NULL,
  thread_id               BIGINT,                            -- NULL untuk chat pribadi biasa
  effective_session_key   TEXT        NOT NULL,              -- persis, termasuk awalan '='
  telegram_file_unique_id TEXT,
  file_name               TEXT        NOT NULL,
  mime_type               TEXT,
  byte_size               INTEGER     NOT NULL CHECK (byte_size >= 0),
  file_sha256             TEXT,
  page_count              INTEGER,
  pages_processed         INTEGER,
  extracted_chars         INTEGER     NOT NULL DEFAULT 0,
  truncated_pages         BOOLEAN     NOT NULL DEFAULT false,
  truncated_chars         BOOLEAN     NOT NULL DEFAULT false,
  status                  TEXT        NOT NULL CHECK (status IN (
                            'processed',
                            'empty_or_scanned',
                            'rejected_mime',
                            'rejected_size',
                            'encrypted',
                            'corrupt_or_error',
                            'download_failed',
                            'timeout'
                          )),
  error_code              TEXT,
  archive_drive_file_id   TEXT,                              -- disiapkan untuk v0.3.3+ opt-in
  expires_at              TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '30 days'),
  created_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_document_logs_source_ref_key UNIQUE (source_ref),
  CONSTRAINT hyera_document_logs_expiry_check CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS hyera_document_logs_session_idx
  ON public.hyera_document_logs (effective_session_key, created_at DESC);
CREATE INDEX IF NOT EXISTS hyera_document_logs_expires_idx
  ON public.hyera_document_logs (expires_at);

-- 2. Cache teks per halaman ber-TTL pendek (24 jam; dipurge terjadwal 03:15 WIB)
CREATE TABLE IF NOT EXISTS public.hyera_document_pages (
  doc_id        UUID        NOT NULL REFERENCES public.hyera_document_logs (doc_id) ON DELETE CASCADE,
  page_no       INTEGER     NOT NULL CHECK (page_no >= 1),
  text_content  TEXT        NOT NULL,
  char_count    INTEGER     NOT NULL CHECK (char_count >= 0),
  expires_at    TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_document_pages_pkey PRIMARY KEY (doc_id, page_no),
  CONSTRAINT hyera_document_pages_expiry_check CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS hyera_document_pages_expires_idx
  ON public.hyera_document_pages (expires_at);

-- 3. Perluasan action_log untuk Brain Dump & Email Draft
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

-- 4. Perluasan pending_confirmations untuk seluruh write tools saat has_untrusted_doc=true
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

-- 5. Security hardening identik v0.2.5 (akses hanya via Postgres role pemilik tabel)
ALTER TABLE public.hyera_document_logs  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_document_pages ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.hyera_document_logs  FROM anon, authenticated;
REVOKE ALL ON public.hyera_document_pages FROM anon, authenticated;

COMMIT;
