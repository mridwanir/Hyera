# 🚀 Deploy `gateway-v0.2.0` — Langkah Owner (chat nyata)

| Atribut | Keterangan |
| :--- | :--- |
| Rancangan | [gateway-v0.2-design.md](gateway-v0.2-design.md) §3, §8, §12 Fase 5; brief [agent-prompt-gateway-v0.2.0.md](agent-prompt-gateway-v0.2.0.md) §3–§4 |
| Kode | [services/gateway/](../../services/gateway/), migrasi [gateway_v0.2_001_conversations_jobs.sql](../../db/migrations/gateway_v0.2_001_conversations_jobs.sql) + [rollback](../../db/migrations/gateway_v0.2_001_rollback.sql) |
| Prasyarat | `gateway-v0.1.0` sudah live ([gateway-v0.1-deploy.md](gateway-v0.1-deploy.md)) dengan owner terdaftar; branch gateway sudah di-push dan di-merge **setelah OK owner**; sisi n8n sudah siap (lihat "Bagian supervisor") sebelum chat dinyalakan |
| Siapa | Owner lewat SSH ke server (`/home/hyera-serv/hyera`) |

Tidak ada secret, password, chat ID, atau URL `*.ts.net` di dokumen ini. Nilai acak dibuat langsung di server dan **tidak dikirim ke chat**.

**Urutan penting:** migrasi **sebelum** container baru dibangun. `purge()` (dipanggil saat start, oleh CLI `pair`, dan oleh sweeper) menyentuh tabel baru; tanpa migrasi, start gateway mencatat peringatan `purge_failed` dan sweeper tidak bisa menutup job.

---

## 1. Ambil kode

```bash
cd /home/hyera-serv/hyera
git pull --ff-only
ls services/gateway db/migrations/gateway_v0.2_001_*
```

## 2. Migrasi tiga tabel

Tidak ada role atau password baru; role `hyera_gateway` dari v0.1 dipakai apa adanya.

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  sh -c 'psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.2_001_conversations_jobs.sql && psql "$SUPABASE_DB_URL"'
```

Di prompt `psql` yang terbuka:

```sql
-- 3 baris, rls = t:
SELECT relname, relrowsecurity AS rls FROM pg_class
 WHERE relname IN ('hyera_conversations','hyera_messages','hyera_jobs');
-- grant hyera_gateway (hanya tiga tabel ini yang baru):
SELECT table_name, string_agg(privilege_type, ',' ORDER BY privilege_type)
  FROM information_schema.role_table_grants
 WHERE grantee = 'hyera_gateway' AND table_name IN ('hyera_conversations','hyera_messages','hyera_jobs')
 GROUP BY table_name;
-- anon/authenticated tidak boleh punya grant (harus 0 baris):
SELECT table_name, grantee FROM information_schema.role_table_grants
 WHERE table_name IN ('hyera_conversations','hyera_messages','hyera_jobs')
   AND grantee IN ('anon','authenticated');
-- hyera_gateway tidak boleh punya akses ke tabel Core (harus 0 baris):
SELECT table_name FROM information_schema.role_table_grants
 WHERE grantee = 'hyera_gateway'
   AND table_name IN ('hyera_chat_histories','hyera_pending_confirmations');
