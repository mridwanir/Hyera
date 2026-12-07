-- HYERA Gateway gateway-v0.2.0 — percakapan, pesan, job chat.
-- Rancangan: docs/app/gateway-v0.2-design.md §8.1-§8.2 dan brief agen gateway §3.4.
-- Prasyarat: gateway_v0.1_001_identity_devices.sql (hyera_users, hyera_devices, role hyera_gateway).
-- Aditif dan aman dijalankan ulang. Tanpa kurung kurawal ganda di teks SQL.
-- Baris hyera_conversations TIDAK disisipkan di sini: dibuat CLI init-conversation.
-- Rollback: gateway_v0.2_001_rollback.sql

BEGIN;

-- 1. Tabel
CREATE TABLE IF NOT EXISTS public.hyera_conversations (
  conversation_id  TEXT        PRIMARY KEY CHECK (char_length(conversation_id) BETWEEN 1 AND 64),
  user_id          UUID        NOT NULL REFERENCES public.hyera_users (user_id) ON DELETE CASCADE,
  legacy_binding   TEXT        NOT NULL CHECK (char_length(legacy_binding) BETWEEN 1 AND 32),
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- jobs lebih dulu karena hyera_messages.job_id merujuknya. jobs.message_id
-- sengaja tanpa FK (pesan user disisipkan sesudah job dalam satu transaksi);
-- hyera_jobs.assistant_message_id diisi n8n dan juga tanpa FK.
CREATE TABLE IF NOT EXISTS public.hyera_jobs (
  job_id               UUID        PRIMARY KEY,
  user_id              UUID        NOT NULL REFERENCES public.hyera_users (user_id) ON DELETE CASCADE,
  device_id            UUID        NOT NULL REFERENCES public.hyera_devices (device_id) ON DELETE CASCADE,
  conversation_id      TEXT        NOT NULL REFERENCES public.hyera_conversations (conversation_id) ON DELETE CASCADE,
  message_id           UUID        NOT NULL UNIQUE,
  idempotency_key      TEXT        NOT NULL CHECK (idempotency_key ~ '^[A-Za-z0-9_-]{8,64}$'),
  payload_hash         BYTEA       NOT NULL CHECK (octet_length(payload_hash) = 32),
  request_id           TEXT        NOT NULL CHECK (char_length(request_id) <= 64),
  correlation_id       TEXT        CHECK (correlation_id IS NULL OR char_length(correlation_id) <= 64),
  status               TEXT        NOT NULL CHECK (status IN (
                         'queued', 'running', 'succeeded', 'awaiting_confirmation',
                         'partial', 'failed', 'cancel_requested', 'cancelled')),
  error_code           TEXT        CHECK (error_code IS NULL OR error_code IN (
                         'core_unavailable', 'job_timeout', 'core_error', 'cancelled')),
  outcome_unknown      BOOLEAN     NOT NULL DEFAULT false,
  confirmation         JSONB,
  source_status        TEXT        CHECK (source_status IS NULL OR char_length(source_status) <= 32),
  n8n_execution_id     TEXT        CHECK (n8n_execution_id IS NULL OR char_length(n8n_execution_id) <= 64),
  assistant_message_id UUID,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  dispatched_at        TIMESTAMPTZ,
  finished_at          TIMESTAMPTZ,
  cancel_requested_at  TIMESTAMPTZ,
  CONSTRAINT hyera_jobs_idempotency_unique UNIQUE (device_id, idempotency_key)
);

CREATE TABLE IF NOT EXISTS public.hyera_messages (
  message_id           UUID        PRIMARY KEY,
  seq                  BIGSERIAL   NOT NULL UNIQUE,
  conversation_id      TEXT        NOT NULL REFERENCES public.hyera_conversations (conversation_id) ON DELETE CASCADE,
  user_id              UUID        NOT NULL REFERENCES public.hyera_users (user_id) ON DELETE CASCADE,
  role                 TEXT        NOT NULL CHECK (role IN ('user', 'assistant')),
  text                 TEXT        NOT NULL CHECK (char_length(text) <= 16000),
  job_id               UUID        REFERENCES public.hyera_jobs (job_id) ON DELETE SET NULL,
  reply_to_message_id  UUID,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. Indeks
CREATE INDEX IF NOT EXISTS hyera_messages_conv_seq_idx
  ON public.hyera_messages (conversation_id, seq DESC);
CREATE INDEX IF NOT EXISTS hyera_messages_job_idx
  ON public.hyera_messages (job_id) WHERE job_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS hyera_messages_created_idx
  ON public.hyera_messages (created_at);
-- Dispatcher dan sweeper hanya melihat job aktif.
CREATE INDEX IF NOT EXISTS hyera_jobs_active_idx
  ON public.hyera_jobs (created_at) WHERE status IN ('queued', 'running', 'cancel_requested');
CREATE INDEX IF NOT EXISTS hyera_jobs_assistant_msg_idx
  ON public.hyera_jobs (assistant_message_id) WHERE assistant_message_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS hyera_jobs_created_idx
  ON public.hyera_jobs (created_at);

COMMENT ON TABLE public.hyera_conversations IS 'gateway-v0.2.0: satu baris personal-default; hanya penanda simbolik, tanpa chat ID.';
COMMENT ON TABLE public.hyera_messages IS 'gateway-v0.2.0: proyeksi bersih pesan user dan jawaban asisten untuk riwayat App, retensi 90 hari.';
COMMENT ON TABLE public.hyera_jobs IS 'gateway-v0.2.0: antrean job chat; n8n menulis hasil, gateway membaca dan menyapu timeout, retensi 30 hari.';

-- 3. Security hardening identik tabel HYERA lain
ALTER TABLE public.hyera_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_messages      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_jobs          ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.hyera_conversations, public.hyera_messages, public.hyera_jobs
  FROM anon, authenticated;
REVOKE ALL ON SEQUENCE public.hyera_messages_seq_seq FROM anon, authenticated;

-- 4. Hak minimum role hyera_gateway: hanya tiga tabel ini (design §8.2)
GRANT SELECT, INSERT, UPDATE ON public.hyera_conversations, public.hyera_messages,
                                public.hyera_jobs
  TO hyera_gateway;
GRANT DELETE ON public.hyera_messages, public.hyera_jobs TO hyera_gateway;
GRANT USAGE ON SEQUENCE public.hyera_messages_seq_seq TO hyera_gateway;

DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_conversations;
CREATE POLICY hyera_gateway_all ON public.hyera_conversations
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_messages;
CREATE POLICY hyera_gateway_all ON public.hyera_messages
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_jobs;
CREATE POLICY hyera_gateway_all ON public.hyera_jobs
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);

COMMIT;
