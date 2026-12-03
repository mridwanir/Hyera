# 🚀 Deploy `gateway-v0.1.0` — Langkah Owner (Fase 2–3)

| Atribut | Keterangan |
| :--- | :--- |
| Rancangan | [gateway-v0.1-design.md](gateway-v0.1-design.md) §4, §8, §9 |
| Kode | [services/gateway/](../../services/gateway/), migrasi [gateway_v0.1_001_identity_devices.sql](../../db/migrations/gateway_v0.1_001_identity_devices.sql) + [rollback](../../db/migrations/gateway_v0.1_001_rollback.sql) |
| Prasyarat | Branch gateway sudah di-push ke `origin/main` **setelah OK owner**; MagicDNS + HTTPS Certificates aktif di admin console Tailscale; nama mesin server generik (usul `hyera-gw`) |
| Siapa | Owner lewat SSH ke server (`/home/hyera-serv/hyera`) |

Tidak ada secret, password, atau URL `*.ts.net` di dokumen ini. Nilai dalam `<…>` diisi owner dan tidak dikirim ke chat.

**Catatan perubahan dari design §9 Fase 2:** migrasi dijalankan dengan `psql` (image `postgres:17-alpine` yang sudah dipakai `backup_db.sh`) memakai `SUPABASE_DB_URL` yang sudah ada di `.env`, bukan workflow `TEMP` n8n. Alasannya: password role `hyera_gateway` bisa diisi di sesi `psql` yang sama lewat `\password` (di-hash di sisi client, tidak masuk riwayat shell), dan tidak perlu membuat lalu mengarsipkan workflow uji. Alternatif setara: tempel isi berkas migrasi ke SQL editor Supabase.

---

## 1. Ambil kode

```bash
cd /home/hyera-serv/hyera
git pull --ff-only
ls services/gateway db/migrations/gateway_v0.1_001_*
```

## 2. Migrasi + password role (Fase 2)

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  sh -c 'psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.1_001_identity_devices.sql && psql "$SUPABASE_DB_URL"'
```

Di prompt `psql` yang terbuka setelah migrasi:

```sql
\password hyera_gateway
-- ketik password acak panjang dua kali (buat dulu mis. dengan: openssl rand -base64 30 | tr -d '/+=')

-- Verifikasi skema, RLS, grant, dan policy (harus 4 baris, rls = t):
SELECT relname, relrowsecurity AS rls FROM pg_class
 WHERE relname IN ('hyera_users','hyera_devices','hyera_pairing_codes','hyera_gateway_audit');
SELECT table_name, string_agg(privilege_type, ',' ORDER BY privilege_type)
  FROM information_schema.role_table_grants
 WHERE grantee = 'hyera_gateway' GROUP BY table_name;
-- anon/authenticated tidak boleh punya grant (harus 0 baris):
SELECT table_name, grantee FROM information_schema.role_table_grants
 WHERE table_name IN ('hyera_users','hyera_devices','hyera_pairing_codes','hyera_gateway_audit')
   AND grantee IN ('anon','authenticated');
SELECT rolname, rolsuper, rolbypassrls, rolcanlogin FROM pg_roles WHERE rolname = 'hyera_gateway';
\q
```

Grant yang diharapkan: `INSERT,SELECT,UPDATE` untuk `hyera_users` dan `hyera_devices`; `DELETE,INSERT,SELECT,UPDATE` untuk `hyera_pairing_codes` dan `hyera_gateway_audit`. `rolsuper = f`, `rolbypassrls = f`, `rolcanlogin = t`.

## 3. Isi `.env` server

Connection string memakai host/port/opsi yang sama dengan `SUPABASE_DB_URL`, tetapi user `hyera_gateway` dan password dari langkah 2. Bila `SUPABASE_DB_URL` memakai **pooler Supabase** (`*.pooler.supabase.com`), user-nya ditulis `hyera_gateway.<project_ref>`.

```bash
cd /home/hyera-serv/hyera
nano .env    # tambahkan baris di bawah, lalu simpan
```

```dotenv
GATEWAY_DB_URL=postgresql://hyera_gateway:<password>@<host>:<port>/postgres?sslmode=require
```

Pepper dibuat langsung ke `.env` tanpa ditampilkan:

```bash
grep -q '^GATEWAY_TOKEN_PEPPER=' .env || echo "GATEWAY_TOKEN_PEPPER=$(openssl rand -hex 32)" >> .env
chmod 600 .env
```

Mengganti pepper di kemudian hari membatalkan semua token dan kode pairing (perangkat harus pairing ulang).

## 4. Build dan jalankan container (Fase 3)

```bash
cd /home/hyera-serv/hyera
docker compose up -d --build hyera-gateway
docker compose ps hyera-gateway          # tunggu STATUS "healthy" (±40 detik)
curl -s http://127.0.0.1:8088/api/v1/health; echo
docker stats --no-stream hyera-gateway   # MEM USAGE harus < 256MiB
docker logs --tail 20 hyera-gateway      # log JSON; tidak boleh ada token/kode
```

Health yang benar: `{"api_contract_version":"v1","status":"ok"}`. `hyera-n8n` tidak ikut di-restart oleh perintah di atas.

## 5. Tailscale Serve (HTTPS `*.ts.net`)

```bash
sudo tailscale serve --bg --https=443 http://127.0.0.1:8088
tailscale serve status
```

Dari laptop/HP yang ada di tailnet: buka `https://<nama-mesin>.<tailnet>.ts.net/api/v1/health` — sertifikat harus sah tanpa peringatan. Simpan URL ini sendiri; jangan di-commit.

## 6. Buat owner

```bash
docker exec -it hyera-gateway python -m gateway init-owner --name "<nama tampilan di app>"
docker exec -it hyera-gateway python -m gateway devices   # "Belum ada perangkat terdaftar."
```

Selesai Fase 3. Kirim ke Claude Code cukup "sudah" (plus hasil `docker stats` dan status health), **bukan** URL `*.ts.net`. Fase 4 (smoke test lewat tailnet) dilanjutkan bersama; owner membuat kode pairing saat diminta:

```bash
docker exec -it hyera-gateway python -m gateway pair
```

## Operasi harian

| Keperluan | Perintah |
| :--- | :--- |
| Kode pairing baru (QR + kode teks, 10 menit) | `docker exec -it hyera-gateway python -m gateway pair` |
| Daftar perangkat | `docker exec -it hyera-gateway python -m gateway devices` |
| Cabut perangkat (HP hilang) | `docker exec -it hyera-gateway python -m gateway revoke <device_id> --reason hp_hilang` |
| Log | `docker logs --tail 100 hyera-gateway` |

## Rollback

```bash
cd /home/hyera-serv/hyera
docker compose stop hyera-gateway
sudo tailscale serve reset
# Opsional, hapus tabel + role (semua perangkat harus pairing ulang setelahnya):
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.1_001_rollback.sql
```

Telegram, n8n, dan `hyera_chat_histories` tidak terpengaruh. Hapus juga `GATEWAY_DB_URL` dan `GATEWAY_TOKEN_PEPPER` dari `.env` bila gateway tidak dipakai lagi.
