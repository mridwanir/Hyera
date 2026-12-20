# 👑 HYERA (하이라)
### *Hybrid Executive & Routine Assistant* — Personal Intelligent Assistant

> *Understands your context. Anticipates your needs. Acts with your permission.*

![n8n](https://img.shields.io/badge/Platform-n8n_2.48.7-FF6D5A?style=flat-square&logo=n8n)
![Telegram](https://img.shields.io/badge/Interface-Telegram-26A5E4?style=flat-square&logo=telegram)
![PostgreSQL](https://img.shields.io/badge/Memory-PostgreSQL-4169E1?style=flat-square&logo=postgresql)
![Docker Compose](https://img.shields.io/badge/Deploy-Docker_Compose-2496ED?style=flat-square&logo=docker)
![Model](https://img.shields.io/badge/LLM-GPT--6_Luna-10A37F?style=flat-square&logo=openai)
![Timezone](https://img.shields.io/badge/Timezone-Asia%2FJakarta_(WIB)-orange?style=flat-square)

| | |
| :--- | :--- |
| **Versi saat ini** | **RELEASED:** Core `v0.3.13` Alana (Astrid `v0.4.0` live, belum di-tag) · Gateway `gateway-v0.4.0` · App `app-v0.4.0` · Desain `app-design-v2.0`. Tag, tanggal, dan matrix kompatibilitas: [docs/status.md](docs/status.md); isi tiap rilis: [CHANGELOG.md](CHANGELOG.md) |
| **Sedang berjalan** | Observasi Astrid `v0.4.0` (21–27 Des 2026); rancangan notifikasi dan kartu Keuangan di Home (draf). Rincian di [docs/status.md](docs/status.md) |
| **Master roadmap** | [docs/versioning.md](docs/versioning.md) (disetujui 30 November 2026; rincian per bagian di [docs/roadmap/](docs/roadmap/) sejak 8 Desember 2026) |
| **Riwayat rilis** | [CHANGELOG.md](CHANGELOG.md) |
| **Aturan pengembangan** | [docs/aturan-pengembangan.md](docs/aturan-pengembangan.md) (wajib dibaca sebelum melanjutkan proyek) |

---

## 💡 Tentang HYERA

HYERA adalah asisten kecerdasan **personal** untuk satu pengguna. HYERA membantu mengelola jadwal, tugas, catatan, arus kas, dan keputusan sehari-hari lewat Telegram dengan sapaan proaktif pada jam-jam tertentu. Target jangka panjangnya adalah **Personal & Ambient Intelligent Assistant** (satu backend kecerdasan dengan antarmuka Android Flutter-first paralel, Telegram tetap aktif dan menjadi fallback). HYERA bukan produk pemerintahan, sistem intelijen instansi, atau platform enterprise.

### Makna nama
- **H — Hybrid:** menggabungkan rutinitas harian (check-in, briefing, review) dengan insight personal (keuangan, produktivitas, pengetahuan).
- **Y/E — Executive:** membantu mengelola prioritas dan keputusan pengguna, bukan jabatan atau organisasi tertentu.
- **R — Routine:** berjalan otomatis pada jadwal yang tepat tanpa perlu diminta.
- **A — Assistant:** partner yang responsif dan bisa diajak bicara lewat antarmuka personal.

**Hye (혜)** berarti kebijaksanaan dan ketajaman analisis. **Ra (라)** berarti kehangatan dan pesona yang mudah didekati. Persona HYERA memakai bahasa Indonesia yang natural, dengan campuran bahasa Inggris bila relevan.

### Prinsip utama
1. **Deterministic First, AI Second.** Angka, tanggal, hari kerja, status sumber, dan aturan bisnis dihitung oleh kode. Model bahasa memahami intent dan menarasikan hasil.
2. **n8n First, Not n8n Only.** Utamakan visual editor, node native, dan sub-workflow. Runtime lain hanya diadopsi jika manfaatnya terbukti melalui evaluasi.
3. **One Intelligence, Multiple Interfaces.** Identitas, state, policy, idempotency, dan data otoritatif berada di backend.
4. **Acts with your permission.** Task hanya ditandai selesai bila pengguna menyatakannya. Tidak ada transaksi keuangan otomatis.

---

## ✨ Kemampuan Saat Ini (Baseline Alya `v0.2.5` + Alana `v0.3.7` + App `app-v0.1.5`)

| Area | Kemampuan |
| :--- | :--- |
| **Interaksi** | Telegram: teks dan voice note (transkripsi Whisper), plus dokumen dan foto (lihat baris Dokumen & File). Output HTML Telegram ter-escape dengan pemecahan pesan panjang dan fallback teks biasa bila parsing gagal. Lokasi dan stiker belum didukung dan dibalas sopan. |
| **HYERA App** *(`app-v0.4.0` + `gateway-v0.4.0`)* | Android Flutter: pairing QR sekali pakai lewat Tailscale, token sesi yang bisa dicabut, chat teks ke Core lewat job async (polling, riwayat berhalaman, "Hentikan"), kartu konfirmasi Ya/Batal, satu memori dengan Telegram, tautan Drive yang bisa diketuk. Sejak `app-v0.3.x`: Aurora Shell (lima tujuan), lampiran, Bagikan dari aplikasi lain, dan voice note. Sejak `app-v0.4.0`: Finance baca-saja (ringkasan, transaksi, portofolio) dengan angka tersamar bawaan. Gate keamanan `APP-G01`–`G08` PASS. Rincian: [docs/app/README.md](docs/app/README.md), [services/gateway/](services/gateway/README.md). |
| **Dokumen & File** *(Alana `v0.3.0`–`v0.3.4`)* | Baca PDF, spreadsheet (`xlsx`/`xls`/`csv`), foto dan PDF scan (OCR) dengan sitasi; cari, baca, dan arsip file di Google Drive folder `Hyera`. Isi dokumen diperlakukan sebagai data tidak tepercaya; tool tulis ditahan untuk konfirmasi pada giliran yang membawa dokumen. Tool dokumen dan Drive dipanggil langsung oleh Supervisor (`Read Document Pages`, `Analyze Spreadsheet`, `search_drive`, `read_drive_file`, `save_drive_file`). **Export (`v0.3.7`):** laporan cashflow ke Excel/PDF dan ringkasan teks ke PDF/Markdown, disimpan di Drive `Hyera/Ekspor/<tahun>/<bulan>`, dikirim sebagai file di Telegram atau tautan di App; angka dihitung kode dan Excel divalidasi ulang. Rincian: [docs/alana/alana.md](docs/alana/alana.md), [v0.3.7-design.md](docs/alana/v0.3.7-design.md). |
| **Workspace & Notes** *(10 tools)* | Google Calendar (`Get` & `Create Calendar Event` tervalidasi), Google Tasks (`List Tasks` seluruh halaman + filter tanggal selesai, `Create Task`, `Update Task Status` ber-guard dengan konfirmasi batch 3+ task & reply binding), Gmail (`Get Email`, `Create Email Draft` — tanpa kirim otomatis), Google Docs (`Quick Brain Dump`, `Read Brain Dump`), dan `Export Document` untuk ringkasan teks (`v0.3.7`). Konten eksternal diperlakukan sebagai data tidak tepercaya. |
| **Finance & Market** | Catat transaksi idempoten (`Log Cashflow to Sheets`), query deterministik (`Cashflow Query`), baca mentah (`Read Cashflow from Sheets`), `Read Market Watchlist`, dan `Read WoW Analytics` (tanpa LLM). Sejak `v0.3.13`: jurnal investasi `Investment Query` (baca) dan `Log Investment v2.1` (beli, jual, tukar koin, dividen, hapus, koreksi) menggantikan tool baca portofolio lama. Kolom `Akun` memakai daftar baku. Sejak `v0.3.1`: `Update Cashflow` (edit/hapus satu baris ber-guard) dan kamus kategori resmi. Sejak `v0.3.7`: `Export Document` (laporan cashflow Excel/PDF). Balasan pendek "ya"/"batal" ke kartu konfirmasi diteruskan langsung ke tool tanpa keputusan model (`F-ALANA-46`). |
| **Proactive Check-in & Briefing** | Check-in harian pada 12:00, 17:00, 20:00, dan 22:30 WIB; Morning Briefing 07:30 WIB; Weekly Review Minggu 22:00 WIB. Status sumber deterministik (`ok`, `partial`, `empty_source`, `error`) memastikan error baca tidak dianggap nol transaksi/task. |
| **Memori & State** | PostgreSQL Chat Memory (`hyera_chat_histories`, window 12 pesan, key efektif berawalan literal `=`) serta tabel state v0.2.5 (`hyera_inbound_events`, `hyera_action_log`, `hyera_checkin_state`, `hyera_pending_confirmations`, `hyera_policy_vocabulary`, `hyera_alert_log`). |
| **Keandalan & Keamanan** | `Hyera Error Alert` v2 (redaksi secret/UUID, pembatas frekuensi 30 menit, degraded alert), image `n8nio/n8n:2.48.7` dipin, editor terikat ke `127.0.0.1:5678` + `N8N_SECURE_COOKIE=true`, dan backup terenkripsi `backup_db.sh` (SQLite + Supabase `pg_dump` + konfigurasi + `SHA256SUMS`). |

### Jadwal operasional (WIB)

| Waktu | Rutinitas |
| :--- | :--- |
| 07:30 setiap hari | Morning Briefing |
| 12:00 setiap hari | Check-in. Bila kemarin 0 transaksi, Hyera mengonfirmasi apakah memang tidak ada pengeluaran. |
| 17:00 & 20:00 setiap hari | Check-in progres task (hari kerja) dan arus kas |
| 22:30 setiap hari | Penutup pencatatan. Bila besok hari kerja dan belum ada task, Hyera mengingatkan membuat minimal satu. |
| Minggu 22:00 | Weekly Review (kalkulasi mandiri, termasuk trigger manual untuk uji) |

`HYERA Evening Wrap-Up` dan `HYERA Task Nudge` **dinonaktifkan** (tidak dihapus) sebagai arsip rollback sejak Check-in aktif.

---

## 🏗️ Arsitektur

```mermaid
flowchart TD
    U[Telegram] --> G[Intake Gate / Whisper STT / Reply Binding]
    A[HYERA App Android] -->|HTTPS via Tailscale| GW[hyera-gateway FastAPI<br/>pairing, token, job async, idempotency]
    GW <--> PG
    GW -->|Header Auth + HMAC| AI[n8n: Hyera App Intake]
    AI --> R
    G --> R[Turn Context + Domain Router + session key]
    R --> DC{Balasan ya/batal<br/>ke kartu konfirmasi?}
    DC -->|ya| W
    DC -->|ya| F
    DC -->|tidak| S[Personal Supervisor]
    S --> D[Tool dokumen & Drive<br/>PDF, spreadsheet, OCR, cari/baca/simpan Drive]
    S --> W[Cluster: Workspace & Notes]
    S --> F[Cluster: Finance & Market]
    W --> WT[Calendar / Tasks / Gmail / Brain Dump + Guarded Tools]
    F --> FT[Sheets Cashflow & Portfolio + Cashflow Query + WoW Analytics]
    W --> X[Export Document<br/>XLSX / PDF / MD ke Drive Hyera/Ekspor]
    F --> X
    C[Proactive Check-in] --> WT
    C --> FT
    B[Morning Briefing] --> WT
    Q[Weekly Review] --> WT
    Q --> FT
    S <--> PG[(PostgreSQL: memori, state, konfirmasi,<br/>tabel gateway)]
    G <--> PG
    C --> PG
    Q --> PG
    S --> T[Telegram HTML Formatter + Text Fallback]
    S -->|giliran App| AI
    X -->|file| T
    C --> T
    B --> T
    Q --> T
    E[Hyera Error Alert v2] --> T
```

- **Dua pintu masuk, satu otak:** pesan Telegram dan App sama-sama masuk ke `Hyera Personal Assistant` dengan memori yang sama. Giliran App datang dari `hyera-gateway` lewat `Hyera App Intake` (Header Auth + HMAC; path publik diblok cloudflared) dan balasannya ditulis kembali ke tabel gateway, bukan dikirim ke Telegram.
- **Supervisor–specialist:** `Hyera Personal Assistant` mendelegasikan ke dua cluster (`Workspace & Notes` dan `Finance & Market`) yang memanggil sub-workflow tool tervalidasi dan idempoten. Max iterations 10 untuk agent personal; agent legacy `Bapenda` tetap 5 (routing dimatikan ke `personal`).
- **LLM:** Seluruh node LLM membaca `$env.OPENAI_MODEL` (default `gpt-6-luna`). Nama model bukan identitas permanen HYERA.
- **Memori & State:** Tabel `hyera_chat_histories` dan tabel state v0.2.5 memakai credential Postgres (`Supabase PostgreSQL`) dengan RLS aktif untuk role `anon`/`authenticated`.
- **Session key:** Key efektif memiliki awalan literal `=` (contoh `=session:personal:<chatId>`). Wajib dipertahankan persis saat backup, restore, dan mapping lintas-channel.
- **Legacy:** `HYERA Basic Chat`, `Hyera Analytics - Weekly Variance`, serta domain/eksperimen `v0.2.3` berstatus *archived* dan bukan bagian target produk.

---

## 🗺️ Roadmap

Penamaan versi Core mengikuti namespace abjad (`A`–`D`), sedangkan **HYERA App** berjalan pada jalur rilis paralel independen (`app-vX.Y.Z`). Detail acceptance criteria, dependensi, dan ADR ada di [docs/versioning.md](docs/versioning.md).

### Core Roadmap

| Versi | Codename | Sasaran | Status |
| :--- | :--- | :--- | :--- |
| v0.1 | Agnes | Personal assistant foundation | Historical (`tag v0.1.0`) |
| v0.2 | Alya | Memory, modularity, financial analytics, proactive & reliability gate | `v0.2.4 Verified` · `v0.2.5 Released` (`tag v0.2.5`) |
| **v0.3** | **Alana** | **Knowledge & document intelligence (PDF, XLSX/CSV, OCR, Drive, App intake, export, retrieval)** | **In progress** — `v0.3.0`–`v0.3.7` Released (tag); `v0.3.8` Planned |
| v0.4 | Astrid | Goals, projects & productivity | Planned |
| v0.5 | Aurel | Reliability, reporting & operational resilience | Planned |
| v0.6 | Amara | Personal finance & wealth planning | Planned |
| v0.7 | Athena | Hybrid agent runtime integration — n8n + Hermes | Conditional |
| v1.0–v1.8 | Beatrice → Blair | Native Android production, memory, approval gateway, developer/DevOps, hub, telemetry, forecasting, smart home & ambient voice | Planned / Conditional |
| v2.0–v2.5 | Catrine → Cassandra | Multi-agent orchestration, wealth/research specialist, secretary, evaluation & governance, private AI | Planned / Conditional |
| v3.0–v3.2 | Danielle → Daphne | Governed self-optimization, personal data interoperability, strategic decision intelligence | Planned |

### HYERA App — Parallel Track (Android-first)

| Track | Sasaran | Status |
| :--- | :--- | :--- |
| **App v0.1** | **Flutter foundation (minimal stack), gateway (`gateway-v0.1.0`/`v0.2.0`), chat teks nyata, security gate `APP-G01–G08`** | **In progress** — `app-v0.1.0`–`app-v0.1.4` Released (tag); `app-v0.1.5` (gate fondasi) berjalan. `ADR-APP-001`/`002` `Accepted`, `003`–`005` `Proposed` |
| App v0.2 | Conversational interface (text chat, shared/mapped identity, policy & reply binding) | Planned (menunggu gate App v0.1) |
| App v0.3–v0.5 | Multimodal & voice, proactive notifications, personal command center | Planned |
| App v1.0 | Sinkron dengan **Beatrice** (signed APK production, cross-channel QA) | Planned |

---

## 📁 Struktur Repository

```text
Hyera/
├── README.md                              # Ringkasan produk, status rilis, roadmap, dan setup
├── CHANGELOG.md                           # Riwayat rilis aktual dan catatan migrasi
├── docker-compose.yml                     # Deployment n8n:2.48.7 (terikat ke 127.0.0.1:5678) + hyera-gateway (127.0.0.1:8088)
├── backup_db.sh                           # Backup terenkripsi (SQLite + Supabase pg_dump + config + SHA256SUMS)
├── push_workflows.sh                      # Export workflow aktif dari container server, commit & push
├── .gitignore                             # Mengabaikan .env, .mcp.json, .obsidian/, docs/auth/, docs/Oauth/, docs/Openrouter/, n8n-data/, backups/
├── apps/
│   └── hyera_app/                         # HYERA App — client Android Flutter (app-v0.1.x)
├── services/
│   └── gateway/                           # HYERA Gateway — FastAPI /api/v1 (auth, pairing, chat async) + pytest
├── db/
│   └── migrations/                        # Migrasi PostgreSQL Core v0.2.5–v0.3.x & gateway_v0.x (+ rollback)
├── docs/
│   ├── versioning.md                      # Master roadmap, namespace governance & App track (§15)
│   ├── aturan-pengembangan.md             # SOP perubahan workflow, git, privasi & QA
│   ├── alya/                              # Blueprint v0.2.x, inventory, rancangan 025-02..09 & laporan gate 025-10
│   ├── alana/                             # Blueprint v0.3.x Alana, rancangan & bukti per rilis (v0.3.x-design.md), brief agen
│   └── app/                               # Blueprint App, ADR-APP-001–005, rancangan/deploy gateway, kontrak API, progres, brief agen
│       └── design/                        # Paket desain visual Pure Sanctuary v1.0 (token, spesifikasi, referensi)
├── tests/
│   └── alana/                             # Logika deterministik Code node (*_core.js), unit test & generator fixture sintetis
├── n8n-data/                              # Data persisten n8n (SQLite, credentials) — tidak di-commit
└── workflows/                             # Export workflow n8n aktif (nama file = slug nama workflow)
    ├── hyera_personal_assistant.json      # Aktif — entrypoint Telegram, intake dedup, router, reply binding, Supervisor
    ├── hyera_app_intake.json              # Aktif — pintu App dari gateway (Header Auth + HMAC), v0.3.6
    ├── hyera_cluster_workspace_notes.json # Aktif — specialist Workspace & Notes
    ├── hyera_cluster_finance_market.json  # Aktif — specialist Finance & Market
    ├── hyera_tool_*.json                  # Aktif — sub-workflow tool (cashflow, task, calendar, email draft, brain dump, dokumen, spreadsheet, OCR, Drive)
    ├── hyera_cleanup_document_cache_daily.json # Aktif — pembersihan cache dokumen & arsip riwayat chat 03:15 WIB
    ├── hyera_check_in_v0_2_4_alya.json    # Aktif — Proactive Check-in 12:00/17:00/20:00/22:30 WIB
    ├── hyera_weekly_review_v0_2_4_alya.json # Aktif — Weekly Review Minggu 22:00 WIB (+ trigger manual)
    ├── hyera_morning_briefing.json        # Aktif — Morning Briefing 07:30 WIB
    ├── hyera_error_alert.json             # Aktif — Error Alert v2 (redaksi + rate limiter 30 menit)
    ├── hyera_evening_wrap_up.json         # Nonaktif (digantikan Check-in)
    └── hyera_task_nudge.json              # Nonaktif (digantikan Check-in)
```

### Alur kerja repository
- **Server** (`hyera.my.id`) adalah sumber kebenaran workflow. Workflow diubah di n8n, lalu `./push_workflows.sh` mengekspor ke `workflows/`, menarik update docs terbaru (`git pull --rebase`), dan push ke GitHub.
- **Laptop** dipakai untuk diskusi, dokumentasi, dan unit test lokal. `workflows/*.json` tidak diedit di laptop.
- Sebelum dokumentasi di-push dari laptop, pastikan server sudah mem-push state terbaru, lakukan `git pull --rebase`, lalu push setelah disetujui pemilik proyek.

---

## ⚙️ Konfigurasi

### Environment variables (`.env`)

| Variable | Keterangan | Contoh | Wajib |
| :--- | :--- | :--- | :---: |
| `TELEGRAM_BOT_TOKEN` | Token bot dari `@BotFather` | `7123456789:AAH...` | Ya |
| `TELEGRAM_CHAT_ID` | Chat ID pemilik yang diizinkan | `123456789` | Ya |
| `OPENAI_API_KEY` | API key provider model | `sk-proj-...` | Ya |
| `OPENAI_MODEL` | Nama model default seluruh node LLM | `gpt-6-luna` | Ya |
| `N8N_ENCRYPTION_KEY` | Kunci enkripsi credential n8n (wajib sama saat restore) | `<random 32+ karakter>` | Ya |
| `SUPABASE_DB_URL` | Connection string PostgreSQL untuk `backup_db.sh` di server | `postgresql://...` | Ya (server backup) |
| `GATEWAY_DB_URL` | Connection string role `hyera_gateway` untuk `hyera-gateway` ([deploy](docs/app/gateway-v0.1-deploy.md)) | `postgresql://hyera_gateway:...` | Ya (gateway) |
| `GATEWAY_TOKEN_PEPPER` | Pepper hash token/kode pairing gateway, min. 32 karakter acak | `<openssl rand -hex 32>` | Ya (gateway) |
| `GATEWAY_CHAT_ENABLED` | Saklar chat App (`1` = aktif). `0` mematikan chat App tanpa menyentuh Telegram (rollback) | `1` | Ya (chat App, default `0`) |
| `GATEWAY_N8N_URL` | URL internal webhook `Hyera App Intake` | `http://hyera-n8n:5678/webhook/hyera-app-intake` (default) | Tidak |
| `GATEWAY_N8N_TOKEN` | Token Bearer gateway → n8n; nilainya juga dipasang di credential Header Auth n8n | `<openssl rand -hex 32>` | Ya (chat App) |
| `GATEWAY_N8N_HMAC_SECRET` | Secret tanda tangan HMAC gateway → n8n; diteruskan ke n8n sebagai `HYERA_APP_HMAC_SECRET` | `<openssl rand -hex 32>` | Ya (chat App) |
| `MCP_API_KEY` | *Legacy* — sisa eksperimen MCP v0.2.3 yang diarsipkan | – | Tidak |

`TZ` dan `GENERIC_TIMEZONE` diset `Asia/Jakarta` di [docker-compose.yml](docker-compose.yml); service n8n juga memakai `NODE_FUNCTION_ALLOW_BUILTIN=crypto` (verifikasi HMAC). Langkah server chat App: [chat-app-server-runbook.md](docs/app/chat-app-server-runbook.md). Credential Google Workspace, Google Sheets, dan PostgreSQL dikelola sebagai credential di n8n.

---

## 🚀 Quickstart & Deployment

### Lingkungan Pengembangan Lokal (Windows)
- **Dokumentasi & harness lokal:** Git, Node.js, dan Python untuk validasi kode deterministik dan fixture sintetis.
- **HYERA App track (paralel):** Flutter SDK / Dart, Android SDK, JDK, dan ADB di Windows untuk build/test APK ke perangkat fisik atau emulator (bukan di server RAM 8 GB).
- **Opsional container lokal:** Docker Desktop (WSL2) + `docker compose up -d` untuk instance n8n staging lokal di `http://127.0.0.1:5678`.

### Server Produksi (Ubuntu)
Konfigurasi [docker-compose.yml](docker-compose.yml) mengikat port ke `127.0.0.1:5678:5678` dengan `N8N_SECURE_COOKIE=true` dan image tetap `n8nio/n8n:2.48.7`.

1. Jangan membuka port `5678` ke internet publik; ekspos hanya melalui reverse proxy TLS atau tunnel (`cloudflared`) ke `https://hyera.my.id`.
2. Saat menyalin folder ke server, pastikan ownership `./n8n-data` milik user `node` (`chown -R 1000:1000 ./n8n-data` dan `chmod -R 700 ./n8n-data`).
3. Jalankan `docker compose up -d` lalu verifikasi status container (`docker compose ps`) dan log timezone (`Asia/Jakarta`).
4. Jalankan [backup_db.sh](backup_db.sh) secara terjadwal untuk backup terenkripsi SQLite, Supabase Postgres (`hyera_chat_histories` + tabel state v0.2.5), `.env`, dan `docker-compose.yml`.

---

## 📚 Dokumentasi

| Dokumen | Isi |
| :--- | :--- |
| [docs/versioning.md](docs/versioning.md) | Master roadmap, namespace governance, kontrak baseline, action policy, QA & App track |
| [CHANGELOG.md](CHANGELOG.md) | Riwayat rilis aktual Core (`v0.1.0`–`v0.3.13`), Gateway (`gateway-v0.x`), App (`app-v0.x`), dan Desain (`app-design-v1.x`–`v2.0`) |
| [docs/status.md](docs/status.md) | Status rilis per komponen, tag → commit, matrix kompatibilitas (kanonis) |
| [docs/findings.md](docs/findings.md) | Indeks temuan lintas komponen dan nomor ID berikutnya |
| [docs/aturan-pengembangan.md](docs/aturan-pengembangan.md) | Aturan wajib kontributor, alur Git server-vs-laptop, jebakan n8n 2.48, dan checklist |
| [docs/alya/alya.md](docs/alya/alya.md) | Blueprint implementasi v0.2.x Alya |
| [docs/alya/v0.2.5-regression-025-10.md](docs/alya/v0.2.5-regression-025-10.md) | Ringkasan kelulusan gate `v0.2.5` dan backlog menuju `v0.3+` |
| [docs/alana/alana.md](docs/alana/alana.md) | Blueprint implementasi, kebijakan file intake & checklist `v0.3.0` Alana |
| [docs/alana/v0.3.0-implementation-fase2-6.md](docs/alana/v0.3.0-implementation-fase2-6.md) | Laporan progres & bukti verifikasi `v0.3.0` Fase 2–7 |
| `docs/alana/v0.3.x-design.md` | Rancangan, keputusan owner, dan bukti per rilis Alana; terbaru [v0.3.13](docs/alana/v0.3.13-design.md) (rilis 19 Des 2026) |
| [docs/astrid/astrid.md](docs/astrid/astrid.md) | Blueprint Astrid `v0.4.0` (live, belum di-tag) |
| [docs/roadmap/](docs/roadmap/) | Rincian roadmap dan keputusan prioritas `ADR-ROADMAP-001`–`003` |
| [docs/proses/panduan-pilot-supervisor.md](docs/proses/panduan-pilot-supervisor.md) | Koordinasi agen mode pilot (CNO/ACP v1) |
| [docs/app/README.md](docs/app/README.md) | Blueprint HYERA App, daftar ADR, gate `APP-G01`–`G08`, matrix kompatibilitas |
| `docs/app/gateway-v0.x-design.md` | Kontrak `/api/v1` per rilis Gateway, terbaru [gateway-v0.4-design.md](docs/app/gateway-v0.4-design.md) (Finance baca-saja) |
| [docs/app/gateway-v0.2-design.md](docs/app/gateway-v0.2-design.md) | Rancangan dan kontrak chat App → Core (`gateway-v0.2.0`); deploy: [gateway-v0.2-deploy.md](docs/app/gateway-v0.2-deploy.md), runbook: [chat-app-server-runbook.md](docs/app/chat-app-server-runbook.md) |
| [services/gateway/README.md](services/gateway/README.md) | Struktur kode dan endpoint gateway |
| [docs/app/design/README.md](docs/app/design/README.md) | Paket desain visual App (*Pure Sanctuary v1.0*, *Aurora Hybrid* `app-design-v2.0`) |
