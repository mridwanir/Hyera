-- =============================================================================
-- Rollback HYERA Core v0.3.8_001 — hapus indeks pengetahuan (RAG).
-- Jalankan HANYA sesudah tool search_knowledge dilepas dari PA dan pemicu indeks
-- dilepas dari Drive Save File (atau PA/Save File dikembalikan ke versi rollback),
-- dan workflow Knowledge Indexer dinonaktifkan.
-- File di Drive dan Brain Dump TIDAK tersentuh (indeks hanya salinan teks).
-- Ekstensi vector sengaja TIDAK di-drop (bisa dipakai objek lain; aman dibiarkan).
-- =============================================================================

BEGIN;

DROP TABLE IF EXISTS public.hyera_knowledge_chunks;
DROP TABLE IF EXISTS public.hyera_knowledge_docs;
DROP TABLE IF EXISTS public.hyera_knowledge_sync_log;

COMMIT;
