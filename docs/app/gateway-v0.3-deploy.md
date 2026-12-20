# 🚀 Deploy `gateway-v0.3.0` — Langkah Owner (berkas dan voice note dari App)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIJALANKAN` 15 Des 2026 · **Dijalankan owner 15 Desember 2026** (langkah 1–8 lulus; uji 20 MB `HTTP 200` ~16 dtk; smoke test job `succeeded`). Unggah menyala |
| Rancangan | [gateway-v0.3-design.md](gateway-v0.3-design.md) §3–§9 dan §4.4b; brief [agent-prompt-gateway-v0.3.0.md](agent-prompt-gateway-v0.3.0.md) |
| Kode | [services/gateway/](../../services/gateway/), migrasi [gateway_v0.3_001_uploads.sql](../../db/migrations/gateway_v0.3_001_uploads.sql) + [rollback](../../db/migrations/gateway_v0.3_001_rollback.sql) |
| Prasyarat | `gateway-v0.2.0` live; branch sudah di-push dan di-merge **setelah OK owner**. Core `v0.3.12` dibutuhkan sebelum unggah dinyalakan (langkah 7) |
| Siapa | Owner lewat SSH ke server (`/home/hyera-serv/hyera`) |

Tidak ada secret, password, chat ID, atau URL `*.ts.net` di dokumen ini. Nilai acak dibuat di server dan **tidak dikirim ke chat**.

**Urutan penting:** migrasi **sebelum** image baru dibangun. Riwayat, status job, dan sweeper membaca tabel baru walau unggah mati; tanpa migrasi, chat teks ikut rusak.

---

## 1. Ambil kode

```bash
cd /home/hyera-serv/hyera
git pull --ff-only
ls db/migrations/gateway_v0.3_001_*
```

## 2. Migrasi dua tabel

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  sh -c 'psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.3_001_uploads.sql && psql "$SUPABASE_DB_URL"'
```

Di prompt `psql`:

```sql
-- 2 baris, rls = t:
SELECT relname, relrowsecurity AS rls FROM pg_class
 WHERE relname IN ('hyera_uploads','hyera_message_attachments');
-- hyera_uploads: DELETE,INSERT,SELECT,UPDATE; hyera_message_attachments: INSERT,SELECT
SELECT table_name, string_agg(privilege_type, ',' ORDER BY privilege_type)
  FROM information_schema.role_table_grants
 WHERE grantee = 'hyera_gateway' AND table_name IN ('hyera_uploads','hyera_message_attachments')
 GROUP BY table_name;
-- harus 0 baris:
SELECT table_name, grantee FROM information_schema.role_table_grants
 WHERE table_name IN ('hyera_uploads','hyera_message_attachments')
   AND grantee IN ('anon','authenticated');
\q
```

**Hak n8n untuk transkrip.** Tidak ada `GRANT` baru. Jalankan sekali di node Postgres n8n (kredensial yang biasa dipakai) dan pastikan `bisa = true`:

```sql
SELECT has_column_privilege(current_user, 'public.hyera_message_attachments', 'transcript', 'UPDATE') AS bisa,
       (SELECT rolbypassrls FROM pg_roles WHERE rolname = current_user) AS bypass_rls;
```

Keduanya harus `true`. Bila tidak, hentikan dan laporkan ke supervisor.

## 3. Ubah `docker-compose.yml` (usulan, dipasang owner)

Hanya service `hyera-gateway` dan blok `volumes` baru. `ports` **tidak berubah**: port 8081 sengaja tidak dipublikasikan, jadi hanya terjangkau dari `hyera-net`.

```yaml
  hyera-gateway:
    image: hyera-gateway:0.3.0
    environment:
      # ...baris lama tetap, tambahkan:
      - GATEWAY_UPLOADS_ENABLED=${GATEWAY_UPLOADS_ENABLED:-0}
      - GATEWAY_UPLOAD_DIR=/data/uploads
      - GATEWAY_INTERNAL_TOKEN=${GATEWAY_INTERNAL_TOKEN:-}
      - GATEWAY_INTERNAL_PORT=8081
      - GATEWAY_ATTACHMENT_JOB_TIMEOUT_S=${GATEWAY_ATTACHMENT_JOB_TIMEOUT_S:-420}
    volumes:
      - hyera-gateway-uploads:/data/uploads

volumes:
  hyera-gateway-uploads:
```

`read_only: true`, `tmpfs: /tmp`, `mem_limit: 256m` tetap. Volume titipan **tidak** masuk backup (isinya paling lama 24 jam).

**Sudah di-commit ke repo oleh supervisor (15 Desember 2026)**, jadi langkah 1 (`git pull`) sudah membawanya; owner tidak perlu menyunting manual. Cek: `grep -n 'hyera-gateway:0.3.0\|GATEWAY_INTERNAL_PORT\|hyera-gateway-uploads' docker-compose.yml` (4 baris). Bila `git pull` menolak karena `docker-compose.yml` di server pernah disunting, simpan dulu salinannya (`cp docker-compose.yml /tmp/compose-lama.yml`), `git checkout -- docker-compose.yml`, ulangi `git pull`, lalu laporkan perbedaannya ke supervisor.

## 4. Token internal di `.env`

```bash
cd /home/hyera-serv/hyera
grep -q '^GATEWAY_INTERNAL_TOKEN=' .env || echo "GATEWAY_INTERNAL_TOKEN=$(openssl rand -hex 32)" >> .env
chmod 600 .env
```

`GATEWAY_UPLOADS_ENABLED` **jangan diisi dulu** (bawaan `0`).

## 5. Bangun dengan unggah mati, lalu cek

```bash
cd /home/hyera-serv/hyera
docker compose up -d --build hyera-gateway
docker compose ps hyera-gateway                 # healthy
docker logs --tail 20 hyera-gateway             # tidak ada error
docker port hyera-gateway                       # HANYA 8080 -> 127.0.0.1:8088
# Listener publik tidak mengenal rute internal (harus 404):
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8088/internal/v1/uploads/00000000-0000-0000-0000-000000000000
# Dari n8n, listener internal terjangkau dan menolak tanpa token (harus 401):
docker exec hyera-n8n wget -S -q -O /dev/null http://hyera-gateway:8081/internal/v1/uploads/00000000-0000-0000-0000-000000000000 2>&1 | grep HTTP
# Folder titipan milik uid 10001 dan bisa ditulis:
docker exec hyera-gateway sh -c 'ls -ld /data/uploads && touch /data/uploads/.cek && rm /data/uploads/.cek && echo ok'
```

Kirim satu pesan teks dari App: harus dijawab seperti biasa.

## 6. Uji batas unggah Tailscale Serve (wajib sebelum menyalakan unggah)

Tanpa mengubah gateway. Di server (port `18099` dan `8443` contoh; pilih yang kosong):

```bash
cat > /tmp/sink.py <<'PY'
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        n = 0
        left = int(self.headers.get('Content-Length', 0))
        while left > 0:
            b = self.rfile.read(min(65536, left))
            if not b:
                break
            n += len(b); left -= len(b)
        self.send_response(200); self.end_headers(); self.wfile.write(str(n).encode())
