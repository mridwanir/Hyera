# HYERA Gateway (`gateway-v0.2.0`)

Pintu masuk HYERA App: health, enrollment (pairing QR sekali pakai), token sesi yang bisa dicabut, `me`, dan **chat nyata** (kirim pesan, polling job, batal, riwayat). Gateway tidak memanggil LLM, tidak membaca memori Core, tidak menjalankan aksi tulis, dan tidak mengetahui chat ID Telegram: pesan diteruskan ke n8n dan jawabannya dibaca dari database.

Rancangan mengikat: [docs/app/gateway-v0.1-design.md](../../docs/app/gateway-v0.1-design.md) dan [docs/app/gateway-v0.2-design.md](../../docs/app/gateway-v0.2-design.md). Langkah deploy owner: [gateway-v0.1-deploy.md](../../docs/app/gateway-v0.1-deploy.md), [gateway-v0.2-deploy.md](../../docs/app/gateway-v0.2-deploy.md). Progres dan bukti: [gateway-v0.2-progress.md](../../docs/app/gateway-v0.2-progress.md).

| Berkas | Isi |
| :--- | :--- |
| `gateway/app.py` | FastAPI: endpoint auth dan chat, error flat, correlation ID, batas body 16 KB, log JSON, lifespan (dispatcher + sweeper) |
| `gateway/auth.py` | Token `hyr_…`, kode pairing Crockford, hash ber-pepper, masa berlaku, `Settings` (termasuk env chat) |
| `gateway/db.py` | Antarmuka `Store` + `PostgresStore` (role `hyera_gateway`): identitas, job/pesan idempoten, sweeper, retensi |
| `gateway/n8n.py` | Klien n8n: Bearer + HMAC-SHA256 bertimestamp, aturan ack |
| `gateway/workers.py` | `Dispatcher` (FIFO, satu job berjalan per percakapan, tanpa replay buta) dan `Sweeper` (timeout, cancel, retensi tiap jam) |
| `gateway/ratelimit.py` | Rate limit in-memory satu proses (umum, enroll, pesan 10/menit + 300/hari) |
| `gateway/cli.py` | `init-owner`, `init-conversation`, `pair`, `devices`, `revoke` |
| `tests/` | pytest: store palsu, n8n palsu (`httpx.MockTransport`), uji kontrak terhadap fixture `tests/fixtures/v1_*.json`, uji Postgres opsional |

## Endpoint (kontrak `v1`, semua kecuali health/enroll wajib Bearer)

| Endpoint | Keterangan |
| :--- | :--- |
| `GET /api/v1/health`, `POST /api/v1/auth/enroll`, `POST /api/v1/auth/logout` | seperti v0.1.0 |
| `GET /api/v1/me` | `capabilities.text_chat` = `true` hanya bila `GATEWAY_CHAT_ENABLED=1` **dan** token/secret n8n terisi (≥ 32 karakter) |
| `POST /api/v1/messages` → `202` | Header `Idempotency-Key` = `client_message_id`; `conversation_id` hanya `personal-default`; `text` 1–4000 karakter setelah trim; `reply_to_message_id` opsional (pesan asisten milik user). Replay → respons sama; payload beda → `409`; maks 2 job aktif dan 10/menit, 300/hari per perangkat → `429` + `Retry-After`; chat mati → `503 chat_unavailable` |
| `GET /api/v1/jobs/{id}` | status job, `result`, `confirmation`, `error`, `outcome_unknown`, `retry_after_ms` (800 → 2000 → 4000 untuk state belum final) |
| `POST /api/v1/jobs/{id}/cancel` | `queued` → `cancelled`; `running` → `cancel_requested`; final apa adanya |
| `GET /api/v1/conversations/personal-default/messages?limit=&before=` | riwayat terbaru dulu, kursor opak, `{ items, next_cursor }` |

Job bukan milik user, ID acak, dan conversation lain dijawab `404 not_found` tanpa pembeda.

## Uji di laptop

```powershell
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements-dev.txt
.venv\Scripts\python -m pytest -q
```

