# 🚀 Deploy `gateway-v0.4.0` — Langkah Owner (Finance baca-saja untuk App)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIJALANKAN` 20 Des 2026 · **Dijalankan owner 20 Desember 2026** (deploy dan smoke test; ringkasan di [status.md](../status.md)). Ditulis agen gateway 20 Des 2026 |
| Rancangan | [gateway-v0.4-design.md](gateway-v0.4-design.md) §2–§6; brief [agent-prompt-gateway-v0.4.0.md](agent-prompt-gateway-v0.4.0.md) |
| Kode | [services/gateway/](../../services/gateway/) (`gateway/reads.py`, `gateway/app.py`). **Tanpa migrasi database** |
| Prasyarat | `gateway-v0.3.0` live. Workflow n8n **Hyera App Read** sudah **dipublish** (path `hyera-app-read`; sisi n8n dikerjakan agen workflow). Branch sudah di-push dan di-merge setelah OK owner |
| Siapa | Owner lewat SSH ke server (`/home/hyera-serv/hyera`) |

Tidak ada secret, password, chat ID, atau URL `*.ts.net` di dokumen ini. Token, secret HMAC, dan nama server **tidak dikirim ke chat**. Gateway memakai `GATEWAY_N8N_TOKEN` dan `GATEWAY_N8N_HMAC_SECRET` yang **sudah ada** (sama dengan dispatch chat); tidak ada kredensial baru di n8n.

**Aturan keluaran terminal:** data keuangan tidak boleh tercetak. Semua smoke test di bawah hanya mencetak `status`, `freshness`, `partial_reasons`, dan kode HTTP. Jangan menjalankan `curl` ke `/api/v1/finance/*` tanpa fungsi `rd` di langkah 6, dan jangan menyalin keluaran lain ke chat.

---

## 1. Ambil kode

```bash
cd /home/hyera-serv/hyera
git pull --ff-only
grep -n '__version__' services/gateway/gateway/__init__.py     # "0.4.0"
```

## 2. Cek workflow App Read aktif (urutan wajib)

Gateway baru boleh dinyalakan setelah workflow **Hyera App Read** aktif di n8n. Di editor n8n: workflow aktif (toggle hijau), path webhook `hyera-app-read`, dan Header Auth memakai kredensial Bearer yang sama dengan App Intake. Sebelum langkah 7, gateway mati (`GATEWAY_FINANCE_READ_ENABLED=0`), jadi urutan ini tidak memengaruhi chat.

## 3. Ubah `docker-compose.yml` (usulan, dipasang oleh supervisor/owner; agen gateway tidak menyentuh berkas ini)

Hanya service `hyera-gateway`:

```yaml
  hyera-gateway:
    image: hyera-gateway:0.4.0          # sebelumnya 0.3.0
    environment:
      # ...baris lama tetap, tambahkan:
      # gateway-v0.4.0: Finance baca-saja (mati sampai diisi 1 di .env)
      - GATEWAY_FINANCE_READ_ENABLED=${GATEWAY_FINANCE_READ_ENABLED:-0}
      - GATEWAY_N8N_READ_URL=${GATEWAY_N8N_READ_URL:-http://hyera-n8n:5678/webhook/hyera-app-read}
      - GATEWAY_READ_TIMEOUT_S=${GATEWAY_READ_TIMEOUT_S:-5}
      - GATEWAY_READ_CACHE_TTL_S=${GATEWAY_READ_CACHE_TTL_S:-300}
      - GATEWAY_READ_RATE_PER_MIN=${GATEWAY_READ_RATE_PER_MIN:-30}
      - GATEWAY_READ_MAX_CONCURRENCY=${GATEWAY_READ_MAX_CONCURRENCY:-4}
      - GATEWAY_READ_MAX_CONCURRENCY_PER_DEVICE=${GATEWAY_READ_MAX_CONCURRENCY_PER_DEVICE:-2}
```

`ports`, `volumes`, `read_only`, `mem_limit: 256m`, dan `cpus` tidak berubah. Tidak ada volume baru: cache hanya di memori proses. Cek setelah `git pull`: `grep -n 'hyera-gateway:0.4.0\|GATEWAY_FINANCE_READ_ENABLED' docker-compose.yml` (2 baris).

## 4. Bangun dengan Finance **mati**, lalu cek

`.env` **tidak** diubah (bawaan `0`).

