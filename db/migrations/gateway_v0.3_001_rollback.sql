-- Rollback HYERA Gateway gateway-v0.3.0 — titipan berkas dan metadata lampiran.
-- Kembalikan dulu image gateway-v0.2.0 (atau hentikan gateway): kode v0.3 membaca
-- kedua tabel ini walau unggah mati. Pesan dan job chat tidak tersentuh; riwayat
-- pesan lampiran akan tampil tanpa lampiran. Berkas di volume dihapus terpisah.

BEGIN;

DROP TABLE IF EXISTS public.hyera_message_attachments;
DROP TABLE IF EXISTS public.hyera_uploads;

COMMIT;
