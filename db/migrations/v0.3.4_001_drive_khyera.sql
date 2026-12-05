-- HYERA Core v0.3.4 (Alana) — Google Drive "Hyera": baca, arsip Telegram, simpan & rapikan.
-- Aditif dan aman dijalankan ulang. Tanpa kurung kurawal ganda di teks SQL.
-- Folder id Drive TIDAK ada di file ini: diisi agen lewat workflow TEMP dari pesan owner (§5 rancangan).
-- Rollback: v0.3.4_001_rollback.sql

BEGIN;

-- 1. Folder kunci di Drive (root = folder Hyera, archive_telegram = Hyera/telegram,
--    archive_category_root = Hyera/Arsip). Diisi di luar migrasi.
CREATE TABLE IF NOT EXISTS public.hyera_drive_folders (
  role        TEXT        NOT NULL,
  folder_id   TEXT        NOT NULL,
  label       TEXT        NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_drive_folders_pkey PRIMARY KEY (role),
  CONSTRAINT hyera_drive_folders_role_check CHECK (role IN ('root', 'archive_telegram', 'archive_category_root')),
  CONSTRAINT hyera_drive_folders_folder_id_check CHECK (folder_id ~ '^[A-Za-z0-9_-]{10,200}$')
);

-- 2. Daftar kategori tetap untuk "simpan file" (D10). Ditambah owner lewat tabel, bukan lewat chat.
CREATE TABLE IF NOT EXISTS public.hyera_drive_categories (
  name         TEXT    NOT NULL,
  description  TEXT    NOT NULL,
  keywords     TEXT[]  NOT NULL DEFAULT '{}',
  enabled      BOOLEAN NOT NULL DEFAULT true,
  sort_order   INTEGER NOT NULL DEFAULT 100,
  CONSTRAINT hyera_drive_categories_pkey PRIMARY KEY (name),
  CONSTRAINT hyera_drive_categories_name_check CHECK (name ~ '^[A-Z][A-Za-z ]{1,29}$')
);

INSERT INTO public.hyera_drive_categories (name, description, keywords, sort_order) VALUES
  ('Rapat',     'Notulen, agenda, materi rapat',            ARRAY['notulen','rapat','agenda','meeting','risalah','minutes'], 10),
  ('Undangan',  'Undangan acara',                           ARRAY['undangan','invitation','mengundang','rsvp'], 20),
  ('Invoice',   'Tagihan yang harus dibayar',               ARRAY['invoice','tagihan','faktur','jatuh tempo','due date','bill'], 30),
  ('Kuitansi',  'Struk, bukti bayar, kuitansi',             ARRAY['kuitansi','kwitansi','struk','receipt','bukti bayar','lunas','tunai'], 40),
  ('Kontrak',   'Perjanjian, kontrak, MoU',                 ARRAY['kontrak','perjanjian','mou','agreement','para pihak','pasal'], 50),
  ('Surat',     'Surat resmi, surat keputusan',             ARRAY['surat','nomor surat','perihal','surat keputusan','sk','kepada yth'], 60),
  ('Laporan',   'Laporan berkala atau kegiatan',            ARRAY['laporan','report','ringkasan eksekutif','periode'], 70),
  ('Identitas', 'KTP, paspor, KK, dokumen identitas',       ARRAY['ktp','paspor','passport','kartu keluarga','nik','sim'], 80),
  ('Lainnya',   'Tidak masuk kategori lain atau ragu',      ARRAY[]::TEXT[], 999)
ON CONFLICT (name) DO NOTHING;

-- 3. Cache id folder turunan di Drive: kategori/tahun (Arsip/<Kategori>/<YYYY>) dan bulan arsip
--    Telegram (name = '_telegram', period = 'YYYY-MM'). Kolom 'period' menggantikan 'year' di
--    rancangan §5 agar satu tabel melayani keduanya.
CREATE TABLE IF NOT EXISTS public.hyera_drive_category_folders (
  name        TEXT        NOT NULL,
  period      TEXT        NOT NULL,
  folder_id   TEXT        NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_drive_category_folders_pkey PRIMARY KEY (name, period),
  CONSTRAINT hyera_drive_category_folders_period_check CHECK (period ~ '^[0-9]{4}(-[0-9]{2})?$')
);