\q
```

Grant yang diharapkan: `INSERT,SELECT,UPDATE` untuk `hyera_conversations`; `DELETE,INSERT,SELECT,UPDATE` untuk `hyera_jobs` dan `hyera_messages`. Migrasi aman dijalankan ulang.

## 3. Bangun container dengan chat mati, lalu buat percakapan

`GATEWAY_CHAT_ENABLED` belum diisi, jadi chat mati (`text_chat: false`); perilaku v0.1.0 tidak berubah.

```bash
cd /home/hyera-serv/hyera
docker compose up -d --build hyera-gateway
docker compose ps hyera-gateway          # tunggu STATUS "healthy"
docker exec hyera-gateway python -m gateway init-conversation
# "Percakapan personal-default dibuat." (atau "sudah ada": aman dijalankan ulang)
```

`init-conversation` hanya menyimpan penanda simbolik `telegram-owner`; chat ID tidak pernah disimpan di gateway.

## 4. Isi `.env` (empat variabel)

Nilai acak dibuat langsung ke `.env` tanpa ditampilkan:

```bash
cd /home/hyera-serv/hyera
grep -q '^GATEWAY_N8N_TOKEN=' .env       || echo "GATEWAY_N8N_TOKEN=$(openssl rand -hex 32)" >> .env
grep -q '^GATEWAY_N8N_HMAC_SECRET=' .env || echo "GATEWAY_N8N_HMAC_SECRET=$(openssl rand -hex 32)" >> .env
chmod 600 .env
```

Tambahkan dua baris ini dengan `nano .env` (URL boleh dikosongkan; bawaannya sudah benar):

```dotenv
GATEWAY_CHAT_ENABLED=1
# GATEWAY_N8N_URL=http://hyera-n8n:5678/webhook/hyera-app-intake
```

| Variabel | Wajib | Keterangan |
| :--- | :--- | :--- |
| `GATEWAY_CHAT_ENABLED` | tidak (bawaan `0`) | Kill switch. `0` → `text_chat: false`, `POST /messages` → `503 chat_unavailable`; membaca job, batal, dan riwayat tetap jalan. |
| `GATEWAY_N8N_URL` | tidak | Bawaan `http://hyera-n8n:5678/webhook/hyera-app-intake` (jaringan Docker `hyera-net`). |
| `GATEWAY_N8N_TOKEN` | bila chat aktif | ≥ 32 karakter acak. Nilai **sama** dengan kredensial Header Auth di n8n. |
| `GATEWAY_N8N_HMAC_SECRET` | bila chat aktif | ≥ 32 karakter acak. Nilai **sama** dengan secret HMAC di n8n. |

Bila chat aktif tetapi token/secret kosong atau terlalu pendek, gateway tetap start dengan `text_chat: false` dan satu baris log `chat_config_incomplete` (tanpa nilai).

Nilai token dan secret yang sama dimasukkan owner sendiri ke n8n (lihat bagian berikut). Baca dari terminal server milikmu, jangan salin ke chat:

```bash
grep -E '^GATEWAY_N8N_(TOKEN|HMAC_SECRET)=' .env
```

## 5. Teruskan variabel ke container (`docker-compose.yml`)

Service `hyera-gateway` di `docker-compose.yml` hanya meneruskan variabel yang tertulis di `environment`. Perubahan berikut **sudah ada di repo** (blok `hyera-gateway` saja; service lain, termasuk n8n, tidak disentuh) dan ikut terambil di langkah 1: tag image `hyera-gateway:0.2.0` dan empat baris di bawah `GATEWAY_TOKEN_PEPPER`:

```yaml
      - GATEWAY_CHAT_ENABLED=${GATEWAY_CHAT_ENABLED:-0}
      - GATEWAY_N8N_URL=${GATEWAY_N8N_URL:-http://hyera-n8n:5678/webhook/hyera-app-intake}
      - GATEWAY_N8N_TOKEN=${GATEWAY_N8N_TOKEN:-}
      - GATEWAY_N8N_HMAC_SECRET=${GATEWAY_N8N_HMAC_SECRET:-}
```

Tanpa nilai di `.env`, chat tetap mati (`GATEWAY_CHAT_ENABLED` bawaan `0`). Gateway sudah berada di `hyera-net`, jadi `hyera-n8n` terjangkau lewat nama container tanpa perubahan jaringan.

## 6. Bagian supervisor (dirujuk, tidak ditulis ulang)

Sisi n8n dikerjakan sesi supervisor dan dilengkapi owner. **Jangan menyalakan chat (`GATEWAY_CHAT_ENABLED=1`) sebelum semuanya selesai:**

- Env service n8n `NODE_FUNCTION_ALLOW_BUILTIN=crypto` (restart n8n terjadwal).
- Kredensial Header Auth n8n berisi `GATEWAY_N8N_TOKEN`, dan secret HMAC yang sama untuk verifikasi.
- Blok ingress cloudflared untuk `/webhook/hyera-app-*` (404 dari internet).
- Migrasi Core `v0.3.6_001_app_intake` dan workflow `Hyera App Intake` + pintu App di PA (`push_workflows.sh`).

