# 👑 HYERA (하이라)
### *Hybrid Executive & Routine Assistant* — Personal Intelligent Assistant

> *Understands your context. Anticipates your needs. Acts with your permission.*

![n8n](https://img.shields.io/badge/Platform-n8n-FF6D5A?style=flat-square&logo=n8n)
![Telegram](https://img.shields.io/badge/Interface-Telegram-26A5E4?style=flat-square&logo=telegram)
![PostgreSQL](https://img.shields.io/badge/Memory-PostgreSQL-4169E1?style=flat-square&logo=postgresql)
![Docker Compose](https://img.shields.io/badge/Deploy-Docker_Compose-2496ED?style=flat-square&logo=docker)
![Model](https://img.shields.io/badge/LLM-GPT--6_Luna-10A37F?style=flat-square&logo=openai)
![Timezone](https://img.shields.io/badge/Timezone-Asia%2FJakarta_(WIB)-orange?style=flat-square)

| | |
| :--- | :--- |
| **Versi saat ini** | **v0.2.4 Alya — Expanded Financial & Proactive Intelligence** · ✅ Verified (11/11 skenario) |
| **Milestone berikutnya** | **v0.2.5 Alya — Production Reliability Gate & Alya Lock** |
| **Master roadmap** | [docs/versioning.md](docs/versioning.md) |
| **Aturan pengembangan** | [docs/aturan-pengembangan.md](docs/aturan-pengembangan.md) (wajib dibaca sebelum melanjutkan proyek) |

---

## 💡 Tentang HYERA

HYERA adalah asisten kecerdasan **personal** untuk satu pengguna. HYERA membantu mengelola jadwal, tugas, catatan, arus kas, dan keputusan sehari-hari lewat Telegram, dengan sapaan proaktif pada jam-jam tertentu. HYERA bukan produk pemerintahan, sistem intelijen instansi, atau platform enterprise.

### Makna nama
- **H — Hybrid:** menggabungkan rutinitas harian (check-in, briefing, review) dengan insight personal (keuangan, produktivitas, pengetahuan).
- **Y/E — Executive:** membantu mengelola prioritas dan keputusan pengguna, bukan jabatan atau organisasi tertentu.
- **R — Routine:** berjalan otomatis pada jadwal yang tepat tanpa perlu diminta.
- **A — Assistant:** partner yang responsif dan bisa diajak bicara kapan saja lewat Telegram.

**Hye (혜)** berarti kebijaksanaan dan ketajaman analisis. **Ra (라)** berarti kehangatan dan pesona yang mudah didekati. Persona HYERA memakai bahasa Indonesia yang natural, dengan campuran bahasa Inggris bila relevan.

### Prinsip utama
1. **Deterministic First, AI Second.** Angka, tanggal, hari kerja, dan aturan bisnis dihitung oleh kode. Model bahasa memahami intent dan menarasikan hasil.
2. **n8n First, Not n8n Only.** Utamakan visual editor, node native, dan sub-workflow. Runtime lain hanya diadopsi jika manfaatnya terbukti.
3. **Proactive, Not Intrusive.** Menyapa ketika relevan, dan balasan pengguna langsung ditindaklanjuti.
4. **Acts with your permission.** Task hanya ditandai selesai bila pengguna menyatakannya. Tidak ada transaksi keuangan otomatis.

---

## ✨ Kemampuan v0.2.4 Alya

| Area | Kemampuan |
| :--- | :--- |
| **Interaksi** | Teks dan voice note (ditranskripsi Whisper). Lokasi, foto, dan stiker dibalas sopan bahwa belum didukung. Fallback ke teks biasa bila format pesan gagal tampil. |
| **Workspace & Notes** | Google Calendar, Google Tasks (buat, baca, update, reschedule, reopen), Gmail, dan Brain Dump di Google Docs. |
| **Finance & Market** (7 tools) | Catat dan baca arus kas di Google Sheets, ringkasan portofolio, crypto, saham, market watchlist, dan **WoW Analytics** (pengeluaran/pemasukan minggu ini vs minggu lalu, dihitung kode). Kolom Akun memakai daftar baku. |
| **Proactive Check-in** | Menanyakan progres task (hari kerja) dan arus kas (setiap hari) pada 12:00, 17:00, 20:00, dan 22:30 WIB. |
| **Weekly Review** | Rangkuman mingguan setiap Minggu 22:00 WIB: cashflow vs minggu lalu, task, dan agenda minggu depan. |
| **Memori** | PostgreSQL Chat Memory (12 pesan terakhir). Pesan Check-in dan Weekly Review masuk ke memori yang sama, sehingga balasan pengguna nyambung. |
| **Keandalan** | Alert error ke Telegram (workflow, node, ringkasan, tautan eksekusi) di Check-in, Personal Assistant, Morning Briefing, dan Weekly Review. |

### Jadwal operasional (WIB)

| Waktu | Rutinitas |
| :--- | :--- |
| 07:30 setiap hari | Morning Briefing |
| 12:00 setiap hari | Check-in. Bila kemarin 0 transaksi, Hyera mengonfirmasi apakah memang tidak ada pengeluaran. |
| 17:00 & 20:00 setiap hari | Check-in progres task dan arus kas |
| 22:30 setiap hari | Penutup pencatatan. Bila besok hari kerja dan belum ada task, Hyera mengingatkan membuat minimal satu. |
| Minggu 22:00 | Weekly Review |

Evening Wrap-Up dan Task Nudge **dinonaktifkan** (tidak dihapus) sejak Check-in aktif.

---

## 🏗️ Arsitektur

```mermaid
flowchart TD
    U[Telegram] --> I[Input validation / Whisper STT]
    I --> R[Domain Router + session key]
    R --> S[Personal Supervisor]
    S --> W[Cluster: Workspace & Notes]
    S --> F[Cluster: Finance & Market]
    W --> G[Calendar / Tasks / Gmail / Brain Dump]
    F --> H[Cashflow / portfolio / market sheets]
    F --> V[Tool: WoW Analytics - tanpa LLM]
    C[Proactive Check-in] --> G
    C --> H
    B[Morning Briefing] --> G
    Q[Weekly Review] --> G
    Q --> H
    S <--> P[(PostgreSQL Chat Memory)]
    C --> P
    Q --> P
    S --> T[Telegram delivery + fallback teks]
    C --> T
    B --> T
    Q --> T
```

- **Supervisor–specialist:** agent utama mendelegasikan ke dua cluster (sub-workflow). Max iterations 10 untuk Supervisor, Workspace, dan Finance.
- **LLM:** OpenAI `gpt-6-luna` di semua agent dan node chat. Model dapat diganti setelah evaluasi; nama model bukan identitas HYERA.
- **Memori:** tabel `hyera_chat_histories` lewat credential Postgres di n8n (bukan `.env`). Rencana awal memakai Redis, lalu diganti PostgreSQL untuk kebutuhan scale-up.
- **Session key:** key efektif memiliki awalan literal `=` (contoh `=session:personal:<chatId>`). Pertahankan apa adanya saat backup, restore, dan migrasi.
- **Legacy:** agent dan domain kedinasan (Bapenda) dari eksperimen awal masih ada di workflow, tetapi bukan bagian target produk. v0.2.3 (MCP kedinasan) berstatus *archived*.

---

## 🗺️ Roadmap

Penamaan versi mengikuti namespace abjad: angka major menentukan huruf awal codename.

| Major | Namespace | Era |
| :---: | :---: | :--- |
| `0` | **A** | Reliable Personal Intelligence |
| `1` | **B** | Context-Aware Personal Co-Pilot |
| `2` | **C** | Supervised Autonomous Chief of Staff |
| `3` | **D** | Adaptive Personal Intelligence Ecosystem |

| Versi | Codename | Sasaran | Status |
| :--- | :--- | :--- | :--- |
| v0.1 | Agnes | Personal assistant foundation | Historical |
| v0.2 | Alya | Memory, modularity, financial analytics, proactive intelligence | v0.2.4 Verified · v0.2.5 Next |
| v0.3 | Alana | Knowledge & document intelligence | Planned |
| v0.4 | Astrid | Goals, projects & productivity | Planned |
| v0.5 | Aurel | Reliability, reporting & operational resilience | Planned |
| v0.6 | Amara | Personal finance & wealth planning | Planned |
| v0.7 | Athena | Hybrid agent runtime (n8n + Hermes) | Conditional |
| v1.x | Beatrice → Bridget | Multimodal, long-term memory, approval, developer assistant, multi-platform, context awareness, prediksi | Planned / Conditional |
| v2.x | Catrine → Cassandra | Orkestrasi agent, wealth & research specialist, sekretaris personal, evaluasi & governance, private AI | Planned / Conditional |
| v3.x | Danielle → Daphne | Self-optimization terkontrol, interoperabilitas data personal, decision intelligence | Planned |

Detail sub-versi, acceptance criteria, dan dependensi: [docs/versioning.md](docs/versioning.md). Blueprint implementasi Alya: [docs/alya/alya.md](docs/alya/alya.md).

---

## 📁 Struktur Repository

```
Hyera/
├── README.md                              # Ringkasan produk, kemampuan, dan setup
├── docker-compose.yml                     # Deployment n8n (bind mount ./n8n-data, host gateway)
├── backup_db.sh                           # Backup SQLite n8n (retensi 7 hari di ./backups)
├── push_workflows.sh                      # Export workflow dari container n8n, lalu commit & push (dijalankan di server)
├── .gitignore                             # .env, n8n-data/, backups/, docs/Oauth/, dll.
├── docs/
│   ├── versioning.md                      # Master roadmap & namespace governance
│   └── alya/alya.md                       # Blueprint implementasi v0.2.x Alya
├── n8n-data/                              # Data persisten n8n (SQLite, credentials) — tidak di-commit
└── workflows/                             # Export workflow n8n (nama file = slug nama workflow)
    ├── hyera_personal_assistant.json      # Aktif — entrypoint Telegram: teks/voice, router, Supervisor, memori
    ├── hyera_cluster_workspace_notes.json # Aktif — specialist: Calendar, Tasks, Gmail, Brain Dump
    ├── hyera_cluster_finance_market.json  # Aktif — specialist: cashflow, portofolio, market, WoW (7 tools)
    ├── hyera_tool_wow_analytics.json      # Aktif — tool WoW deterministik (tanpa LLM), dipanggil Finance
    ├── hyera_check_in_v0_2_4_alya.json    # Aktif — Proactive Check-in 12:00/17:00/20:00/22:30 WIB
    ├── hyera_weekly_review_v0_2_4_alya.json # Aktif — Weekly Review Minggu 22:00 WIB (+ trigger manual)
    ├── hyera_morning_briefing.json        # Aktif — Morning Briefing 07:30 WIB
    ├── hyera_error_alert.json             # Aktif — error workflow: alert ke Telegram
    ├── hyera_evening_wrap_up.json         # Nonaktif (digantikan Check-in)
    ├── hyera_task_nudge.json              # Nonaktif (digantikan Check-in)
    ├── hyera_basic_chat.json              # Nonaktif — legacy v0.1
    ├── hyera_analytics_weekly_variance.json # Nonaktif — kosong (0 node), sisa rancangan awal WoW
    └── temp_*.json                        # Nonaktif — utilitas diagnosa/perapian manual
```

### Alur kerja repository
- **Server** adalah sumber kebenaran workflow. Workflow diedit di UI n8n, lalu `./push_workflows.sh` mengekspor dan mem-push ke GitHub.
- **Laptop** dipakai untuk diskusi, dokumentasi, dan evaluasi workflow. Workflow JSON tidak diedit di laptop.
- Sebelum dokumentasi di-push dari laptop, server push kondisi terbarunya dulu. Setelah itu server menjalankan `git pull` sebelum sinkronisasi berikutnya.

---

## ⚙️ Konfigurasi

### Environment variables (`.env`)

| Variable | Keterangan | Contoh | Wajib |
| :--- | :--- | :--- | :---: |
| `TELEGRAM_BOT_TOKEN` | Token bot dari @BotFather | `7123456789:AAH...` | Ya |
| `TELEGRAM_CHAT_ID` | Chat ID yang diizinkan berinteraksi dengan Hyera | `123456789` | Ya |
| `OPENAI_API_KEY` | API key OpenAI | `sk-proj-...` | Ya |
| `OPENAI_MODEL` | Nama model default | `gpt-6-luna` | Ya |
| `N8N_ENCRYPTION_KEY` | Kunci enkripsi credential n8n (simpan aman, wajib sama saat restore) | `<random 32+ karakter>` | Ya |
| `MCP_API_KEY` | *Legacy* — dipakai eksperimen MCP kedinasan yang sudah diarsipkan | – | Tidak |

`TZ` dan `GENERIC_TIMEZONE` sudah diset `Asia/Jakarta` di `docker-compose.yml`. Credential Google Workspace, Google Sheets, dan PostgreSQL dikelola sebagai credential di n8n, bukan di `.env`.

---

## 🚀 Quickstart: Deployment Lokal (Windows)

**Prasyarat:** Docker Desktop (backend WSL2), Git, dan PowerShell.

1. Buat file `.env` di root project berisi variabel di tabel atas.
2. Jalankan Docker Desktop bila belum aktif:
   ```powershell
   Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe"
   ```
3. Jalankan stack:
   ```powershell
   docker compose up -d
   ```
4. Buka editor n8n di [http://localhost:5678](http://localhost:5678).

---

## 📦 Migrasi ke Ubuntu Server 24.04

HYERA memakai bind mount relatif (`./n8n-data:/home/node/.n8n`), jadi database SQLite, encryption key, dan credential n8n ikut berpindah bersama folder project. Memori percakapan ada di PostgreSQL dan perlu di-backup terpisah.

1. **Hentikan instance dengan rapi** agar SQLite menulis seluruh write-ahead log:
   ```bash
   docker compose down
   ```
2. **Salin folder ke server:**
   ```bash
   rsync -avz --exclude '.git' ./ user@ubuntu-server:/home/user/hyera/
   ```
3. **Atur permission.** Image n8n berjalan sebagai user `node` (UID/GID 1000). Tanpa langkah ini n8n gagal dengan `EACCES: permission denied`.
   ```bash
   cd /home/user/hyera
   sudo chown -R 1000:1000 ./n8n-data
   sudo chmod -R 700 ./n8n-data
   ```
4. **Buka firewall dan jalankan:**
   ```bash
   sudo ufw allow 5678/tcp comment 'Hyera n8n'
   docker compose up -d
   ```
5. **Verifikasi:**
   ```bash
   docker compose ps
   docker compose logs -f n8n
   ```
   Status container `Up`, log menampilkan `Timezone: Asia/Jakarta`, dan UI dapat diakses di `http://<ip-server>:5678/`.

---

## 📚 Dokumentasi

| Dokumen | Isi |
| :--- | :--- |
| [docs/versioning.md](docs/versioning.md) | Master roadmap, namespace governance, baseline v0.2.4, action policy, QA & release management |
| [docs/alya/alya.md](docs/alya/alya.md) | Blueprint implementasi v0.2.x Alya: kontrak WoW, Weekly Review, Check-in, dan peta kerja v0.2.5 |
