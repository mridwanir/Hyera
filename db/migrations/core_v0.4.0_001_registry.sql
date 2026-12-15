-- =============================================================================
-- HYERA Core v0.4.0_001 — Astrid registry proyek (docs/astrid/v0.4.0-design.md §3)
-- Additive dan aman dijalankan ulang. Dijalankan OWNER, bukan agen.
-- Jalankan SEBELUM tool Astrid Registry dirujuk PA. Rollback: core_v0.4.0_001_rollback.sql
-- Daftar action_type di bawah disusun dari definisi LIVE (pg_get_constraintdef,
-- dibaca 15 Des 2026 lewat workflow TEMP SELECT) + 'registry_write'.
-- Registry TIDAK menyimpan status task Google (hanya task_ref). Tanpa data proyek sintetis.
-- =============================================================================

BEGIN;

-- 1. Proyek
CREATE TABLE IF NOT EXISTS public.hyera_projects (
  project_id       UUID        NOT NULL DEFAULT gen_random_uuid(),
  slug             TEXT        NOT NULL,
  name             TEXT        NOT NULL,
  goal_text        TEXT,
  priority         SMALLINT    NOT NULL DEFAULT 2,
  status           TEXT        NOT NULL DEFAULT 'active',
  blocker_text     TEXT,
  evidence_ref     TEXT,
  last_reviewed_at TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_projects_pkey PRIMARY KEY (project_id),
  CONSTRAINT hyera_projects_slug_key UNIQUE (slug),
  CONSTRAINT hyera_projects_slug_check CHECK (slug ~ '^[a-z0-9][a-z0-9-]{0,39}$'),
  CONSTRAINT hyera_projects_name_check CHECK (char_length(name) BETWEEN 1 AND 120),
  CONSTRAINT hyera_projects_goal_check CHECK (goal_text IS NULL OR char_length(goal_text) <= 500),
  CONSTRAINT hyera_projects_priority_check CHECK (priority BETWEEN 1 AND 3),
  CONSTRAINT hyera_projects_status_check CHECK (status IN ('active', 'blocked', 'done', 'archived')),
  CONSTRAINT hyera_projects_blocker_check CHECK (blocker_text IS NULL OR char_length(blocker_text) <= 300),
  CONSTRAINT hyera_projects_evidence_check CHECK (evidence_ref IS NULL OR char_length(evidence_ref) <= 200)
);

-- 2. Item proyek (milestone / next action)
CREATE TABLE IF NOT EXISTS public.hyera_project_items (
  item_id            UUID        NOT NULL DEFAULT gen_random_uuid(),
  project_id         UUID        NOT NULL,
  kind               TEXT        NOT NULL,
  title              TEXT        NOT NULL,
  due_date           DATE,
  priority           SMALLINT,
  status             TEXT        NOT NULL DEFAULT 'open',
  blocked_by_item_id UUID,
  task_ref           TEXT,
  estimated_minutes  INTEGER,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_project_items_pkey PRIMARY KEY (item_id),
  CONSTRAINT hyera_project_items_project_fk FOREIGN KEY (project_id)
    REFERENCES public.hyera_projects (project_id) ON DELETE CASCADE,
  CONSTRAINT hyera_project_items_blocker_fk FOREIGN KEY (blocked_by_item_id)
    REFERENCES public.hyera_project_items (item_id) ON DELETE SET NULL,
  CONSTRAINT hyera_project_items_kind_check CHECK (kind IN ('milestone', 'next_action')),
  CONSTRAINT hyera_project_items_title_check CHECK (char_length(title) BETWEEN 1 AND 160),
  CONSTRAINT hyera_project_items_priority_check CHECK (priority IS NULL OR priority BETWEEN 1 AND 3),
  CONSTRAINT hyera_project_items_status_check CHECK (status IN ('open', 'blocked', 'done', 'archived')),
  CONSTRAINT hyera_project_items_task_ref_check CHECK (task_ref IS NULL OR char_length(task_ref) BETWEEN 1 AND 200),
  CONSTRAINT hyera_project_items_estimate_check CHECK (estimated_minutes IS NULL OR estimated_minutes BETWEEN 1 AND 480),
  CONSTRAINT hyera_project_items_not_self_blocked CHECK (blocked_by_item_id IS NULL OR blocked_by_item_id <> item_id)
);

-- Satu task Google hanya boleh tertaut ke satu item
CREATE UNIQUE INDEX IF NOT EXISTS hyera_project_items_task_ref_uq
  ON public.hyera_project_items (task_ref) WHERE task_ref IS NOT NULL;