```bash
cd /home/hyera-serv/hyera
docker compose up -d --build hyera-gateway
docker compose ps hyera-gateway                 # healthy
docker logs --tail 20 hyera-gateway             # tidak ada error
docker logs hyera-gateway 2>&1 | grep -c finance_read_config_incomplete   # 0
docker port hyera-gateway                       # HANYA 8080 -> 127.0.0.1:8088
```

Kirim satu pesan teks dari App: harus dijawab seperti biasa (chat dan unggah tidak berubah).

## 5. Perangkat uji sementara dan cek kill switch

Memakai satu dari 2 slot perangkat; dicabut di langkah 9.

```bash
CODE=$(docker exec hyera-gateway python -m gateway pair --no-qr | grep -oE '[0-9A-Z]{4}-[0-9A-Z]{4}' | head -1 | tr -d -)
TOKEN=$(curl -s -X POST http://127.0.0.1:8088/api/v1/auth/enroll -H 'Content-Type: application/json' \
  -d "{\"pairing_code\":\"$CODE\",\"device_name\":\"uji-server\",\"platform\":\"android\",\"app_version\":\"app-v0.3.2\"}" \
  | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')
curl -s http://127.0.0.1:8088/api/v1/me -H "Authorization: Bearer $TOKEN" | jq '.capabilities'
```

