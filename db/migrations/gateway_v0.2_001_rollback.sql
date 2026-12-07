-- Rollback HYERA Gateway gateway-v0.2.0 — percakapan, pesan, job chat.
-- Matikan chat lebih dulu: GATEWAY_CHAT_ENABLED=0 lalu docker compose up -d hyera-gateway
-- (atau hentikan gateway). Menghapus seluruh riwayat chat App dan antrean job.
-- Tidak menyentuh identitas/perangkat gateway-v0.1, role hyera_gateway, maupun
-- tabel Core/Telegram (hyera_chat_histories dll.).

BEGIN;

DROP TABLE IF EXISTS public.hyera_messages;
DROP TABLE IF EXISTS public.hyera_jobs;
DROP TABLE IF EXISTS public.hyera_conversations;

COMMIT;
