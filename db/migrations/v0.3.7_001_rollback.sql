-- =============================================================================
-- Rollback HYERA Core v0.3.7_001 — hapus log export dan peran folder export_root.
-- Jalankan HANYA sesudah tool Export Document dilepas dari cluster Finance/Workspace.
-- Folder Hyera/Ekspor dan file di Drive TIDAK dihapus.
-- =============================================================================

BEGIN;

DROP TABLE IF EXISTS public.hyera_exports;

DELETE FROM public.hyera_drive_folders WHERE role = 'export_root';
DELETE FROM public.hyera_drive_category_folders WHERE name = '_ekspor';
ALTER TABLE public.hyera_drive_folders
  DROP CONSTRAINT IF EXISTS hyera_drive_folders_role_check;
ALTER TABLE public.hyera_drive_folders
  ADD CONSTRAINT hyera_drive_folders_role_check
  CHECK (role IN ('root', 'archive_telegram', 'archive_category_root'));

COMMIT;
