-- =====================================================================
-- HYERA v0.2.5 Alya — ALYA-025-02 & ALYA-025-03 state tables
-- Migration : v0.2.5_001_state_tables
-- Target    : Supabase PostgreSQL (database yang sama dengan hyera_chat_histories)
-- Desain    : docs/alya/v0.2.5-design-025-02-03.md §3
--
-- Aman dijalankan ulang (IF NOT EXISTS). Tidak menyentuh hyera_chat_histories.
-- Jalankan di Supabase SQL Editor sebagai role postgres (default editor).
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 1. Intake dedup (025-02 lapis 1)
--    Satu update Telegram (chat + message) hanya diproses sekali.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.hyera_inbound_events (
  chat_id      BIGINT      NOT NULL,
  message_id   BIGINT      NOT NULL,
  update_id    BIGINT,
  received_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_inbound_events_pkey PRIMARY KEY (chat_id, message_id)
);

CREATE INDEX IF NOT EXISTS hyera_inbound_events_received_idx
  ON public.hyera_inbound_events (received_at);

COMMENT ON TABLE public.hyera_inbound_events IS
  'ALYA-025-02: dedup update Telegram. Retensi 30 hari.';

-- ---------------------------------------------------------------------
-- 2. Action log + idempotency (025-02 lapis 2)
--    idempotency_key = sha256(source_ref | action_type | item_no)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.hyera_action_log (
  action_id         UUID        NOT NULL DEFAULT gen_random_uuid(),
  idempotency_key   TEXT        NOT NULL,
  source_ref        TEXT        NOT NULL,           -- tg:<chat_id>:<message_id>
  action_type       TEXT        NOT NULL,           -- log_cashflow | create_task | create_event
  item_no           INTEGER     NOT NULL DEFAULT 1,
  payload           JSONB       NOT NULL,
  payload_hash      TEXT        NOT NULL,
  status            TEXT        NOT NULL DEFAULT 'pending',
  result_reference  TEXT,                           -- Ref baris sheet / task id / event id
  error             TEXT,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_action_log_pkey PRIMARY KEY (action_id),
  CONSTRAINT hyera_action_log_idempotency_key_key UNIQUE (idempotency_key),
  CONSTRAINT hyera_action_log_status_check
    CHECK (status IN ('pending', 'succeeded', 'failed')),
  CONSTRAINT hyera_action_log_action_type_check
    CHECK (action_type IN ('log_cashflow', 'create_task', 'create_event')),
  CONSTRAINT hyera_action_log_item_no_check CHECK (item_no >= 1)
);

CREATE INDEX IF NOT EXISTS hyera_action_log_source_idx
  ON public.hyera_action_log (source_ref);

CREATE INDEX IF NOT EXISTS hyera_action_log_pending_idx
  ON public.hyera_action_log (created_at)
  WHERE status = 'pending';

COMMENT ON TABLE public.hyera_action_log IS
  'ALYA-025-02: satu baris per aksi write; kunci idempotency mencegah write ganda dari event yang sama.';

-- updated_at otomatis
CREATE OR REPLACE FUNCTION public.hyera_touch_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS hyera_action_log_touch ON public.hyera_action_log;
CREATE TRIGGER hyera_action_log_touch
  BEFORE UPDATE ON public.hyera_action_log
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();

-- ---------------------------------------------------------------------
-- 3. Check-in reply binding (025-03)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.hyera_checkin_state (
  checkin_id             UUID        NOT NULL DEFAULT gen_random_uuid(),
  source_workflow        TEXT        NOT NULL,      -- checkin | weekly_review
  session_type           TEXT        NOT NULL,      -- midday | afternoon | evening | late | weekly
  chat_id                BIGINT      NOT NULL,
  thread_id              BIGINT,                    -- NULL untuk chat biasa
  telegram_message_id    BIGINT      NOT NULL,
  effective_session_key  TEXT        NOT NULL,      -- persis, termasuk awalan '='
  task_references        JSONB       NOT NULL DEFAULT '[]'::jsonb,  -- [{ref, task_id, title, due}]
  created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at             TIMESTAMPTZ NOT NULL,
  status                 TEXT        NOT NULL DEFAULT 'open',
  answered_at            TIMESTAMPTZ,
  CONSTRAINT hyera_checkin_state_pkey PRIMARY KEY (checkin_id),
  CONSTRAINT hyera_checkin_state_message_key UNIQUE (chat_id, telegram_message_id),
  CONSTRAINT hyera_checkin_state_source_check
    CHECK (source_workflow IN ('checkin', 'weekly_review')),
  CONSTRAINT hyera_checkin_state_status_check
    CHECK (status IN ('open', 'answered', 'expired')),
  CONSTRAINT hyera_checkin_state_refs_is_array
    CHECK (jsonb_typeof(task_references) = 'array'),
  CONSTRAINT hyera_checkin_state_expiry_check CHECK (expires_at > created_at)
);

-- Lookup check-in aktif terbaru per chat/thread (binding 'recent')
CREATE INDEX IF NOT EXISTS hyera_checkin_state_recent_idx
  ON public.hyera_checkin_state (chat_id, thread_id, created_at DESC);

COMMENT ON TABLE public.hyera_checkin_state IS
  'ALYA-025-03: pesan proaktif (Check-in/Weekly Review) dan task yang dirujuk, untuk binding balasan user.';

-- ---------------------------------------------------------------------
-- 4. Row Level Security
--    Supabase membuka tabel schema public lewat Data API (anon/authenticated).
--    RLS tanpa policy menutup akses itu. n8n terhubung sebagai role pemilik
--    tabel (postgres), yang tidak terkena RLS, jadi workflow tetap berjalan.
--    Jika credential n8n memakai role lain, beri tahu sebelum menjalankan.
-- ---------------------------------------------------------------------
ALTER TABLE public.hyera_inbound_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_action_log     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_checkin_state  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.hyera_inbound_events FROM anon, authenticated;
REVOKE ALL ON public.hyera_action_log     FROM anon, authenticated;
REVOKE ALL ON public.hyera_checkin_state  FROM anon, authenticated;

COMMIT;

-- =====================================================================
-- Verifikasi (jalankan terpisah setelah COMMIT)
-- =====================================================================
-- SELECT table_name FROM information_schema.tables
--  WHERE table_schema = 'public' AND table_name LIKE 'hyera_%' ORDER BY 1;
--   → hyera_action_log, hyera_chat_histories, hyera_checkin_state, hyera_inbound_events
--
-- SELECT relname, relrowsecurity FROM pg_class
--  WHERE relname IN ('hyera_inbound_events','hyera_action_log','hyera_checkin_state');
--   → relrowsecurity = true untuk ketiganya
--
-- SELECT current_user;   -- dari node Postgres n8n; harus pemilik tabel (postgres)

-- =====================================================================
-- Rollback (hanya jika perlu; menghapus seluruh state v0.2.5)
-- =====================================================================
-- BEGIN;
-- DROP TABLE IF EXISTS public.hyera_checkin_state;
-- DROP TABLE IF EXISTS public.hyera_action_log;
-- DROP TABLE IF EXISTS public.hyera_inbound_events;
-- DROP FUNCTION IF EXISTS public.hyera_touch_updated_at();
-- COMMIT;

-- =====================================================================
-- Retensi (dijadwalkan nanti, ALYA-025-09)
-- =====================================================================
-- DELETE FROM public.hyera_inbound_events WHERE received_at < now() - interval '30 days';
