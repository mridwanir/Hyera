-- HYERA Gateway gateway-v0.3.0 — titipan berkas sementara dan metadata lampiran.
-- Rancangan: docs/app/gateway-v0.3-design.md §4-§5 dan §4.4a-§4.4b.
-- Prasyarat: gateway_v0.1_001 dan gateway_v0.2_001.
-- Aditif dan aman dijalankan ulang. Tanpa kurung kurawal ganda di teks SQL.
-- Jalankan SEBELUM image gateway-v0.3.0 dinyalakan: riwayat, job, dan sweeper
-- membaca tabel ini walau fitur unggah mati.
-- Rollback: gateway_v0.3_001_rollback.sql
--
-- n8n: tidak ada GRANT baru. n8n memakai akun Postgres yang sudah ada (spike
-- gateway-v0.2 §12.1) untuk menulis hyera_message_attachments.transcript pada
-- penulisan hasil yang sama dengan jawaban. Runbook memeriksa haknya.

BEGIN;

-- 1. Titipan. Byte berkas ada di volume, bukan di database; nama berkas di disk = upload_id.
CREATE TABLE IF NOT EXISTS public.hyera_uploads (
  upload_id        UUID        PRIMARY KEY,
  user_id          UUID        NOT NULL REFERENCES public.hyera_users (user_id) ON DELETE CASCADE,
  device_id        UUID        NOT NULL REFERENCES public.hyera_devices (device_id) ON DELETE CASCADE,
  idempotency_key  TEXT        NOT NULL CHECK (idempotency_key ~ '^[A-Za-z0-9_-]{8,64}$'),
  sha256           BYTEA       NOT NULL CHECK (octet_length(sha256) = 32),
  size             INTEGER     NOT NULL CHECK (size BETWEEN 1 AND 20971520),
  mime             TEXT        NOT NULL CHECK (char_length(mime) BETWEEN 1 AND 100),
  kind             TEXT        NOT NULL CHECK (kind IN ('pdf', 'image', 'spreadsheet', 'audio')),
  name             TEXT        NOT NULL CHECK (char_length(name) BETWEEN 1 AND 200),
  duration_ms      INTEGER     CHECK (duration_ms IS NULL OR duration_ms BETWEEN 1 AND 120000),
  status           TEXT        NOT NULL CHECK (status IN (
                     'stored', 'attached', 'fetched', 'deleted', 'expired')),
  message_id       UUID        REFERENCES public.hyera_messages (message_id) ON DELETE SET NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at       TIMESTAMPTZ NOT NULL,
  deleted_at       TIMESTAMPTZ,
  CONSTRAINT hyera_uploads_idempotency_unique UNIQUE (device_id, idempotency_key)
);

-- 2. Metadata lampiran pesan, hidup selama pesannya (ADR-APP-005).
CREATE TABLE IF NOT EXISTS public.hyera_message_attachments (
  message_id   UUID     NOT NULL REFERENCES public.hyera_messages (message_id) ON DELETE CASCADE,
  position     SMALLINT NOT NULL CHECK (position BETWEEN 0 AND 4),
  upload_id    UUID     NOT NULL UNIQUE,
  kind         TEXT     NOT NULL CHECK (kind IN ('pdf', 'image', 'spreadsheet', 'audio')),
  mime         TEXT     NOT NULL CHECK (char_length(mime) BETWEEN 1 AND 100),
  name         TEXT     NOT NULL CHECK (char_length(name) BETWEEN 1 AND 200),
  size         INTEGER  NOT NULL CHECK (size BETWEEN 1 AND 20971520),
  duration_ms  INTEGER  CHECK (duration_ms IS NULL OR duration_ms BETWEEN 1 AND 120000),
  transcript   TEXT     CHECK (transcript IS NULL OR char_length(transcript) <= 16000),
  PRIMARY KEY (message_id, position)
);

-- 3. Indeks: sweeper hanya melihat titipan yang byte-nya masih ada.
CREATE INDEX IF NOT EXISTS hyera_uploads_live_idx
  ON public.hyera_uploads (expires_at) WHERE status IN ('stored', 'attached', 'fetched');
CREATE INDEX IF NOT EXISTS hyera_uploads_message_idx
  ON public.hyera_uploads (message_id) WHERE message_id IS NOT NULL;

COMMENT ON TABLE public.hyera_uploads IS 'gateway-v0.3.0: titipan berkas App; byte dihapus setelah diproses atau 24 jam.';
COMMENT ON TABLE public.hyera_message_attachments IS 'gateway-v0.3.0: metadata lampiran pesan App; transcript diisi n8n.';

-- 4. Security hardening identik tabel HYERA lain
ALTER TABLE public.hyera_uploads             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_message_attachments ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.hyera_uploads, public.hyera_message_attachments FROM anon, authenticated;

-- 5. Hak minimum role hyera_gateway. Lampiran tanpa UPDATE/DELETE: transcript
-- hanya dibaca gateway, penghapusan lewat ON DELETE CASCADE dari pesan.
GRANT SELECT, INSERT, UPDATE, DELETE ON public.hyera_uploads TO hyera_gateway;
GRANT SELECT, INSERT ON public.hyera_message_attachments TO hyera_gateway;

DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_uploads;
CREATE POLICY hyera_gateway_all ON public.hyera_uploads
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS hyera_gateway_all ON public.hyera_message_attachments;
CREATE POLICY hyera_gateway_all ON public.hyera_message_attachments
  FOR ALL TO hyera_gateway USING (true) WITH CHECK (true);

COMMIT;