http.server.HTTPServer(('127.0.0.1', 18099), H).serve_forever()
PY
python3 /tmp/sink.py &
sudo tailscale serve --bg --https=8443 http://127.0.0.1:18099
```

Dari laptop yang tersambung Tailscale (ganti `<nama-server>`; jangan kirim nama itu ke chat):

```powershell
fsutil file createnew $env:TEMP\uji20mb.bin 20971520
```

```powershell
curl.exe -s -w " HTTP %{http_code} %{time_total}s`n" -X POST --data-binary "@$env:TEMP\uji20mb.bin" https://<nama-server>:8443/
```

Harapan: `20971520 HTTP 200`. Bersihkan: di server `sudo tailscale serve --https=8443 off`, `kill %1`, `rm /tmp/sink.py`; di laptop hapus `uji20mb.bin`. Laporkan cukup angka, kode HTTP, dan waktu. **Bila gagal, jangan lanjut ke langkah 8.** App harus mengunggah bertahap (perubahan kontrak).

## 7. Sisi n8n (dirujuk, dikerjakan agen workflow)

- Core `v0.3.12` sudah publish ([brief](../alana/agent-prompt-v0.3.12.md)).
- Kredensial Header Auth `Hyera Gateway Internal`: nama header `Authorization`, nilai `Bearer <GATEWAY_INTERNAL_TOKEN>`. Ganti nilai placeholder. Baca token dari terminal server, jangan salin ke chat:

```bash
grep -E '^GATEWAY_INTERNAL_TOKEN=' .env
```

## 8. Nyalakan unggah dan smoke test

```bash
cd /home/hyera-serv/hyera
grep -q '^GATEWAY_UPLOADS_ENABLED=' .env && sed -i 's/^GATEWAY_UPLOADS_ENABLED=.*/GATEWAY_UPLOADS_ENABLED=1/' .env || echo 'GATEWAY_UPLOADS_ENABLED=1' >> .env
docker compose up -d hyera-gateway
docker logs hyera-gateway 2>&1 | grep uploads_config_incomplete     # harus kosong
```

Perangkat uji sementara (memakai satu dari 2 slot; cabut sesudahnya):

```bash
CODE=$(docker exec hyera-gateway python -m gateway pair --no-qr | grep -oE '[0-9A-Z]{4}-[0-9A-Z]{4}' | head -1 | tr -d -)
TOKEN=$(curl -s -X POST http://127.0.0.1:8088/api/v1/auth/enroll -H 'Content-Type: application/json' \
  -d "{\"pairing_code\":\"$CODE\",\"device_name\":\"uji-server\",\"platform\":\"android\",\"app_version\":\"app-v0.3.0\"}" \
  | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')
curl -s http://127.0.0.1:8088/api/v1/me -H "Authorization: Bearer $TOKEN"; echo    # "attachments":true

printf 'tanggal,keterangan,jumlah\n2026-12-01,Contoh,10000\n' > /tmp/uji.csv
UP=$(curl -s -X POST http://127.0.0.1:8088/api/v1/uploads -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: text/csv' -H 'X-Upload-Name: uji.csv' -H 'Idempotency-Key: up-smoke-00000001' \
  --data-binary @/tmp/uji.csv | sed -n 's/.*"upload_id":"\([^"]*\)".*/\1/p')
curl -s -X POST http://127.0.0.1:8088/api/v1/messages -H "Authorization: Bearer $TOKEN" \
  -H 'Idempotency-Key: msg-smoke-00000001' -H 'Content-Type: application/json' \
  -d "{\"client_message_id\":\"msg-smoke-00000001\",\"conversation_id\":\"personal-default\",\"type\":\"attachment\",\"attachments\":[\"$UP\"],\"text\":\"Ini data uji, cukup sebutkan jumlahnya\"}"; echo
```

Salin `job_id` dari jawaban, tunggu, lalu cek:

```bash
curl -s http://127.0.0.1:8088/api/v1/jobs/<job_id> -H "Authorization: Bearer $TOKEN"; echo   # succeeded
docker exec hyera-gateway ls -A /data/uploads                  # hanya .tmp: byte sudah dihapus n8n
docker stats --no-stream hyera-gateway                         # < 256MiB
docker logs --tail 30 hyera-gateway                            # tanpa nama berkas/token
docker exec hyera-gateway python -m gateway devices            # catat device_id "uji-server"
docker exec hyera-gateway python -m gateway revoke <device_id> --reason uji_server
rm /tmp/uji.csv; unset TOKEN CODE UP
```

Uji HP dan regresi Telegram dilanjutkan bersama supervisor (desain §9 Fase 6).

## Operasi

| Keperluan | Perintah |
| :--- | :--- |
| Sapu titipan kedaluwarsa sekarang | `docker exec hyera-gateway python -m gateway sweep-uploads` |
| Isi folder titipan | `docker exec hyera-gateway ls -A /data/uploads` |
| Kejadian unggah (tanpa nama berkas) | `docker logs hyera-gateway 2>&1 \| grep '"event":"upload_'` |
| Sapu titipan gagal | `docker logs hyera-gateway 2>&1 \| grep upload_sweep_error` |

Ganti `GATEWAY_INTERNAL_TOKEN`: ubah `.env`, `docker compose up -d hyera-gateway`, lalu ubah kredensial n8n.

## Rollback

1. **Matikan unggah saja** (chat teks tetap): `GATEWAY_UPLOADS_ENABLED=0` di `.env`, `docker compose up -d hyera-gateway`. Lampiran yang sudah dikirim masih bisa diunduh n8n sampai selesai.
2. **Kembali ke `gateway-v0.2.0`:** kembalikan compose (tag `0.2.0`) dan kode, `docker compose up -d --build hyera-gateway`.
3. **Hapus tabel** (hanya sesudah langkah 2; menghapus metadata lampiran):

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/gateway_v0.3_001_rollback.sql
```

4. Buang volume bila tidak dipakai lagi: `docker volume ls | grep hyera-gateway-uploads`, lalu `docker volume rm <nama>`.
