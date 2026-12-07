# 🧭 Runbook Server Gabungan — Chat App (Core `v0.3.6` B + `gateway-v0.2.0`)

| Atribut | Keterangan |
| :--- | :--- |
| Tujuan | Menyalakan chat App ke Core dalam satu sesi kerja server, dengan **satu kali restart n8n**. |
| Rincian | Gateway: [gateway-v0.2-deploy.md](gateway-v0.2-deploy.md) (dirujuk per langkah, tidak ditulis ulang). Core: [v0.3.6-design.md bagian B](../alana/v0.3.6-design.md). Desain: [gateway-v0.2-design.md](gateway-v0.2-design.md). |
| Siapa | Owner lewat SSH (`/home/hyera-serv/hyera`) dan editor n8n. Langkah bertanda **[supervisor]** dikerjakan Claude Code lewat MCP n8n sesudah owner memberi kabar. |
| Waktu | ±30–45 menit. Telegram berhenti ±1 menit saat restart n8n (langkah 4). |

Tidak ada secret, chat ID, atau URL tailnet di dokumen ini. Nilai acak dibuat di server dan **tidak dikirim ke chat**.

**Urutan wajib:**
- migrasi Core sebelum PA baru dipublikasikan;
- migrasi gateway sebelum container gateway baru dibangun;
- blok cloudflared sebelum `Hyera App Intake` dipublikasikan;
- chat App (`GATEWAY_CHAT_ENABLED=1`) dinyalakan paling akhir.

---

## 1. Ambil kode

```bash
cd /home/hyera-serv/hyera
git pull --ff-only
ls db/migrations/v0.3.6_001_* db/migrations/gateway_v0.2_001_*
grep -n 'NODE_FUNCTION_ALLOW_BUILTIN\|HYERA_APP_HMAC_SECRET' docker-compose.yml   # 2 baris di service n8n
```

## 2. Migrasi database (Core lalu gateway)

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  sh -c 'psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/v0.3.6_001_app_intake.sql \
      && psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.2_001_conversations_jobs.sql \
      && psql "$SUPABASE_DB_URL"'
```

Di prompt `psql`:

```sql
-- Core: 1 baris app_message_ref | text
SELECT column_name, data_type FROM information_schema.columns
 WHERE table_name = 'hyera_pending_confirmations' AND column_name = 'app_message_ref';
```

Lalu jalankan juga empat query cek di [gateway-v0.2-deploy.md §2](gateway-v0.2-deploy.md#2-migrasi-tiga-tabel), kemudian `\q`. Kedua migrasi additive dan aman dijalankan ulang.

## 3. Isi `.env` (token + secret, chat tetap mati)

```bash
cd /home/hyera-serv/hyera
grep -q '^GATEWAY_N8N_TOKEN=' .env       || echo "GATEWAY_N8N_TOKEN=$(openssl rand -hex 32)" >> .env
grep -q '^GATEWAY_N8N_HMAC_SECRET=' .env || echo "GATEWAY_N8N_HMAC_SECRET=$(openssl rand -hex 32)" >> .env
chmod 600 .env
grep -c '^GATEWAY_CHAT_ENABLED=1' .env   # harus 0 untuk sekarang
```

`GATEWAY_N8N_HMAC_SECRET` dipakai dua pihak: gateway, dan n8n lewat `HYERA_APP_HMAC_SECRET` di `docker-compose.yml`. Nilainya otomatis sama.

## 4. Restart n8n (satu kali, jadwalkan saat tidak memakai Telegram)

```bash
cd /home/hyera-serv/hyera
docker compose up -d n8n
docker compose ps n8n        # running
docker exec hyera-n8n sh -c 'test -n "$HYERA_APP_HMAC_SECRET" && echo secret-ok; echo "$NODE_FUNCTION_ALLOW_BUILTIN"'
# harus mencetak: secret-ok  lalu  crypto
```

Kirim satu pesan Telegram singkat (mis. "tes"). Hyera harus menjawab normal.

## 5. Kredensial Header Auth di n8n (editor n8n)

1. Di terminal server, tampilkan token **hanya di layar sendiri**: `grep '^GATEWAY_N8N_TOKEN=' .env`.
2. n8n → *Credentials* → *Create* → **Header Auth**. Nama: `Hyera Gateway Intake Bearer`. *Name* = `Authorization`. *Value* = `Bearer ` (dengan spasi) diikuti token tadi.
3. Buka workflow **Hyera App Intake** → node *App Intake Webhook* → pilih kredensial itu → *Save*. **Jangan publish.**
4. Bersihkan layar terminal (`clear`).

## 6. Blok jalur App di cloudflared

Path `/webhook/hyera-app-*` dan `/webhook-test/hyera-app-*` harus dijawab **404 oleh cloudflared** sebelum sampai ke n8n (GW16). Pilih sesuai cara tunnel dikelola.

**a. Tunnel dengan `config.yml` lokal:** tambahkan aturan ini **di atas** aturan `hyera.my.id` yang sudah ada, lalu restart cloudflared:

```yaml
ingress:
  - hostname: hyera.my.id
    path: ^/webhook(-test)?/hyera-app-
    service: http_status:404
  # ... aturan hyera.my.id → n8n yang sudah ada tetap di bawahnya
