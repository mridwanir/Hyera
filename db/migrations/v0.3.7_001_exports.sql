-- =============================================================================
-- HYERA Core v0.3.7_001 — Export dokumen (docs/alana/v0.3.7-design.md bagian B)
-- Additive. Jalankan SEBELUM tool "Hyera Tool - Export Document" dipakai.
-- Rollback: v0.3.7_001_rollback.sql
-- =============================================================================

BEGIN;

-- 1. Folder Hyera/Ekspor sebagai folder kunci baru (dibuat otomatis oleh tool bila belum ada).
--    Subfolder tahun/bulan memakai cache hyera_drive_category_folders dengan name '_ekspor'
--    dan period 'YYYY' atau 'YYYY-MM'.
ALTER TABLE public.hyera_drive_folders
  DROP CONSTRAINT IF EXISTS hyera_drive_folders_role_check;
ALTER TABLE public.hyera_drive_folders
  ADD CONSTRAINT hyera_drive_folders_role_check
  CHECK (role IN ('root', 'archive_telegram', 'archive_category_root', 'export_root'));

-- 2. Log setiap export (berhasil atau gagal). Tanpa isi dokumen; hanya metadata dan checksum.
CREATE TABLE IF NOT EXISTS public.hyera_exports (
  export_id      UUID        NOT NULL DEFAULT gen_random_uuid(),
  chat_id        BIGINT      NOT NULL,
  source_ref     TEXT        NOT NULL,
  channel        TEXT        NOT NULL,
  kind           TEXT        NOT NULL,
  format         TEXT        NOT NULL,
  date_from      DATE,
  date_to        DATE,
  file_name      TEXT,
  drive_file_id  TEXT,
  drive_doc_id   TEXT,
  size_bytes     INTEGER,
  sha256         TEXT,
  row_count      INTEGER,
  status         TEXT        NOT NULL,
  error_code     TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  finished_at    TIMESTAMPTZ,
  CONSTRAINT hyera_exports_pkey PRIMARY KEY (export_id),
  CONSTRAINT hyera_exports_channel_check CHECK (channel IN ('telegram', 'app')),
  CONSTRAINT hyera_exports_kind_check CHECK (kind IN ('cashflow_report', 'text_summary')),
  CONSTRAINT hyera_exports_format_check CHECK (format IN ('xlsx', 'pdf', 'md')),
  CONSTRAINT hyera_exports_status_check CHECK (status IN ('running', 'sent', 'saved', 'no_data', 'failed')),
  CONSTRAINT hyera_exports_sha_check CHECK (sha256 IS NULL OR sha256 ~ '^[0-9a-f]{64}$')
);

CREATE INDEX IF NOT EXISTS hyera_exports_chat_created_idx
  ON public.hyera_exports (chat_id, created_at DESC);

ALTER TABLE public.hyera_exports ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_exports FROM anon, authenticated;

COMMIT;
