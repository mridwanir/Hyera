-- =============================================================================
-- Rollback HYERA Core v0.4.0_001 — hapus registry Astrid dan 'registry_write'.
-- Jalankan HANYA sesudah PA (tool registry + cabang Direct Confirm Registry) dan
-- Morning Briefing dikembalikan ke versi rollback yang dicatat di v0.4.0-design.md.
-- DATA REGISTRY HILANG: ekspor dulu bila perlu. Task Google tidak tersentuh.
-- Daftar action_type = definisi live sebelum migrasi (dibaca 15 Des 2026).
-- =============================================================================

BEGIN;

-- 1. Baris registry_write harus hilang sebelum CHECK lama dipasang
DELETE FROM public.hyera_pending_confirmations WHERE action_type = 'registry_write';
DELETE FROM public.hyera_action_log WHERE action_type = 'registry_write';

ALTER TABLE public.hyera_pending_confirmations
  DROP CONSTRAINT IF EXISTS hyera_pending_confirmations_action_type_check;
ALTER TABLE public.hyera_pending_confirmations
  ADD CONSTRAINT hyera_pending_confirmations_action_type_check
  CHECK (action_type IN (
    'update_task_batch',
    'update_task_single',
    'create_task',
    'create_calendar_event',
    'log_cashflow',
    'quick_brain_dump',
    'create_email_draft',
    'update_cashflow',
    'delete_cashflow',
    'log_cashflow_category'
  ));

ALTER TABLE public.hyera_action_log
  DROP CONSTRAINT IF EXISTS hyera_action_log_action_type_check;
ALTER TABLE public.hyera_action_log
  ADD CONSTRAINT hyera_action_log_action_type_check
  CHECK (action_type IN (
    'log_cashflow',
    'create_task',
    'create_event',
    'update_task',
    'quick_brain_dump',
    'create_email_draft',
    'update_cashflow',
    'delete_cashflow',
    'create_category',
    'save_drive_file'
  ));

-- 2. Tabel registry (hyera_touch_updated_at milik v0.2.5, tidak dihapus)
DROP TABLE IF EXISTS public.hyera_project_items;
DROP TABLE IF EXISTS public.hyera_projects;
DROP TABLE IF EXISTS public.hyera_astrid_settings;
DROP FUNCTION IF EXISTS public.hyera_item_blocker_same_project();

COMMIT;
