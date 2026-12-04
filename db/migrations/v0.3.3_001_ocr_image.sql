-- HYERA Core v0.3.3 (Alana) — OCR & Image Understanding.
-- Aditif dan aman dijalankan ulang. Tanpa kurung kurawal ganda di teks SQL.
-- Gambar TIDAK disimpan; hanya teks OCR (24 jam), kandidat kuitansi (24 jam), dan metadata (30 hari).
-- Rollback: v0.3.3_001_rollback.sql

BEGIN;

-- 1. Jenis dokumen 'image' + kolom album (D6)
ALTER TABLE public.hyera_document_logs
  ADD COLUMN IF NOT EXISTS media_group_id TEXT;

ALTER TABLE public.hyera_document_logs
  DROP CONSTRAINT IF EXISTS hyera_document_logs_doc_kind_check;
ALTER TABLE public.hyera_document_logs
  ADD CONSTRAINT hyera_document_logs_doc_kind_check CHECK (doc_kind IN ('pdf', 'spreadsheet', 'image'));

CREATE INDEX IF NOT EXISTS hyera_document_logs_media_group_idx
  ON public.hyera_document_logs (chat_id, media_group_id)
  WHERE media_group_id IS NOT NULL;

-- 2. Status baru: 'unreadable' (gambar kosong/terlalu buram) dan 'ocr_failed' (model error/timeout/keluaran tidak valid)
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

-- 3. Sumber teks per halaman (data lama = text_layer)
ALTER TABLE public.hyera_document_pages
  ADD COLUMN IF NOT EXISTS text_source TEXT NOT NULL DEFAULT 'text_layer',
  ADD COLUMN IF NOT EXISTS ocr_confidence NUMERIC;

ALTER TABLE public.hyera_document_pages
  DROP CONSTRAINT IF EXISTS hyera_document_pages_text_source_check;
ALTER TABLE public.hyera_document_pages
  ADD CONSTRAINT hyera_document_pages_text_source_check CHECK (text_source IN ('text_layer', 'ocr'));
ALTER TABLE public.hyera_document_pages
  DROP CONSTRAINT IF EXISTS hyera_document_pages_ocr_confidence_check;
ALTER TABLE public.hyera_document_pages
  ADD CONSTRAINT hyera_document_pages_ocr_confidence_check CHECK (ocr_confidence IS NULL OR (ocr_confidence >= 0 AND ocr_confidence <= 1));

-- 4. Kandidat hasil ekstraksi (kuitansi) yang sudah divalidasi kode, TTL 24 jam (D4)
CREATE TABLE IF NOT EXISTS public.hyera_document_extractions (
  doc_id      UUID        NOT NULL REFERENCES public.hyera_document_logs (doc_id) ON DELETE CASCADE,
  kind        TEXT        NOT NULL CHECK (kind IN ('receipt')),
  data        JSONB       NOT NULL,
  expires_at  TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_document_extractions_pkey PRIMARY KEY (doc_id, kind),
  CONSTRAINT hyera_document_extractions_expiry_check CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS hyera_document_extractions_expires_idx
  ON public.hyera_document_extractions (expires_at);

-- 5. Klaim slot album (D6). Telegram mengirim album sebagai update terpisah yang bisa diproses paralel,
--    jadi slot dibagikan secara atomik (advisory lock per chat+album) sebelum gambar diproses.
CREATE TABLE IF NOT EXISTS public.hyera_document_album_claims (
  chat_id         BIGINT      NOT NULL,
  media_group_id  TEXT        NOT NULL,
  source_ref      TEXT        NOT NULL,
  slot_no         INTEGER     NOT NULL CHECK (slot_no >= 1),
  expires_at      TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_document_album_claims_pkey PRIMARY KEY (chat_id, media_group_id, source_ref),
  CONSTRAINT hyera_document_album_claims_slot_key UNIQUE (chat_id, media_group_id, slot_no)
);

CREATE INDEX IF NOT EXISTS hyera_document_album_claims_expires_idx
  ON public.hyera_document_album_claims (expires_at);

CREATE OR REPLACE FUNCTION public.hyera_claim_album_slot(p_chat_id BIGINT, p_media_group_id TEXT, p_source_ref TEXT)
RETURNS INTEGER
LANGUAGE plpgsql
AS $fn$
DECLARE
  v_slot INTEGER;
BEGIN
  IF p_media_group_id IS NULL OR p_media_group_id = '' THEN
    RETURN 1;
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(p_chat_id::text || ':' || p_media_group_id, 0));
  SELECT c.slot_no INTO v_slot
  FROM public.hyera_document_album_claims c
  WHERE c.chat_id = p_chat_id AND c.media_group_id = p_media_group_id AND c.source_ref = p_source_ref;
  IF v_slot IS NOT NULL THEN
    RETURN v_slot;
  END IF;
  SELECT COALESCE(MAX(c.slot_no), 0) + 1 INTO v_slot
  FROM public.hyera_document_album_claims c
  WHERE c.chat_id = p_chat_id AND c.media_group_id = p_media_group_id;
  INSERT INTO public.hyera_document_album_claims (chat_id, media_group_id, source_ref, slot_no)
  VALUES (p_chat_id, p_media_group_id, p_source_ref, v_slot);
  RETURN v_slot;
END;
$fn$;

-- 6. Security hardening identik v0.3.0/v0.3.2
ALTER TABLE public.hyera_document_extractions   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_document_album_claims  ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_document_extractions  FROM anon, authenticated;
REVOKE ALL ON public.hyera_document_album_claims FROM anon, authenticated;
REVOKE ALL ON FUNCTION public.hyera_claim_album_slot(BIGINT, TEXT, TEXT) FROM PUBLIC, anon, authenticated;

COMMENT ON TABLE public.hyera_document_extractions IS
  'v0.3.3 Alana: kandidat kuitansi tervalidasi kode (data tidak tepercaya), TTL 24 jam. Gambar asli tidak disimpan.';
COMMENT ON TABLE public.hyera_document_album_claims IS
  'v0.3.3 Alana: klaim slot album Telegram (D6, maks 5 foto), TTL 24 jam.';

COMMIT;
