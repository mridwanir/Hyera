-- =====================================================================
-- HYERA v0.2.5 Alya — ALYA-025-07 Error handling & recovery (E3)
-- Migration : v0.2.5_003_alert_log
-- Target    : Supabase PostgreSQL (database yang sama dengan hyera_chat_histories)
-- Desain    : docs/alya/v0.2.5-design-025-07.md §3.3 dan §3.6 no. 4
--
-- Pembatas frekuensi alert: satu baris per fingerprint (workflow|node|kategori).
-- Isi hanya metadata (tanpa isi chat, tanpa pesan error). Aman dijalankan ulang
-- (IF NOT EXISTS). Tidak menyentuh hyera_chat_histories. Jalankan sebagai role postgres.
-- Backup: tabel ini masuk cakupan ALYA-025-09 (Jalur A).
-- =====================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS public.hyera_alert_log (
  fingerprint     TEXT        NOT NULL,              -- <workflow_id>|<node>|<kategori>
  first_at        TIMESTAMPTZ NOT NULL DEFAULT now(), -- kejadian pertama
  last_at         TIMESTAMPTZ NOT NULL DEFAULT now(), -- kejadian terakhir
  last_sent_at    TIMESTAMPTZ NOT NULL DEFAULT now(), -- awal jendela 30 menit (alert terakhir yang dikirim)
  suppressed      INTEGER     NOT NULL DEFAULT 0,     -- kejadian ditahan sejak last_sent_at
  total           INTEGER     NOT NULL DEFAULT 1,     -- seluruh kejadian
  last_execution  TEXT,                               -- execution id terakhir (korelasi)
  CONSTRAINT hyera_alert_log_pkey PRIMARY KEY (fingerprint),
  CONSTRAINT hyera_alert_log_counts_check CHECK (suppressed >= 0 AND total >= 1)
);

CREATE INDEX IF NOT EXISTS hyera_alert_log_last_at_idx
  ON public.hyera_alert_log (last_at);

COMMENT ON TABLE public.hyera_alert_log IS
  'ALYA-025-07 E3: pembatas frekuensi alert (jendela 30 menit per fingerprint). Metadata saja.';

-- ---------------------------------------------------------------------
-- Row Level Security (pola sama dengan v0.2.5_001/002)
--   Supabase membuka schema public lewat Data API (anon/authenticated).
--   RLS tanpa policy menutup akses itu. n8n terhubung sebagai role pemilik
--   tabel (postgres), yang tidak terkena RLS, jadi workflow tetap berjalan.
--   Jika credential n8n memakai role lain, jalankan juga:
--     GRANT SELECT, INSERT, UPDATE ON public.hyera_alert_log TO <role_n8n>;
-- ---------------------------------------------------------------------
ALTER TABLE public.hyera_alert_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_alert_log FROM anon, authenticated;

COMMIT;

-- =====================================================================
-- Verifikasi (jalankan terpisah setelah COMMIT)
-- =====================================================================
-- SELECT column_name, data_type FROM information_schema.columns
--  WHERE table_schema = 'public' AND table_name = 'hyera_alert_log' ORDER BY ordinal_position;
--   → fingerprint, first_at, last_at, last_sent_at, suppressed, total, last_execution
--
-- SELECT relrowsecurity FROM pg_class WHERE relname = 'hyera_alert_log';
--   → true
--
-- SELECT has_table_privilege('anon', 'public.hyera_alert_log', 'SELECT');
--   → false

-- =====================================================================
-- Query yang dipakai node "Batasi Frekuensi" di Hyera Error Alert (referensi)
--   $1 = fingerprint, $2 = execution id. Satu statement, atomik per fingerprint.
--   kirim = true bila kejadian pertama atau jendela 30 menit sudah lewat;
--   ditahan_sebelumnya = jumlah kejadian yang ditahan di jendela sebelumnya.
-- =====================================================================
-- WITH old AS (
--   SELECT suppressed, last_sent_at FROM public.hyera_alert_log WHERE fingerprint = $1
-- ), up AS (
--   INSERT INTO public.hyera_alert_log AS t (fingerprint, last_execution)
--   VALUES ($1, $2)
--   ON CONFLICT (fingerprint) DO UPDATE SET
--     last_at        = now(),
--     total          = t.total + 1,
--     last_execution = EXCLUDED.last_execution,
--     suppressed     = CASE WHEN t.last_sent_at <= now() - interval '30 minutes' THEN 0 ELSE t.suppressed + 1 END,
--     last_sent_at   = CASE WHEN t.last_sent_at <= now() - interval '30 minutes' THEN now() ELSE t.last_sent_at END
--   RETURNING t.last_sent_at
-- )
-- SELECT (up.last_sent_at = now()) AS kirim,
--        COALESCE(old.suppressed, 0) AS ditahan_sebelumnya,
--        to_char(old.last_sent_at AT TIME ZONE 'Asia/Jakarta', 'HH24.MI') AS sejak_wib
-- FROM up LEFT JOIN old ON true;

-- =====================================================================
-- Rollback (hanya jika perlu)
-- =====================================================================
-- BEGIN;
-- DROP TABLE IF EXISTS public.hyera_alert_log;
-- COMMIT;
