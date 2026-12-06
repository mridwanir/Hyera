-- =============================================================================
-- Rollback HYERA Core v0.3.5_001 — kembalikan riwayat chat dari arsip
-- Jalankan HANYA bila v0.3.5 dibatalkan. Matikan dulu node
-- "Archive Old Chat History" di "Hyera Cleanup - Document Cache Daily"
-- (atau restore versi Cleanup sebelum v0.3.5).
-- =============================================================================

BEGIN;

INSERT INTO public.hyera_chat_histories (id, session_id, message, created_at)
SELECT a.id, a.session_id, a.message, a.created_at
FROM public.hyera_chat_histories_archive a
ON CONFLICT (id) DO NOTHING;

DROP TABLE IF EXISTS public.hyera_chat_histories_archive;

COMMIT;