Tanpa database, semua uji berjalan dengan store dan n8n palsu. Uji Postgres (`test_postgres_store.py`, `test_postgres_migration_v02.py`, `test_postgres_e2e.py`, dan varian `postgres` di `test_store_chat.py`) dilewati kecuali `GATEWAY_TEST_DB_URL` diisi dengan database uji **kosong** yang boleh dirusak (migrasi lalu rollback dijalankan). Jangan arahkan ke Supabase produksi:

```powershell
docker run --rm -d --name gw-pg -e POSTGRES_PASSWORD=uji -p 127.0.0.1:55432:5432 postgres:16-alpine
$env:GATEWAY_TEST_DB_URL = "postgresql://postgres:uji@127.0.0.1:55432/postgres"
.venv\Scripts\python -m pytest -q
docker stop gw-pg
```

## Env

| Variable | Isi |
| :--- | :--- |
| `GATEWAY_DB_URL` | Connection string role `hyera_gateway` (bukan `postgres`) |
| `GATEWAY_TOKEN_PEPPER` | Minimal 32 karakter acak (`openssl rand -hex 32`). Mengganti nilai ini membatalkan semua token dan kode pairing. |
| `GATEWAY_CHAT_ENABLED` | Kill switch chat. Bawaan `0`; `1` menyalakan `text_chat` dan dispatcher. |
| `GATEWAY_N8N_URL` | Bawaan `http://hyera-n8n:5678/webhook/hyera-app-intake` (jaringan Docker `hyera-net`) |
| `GATEWAY_N8N_TOKEN` | Bila chat aktif: ≥ 32 karakter acak, sama dengan kredensial Header Auth n8n |
| `GATEWAY_N8N_HMAC_SECRET` | Bila chat aktif: ≥ 32 karakter acak, sama dengan secret HMAC di n8n |

## Catatan perilaku

- `pairing_code` diterima dalam bentuk kanonik tanpa strip (F-APP-09) maupun `XXXX-XXXX`, huruf kecil, spasi, dan alias Crockford (I/L → 1, O → 0). Format yang salah dihitung sebagai percobaan gagal.
- Kode yang salah tidak bisa dikaitkan ke satu kode (hanya hash yang disimpan), jadi setiap kegagalan menambah percobaan **semua** kode aktif; setelah 5 kali kode hangus. `pair` baru menghanguskan kode lama yang belum terpakai.
- Body dengan field di luar daftar endpoint ditolak `422` (termasuk `user_id`, `chat_id`, `effective_session_key`, `channel`, `device_id`, `source_ref`).
- IP klien untuk rate limit: entri paling kanan `X-Forwarded-For` (ditambahkan Tailscale Serve), dipercaya hanya bila peer langsung beralamat privat/loopback.
- `expires_at` = waktu paling awal antara batas idle (30 hari sejak terakhir dipakai) dan batas absolut (90 hari sejak pairing). `last_seen_at` diperbarui paling sering sekali per menit.
- **Idempotency ada di database:** `UNIQUE (device_id, idempotency_key)` + `INSERT … ON CONFLICT`; kirim bersamaan dengan key sama menghasilkan satu pesan dan satu job. Key disimpan selama job-nya (retensi 30 hari).
- **Dispatch tanpa replay buta:** paling banyak dua `POST` ke n8n per job (satu retry hanya bila tidak ada ack), tidak pernah untuk job yang sudah punya `n8n_execution_id`; job `running` tidak dikirim ulang saat gateway restart. Dua kali tanpa ack → `failed` + `core_unavailable`.
- **Sweeper (tiap 15 dtk):** `queued` > 60 dtk → `core_unavailable`; `running` > 180 dtk → `job_timeout` (`outcome_unknown` bila n8n sempat mengklaim); `cancel_requested` ditutup menjadi `cancelled`; retensi `hyera_jobs` 30 hari dan `hyera_messages` 90 hari sekali per jam. Sweeper tetap berjalan walau chat dimatikan.
- Log JSON per baris tanpa teks pesan, jawaban, token, header Authorization, secret, URL n8n, atau chat ID. Audit `message_submit`, `job_cancel`, `job_timeout` tanpa isi.
