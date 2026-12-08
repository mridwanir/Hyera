-- =============================================================================
-- HYERA Core v0.3.8_001 — Personal Knowledge Retrieval / RAG
-- (docs/alana/v0.3.8-design.md §5, keputusan K1–K6)
-- Additive dan aman dijalankan ulang. Jalankan SEBELUM workflow
-- "Hyera Tool - Knowledge Indexer" / "Hyera Tool - Knowledge Search" dipakai.
-- Rollback: v0.3.8_001_rollback.sql
--
-- Embedding: text-embedding-3-small (1536 dimensi), dicek di Fase 0 (eks. 2516).
-- Ekstensi vector dipasang di schema "extensions" (Supabase); search_path
-- koneksi n8n sudah memuat "extensions".
-- =============================================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS vector WITH SCHEMA extensions;

SET LOCAL search_path = public, extensions;

-- 1. Satu baris per sumber yang pernah dilihat indexer (file Drive Hyera atau Brain Dump).
--    Tanpa isi dokumen. source_key = id file Drive / id dokumen Brain Dump (hanya di DB,
--    tidak pernah dikeluarkan tool Search).
CREATE TABLE IF NOT EXISTS public.hyera_knowledge_docs (
  doc_id         UUID        NOT NULL DEFAULT gen_random_uuid(),
  source         TEXT        NOT NULL,
  source_key     TEXT        NOT NULL,
  name           TEXT        NOT NULL,
  folder_path    TEXT,
  mime_type      TEXT,
  modified_time  TIMESTAMPTZ,
  content_hash   TEXT,
  char_count     INTEGER,
  chunk_count    INTEGER     NOT NULL DEFAULT 0,
  status         TEXT        NOT NULL,
  skip_reason    TEXT,
  is_test        BOOLEAN     NOT NULL DEFAULT false,
  indexed_at     TIMESTAMPTZ,
  last_seen_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_knowledge_docs_pkey PRIMARY KEY (doc_id),
  CONSTRAINT hyera_knowledge_docs_source_key_uq UNIQUE (source, source_key),
  CONSTRAINT hyera_knowledge_docs_source_check CHECK (source IN ('drive', 'brain_dump')),
  CONSTRAINT hyera_knowledge_docs_status_check
    CHECK (status IN ('indexed', 'skipped', 'failed', 'deleted')),
  CONSTRAINT hyera_knowledge_docs_hash_check
    CHECK (content_hash IS NULL OR content_hash ~ '^[0-9a-f]{64}$')
);

CREATE INDEX IF NOT EXISTS hyera_knowledge_docs_status_idx
  ON public.hyera_knowledge_docs (status, source);

-- 2. Potongan teks (±1.000 karakter) + full-text (config simple) + embedding.
--    Potongan sebuah dokumen selalu diganti utuh dalam satu transaksi oleh indexer.
CREATE TABLE IF NOT EXISTS public.hyera_knowledge_chunks (
  chunk_id     BIGSERIAL   NOT NULL,
  doc_id       UUID        NOT NULL,
  chunk_no     INTEGER     NOT NULL,
  page_no      INTEGER,
  content      TEXT        NOT NULL,
  content_tsv  TSVECTOR    GENERATED ALWAYS AS (to_tsvector('simple'::regconfig, content)) STORED,
  embedding    vector(1536),
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_knowledge_chunks_pkey PRIMARY KEY (chunk_id),
  CONSTRAINT hyera_knowledge_chunks_doc_fk FOREIGN KEY (doc_id)
    REFERENCES public.hyera_knowledge_docs (doc_id) ON DELETE CASCADE,
  CONSTRAINT hyera_knowledge_chunks_doc_no_uq UNIQUE (doc_id, chunk_no),
  CONSTRAINT hyera_knowledge_chunks_len_check CHECK (char_length(content) BETWEEN 1 AND 4000)
);

CREATE INDEX IF NOT EXISTS hyera_knowledge_chunks_tsv_idx
  ON public.hyera_knowledge_chunks USING gin (content_tsv);

CREATE INDEX IF NOT EXISTS hyera_knowledge_chunks_embedding_idx
  ON public.hyera_knowledge_chunks USING hnsw (embedding vector_cosine_ops);

-- 3. Log ringkas per sinkron (jumlah saja, tanpa nama file atau isi).
CREATE TABLE IF NOT EXISTS public.hyera_knowledge_sync_log (
  sync_id        UUID        NOT NULL DEFAULT gen_random_uuid(),
  scope          TEXT        NOT NULL,
  trigger_kind   TEXT        NOT NULL,
  status         TEXT        NOT NULL,
  files_seen     INTEGER     NOT NULL DEFAULT 0,
  files_new      INTEGER     NOT NULL DEFAULT 0,
  files_changed  INTEGER     NOT NULL DEFAULT 0,
  files_same     INTEGER     NOT NULL DEFAULT 0,
  files_deleted  INTEGER     NOT NULL DEFAULT 0,
  files_skipped  INTEGER     NOT NULL DEFAULT 0,
  files_failed   INTEGER     NOT NULL DEFAULT 0,
  chunks_written INTEGER     NOT NULL DEFAULT 0,
  embed_tokens   INTEGER     NOT NULL DEFAULT 0,
  skip_reasons   JSONB,
  error_code     TEXT,
  started_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  finished_at    TIMESTAMPTZ,
  CONSTRAINT hyera_knowledge_sync_log_pkey PRIMARY KEY (sync_id),
  CONSTRAINT hyera_knowledge_sync_log_scope_check CHECK (scope IN ('all', 'file', 'test')),
  CONSTRAINT hyera_knowledge_sync_log_trigger_check
    CHECK (trigger_kind IN ('schedule', 'manual', 'save_file', 'harness')),
  CONSTRAINT hyera_knowledge_sync_log_status_check
    CHECK (status IN ('running', 'ok', 'partial', 'error'))
);

CREATE INDEX IF NOT EXISTS hyera_knowledge_sync_log_started_idx
  ON public.hyera_knowledge_sync_log (started_at DESC);

ALTER TABLE public.hyera_knowledge_docs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_knowledge_chunks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_knowledge_sync_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_knowledge_docs FROM anon, authenticated;
REVOKE ALL ON public.hyera_knowledge_chunks FROM anon, authenticated;
REVOKE ALL ON public.hyera_knowledge_sync_log FROM anon, authenticated;
REVOKE ALL ON SEQUENCE public.hyera_knowledge_chunks_chunk_id_seq FROM anon, authenticated;

COMMIT;