```

```bash
sudo systemctl restart cloudflared   # atau cara restart yang dipakai di server ini
```

**b. Tunnel yang dikelola dari dashboard Cloudflare (Zero Trust → Networks → Tunnels → Public hostname):**
1. Tambah *public hostname* `hyera.my.id` dengan *Path* `^/webhook(-test)?/hyera-app-` dan *Service* `HTTP_STATUS:404`.
2. Seret entri ini **ke atas** entri `hyera.my.id` yang sudah ada.

Bila ragu cara mana yang dipakai, jalankan `systemctl status cloudflared` dan kirim baris `ExecStart` ke supervisor **tanpa token**.

Cek dari luar (laptop/HP, bukan server). Jalankan sekarang dan sekali lagi sesudah langkah 7:

```bash
curl -s -o /dev/null -w '%{http_code}\n' -X POST https://hyera.my.id/webhook/hyera-app-intake
curl -s -X POST https://hyera.my.id/webhook/hyera-app-intake | head -c 200; echo
```

Harus `404` dan body **bukan** pesan n8n ("The requested webhook … is not registered").

## 7. [supervisor] Publikasi n8n

Beri kabar ke supervisor: "langkah 1–6 selesai". Supervisor lalu:
1. Memublikasikan PA `v0.3.6` B langkah 2 (pintu App; butuh migrasi langkah 2).
2. Menjalankan uji sintetis ke PA.
3. Memublikasikan `Hyera App Intake`.

Setelah itu:
- Owner mengulang cek internet langkah 6 (harus tetap 404 dari cloudflared, bukan `403` dari n8n).
- Owner mengirim satu pesan Telegram sebagai regresi.
- Owner menjalankan `push_workflows.sh` seperti biasa.

## 8. Gateway: bangun, buat percakapan, nyalakan chat

Ikuti [gateway-v0.2-deploy.md](gateway-v0.2-deploy.md):
1. **§3**: bangun dengan chat mati + `init-conversation`.
2. **§4**: tambahkan `GATEWAY_CHAT_ENABLED=1` (token/secret sudah ada dari langkah 3).
3. **§7**: bangun ulang, `docker stats` < 256 MiB, cek `text_chat: true`.

`docker-compose.yml` blok gateway (§5) sudah ada di repo.

## 9. [supervisor + owner] Smoke test

Supervisor memeriksa eksekusi n8n dan tabel job, sementara owner:
- membuat kode pairing bila perlu;
- memakai App `app-v0.1.4` (build dari agen App, Fase 5) atau perangkat uji sementara §7.

Kasus minimal:
- pesan biasa → jawaban;
- aksi tulis → kartu konfirmasi → Ya → tercatat sekali;
- Batal → tidak tercatat;
- Telegram tetap normal.

## Rollback (dari yang paling ringan)

| Masalah | Tindakan |
| :--- | :--- |
| Chat App bermasalah | `GATEWAY_CHAT_ENABLED=0` + `docker compose up -d hyera-gateway` ([gateway-v0.2-deploy.md Rollback](gateway-v0.2-deploy.md#rollback)) |
| Webhook App | Supervisor meng-unpublish `Hyera App Intake` |
| PA | Supervisor mengembalikan PA ke versi sebelum pintu App (tercatat di v0.3.6-design B.2) |
| Migrasi Core | `v0.3.6_001_rollback.sql`, **hanya sesudah PA dikembalikan** |
| Env n8n | Hapus dua baris di service n8n `docker-compose.yml`, `docker compose up -d n8n` |
