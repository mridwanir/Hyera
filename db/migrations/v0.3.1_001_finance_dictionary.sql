-- HYERA Core v0.3.1 (Alana) — Cashflow Correction & Category Governance
-- Migrasi aditif: tabel kamus kategori/akun, kolom attempts, dan perluasan constraint action_type.
-- Aman dijalankan ulang (idempotent). Tanpa kurung kurawal ganda di teks SQL.

BEGIN;

-- 1. Kamus kategori & akun cashflow
CREATE TABLE IF NOT EXISTS public.hyera_finance_dictionary (
  entry_id     UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  kind         TEXT        NOT NULL CHECK (kind IN ('category', 'account')),
  tipe         TEXT        NOT NULL CHECK (tipe IN ('Expense', 'Income', 'Both')),
  name         TEXT        NOT NULL CHECK (length(name) BETWEEN 2 AND 40),
  aliases      TEXT[]      NOT NULL DEFAULT ARRAY[]::text[],
  status       TEXT        NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'retired')),
  source       TEXT        NOT NULL DEFAULT 'seed' CHECK (source IN ('seed', 'owner')),
  created_ref  TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT hyera_finance_dictionary_unique UNIQUE (kind, tipe, name)
);

CREATE INDEX IF NOT EXISTS hyera_finance_dictionary_kind_status_idx
  ON public.hyera_finance_dictionary (kind, status);

-- 2. Seed 8 kategori (Both) + alias awal (D4)
INSERT INTO public.hyera_finance_dictionary (kind, tipe, name, aliases, status, source)
VALUES
  ('category', 'Both', 'Makan & Minum', ARRAY['jajan', 'makan', 'minum', 'kopi', 'snack', 'sarapan', 'makan siang', 'makan malam']::text[], 'active', 'seed'),
  ('category', 'Both', 'Transportasi', ARRAY['ojol', 'gojek', 'grab', 'bensin', 'parkir', 'tol', 'transum']::text[], 'active', 'seed'),
  ('category', 'Both', 'Tagihan & Utilitas', ARRAY['listrik', 'pln', 'air', 'pdam', 'internet', 'wifi', 'pulsa', 'paket data', 'tagihan']::text[], 'active', 'seed'),
  ('category', 'Both', 'Belanja', ARRAY['shopping', 'kebutuhan', 'groceries', 'minimarket', 'supermarket']::text[], 'active', 'seed'),
  ('category', 'Both', 'Hiburan', ARRAY['nonton', 'bioskop', 'game', 'musik', 'streaming']::text[], 'active', 'seed'),
  ('category', 'Both', 'Operasional Project', ARRAY['server', 'domain', 'vps', 'cloud', 'tools', 'operasional']::text[], 'active', 'seed'),
  ('category', 'Both', 'Gaji & Freelance', ARRAY['gaji', 'salary', 'freelance', 'fee', 'bonus', 'pendapatan']::text[], 'active', 'seed'),
  ('category', 'Both', 'Lainnya', ARRAY[]::text[], 'active', 'seed')
ON CONFLICT (kind, tipe, name) DO NOTHING;

-- 3. Seed 10 akun Expense & 5 akun Income (ejaan persis existing; Umum tetap fallback di kode)
INSERT INTO public.hyera_finance_dictionary (kind, tipe, name, aliases, status, source)
VALUES
  ('account', 'Expense', 'Cash', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'QRIS BJB', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'QRIS Jago', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Bank Jago', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Bank Saqu', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Qris Bank Saqu', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Gopay', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Dana', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Qris Dana', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Expense', 'Qris Gopay', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Income', 'Bank BJB', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Income', 'Bank Jago', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Income', 'Bibit Reksadana', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Income', 'Bibit Saham', ARRAY[]::text[], 'active', 'seed'),
  ('account', 'Income', 'Crypto', ARRAY[]::text[], 'active', 'seed')
ON CONFLICT (kind, tipe, name) DO NOTHING;

-- 4. Kolom attempts pada hyera_pending_confirmations untuk F-ALANA-06
ALTER TABLE public.hyera_pending_confirmations
  ADD COLUMN IF NOT EXISTS attempts INT NOT NULL DEFAULT 0;

-- 5. Perluasan CHECK action_type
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
    'create_category'
  ));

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

-- 6. Security hardening identik v0.2.5/v0.3.0
ALTER TABLE public.hyera_finance_dictionary ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hyera_finance_dictionary FROM anon, authenticated;

COMMIT;
