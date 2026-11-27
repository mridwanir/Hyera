-- =====================================================================
-- HYERA v0.2.5 Alya — ALYA-025-04 Basic action policy
-- Migration : v0.2.5_002_action_policy
-- Target    : Supabase PostgreSQL (database yang sama dengan hyera_chat_histories)
-- Desain    : docs/alya/v0.2.5-design-025-04.md §4.3 dan §3.6
--
-- Pelengkap: tabel hyera_pending_confirmations SUDAH dibuat pemilik pada
-- 27 Nov 2026 dari sketsa §4.3. File ini menambahkan bagian yang belum ada
-- (index, constraint, trigger, revoke), memperluas action_log untuk
-- 'update_task', dan membuat tabel kosakata policy.
--
-- Aman dijalankan ulang (IF NOT EXISTS / DROP ... IF EXISTS sebelum ADD).
-- Tidak menyentuh hyera_chat_histories. Jalankan sebagai role postgres.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 1. Pending confirmation (025-04 §4)
--    CREATE TABLE di bawah tidak melakukan apa pun bila tabel sudah ada.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.hyera_pending_confirmations (
  confirmation_id      UUID        NOT NULL DEFAULT gen_random_uuid(),
  chat_id              BIGINT      NOT NULL,
  thread_id            BIGINT,
  source_ref           TEXT        NOT NULL,          -- tg:<chat_id>:<message_id> pesan pemicu
  action_type          TEXT        NOT NULL,          -- update_task_batch | (R2 di masa depan)
  payload              JSONB       NOT NULL,          -- aksi lengkap yang akan dieksekusi
  payload_hash         TEXT        NOT NULL,
  summary              TEXT        NOT NULL,          -- preview yang ditampilkan ke user
  telegram_message_id  BIGINT,                        -- pesan preview Hyera
  status               TEXT        NOT NULL DEFAULT 'awaiting',
  confirmed_by_ref     TEXT,                          -- source_ref pesan "ya"/"batal"
  expires_at           TIMESTAMPTZ NOT NULL,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_pending_confirmations_pkey PRIMARY KEY (confirmation_id),
  CONSTRAINT hyera_pending_confirmations_status_check
    CHECK (status IN ('awaiting', 'executed', 'cancelled', 'expired', 'failed'))
);

ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_action_type_check;
ALTER TABLE public.hyera_pending_confirmations
  ADD CONSTRAINT hyera_pending_confirmations_action_type_check
  CHECK (action_type IN ('update_task_batch'));

ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_expiry_check;
ALTER TABLE public.hyera_pending_confirmations
  ADD CONSTRAINT hyera_pending_confirmations_expiry_check
  CHECK (expires_at > created_at);

-- Satu pesan preview Hyera hanya milik satu konfirmasi (reply "ya" ke pesan itu)
CREATE UNIQUE INDEX IF NOT EXISTS hyera_pending_confirmations_message_idx
  ON public.hyera_pending_confirmations (chat_id, telegram_message_id)
  WHERE telegram_message_id IS NOT NULL;

-- Pending aktif terbaru per chat (balasan "ya" tanpa reply)
CREATE INDEX IF NOT EXISTS hyera_pending_confirmations_awaiting_idx
  ON public.hyera_pending_confirmations (chat_id, created_at DESC)
  WHERE status = 'awaiting';

-- Bind pesan preview setelah terkirim (UPDATE ... WHERE source_ref = ...)
CREATE INDEX IF NOT EXISTS hyera_pending_confirmations_source_idx
  ON public.hyera_pending_confirmations (source_ref);

DROP TRIGGER IF EXISTS hyera_pending_confirmations_touch ON public.hyera_pending_confirmations;
CREATE TRIGGER hyera_pending_confirmations_touch
  BEFORE UPDATE ON public.hyera_pending_confirmations
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();

COMMENT ON TABLE public.hyera_pending_confirmations IS
  'ALYA-025-04: aksi yang menunggu konfirmasi user. Payload tersimpan yang dieksekusi, bukan tafsir ulang LLM. Sekali pakai, kedaluwarsa 30 menit.';

-- ---------------------------------------------------------------------
-- 2. Action log: izinkan 'update_task' (Hyera Tool - Update Task Status)
-- ---------------------------------------------------------------------
ALTER TABLE public.hyera_action_log
  DROP CONSTRAINT IF EXISTS hyera_action_log_action_type_check;
ALTER TABLE public.hyera_action_log
  ADD CONSTRAINT hyera_action_log_action_type_check
  CHECK (action_type IN ('log_cashflow', 'create_task', 'create_event', 'update_task'));

-- ---------------------------------------------------------------------
-- 3. Kosakata policy (025-04 §3.6)
--    kind:
--      done   = penanda "sudah selesai"         (berisiko: menutup task)
--      negate = penunda / penyangkal            (aman: mencegah aksi)
--      agree  = menyetujui konfirmasi           (berisiko: mengeksekusi batch)
--      cancel = membatalkan konfirmasi          (aman: tidak ada aksi)
--    status:
--      active    = dipakai pencocokan
--      candidate = dipelajari, belum dipakai (menunggu bukti kedua / pemilik)
--      rejected  = ditolak pemilik; tidak pernah dipelajari ulang
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.hyera_policy_vocabulary (
  word          TEXT        NOT NULL,                -- sudah dinormalisasi (huruf kecil, tanpa huruf berulang)
  kind          TEXT        NOT NULL,
  status        TEXT        NOT NULL DEFAULT 'candidate',
  source        TEXT        NOT NULL DEFAULT 'learned',
  hits          INTEGER     NOT NULL DEFAULT 0,      -- berapa kali terbukti dari klarifikasi
  last_example  TEXT,                                -- potongan pesan terakhir (maks. 200 char)
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_policy_vocabulary_pkey PRIMARY KEY (word, kind),
  CONSTRAINT hyera_policy_vocabulary_kind_check
    CHECK (kind IN ('done', 'negate', 'agree', 'cancel')),
  CONSTRAINT hyera_policy_vocabulary_status_check
    CHECK (status IN ('active', 'candidate', 'rejected')),
  CONSTRAINT hyera_policy_vocabulary_source_check
    CHECK (source IN ('seed', 'learned', 'owner')),
  CONSTRAINT hyera_policy_vocabulary_word_check
    CHECK (word = lower(word) AND length(word) BETWEEN 1 AND 40),
  CONSTRAINT hyera_policy_vocabulary_example_len
    CHECK (last_example IS NULL OR length(last_example) <= 200)
);