CREATE INDEX IF NOT EXISTS hyera_project_items_project_idx
  ON public.hyera_project_items (project_id) WHERE status IN ('open', 'blocked');

-- Item penghalang harus satu proyek dengan item yang terhalang
CREATE OR REPLACE FUNCTION public.hyera_item_blocker_same_project()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF NEW.blocked_by_item_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.hyera_project_items b
    WHERE b.item_id = NEW.blocked_by_item_id AND b.project_id = NEW.project_id
  ) THEN
    RAISE EXCEPTION 'blocked_by_item_id harus satu proyek dengan item';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS hyera_project_items_blocker_chk ON public.hyera_project_items;
CREATE TRIGGER hyera_project_items_blocker_chk
  BEFORE INSERT OR UPDATE OF blocked_by_item_id, project_id ON public.hyera_project_items
  FOR EACH ROW EXECUTE FUNCTION public.hyera_item_blocker_same_project();

-- 3. Pengaturan Astrid (default AS1, bisa diubah owner tanpa deploy)
CREATE TABLE IF NOT EXISTS public.hyera_astrid_settings (
  key        TEXT        NOT NULL,
  value      JSONB       NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_astrid_settings_pkey PRIMARY KEY (key)
);

INSERT INTO public.hyera_astrid_settings (key, value) VALUES
  ('capacity', '{"work_start":"09:00","work_end":"17:00","work_days":[1,2,3,4,5],"max_focus_min":240,"buffer_pct":25,"break_start":"12:00","break_end":"13:00","block_min":60,"block_max":90,"transition_min":10,"transition_max":15}'::jsonb)
ON CONFLICT (key) DO NOTHING;

-- 4. updated_at otomatis (fungsi hyera_touch_updated_at sudah ada sejak v0.2.5)
DROP TRIGGER IF EXISTS hyera_projects_touch ON public.hyera_projects;
CREATE TRIGGER hyera_projects_touch
  BEFORE UPDATE ON public.hyera_projects
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();
DROP TRIGGER IF EXISTS hyera_project_items_touch ON public.hyera_project_items;
CREATE TRIGGER hyera_project_items_touch
  BEFORE UPDATE ON public.hyera_project_items
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();
DROP TRIGGER IF EXISTS hyera_astrid_settings_touch ON public.hyera_astrid_settings;
CREATE TRIGGER hyera_astrid_settings_touch
  BEFORE UPDATE ON public.hyera_astrid_settings
  FOR EACH ROW EXECUTE FUNCTION public.hyera_touch_updated_at();

COMMENT ON TABLE public.hyera_projects IS
  'v0.4.0 Astrid: registry proyek. HYERA proyek pertama; proyek sintetis hanya di harness, tidak di tabel ini.';
COMMENT ON TABLE public.hyera_project_items IS
  'v0.4.0 Astrid: milestone/next action. Tidak menyimpan status task Google; hanya task_ref.';
COMMENT ON TABLE public.hyera_astrid_settings IS
  'v0.4.0 Astrid: parameter kapasitas (default AS1) yang bisa diubah owner.';

-- 5. Keamanan identik tabel HYERA lain: RLS aktif tanpa policy, Data API ditutup.
--    n8n memakai role pemilik tabel (postgres; terverifikasi 15 Des 2026), tidak terkena RLS.
--    Gateway tidak diberi hak apa pun (read model App dirancang sesudah data ada).
ALTER TABLE public.hyera_projects        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_project_items   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hyera_astrid_settings ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_projects, public.hyera_project_items, public.hyera_astrid_settings
  FROM anon, authenticated;

-- 6. Perluasan CHECK action_type: tambah 'registry_write' (daftar lain = definisi live 15 Des 2026)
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
    'log_cashflow_category',
    'registry_write'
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
    'save_drive_file',
    'registry_write'
  ));

COMMIT;

-- Verifikasi (SELECT):
-- SELECT tablename, rowsecurity FROM pg_tables WHERE tablename IN ('hyera_projects','hyera_project_items','hyera_astrid_settings');
-- SELECT key FROM public.hyera_astrid_settings;                 -- 'capacity'
-- SELECT count(*) FROM public.hyera_projects;                   -- 0 (HYERA diisi lewat chat ber-konfirmasi)
-- SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conname IN
--   ('hyera_pending_confirmations_action_type_check','hyera_action_log_action_type_check');
