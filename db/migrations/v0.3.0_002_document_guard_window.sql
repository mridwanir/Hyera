-- HYERA Core v0.3.0 (Alana) — F-ALANA-08: jendela guard dokumen tingkat chat.
-- Guard has_untrusted_doc pada write tool tidak lagi hanya mencocokkan source_ref pesan saat ini,
-- tetapi juga dokumen 'processed' di chat yang sama yang diterima ATAU dibaca (Read Document Pages)
-- dalam 10 menit terakhir (semula 30 menit, dipersempit atas keputusan owner 2 Des 2026). Kolom last_read_at diperbarui oleh Hyera Tool - Read Document Pages.
-- Aditif dan aman dijalankan ulang. Tanpa kurung kurawal ganda di teks SQL.

BEGIN;

ALTER TABLE public.hyera_document_logs
  ADD COLUMN IF NOT EXISTS last_read_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS hyera_document_logs_chat_activity_idx
  ON public.hyera_document_logs (chat_id, created_at DESC);

COMMIT;

-- Ekspresi guard yang dipakai di Load Guard & Context (5 write tool) dan Batch Gate (Update Task Status),
-- dengan $1 = source_ref (tg:<chat_id>:<message_id>):
--
--   EXISTS (
--     SELECT 1 FROM public.hyera_document_logs d
--     WHERE d.source_ref = $1
--        OR ($1 LIKE 'tg:%'
--            AND d.chat_id::text = split_part($1, ':', 2)
--            AND d.status = 'processed'
--            AND GREATEST(d.created_at, COALESCE(d.last_read_at, d.created_at)) > now() - interval '10 minutes')
--   ) AS db_has_untrusted_doc
