# 🔐 Rancangan HYERA Gateway `gateway-v0.1.0` — Pintu Masuk Aplikasi (Auth & Enrollment)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 4 Des 2026 (tag `gateway-v0.1.0`) · **RILIS** `gateway-v0.1.0` 4 Desember 2026 (Fase 0–6 selesai, §12). Disetujui owner 4 Desember 2026 (GW1–GW8; GW3 diubah owner menjadi pairing **QR**). |
| Pasangan App | `app-v0.1.3` (auth/enrollment, gate `APP-G01`–`G03`) |
| Lanjutan | `gateway-v0.2.0` untuk `app-v0.1.4` (kirim pesan ke Core, job, idempotency; garis besar di §10) |
| Acuan | [README App §3, §5](README.md), [ADR-APP-002](ADR-APP-002-api-gateway-security.md), [ADR-APP-003](ADR-APP-003-identity-session-mapping.md), [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md), [api-v1-contract-draft.md](api-v1-contract-draft.md), [versioning.md §15.3–15.5](../roadmap/app-track.md#153-unified-api-shared-identity-dan-staging-architecture) |
| Dasar keputusan | Usulan Claude Code untuk README §5 no. 2–5 yang disetujui owner untuk dirancang (4 Des 2026): Tailscale, FastAPI di Docker ±256 MB, pairing sekali pakai + token sesi di Postgres, satu memori dengan Telegram |

---

## 1. Tujuan

Aplikasi Android butuh pintu masuk ke HYERA yang aman. Pintu ini tidak boleh membuka editor n8n, Postgres, credential Google, atau API key LLM ke HP. `gateway-v0.1.0` adalah langkah pertama dan sengaja kecil:

1. HP terhubung ke server lewat **jaringan privat Tailscale** dengan HTTPS yang sertifikatnya sah.
2. HP didaftarkan **sekali** memakai kode pairing yang dibuat owner di server.
3. Setelah terdaftar, HP memegang **token sesi** yang bisa dicabut dari server kapan saja.
4. Endpoint yang tersedia: `health`, `auth/enroll`, `auth/logout`, `me`.

Dengan ini `app-v0.1.3` bisa menguji gate `APP-G01`–`G03` terhadap server sungguhan. **Tidak ada perubahan n8n dan Telegram sama sekali** di versi ini.

## 2. Scope dan anti-scope

| Masuk `gateway-v0.1.0` | Tidak masuk (versi lain) |
| :--- | :--- |
| Service FastAPI `services/gateway/` + Dockerfile + service `hyera-gateway` di `docker-compose.yml` | Kirim pesan ke Core, job, polling (`gateway-v0.2.0`) |
| Tailscale Serve (HTTPS `*.ts.net`) di depan gateway | Endpoint publik lewat `hyera.my.id`/cloudflared |
| Migrasi additive `gateway_v0.1_001` (+ rollback): user, perangkat, kode pairing, audit | Tabel `hyera_conversations`, `hyera_messages`, `hyera_jobs`, outbox (`gateway-v0.2.0`) |
| CLI server: `init-owner`, `pair`, `devices`, `revoke` | UI admin web |
| Rate limit, batas ukuran body, correlation ID, error teredaksi | Push notification, SSE, attachment |
| Uji otomatis (pytest) + smoke test lewat tailnet | Perubahan workflow n8n, Telegram, atau `hyera_chat_histories` |

## 3. Arsitektur

```mermaid
flowchart LR
    HP[HP Android - app HYERA + Tailscale] -- HTTPS ts.net --> TS[Tailscale Serve di server]
    TS -- http 127.0.0.1:8088 --> GW[hyera-gateway FastAPI, 256 MB]
    GW -- role hyera_gateway --> PG[(Supabase Postgres)]
    ADM[Owner via SSH] -- docker exec CLI --> GW
    TG[Telegram] --> CF[cloudflared hyera.my.id] --> N8N[hyera-n8n]
```

- Gateway hanya mendengar di `127.0.0.1:8088` pada host. Satu-satunya jalan masuk dari luar adalah **Tailscale Serve**, yang hanya bisa dijangkau perangkat di tailnet owner.
- Cloudflared **tidak** diberi rute ke gateway. `hyera.my.id` tetap hanya untuk n8n/Telegram seperti sekarang.
- Di `gateway-v0.1.0` gateway belum berbicara dengan n8n. Jalurnya (lewat `hyera-net` dengan service token) baru dibuat di `gateway-v0.2.0`.

### 3.1 Jaringan dan TLS (`APP-G01`)

- Tailscale dipasang di server dan HP owner. Di admin console Tailscale: **MagicDNS** dan **HTTPS Certificates** diaktifkan.
- `tailscale serve --bg --https=443 http://127.0.0.1:8088` menerbitkan sertifikat Let's Encrypt sah untuk `https://<nama-mesin>.<tailnet>.ts.net`. Client memvalidasi sertifikat penuh, tanpa bypass, tanpa cleartext.
- **Privasi:** nama sertifikat tercatat di log Certificate Transparency publik. Nama mesin dibuat generik (usul `hyera-gw`), tanpa nama orang.
- Base URL app diisi lewat `--dart-define=HYERA_API_BASE_URL=https://hyera-gw.<tailnet>.ts.net`. URL ini tidak di-commit; nilainya disimpan owner.
- Catatan Android: Tailscale memakai slot VPN, jadi aplikasi VPN lain tidak bisa aktif bersamaan. Bila Tailscale mati, app menampilkan `network_unavailable`/`timeout` (jalur error yang sudah ada).

## 4. Data: migrasi `db/migrations/gateway_v0.1_001_identity_devices.sql`

Additive saja, dengan rollback terpisah. RLS aktif dan `REVOKE ALL ... FROM anon, authenticated` seperti tabel HYERA lain.

| Tabel | Kolom inti | Catatan |
| :--- | :--- | :--- |
| `hyera_users` | `user_id uuid PK`, `display_name text`, `created_at` | Satu baris (owner). Dibuat lewat CLI `init-owner`. |
| `hyera_devices` | `device_id uuid PK`, `user_id FK`, `device_name`, `platform` (`android`), `app_version`, `token_hash bytea UNIQUE`, `created_at`, `last_seen_at`, `idle_expires_at`, `absolute_expires_at`, `revoked_at`, `revoke_reason` | Token tidak pernah disimpan mentah. |
| `hyera_pairing_codes` | `code_hash bytea PK`, `user_id FK`, `created_at`, `expires_at`, `used_at`, `attempts int`, `used_by_device FK` | Sekali pakai, 10 menit. |
| `hyera_gateway_audit` | `id bigserial`, `at`, `event`, `device_id`, `client_ip`, `correlation_id`, `outcome` | Tanpa token, kode, atau isi body. Dibersihkan setelah 90 hari. |

`hyera_channel_accounts` dan `hyera_conversations` (pemetaan ke `=session:personal:<chatId>`) belum dibuat. Keduanya baru dibutuhkan saat pesan mengalir di `gateway-v0.2.0`.

**Role database:** gateway memakai role khusus `hyera_gateway` yang hanya punya `SELECT/INSERT/UPDATE` pada empat tabel di atas (dan `DELETE` pada `hyera_pairing_codes` dan `hyera_gateway_audit` untuk pembersihan). Migrasi membuat role **tanpa password**; owner mengisi password sendiri di SQL editor Supabase lalu menaruh connection string di `.env` server sebagai `GATEWAY_DB_URL`. Tidak ada password di repo.

## 5. Token dan pairing (`APP-G02`)

| Item | Aturan |
| :--- | :--- |
| Kode pairing (QR) | Dibuat owner: `docker exec -it hyera-gateway python -m gateway pair`. CLI mencetak **QR code di terminal SSH** berisi teks `hyera-pair:v1:<KODE>`, ditambah kodenya dalam teks `XXXX-XXXX` sebagai cadangan ketik manual. Kode 8 karakter alfabet Crockford, berlaku **10 menit**, sekali pakai, maks **5 percobaan salah** per kode lalu hangus. Disimpan sebagai hash. QR hanya memuat kode; base URL tidak ikut di QR (tetap dari konfigurasi build) agar QR palsu tidak bisa mengarahkan app ke server lain. |
| Token sesi | Opaque, `hyr_` + 32 byte acak (base64url). Disimpan sebagai `SHA-256(pepper ‖ token)`; `pepper` = `GATEWAY_TOKEN_PEPPER` di `.env` server. |
| Masa berlaku | Habis bila **30 hari tidak dipakai** atau **90 hari sejak pairing**, mana yang lebih dulu. Setelah itu pairing ulang. Tidak ada refresh token (cukup satu token yang bisa dicabut; mengikuti opsi "opaque token dengan lookup/revoke" di §15.4). |
| Batas perangkat | Maks **2** perangkat aktif (HP + emulator). Pairing ke-3 ditolak `409 device_limit` sampai satu dicabut. |
| Logout | `POST /api/v1/auth/logout` mengisi `revoked_at` di server. Token yang sama langsung `401`. |
| Cabut dari server | `python -m gateway revoke <device_id>` (mis. HP hilang). `python -m gateway devices` menampilkan daftar tanpa token. |
| Penyimpanan di HP | Hanya di `TokenStore` (Flutter Secure Storage) yang sudah ada. Tidak pernah di-log. |

## 6. Endpoint `gateway-v0.1.0`

Semua respons 2xx memuat `api_contract_version: "v1"` (menutup **F-APP-01** dengan usulan client). Semua error memakai bentuk flat `{ code, safe_message, correlation_id, retryable }`. Header `X-Correlation-ID` dari client dipakai bila formatnya `corr-<16 hex>`; bila tidak, gateway membuat sendiri. OpenAPI/`/docs` dimatikan di server.

| Endpoint | Auth | Request | Respons 2xx |
| :--- | :---: | :--- | :--- |
| `GET /api/v1/health` | — | — | `{ api_contract_version, status: "ok" }`. Tanpa versi, nama workflow, atau konfigurasi. |
| `POST /api/v1/auth/enroll` | — | `{ pairing_code, device_name (1–40), platform: "android", app_version }` | `{ api_contract_version, access_token, token_type: "Bearer", device_id, expires_at }` |
| `GET /api/v1/me` | Bearer | — | `{ api_contract_version, user: { display_name }, device: { device_id, device_name, enrolled_at, expires_at }, capabilities: { text_chat: false, attachments: false, push_notifications: false } }` |
| `POST /api/v1/auth/logout` | Bearer | — | `{ api_contract_version, status: "logged_out" }` |

| Kondisi | HTTP | `code` |
| :--- | :---: | :--- |
| Token tidak ada, salah, kedaluwarsa, atau dicabut | 401 | `unauthorized` (pesan sama untuk semua kasus, tanpa membedakan alasannya) |
| Kode pairing salah/kedaluwarsa/terpakai | 401 | `pairing_invalid` |
| Perangkat sudah 2 | 409 | `device_limit` |
| Body tidak valid / field tambahan identitas (`user_id`, `chat_id`, `effective_session_key`) | 422 | `invalid_request` |
| Body > 16 KB | 413 | `payload_too_large` |
| Rate limit | 429 | `rate_limited` (+ `Retry-After`) |
| Route tidak dikenal | 404 | `not_found` |
| Database tidak terjangkau / error lain | 503 / 500 | `server_error` (tanpa stacktrace/SQL) |

**Rate limit (in-memory, satu proses):** `auth/enroll` 10 per 15 menit per IP tailnet dan 20 gagal per jam global (melewati itu, enroll dikunci 1 jam); endpoint lain 120 per menit per perangkat.

## 7. Otorisasi (`APP-G03`)

- Identitas hanya dari token. Field identitas di body ditolak `422`, bukan diabaikan diam-diam.
- Setiap endpoint ber-auth memeriksa `revoked_at IS NULL` dan kedua masa berlaku, lalu memperbarui `last_seen_at` (dibatasi sekali per menit).
- Tidak ada endpoint yang menerima `device_id` atau `user_id` dari client di versi ini, sehingga IDOR tidak punya permukaan. Pola "pemilik dicek di server" ditetapkan di sini untuk endpoint job/konversasi di `gateway-v0.2.0`.
- Bagian G03 "transport gateway → n8n terautentikasi" baru diuji di `gateway-v0.2.0`.

## 8. Implementasi dan operasi

| Item | Nilai |
| :--- | :--- |
| Lokasi | `services/gateway/` (monorepo): `gateway/app.py`, `auth.py`, `db.py`, `ratelimit.py`, `cli.py`, `__main__.py`; `tests/`; `Dockerfile`; `requirements.txt` (versi dipin) |
| Dependensi | `fastapi`, `uvicorn`, `psycopg[binary]` (pool), `qrcode` (cetak QR ASCII di CLI, tanpa Pillow), `pytest` + `httpx` untuk uji. Tidak ada lainnya tanpa persetujuan. |
| Container | `python:3.12-slim`, user non-root, `read_only: true`, `mem_limit: 256m`, `cpus: 0.5`, `ports: 127.0.0.1:8088:8080`, jaringan `hyera-net`, healthcheck ke `/api/v1/health`, `restart: unless-stopped` |
| Env baru di `.env` server | `GATEWAY_DB_URL`, `GATEWAY_TOKEN_PEPPER` (32 byte acak). Ditambahkan ke daftar env di README root tanpa nilai. |
| Log | JSON per baris: waktu, route, status, durasi, `correlation_id`, `device_id`. Tanpa header Authorization, token, kode pairing, atau body. |
| Backup | Tabel baru ikut `pg_dump` di `backup_db.sh` (skema `public` sudah tercakup; diverifikasi di Fase 5). |
| Rollback | `docker compose stop hyera-gateway` + `tailscale serve reset`. Telegram dan n8n tidak terpengaruh. Tabel bisa dihapus dengan skrip rollback. |
| Tag | `gateway-v0.1.0`, independen dari Core (`v0.3.x`) dan App (`app-v0.1.x`). |

## 9. Rencana implementasi

| Fase | Isi | Siapa | Selesai bila |
| :---: | :--- | :--- | :--- |
| 0 | Persetujuan §11; owner memasang Tailscale di server dan HP, mengaktifkan MagicDNS + HTTPS, memberi nama mesin. **STOP** | Owner | Owner mengirim nama host `*.ts.net` (bukan di chat publik) atau cukup "sudah" |
| 1 | Kode gateway + uji otomatis di laptop (pytest dengan Postgres palsu dalam memori + uji kontrak terhadap tabel di `api-v1-contract-draft.md`) | Claude Code | Semua uji lulus; tidak ada secret di repo |
| 2 | Migrasi `gateway_v0.1_001` (+ rollback) lewat workflow `TEMP` n8n; owner mengisi password role `hyera_gateway` | Claude Code + owner | Skema dan grant terverifikasi |
| 3 | Deploy: owner `git pull`, mengisi `.env`, `docker compose up -d --build hyera-gateway`, `tailscale serve ...`, `python -m gateway init-owner`. **STOP** | Owner (perintah disiapkan Claude Code) | Container sehat, RAM < 256 MB |
| 4 | Smoke test lewat tailnet dari laptop: health, TLS valid, enroll salah → `401`, 6× salah → kode hangus, enroll benar, `me`, logout → token `401`, revoke dari CLI, `422` untuk field identitas, `413`, `429` | Claude Code (owner membuat kode pairing) | Semua kasus sesuai §6 |
| 5 | Uji bersama `app-v0.1.3` di HP owner (pairing, `me`, logout, Tailscale mati → error aman); cek backup; dokumentasi | Owner + agen App | `APP-G01`–`G03` PASS untuk lingkup ini |
| 6 | OK push → OK tag `gateway-v0.1.0` (dan `app-v0.1.3` oleh agen App) | Owner | Tag |

Agen App boleh mulai `app-v0.1.3` **sekarang**, paralel dengan Fase 1–4, memakai kontrak §6 di mock. Uji ke server sungguhan menunggu Fase 3 selesai.

## 10. Garis besar `gateway-v0.2.0` (untuk `app-v0.1.4`, dirinci terpisah)

- **Endpoint:** `POST /api/v1/messages` (`202`, `Idempotency-Key`, `409` bila payload beda), `GET /api/v1/jobs/{id}`, `GET /api/v1/conversations/personal-default/messages`.
- **Tabel:** `hyera_channel_accounts`, `hyera_conversations` (`personal-default` → `=session:personal:<TELEGRAM_CHAT_ID>` byte-for-byte, keputusan "satu memori dengan Telegram"), `hyera_messages` (proyeksi bersih tanpa `[Konteks balasan]`), `hyera_jobs` (idempotency unik per perangkat + hash payload).
- **Ke n8n:** gateway memanggil webhook internal `http://hyera-n8n:5678/webhook/...` lewat `hyera-net` dengan service token (Header Auth). Workflow baru `Hyera App Intake` menormalkan pesan ke bentuk intake yang sama dengan Telegram dan memanggil inti PA yang diekstrak menjadi sub-workflow. Hasil ditulis ke `hyera_jobs`; balasan **tidak** dikirim ke Telegram.
- **Konfirmasi:** karena memori sama, balasan "ya"/"batal" dari app memakai `hyera_pending_confirmations` yang sama; tidak ada jalur yang melewati policy (`APP-G07`).
- **Risiko utama yang di-spike lebih dulu:** mengekstrak inti PA dari trigger Telegram tanpa regresi, dan urutan tulis memori bila Telegram dan app aktif bersamaan.
- Perubahan Core untuk adapter ini dirilis sebagai versi Core tersendiri yang disepakati, tidak menyisip ke tag yang sudah ada (§15.1).
- **Kontrak inti PA sejak Core `v0.3.4` (baseline PA `bb48e789`, rollback `83e7f097`; rincian [v0.3.4-design.md §13](../alana/v0.3.4-design.md#13-status-implementasi)).** Ekstraksi inti PA dan `Hyera App Intake` wajib mempertahankan hal berikut, dan harness ekstraksi wajib mengujinya ulang:
  - `user_text` untuk `search_drive`, `read_drive_file`, dan `save_drive_file` diambil dari teks pesan user pada giliran itu, bukan dari model. Kata kerja "simpan" dan URL/id Drive yang boleh dibaca hanya dicari di teks itu. Intake app harus mengisi field yang sama dengan teks asli dari app.
  - Pengikatan konfirmasi `F-ALANA-23` memakai `bound_ref = tg:<chat>:<message_id>` dan id pesan yang dibalas. "Pindahkan yang tadi" (SAV-04) juga memakai `reply_to_message_id`. App membutuhkan skema ref sendiri, misalnya `app:<message_id>`, plus pemetaan reply. Tanpa itu, pengikatan hanya jalan bila ada satu konfirmasi aktif.
  - `Archive To Drive` hanya mengarsip sumber `tg:`/`test:`. File dari app tidak diarsip ke `Hyera/telegram` kecuali diputuskan lain.
  - Node `Repair Memory` (fail-open, sesudah `Attach Reply Context`) merapikan pasangan tool call/hasil di riwayat sesi. Bukti `F-ALANA-28`: tulis paralel ke `hyera_chat_histories` bisa membuat sesi macet. Risiko "Telegram dan app aktif bersamaan" di atas adalah kasus yang sama, jadi wajib di-spike.
  - Guard dokumen 10 menit dan `hyera_pending_confirmations` berlaku per chat, jadi dokumen yang dikirim lewat Telegram juga menahan tindakan tulis dari app, begitu juga sebaliknya.

## 11. Keputusan owner

| # | Pertanyaan | Usulan |
| :---: | :--- | :--- |
| GW1 | Akses jaringan (README §5 no. 2) | **Tailscale** + Tailscale Serve HTTPS `*.ts.net`; tidak lewat `hyera.my.id`. |
| GW2 | Teknologi gateway (no. 3) | **FastAPI** di container `hyera-gateway`, `mem_limit` 256 MB, di `services/gateway/`. |
| GW3 | Enrollment & token (no. 4) | **Disetujui dengan perubahan owner: pairing sekali pakai via QR** (10 menit; QR di terminal + kode teks cadangan) dari CLI server → **token opaque** di Postgres; idle 30 hari, maks 90 hari, maks 2 perangkat, tanpa refresh token. App memakai pemindai QR (`mobile_scanner`, izin kamera). |
| GW4 | Riwayat chat (no. 5) | **Satu memori dengan Telegram** (`=session:personal:<chatId>`); diterapkan di `gateway-v0.2.0`. |
| GW5 | Distribusi APK (no. 6, sisa) | Sideload APK langsung ke HP owner; signed build saat `app-v0.1.5` (F-APP-04). |
| GW6 | Role database | Role khusus `hyera_gateway` dengan hak minimum; password diisi owner sendiri. |
| GW7 | Pelaksana | Gateway dikerjakan **Claude Code** di sesi ini (kode, migrasi, smoke test); `app-v0.1.3` dikerjakan agen App dengan brief [agent-prompt-app-v0.1.3.md](agent-prompt-app-v0.1.3.md); owner menjalankan langkah server dan uji HP. |
| GW8 | Penamaan tag | `gateway-v0.1.0`, independen dari Core dan App. |

**Disetujui owner 4 Desember 2026** (semua usulan, GW3 dengan QR). README App §5, ADR-APP-002, dan ADR-APP-003 diperbarui oleh agen App di `app-v0.1.3` Fase 0/5 agar tidak bentrok dengan worktree-nya.

## 12. Status implementasi

- **Fase 0 (4 Des 2026):** keputusan disetujui; Tailscale terpasang di server dan HP. Sisa: aktifkan **MagicDNS** dan **HTTPS Certificates** di admin console Tailscale, dan pastikan nama mesin server generik (`hyera-gw`).
- **Fase 1 (4 Des 2026) selesai di laptop:** [services/gateway/](../../services/gateway/) (FastAPI, CLI `init-owner`/`pair`/`devices`/`revoke`, Dockerfile, service `hyera-gateway` di `docker-compose.yml`). pytest 106 lulus dengan store palsu dalam memori + uji kontrak yang membaca tabel `api-v1-contract-draft.md`; 3 uji integrasi Postgres sungguhan (`tests/test_postgres_store.py`) dilewati karena tidak ada database uji di laptop, dan image Docker belum di-build. Keputusan implementasi: `pairing_code` diterima kanonik tanpa strip (F-APP-09) maupun `XXXX-XXXX`/huruf kecil/alias Crockford; setiap kegagalan enroll menambah percobaan semua kode aktif (yang disimpan hanya hash) dan `pair` baru menghanguskan kode lama; semua field body di luar empat field enroll ditolak `422`.
- **Fase 2 (disiapkan):** migrasi [gateway_v0.1_001_identity_devices.sql](../../db/migrations/gateway_v0.1_001_identity_devices.sql) + [rollback](../../db/migrations/gateway_v0.1_001_rollback.sql): RLS + policy khusus `hyera_gateway`, `REVOKE` dari `anon`/`authenticated`. Dijalankan owner dengan `psql` (bukan workflow `TEMP`) agar password role diisi lewat `\password` di sesi yang sama.
- **Fase 2–3 (4 Des 2026) selesai oleh owner** mengikuti [gateway-v0.1-deploy.md](gateway-v0.1-deploy.md): migrasi + password role, `.env`, container `hyera-gateway`, Tailscale Serve, `init-owner`. Kode masuk server lewat push `main` `ee0203b` (OK owner). Nama mesin di tailnet `hyera` (bukan usulan `hyera-gw`; tetap tanpa nama orang).
- **Fase 4 (4 Des 2026, 08:53–09:23 WIB) PASS 31/31**, smoke test dari laptop lewat tailnet dengan tiga kode pairing dari owner:
  - Tanpa kode (14): health `200` `{v1, ok}` dengan TLS `*.ts.net` tervalidasi, `Cache-Control: no-store`, correlation ID di-echo, HTTP cleartext tidak melayani API, `/docs`/`/openapi.json`/route asing `404 not_found`, `me`/`logout` tanpa token atau token palsu `401 unauthorized`, kode salah `401 pairing_invalid`, `user_id` di body `422`, body 20 KB `413`.
  - Kode 1 (3): enroll kanonik tanpa strip `200 Bearer`, `me` `200` dengan `capabilities` semua `false`, kode dipakai ulang `401`.
  - Kode 2 (5): perangkat ke-3 `409 device_limit` tanpa memakai kode, logout `200 logged_out` lalu token `401`, kode yang sama dipakai setelah slot kosong `200`.
  - CLI `revoke --reason smoke_test` → token `401` (1).
  - Kode 3 (7): 5× salah `401`, kode benar sesudahnya `401` (hangus), lalu `429 rate_limited` dengan `Retry-After` 890 detik (batas 10/15 menit per IP). Kegagalan global tetap di bawah 20/jam, jadi enroll HP tidak terkunci.
  - Perangkat uji `Laptop smoke` tercatat dicabut (`logout`, `smoke_test`); token uji di laptop sudah dihapus. Temuan: `pair --no-qr` masih mencetak "Pindai QR di atas" → diperbaiki (uji pytest 107 lulus).
- **Fase 5 (4 Des 2026) PASS menurut owner:** HP owner (`app-v0.1.3`) pairing, tampilan `me` di Settings, logout dari app, pairing ulang, dan Tailscale dimatikan → error jaringan aman; `APP-G01`–`G03` PASS untuk lingkup gateway-v0.1. Backup: `backup_db.sh` menjalankan `pg_dump` seluruh database, jadi keempat tabel ikut; karena `--no-privileges` dan role bersifat cluster-level, setelah restore jalankan ulang migrasi (idempoten) dan `\password hyera_gateway`. 
- **Fase 6 (4 Des 2026):** atas OK owner, push `main` dan tag `gateway-v0.1.0`. Server perlu `git pull` + `docker compose up -d --build hyera-gateway` untuk perbaikan teks `pair --no-qr`. Berikutnya: `gateway-v0.2.0` (§10) untuk `app-v0.1.4`.
