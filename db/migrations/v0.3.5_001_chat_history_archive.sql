-- =============================================================================
-- HYERA Core v0.3.5 Alana — arsip riwayat chat lama (F-ALANA-34, latensi)
-- Target    : Supabase PostgreSQL (database yang sama dengan hyera_chat_histories)
-- Masalah   : node Postgres Chat Memory n8n memuat SEMUA baris satu sesi lalu
--             memotong 24 pesan terakhir di memori. Sesi owner berisi 1.351 baris
--             (616 kB) sehingga setiap pemuatan memakan 1,6-1,8 detik, dua kali
--             per pesan.
-- Perbaikan : baris yang lebih tua dari 200 baris terakhir per sesi dipindah ke
--             hyera_chat_histories_archive (tidak dihapus). Pemindahan yang sama
--             dijalankan harian oleh "Hyera Cleanup - Document Cache Daily".
-- Aman dijalankan ulang. Rollback: v0.3.5_001_rollback.sql.
-- =============================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS public.hyera_chat_histories_archive
  (LIKE public.hyera_chat_histories);

ALTER TABLE public.hyera_chat_histories_archive
  ADD COLUMN IF NOT EXISTS archived_at TIMESTAMPTZ NOT NULL DEFAULT now();

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'hyera_chat_histories_archive_pkey'
  ) THEN
    ALTER TABLE public.hyera_chat_histories_archive
      ADD CONSTRAINT hyera_chat_histories_archive_pkey PRIMARY KEY (id);
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_hyera_chat_histories_archive_session
  ON public.hyera_chat_histories_archive (session_id, id);

ALTER TABLE public.hyera_chat_histories_archive ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_chat_histories_archive FROM anon, authenticated;

-- Pindahkan semua baris di luar 200 baris terakhir per sesi.
WITH ranked AS (
  SELECT id, row_number() OVER (PARTITION BY session_id ORDER BY id DESC) AS rn
  FROM public.hyera_chat_histories
), moved AS (
  DELETE FROM public.hyera_chat_histories h
  USING ranked r
  WHERE h.id = r.id AND r.rn > 200
  RETURNING h.*
)
INSERT INTO public.hyera_chat_histories_archive
SELECT moved.*, now() FROM moved
ON CONFLICT (id) DO NOTHING;

COMMIT;
