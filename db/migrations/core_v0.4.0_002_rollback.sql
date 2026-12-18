-- =============================================================================
-- Rollback HYERA Core v0.4.0_002 — hapus estimasi per task dan ikatan App ke pesan proaktif.
-- Jalankan HANYA sesudah workflow yang memakainya dikembalikan ke versi rollback yang
-- dicatat (Astrid Plan baca estimasi, estimate_write, sub-workflow proyeksi, dua node PA).
-- DATA ESTIMASI HILANG; tabel Google Tasks dan registry tidak tersentuh. Pesan yang sudah
-- diproyeksikan ke hyera_messages tetap ada (hanya ikatan app_message_ref yang dihapus).
-- =============================================================================

BEGIN;

DROP INDEX IF EXISTS public.hyera_checkin_state_app_ref_uq;
ALTER TABLE public.hyera_checkin_state DROP CONSTRAINT IF EXISTS hyera_checkin_state_app_ref_check;
ALTER TABLE public.hyera_checkin_state DROP COLUMN IF EXISTS app_message_ref;

DROP TABLE IF EXISTS public.hyera_task_estimates;

COMMIT;

-- Verifikasi (harus 0 baris untuk keduanya):
--   SELECT relname FROM pg_class WHERE relname = 'hyera_task_estimates';
--   SELECT column_name FROM information_schema.columns
--    WHERE table_name = 'hyera_checkin_state' AND column_name = 'app_message_ref';
