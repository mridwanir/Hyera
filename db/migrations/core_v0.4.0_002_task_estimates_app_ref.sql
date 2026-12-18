-- =============================================================================
-- HYERA Core v0.4.0_002 — estimasi per task Google (F-ALANA-79) dan ikatan
-- pesan proaktif ke riwayat App (F-ALANA-72 bagian App).
-- Rancangan: docs/astrid/rencana-temuan-live-18-des.md §1.2 dan §2. Dijalankan OWNER, bukan agen.
-- Aditif dan aman dijalankan ulang (IF NOT EXISTS / DO-blok). Tanpa kurung kurawal ganda.
-- Prasyarat: v0.2.5_001_state_tables.sql (hyera_checkin_state, hyera_touch_updated_at),
--            core_v0.4.0_001_registry.sql. Rollback: core_v0.4.0_002_rollback.sql
-- Google Tasks TIDAK diubah: estimasi disimpan di tabel kecil ini, kunci = id Google Task (task_ref).
-- =============================================================================

BEGIN;

-- 1. Estimasi per task Google
CREATE TABLE IF NOT EXISTS public.hyera_task_estimates (
  task_ref          TEXT        NOT NULL,
  estimated_minutes INTEGER     NOT NULL,
  prev_minutes      INTEGER,
  write_ref         TEXT,
  source            TEXT        NOT NULL DEFAULT 'owner',
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_task_estimates_pkey PRIMARY KEY (task_ref),
  CONSTRAINT hyera_task_estimates_ref_check CHECK (char_length(task_ref) BETWEEN 1 AND 200),
  CONSTRAINT hyera_task_estimates_minutes_check CHECK (estimated_minutes BETWEEN 1 AND 480),
  CONSTRAINT hyera_task_estimates_prev_check CHECK (prev_minutes IS NULL OR prev_minutes BETWEEN 1 AND 480),
  CONSTRAINT hyera_task_estimates_write_ref_check CHECK (write_ref IS NULL OR char_length(write_ref) BETWEEN 1 AND 200),
  CONSTRAINT hyera_task_estimates_source_check CHECK (source IN ('owner'))
);

-- write_ref = penanda giliran penulisan (untuk "batal estimasi": hapus baris giliran itu
-- atau kembalikan prev_minutes); updated_at dipakai pembersihan baris yatim.
CREATE INDEX IF NOT EXISTS hyera_task_estimates_write_idx
  ON public.hyera_task_estimates (write_ref) WHERE write_ref IS NOT NULL;
CREATE INDEX IF NOT EXISTS hyera_task_estimates_updated_idx
  ON public.hyera_task_estimates (updated_at);

DROP TRIGGER IF EXISTS hyera_task_estimates_touch ON public.hyera_task_estimates;
CREATE TRIGGER hyera_task_estimates_touch
  BEFORE UPDATE ON public.hyera_task_estimates
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();

COMMENT ON TABLE public.hyera_task_estimates IS
  'v0.4.0 Astrid F-ALANA-79: estimasi menit per task Google (task_ref = id Google Task). Registry item.estimated_minutes menang bila keduanya ada. Tidak menyimpan judul task.';

-- 2. Keamanan identik tabel HYERA lain: RLS aktif tanpa policy, Data API ditutup.
--    n8n memakai role pemilik tabel (postgres), tidak terkena RLS. Gateway tidak diberi hak.
ALTER TABLE public.hyera_task_estimates ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_task_estimates FROM anon, authenticated;

-- 3. Ikatan balasan App ke pesan proaktif (briefing, check-in, weekly review)
--    app_message_ref = 'app:<uuid pesan di hyera_messages>', diisi sub-workflow proyeksi.
ALTER TABLE public.hyera_checkin_state
  ADD COLUMN IF NOT EXISTS app_message_ref TEXT;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'hyera_checkin_state_app_ref_check'
      AND conrelid = 'public.hyera_checkin_state'::regclass
  ) THEN
    ALTER TABLE public.hyera_checkin_state
      ADD CONSTRAINT hyera_checkin_state_app_ref_check
      CHECK (app_message_ref IS NULL
             OR app_message_ref ~ '^app:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
  END IF;
END
$$;

CREATE UNIQUE INDEX IF NOT EXISTS hyera_checkin_state_app_ref_uq
  ON public.hyera_checkin_state (chat_id, app_message_ref) WHERE app_message_ref IS NOT NULL;

COMMENT ON COLUMN public.hyera_checkin_state.app_message_ref IS
  'v0.4.0 F-ALANA-72: app:<message_id> pesan asisten di hyera_messages yang memproyeksikan pesan proaktif ini (NULL bila belum/tidak diproyeksikan).';

COMMIT;

-- =============================================================================
-- Verifikasi (jalankan terpisah setelah COMMIT):
--   SELECT relname, relrowsecurity AS rls FROM pg_class WHERE relname = 'hyera_task_estimates';
--     -- 1 baris, rls = t
--   SELECT count(*) FROM public.hyera_task_estimates;                    -- 0
--   SELECT column_name, data_type FROM information_schema.columns
--    WHERE table_name = 'hyera_checkin_state' AND column_name = 'app_message_ref';  -- 1 baris, text
--   SELECT count(*) FROM public.hyera_checkin_state WHERE app_message_ref IS NOT NULL;  -- 0
--   SELECT indexname FROM pg_indexes WHERE indexname IN
--     ('hyera_checkin_state_app_ref_uq','hyera_task_estimates_write_idx','hyera_task_estimates_updated_idx');  -- 3 baris
--   -- harus 0 baris (anon/authenticated tidak punya hak):
--   SELECT grantee, privilege_type FROM information_schema.role_table_grants
--    WHERE table_name = 'hyera_task_estimates' AND grantee IN ('anon', 'authenticated');
-- =============================================================================