-- 4. Hasil pencarian per chat (file_ref pendek, TTL 24 jam). Tanpa email pemilik/pengubah.
CREATE TABLE IF NOT EXISTS public.hyera_drive_search_results (
  file_ref               TEXT        NOT NULL,
  chat_id                BIGINT      NOT NULL,
  effective_session_key  TEXT        NOT NULL,
  drive_file_id          TEXT        NOT NULL,
  name                   TEXT        NOT NULL,
  mime_type              TEXT,
  modified_time          TIMESTAMPTZ,
  expires_at             TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_drive_search_results_pkey PRIMARY KEY (file_ref),
  CONSTRAINT hyera_drive_search_results_ref_check CHECK (file_ref ~ '^f_[a-z0-9]{6,16}$'),
  CONSTRAINT hyera_drive_search_results_expiry_check CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS hyera_drive_search_results_chat_idx
  ON public.hyera_drive_search_results (chat_id, created_at DESC);
CREATE INDEX IF NOT EXISTS hyera_drive_search_results_expires_idx
  ON public.hyera_drive_search_results (expires_at);

-- 5. hyera_document_logs: jenis dokumen Drive, status Drive, kanal sumber, status arsip
ALTER TABLE public.hyera_document_logs
  ADD COLUMN IF NOT EXISTS source_channel TEXT NOT NULL DEFAULT 'telegram',
  ADD COLUMN IF NOT EXISTS archive_status TEXT;

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_source_channel_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_source_channel_check CHECK (source_channel IN ('telegram', 'drive'));

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_archive_status_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_archive_status_check
  CHECK (archive_status IS NULL OR archive_status IN ('archived', 'archive_failed', 'skipped'));

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_doc_kind_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_doc_kind_check CHECK (doc_kind IN (
    'pdf', 'spreadsheet', 'image',
    'drive_doc', 'drive_sheet', 'drive_slides', 'drive_pdf', 'drive_text', 'drive_image'
  ));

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
    'timeout',
    'not_allowed',
    'not_found',
    'access_error'
  ));

-- Dedup arsip (sha256 per chat) dan pencarian target "simpan file"
CREATE INDEX IF NOT EXISTS hyera_document_logs_archive_sha_idx
  ON public.hyera_document_logs (chat_id, file_sha256)
  WHERE archive_drive_file_id IS NOT NULL;

-- 6. Action log: simpan/pindah file Drive (D10)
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
    'create_category',
    'save_drive_file'
  ));

-- 7. Security hardening identik v0.3.0–v0.3.3
ALTER TABLE public.hyera_drive_folders           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_drive_categories        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_drive_category_folders  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_drive_search_results    ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_drive_folders          FROM anon, authenticated;
REVOKE ALL ON public.hyera_drive_categories       FROM anon, authenticated;
REVOKE ALL ON public.hyera_drive_category_folders FROM anon, authenticated;
REVOKE ALL ON public.hyera_drive_search_results   FROM anon, authenticated;

COMMENT ON TABLE public.hyera_drive_folders IS
  'v0.3.4 Alana: folder kunci Drive (Hyera, Hyera/telegram, Hyera/Arsip). Id diisi dari pesan owner, tidak di repo.';
COMMENT ON TABLE public.hyera_drive_categories IS
  'v0.3.4 Alana: daftar kategori tetap untuk simpan & rapikan (D10).';
COMMENT ON TABLE public.hyera_drive_category_folders IS
  'v0.3.4 Alana: cache id folder Arsip/<Kategori>/<YYYY> dan telegram/<YYYY-MM> (name _telegram).';
COMMENT ON TABLE public.hyera_drive_search_results IS
  'v0.3.4 Alana: hasil search_drive per chat (file_ref), TTL 24 jam, dibersihkan Cleanup.';

COMMIT;