Harapan: `finance_read: false` (dan `text_chat`/`attachments` seperti sebelumnya). Endpoint finance harus menjawab `503 feature_disabled`:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8088/api/v1/finance/summary -H "Authorization: Bearer $TOKEN"   # 503
```

## 6. Fungsi smoke test tanpa angka

Badan jawaban hanya disimpan di variabel shell sesaat, tidak ke berkas, dan hanya tiga field yang dicetak:

```bash
rd() {  # pemakaian: rd <path> [header tambahan]
  local OUT CODE
  OUT=$(curl -s -w '\n%{http_code}' "http://127.0.0.1:8088$1" -H "Authorization: Bearer $TOKEN" ${2:+-H "$2"})
  CODE=${OUT##*$'\n'}
  printf '%s' "${OUT%$'\n'*}" | jq -c '{status, freshness, partial_reasons, error: .code}'
  echo "HTTP $CODE"
}
```

## 7. Nyalakan Finance dan smoke test

```bash
cd /home/hyera-serv/hyera
grep -q '^GATEWAY_FINANCE_READ_ENABLED=' .env && sed -i 's/^GATEWAY_FINANCE_READ_ENABLED=.*/GATEWAY_FINANCE_READ_ENABLED=1/' .env || echo 'GATEWAY_FINANCE_READ_ENABLED=1' >> .env
docker compose up -d hyera-gateway
docker logs hyera-gateway 2>&1 | grep -c finance_read_config_incomplete   # 0
curl -s http://127.0.0.1:8088/api/v1/me -H "Authorization: Bearer $TOKEN" | jq '.capabilities.finance_read'   # true
```

Smoke test pertama: satu panggilan, lalu **periksa dulu bahwa outcome `upstream_auth` tidak muncul**. Outcome itu berarti n8n menolak kredensial gateway (Bearer salah = 403, HMAC salah = 401); ke App tetap `503 read_unavailable` (bukan 401, supaya App tidak logout), tetapi itu salah konfigurasi:

```bash
rd '/api/v1/finance/summary?period=this_month'
docker logs hyera-gateway 2>&1 | grep finance_read | grep -c upstream_auth      # HARUS 0; bila > 0 lihat "Bila gagal"
```

Lanjut bila langkah di atas bersih (harapan `HTTP 200`, `status` `ok` atau `empty`, `freshness` terisi):

```bash
rd '/api/v1/finance/summary?period=last_month'
rd '/api/v1/finance/transactions?period=this_month&limit=5'
rd '/api/v1/finance/portfolio'                       # boleh status "partial" bila ada posisi tanpa harga
rd '/api/v1/finance/summary?period=salah'            # HTTP 422, error invalid_period
rd '/api/v1/finance/summary?period=this_month' 'Cache-Control: no-cache'   # melewati cache
docker logs hyera-gateway 2>&1 | grep finance_read | jq -c '{op, outcome, cache}'
```

Log `finance_read` hanya memuat `op`, `outcome`, `cache`, `duration_ms`, `request_id`: tidak ada nominal, `ref`, atau isi jawaban. Panggilan kedua ke endpoint yang sama harus `cache: hit` (maks 5 menit, TTL absolut).

**Paritas dengan Chat** (angka sama dengan jawaban Chat untuk pertanyaan yang sama) diperiksa owner **di HP**, bukan di terminal. Tidak ada angka yang dicetak di sini.

Nilai batas (tidak perlu diubah): timeout 5 dtk, cache 300 dtk, 30 permintaan/menit/perangkat, 4 panggilan serentak total / 2 per perangkat.

## 8. Cek privasi sekali

```bash
docker exec hyera-gateway sh -c 'ls -A /data/uploads'      # tidak bertambah berkas baru dari Finance
curl -s -D - -o /dev/null http://127.0.0.1:8088/api/v1/finance/portfolio -H "Authorization: Bearer $TOKEN" | grep -i -E '^(cache-control|pragma)'
```

Harapan: `Cache-Control: no-store` dan `Pragma: no-cache`. Pastikan juga riwayat eksekusi n8n untuk **Hyera App Read** tidak menyimpan data (pengaturan simpan eksekusi `none`; diperiksa agen workflow).

## 9. Bersihkan perangkat uji

```bash
docker exec hyera-gateway python -m gateway devices            # catat device_id "uji-server"
docker exec hyera-gateway python -m gateway revoke <device_id> --reason uji_server
unset TOKEN CODE; unset -f rd
```

---

## Bila gagal

| Gejala | Arti dan tindakan |
| :--- | :--- |
| `outcome: upstream_auth` di log | n8n menolak kredensial gateway. Bandingkan `GATEWAY_N8N_TOKEN` / `GATEWAY_N8N_HMAC_SECRET` di `.env` dengan kredensial Header Auth dan secret HMAC webhook App Read (tanpa mencetak nilainya). Matikan Finance (rollback di bawah) sampai cocok |
| `outcome: upstream_error` | n8n tidak terjangkau atau menjawab non-2xx: cek workflow aktif, path `hyera-app-read`, dan jaringan `hyera-net` |
| `outcome: envelope_invalid` | Jawaban n8n tidak sesuai kontrak ReadEnvelope: laporkan ke supervisor (tanpa menyalin isi jawaban) |
| `outcome: timeout` terus-menerus (`504`) | Sheet lambat (>5 dtk). Cache menolong pada pembukaan berikutnya; bila p90 > 3 dtk, pertimbangkan snapshot (desain §10) |
| `outcome: busy` | Batas konkurensi penuh; sementara. Bila sering, laporkan |
| `503 feature_disabled` padahal flag `1` | Token/secret n8n kosong atau < 32 karakter, atau URL baca kosong. Log memuat `finance_read_config_incomplete` |

## Rollback

Tanpa migrasi, jadi tidak ada yang di-rollback di database.

1. **Cepat (chat dan unggah tetap jalan):** `GATEWAY_FINANCE_READ_ENABLED=0` di `.env`, lalu `docker compose up -d hyera-gateway`. Endpoint finance menjawab `503 feature_disabled`, `capabilities.finance_read=false`.
2. **Penuh:** kembalikan `image: hyera-gateway:0.3.0` di `docker-compose.yml`, lalu `docker compose up -d --build hyera-gateway`. App `app-v0.3.2` tidak terpengaruh (endpoint baru hanya tambahan; field `capabilities.finance_read` diabaikan).

## Catatan model proses

Gateway berjalan sebagai **satu proses** (`python -m gateway serve`, satu event loop, dua listener 8080 dan 8081). Cache memori, single-flight, dan batas konkurensi hidup di proses itu dan **hilang saat restart** (tidak ada data finansial di disk, Postgres, atau log). Jangan menjalankan lebih dari satu worker/replika tanpa menimbang ulang: tiap proses akan punya cache dan batas sendiri, sehingga batas 4/2 panggilan serentak ke n8n menjadi per-proses, dan rate limit baca per-proses. Penyimpanan bersama (Redis/Postgres) sengaja tidak ditambahkan.

Setelah Chat mencatat transaksi, cache **tidak** dibatalkan otomatis (maks 5 menit sampai data baru muncul, atau lewat tarik-untuk-muat-ulang di App yang melewati cache). Invalidasi otomatis adalah kandidat versi berikutnya (desain §6.2).