## 7. Nyalakan chat dan cek

```bash
cd /home/hyera-serv/hyera
docker compose up -d --build hyera-gateway
docker compose ps hyera-gateway                  # healthy
docker stats --no-stream hyera-gateway           # MEM USAGE harus < 256MiB
docker logs --tail 20 hyera-gateway              # JSON per baris; tidak ada peringatan chat_config_incomplete
```

Cek `me.capabilities.text_chat`. Cara termudah: buka App di HP yang sudah pairing (layar Chat terbuka bila `true`). Alternatif lewat terminal server dengan perangkat uji sementara (memakai satu slot dari batas 2 perangkat; cabut sesudahnya):

```bash
CODE=$(docker exec hyera-gateway python -m gateway pair --no-qr | grep -oE '[0-9A-Z]{4}-[0-9A-Z]{4}' | head -1 | tr -d -)
TOKEN=$(curl -s -X POST http://127.0.0.1:8088/api/v1/auth/enroll -H 'Content-Type: application/json' \
  -d "{\"pairing_code\":\"$CODE\",\"device_name\":\"uji-server\",\"platform\":\"android\",\"app_version\":\"app-v0.2.0\"}" \
  | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')
curl -s http://127.0.0.1:8088/api/v1/me -H "Authorization: Bearer $TOKEN"; echo   # "text_chat":true
docker exec hyera-gateway python -m gateway devices      # catat device_id "uji-server"
docker exec hyera-gateway python -m gateway revoke <device_id> --reason uji_server
unset TOKEN CODE
```

Smoke test lewat tailnet dan regresi Telegram dilanjutkan bersama Claude Code (desain §12 Fase 6); itu di luar dokumen ini.

## Operasi harian

| Keperluan | Perintah |
| :--- | :--- |
| Log (tanpa teks pesan/token) | `docker logs --tail 100 hyera-gateway` |
| Job yang ditutup sweeper | `docker logs hyera-gateway 2>&1 \| grep job_swept` |
| Dispatch gagal ke n8n | `docker logs hyera-gateway 2>&1 \| grep -E 'dispatch_(failed\|noack_stop)'` |
| Kode pairing baru / daftar / cabut | lihat [gateway-v0.1-deploy.md](gateway-v0.1-deploy.md) |

Job `queued` yang tidak terkirim gagal `core_unavailable` setelah 60 detik **sejak menjadi giliran berikutnya** (bukan sejak dibuat): pesan yang menunggu di belakang job panjang tidak ikut gagal.

Job gagal dengan `core_unavailable` berarti n8n tidak membalas ack dua kali (n8n mati, URL/token/secret tidak cocok, atau jam server berbeda > 60 detik). Job `job_timeout` berarti PA belum menulis hasil dalam 180 detik; jawaban yang datang terlambat tetap muncul di riwayat.

## Rollback

Matikan chat saja (data tetap, Telegram tidak terpengaruh):

```bash
cd /home/hyera-serv/hyera
sed -i 's/^GATEWAY_CHAT_ENABLED=.*/GATEWAY_CHAT_ENABLED=0/' .env
docker compose up -d hyera-gateway
```

`text_chat` kembali `false` dan `POST /messages` dijawab `503 chat_unavailable`; sweeper tetap menutup job lama.

Kembali ke `gateway-v0.1.0` penuh: `git revert`/checkout kode lama, `docker compose up -d --build hyera-gateway`. Opsional hapus tiga tabel (**menghapus seluruh riwayat chat App dan antrean job**; identitas dan perangkat v0.1 tidak tersentuh):

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.2_001_rollback.sql
```

Hapus juga empat variabel `GATEWAY_CHAT_*`/`GATEWAY_N8N_*` dari `.env` bila tidak dipakai lagi. Migrasi Core, n8n, dan `hyera_chat_histories` tidak terpengaruh.