CREATE INDEX IF NOT EXISTS hyera_policy_vocabulary_active_idx
  ON public.hyera_policy_vocabulary (kind)
  WHERE status = 'active';

DROP TRIGGER IF EXISTS hyera_policy_vocabulary_touch ON public.hyera_policy_vocabulary;
CREATE TRIGGER hyera_policy_vocabulary_touch
  BEFORE UPDATE ON public.hyera_policy_vocabulary
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();

COMMENT ON TABLE public.hyera_policy_vocabulary IS
  'ALYA-025-04: kosakata penanda selesai/penyangkal/setuju/batal. Seed + dipelajari dari klarifikasi; kata berisiko aktif setelah 2 bukti atau persetujuan pemilik.';

-- Seed (frasa multi-kata dicocokkan sebagai frasa utuh)
INSERT INTO public.hyera_policy_vocabulary (word, kind, status, source) VALUES
  ('udah','done','active','seed'), ('sudah','done','active','seed'), ('udh','done','active','seed'),
  ('sdh','done','active','seed'), ('selesai','done','active','seed'), ('beres','done','active','seed'),
  ('kelar','done','active','seed'), ('done','done','active','seed'), ('tuntas','done','active','seed'),
  ('rampung','done','active','seed'), ('sudah dikerjakan','done','active','seed'),
  ('sudah diikuti','done','active','seed'),
  ('belum','negate','active','seed'), ('blm','negate','active','seed'), ('nanti','negate','active','seed'),
  ('ntar','negate','active','seed'), ('otw','negate','active','seed'), ('lagi dikerjain','negate','active','seed'),
  ('sedang','negate','active','seed'), ('besok','negate','active','seed'), ('tidak','negate','active','seed'),
  ('nggak','negate','active','seed'), ('gak','negate','active','seed'), ('ga jadi','negate','active','seed'),
  ('batal','negate','active','seed'), ('not yet','negate','active','seed'),
  ('ya','agree','active','seed'), ('iya','agree','active','seed'), ('yes','agree','active','seed'),
  ('ok','agree','active','seed'), ('oke','agree','active','seed'), ('gas','agree','active','seed'),
  ('lanjut','agree','active','seed'), ('setuju','agree','active','seed'), ('betul','agree','active','seed'),
  ('bener','agree','active','seed'), ('boleh','agree','active','owner'),
  ('tidak','cancel','active','seed'), ('nggak','cancel','active','seed'), ('gak','cancel','active','seed'),
  ('batal','cancel','active','seed'), ('jangan','cancel','active','seed'), ('cancel','cancel','active','seed')
ON CONFLICT (word, kind) DO NOTHING;

-- ---------------------------------------------------------------------
-- 4. Row Level Security dan privilege (sama dengan migrasi 001)
-- ---------------------------------------------------------------------
ALTER TABLE public.hyera_pending_confirmations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_policy_vocabulary     ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.hyera_pending_confirmations FROM anon, authenticated;
REVOKE ALL ON public.hyera_policy_vocabulary     FROM anon, authenticated;

COMMIT;

-- =====================================================================
-- Verifikasi (jalankan terpisah setelah COMMIT)
-- =====================================================================
-- SELECT indexname FROM pg_indexes WHERE tablename = 'hyera_pending_confirmations';
--   → _pkey, _message_idx, _awaiting_idx, _source_idx
-- SELECT pg_get_constraintdef(oid) FROM pg_constraint
--  WHERE conname = 'hyera_action_log_action_type_check';
--   → ... 'update_task' ...
-- SELECT kind, count(*) FROM public.hyera_policy_vocabulary WHERE status = 'active' GROUP BY kind;
--   → agree 11, cancel 6, done 12, negate 14

-- =====================================================================
-- Rollback (hanya jika perlu)
-- =====================================================================
-- BEGIN;
-- DROP TABLE IF EXISTS public.hyera_policy_vocabulary;
-- DROP TABLE IF EXISTS public.hyera_pending_confirmations;
-- ALTER TABLE public.hyera_action_log DROP CONSTRAINT IF EXISTS hyera_action_log_action_type_check;
-- ALTER TABLE public.hyera_action_log ADD CONSTRAINT hyera_action_log_action_type_check
--   CHECK (action_type IN ('log_cashflow', 'create_task', 'create_event'));
-- COMMIT;
-- Catatan: rollback constraint action_log gagal bila sudah ada baris 'update_task';
-- hapus atau ubah baris itu dulu.

-- =====================================================================
-- Retensi (dijadwalkan nanti, ALYA-025-09)
-- =====================================================================
-- UPDATE public.hyera_pending_confirmations SET status = 'expired'
--  WHERE status = 'awaiting' AND expires_at < now();
-- DELETE FROM public.hyera_pending_confirmations WHERE created_at < now() - interval '30 days';
