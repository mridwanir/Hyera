# 💎 HYERA CODENAME ALYA (v0.2.x) — ARCHITECTURE & MICRO-GOALS BLUEPRINT
> **Hybrid Executive & Routine Assistant**  
> *Fase Evolusi Arsitektur: Dari Personal Assistant Monolitik Menuju Modular Executive Engine*  
> *Baseline Pendahulu: v0.1.5 Agnes (Feature-Complete Personal Workspace, 13 Active Tools)*

---

## 🎯 Visi & Batasan Strategis (Scope Boundary)

### Filosofi Nama: Alya (علیاء / Alia)
Nama **Alya** melambangkan *keluhuran, kejelasan struktur, dan ketajaman wawasan*. Jika era **Agnes** berfokus pada melengkapi alat kerja personal (Calendar, Tasks, Docs, Sheets, Voice), maka era **Alya** berfokus pada **kedewasaan arsitektur (architectural maturity)**:
1. **Memori Permanen**: Tidak ada lagi amnesia saat kontainer di-reboot.
2. **Isolasi Konteks (Dual-Domain)**: Urusan personal/ventures tidak boleh bercampur dengan data dinas/Bapenda.
3. **Modular Tool Clustering (2 Sub-Workflows)**: Mengatasi *tool overload* (13 tools monolitik) agar respons agent tetap tajam, cepat, dan hemat token (<900 token).

> [!IMPORTANT]
> **ATURAN ANTI-FEATURE CREEP (Pencegah Off-Track):**  
> Di era Alya, **DILARANG MENAMBAH TOOL BARU** secara sembarangan sebelum arsitektur inti (Memori, Routing, Clustering) stabil. 
> Semua klasterisasi di v0.2.2 murni menggunakan **13 tools yang sudah ada di Agnes**. Jangan tergoda menambah Drive, Web Search, atau Server Ops sebelum v0.2.2 selesai!

---

## 🗺️ Peta Progresi Sub-Versi Alya (v0.2.0 — v0.2.5)

```
[v0.1.5 Agnes] ──► [v0.2.0 Alya] ──► [v0.2.1 Alya] ──► [v0.2.2 Alya] ──► [v0.2.3 Alya] ──► [v0.2.4 Alya] ──► [v0.2.5 Alya]
 (Monolitik 13 Tools) (Postgres Memory) (Hybrid Routing) (2 Sub-Clusters) (Live MCP Query) (WoW Analytics)   (HTML & Gate)
```

---

## 📋 Breakdown Rinci Micro-Goals per Sub-Versi

---

### 1. 🧱 Hyera v0.2.0 Alya — *The Foundation of Continuity: Persistent Memory Engine*

* **Latar Belakang Masalah:**  
  Di v0.1.5 Agnes, memori percakapan menggunakan `Window Buffer Memory` in-memory. Jika kontainer n8n di-restart atau di-recreate di server, riwayat obrolan langsung hilang.
* **Micro-Goals (Target Spesifik):**
  1. Menyiapkan database **PostgreSQL** sebagai penyimpanan memori persisten, dihubungkan ke n8n melalui credential Postgres (bukan variabel `.env`).
  2. Mengganti node `@n8n/n8n-nodes-langchain.memoryBufferWindow` pada workflow Personal Assistant dengan node **Postgres Chat Memory** (tabel `hyera_chat_histories`, context window 12 pesan).
  3. **Standardisasi `sessionKey`**: Pola kunci memori disusun oleh node `Domain Router` dan mendukung fitur masa depan (seperti Telegram Forum Topics):
     ```text
     session:{domain}:{chatId}            // chat biasa
     session:{domain}:{chatId}:{threadId} // jika pesan berada di Forum Topic
     ```

> [!NOTE]
> **Keputusan Arsitektur — Redis ➜ PostgreSQL:**  
> Rencana awal v0.2.0 menggunakan Redis. Seiring rencana *scale-up*, penyimpanan memori diputuskan memakai **PostgreSQL** agar riwayat percakapan tersimpan permanen di database relasional yang lebih mudah dikueri, di-backup, dan dikembangkan ke fitur berikutnya.
* **Definisi Selesai (Definition of Done - DoD):**
  - [ ] Koneksi Postgres Chat Memory dari n8n berjalan sehat dan tabel `hyera_chat_histories` terisi.
  - [ ] Uji coba: Kirim 3 chat ke Hyera di Telegram $\rightarrow$ Jalankan `docker compose restart n8n` di server $\rightarrow$ Tanyakan: *"Hyera, tadi kita terakhir bahas apa?"* $\rightarrow$ **Hyera menjawab dengan konteks obrolan sebelumnya tanpa lupa!**
* **🚫 Anti-Scope (Yang TIDAK Boleh Dikerjakan di v0.2.0):**
  - Jangan utak-atik tools Google Workspace atau MCP dulu. Selesaikan persistensi memori 100%.

---

### 2. 🔀 Hyera v0.2.1 Alya — *Hybrid Domain Routing & Context Isolation*

* **Latar Belakang Masalah:**  
  Saat ini, catatan ide `#Kostkita`, pencatatan cashflow, dan pertanyaan seputar Bapenda masuk ke satu *context window* yang sama. Selain itu, *Intent Router* harus diletakkan pada posisi yang tepat agar tidak merusak pemrosesan *voice note*.
* **Micro-Goals (Target Spesifik):**
  1. **Posisi Router yang Benar (Post-Whisper):**  
     Node Router/Switch ditempatkan **SETELAH** node `Merge` antara teks langsung dan hasil transkripsi `Transcribe a recording (Whisper)`. Dengan ini, pesan teks maupun suara sama-sama memiliki teks yang siap dirutekan.
  2. **Hybrid Deterministic + LLM Routing Engine**:
     - **Jalur Cepat (Deterministic Regex/Keyword Match - 0 Token, 0 Latency):**  
       Jika pesan mengandung kata kunci eksplisit: `/dinas`, `#bapenda`, `PAD`, `BPHTB`, `PKB`, `BBNKB`, `SKPD`, atau `Samsat` $\rightarrow$ **100% otomatis diarahkan ke `domain: bapenda`**.
     - **Jalur Cadangan (LLM Intent Classifier Fallback):**  
       Hanya dipanggil jika kalimat bersifat umum/ambigu tanpa kata kunci deterministik.
  3. **Pemisahan Kunci Memori Postgres**:
     - `session:personal:<chatId>[:<threadId>]`
     - `session:bapenda:<chatId>[:<threadId>]`
* **Definisi Selesai (DoD):**
  - [ ] Pesan suara (*voice note*) tentang jadwal masuk ke domain personal, dan pesan suara tentang Bapenda masuk ke domain dinas secara presisi.
  - [ ] Tabel `hyera_chat_histories` di Postgres mengonfirmasi adanya 2 `session_id` memori terpisah untuk user yang sama tanpa risiko salah kamar.
* **🚫 Anti-Scope:**
  - Jangan membuat kueri SQL dinas dulu; fokus murni pada isolasi aliran data.

---

### 3. 🧩 Hyera v0.2.2 Alya — *Modular Tool Clustering (2 Sub-Workflow Architecture)*

* **Latar Belakang Masalah:**  
  13 tools yang menempel langsung pada satu node AI Agent memakan 2.500+ token skema di setiap panggilan dan berisiko salah panggil tool (*tool hallucination*).
* **Micro-Goals (Target Spesifik):**
  1. Memecah 13 tools monolitik Agnes menjadi **2 Sub-Workflow Klaster** (lebih ramping & cepat dibanding 3 klaster):
     - **Cluster 1 — Workspace & Brain Dump (`sub_workspace_agent`)** [7 tools]:  
       `Google Calendar (Get & Create)`, `Google Tasks (Get, Create, Update)`, `Gmail (Get & Send)`, `Google Docs (Quick Dump & Read Dump)`.
     - **Cluster 2 — Wealth & Portfolio (`sub_finance_agent`)** [6 tools]:  
       `Log Cashflow to Sheets`, `Read Cashflow from Sheets`, `Read Portfolio Summary`, `Read Crypto Portfolio`, `Read Saham Portfolio`, `Read Market Watchlist`.
  2. Agen utama di layer depan hanya memanggil Sub-Workflow yang relevan berdasarkan intent yang sudah diklasifikasikan di v0.2.1.
  3. Mengurangi beban context window dari 2.500 token menjadi di bawah 900 token per chat turn.
* **Definisi Selesai (DoD):**
  - [ ] Latensi respons chat berkurang drastis (30–50% lebih cepat).
  - [ ] Akurasi pemanggilan tool keuangan dan kalender mencapai 100% tanpa salah parameter.
* **🚫 Anti-Scope:**
  - **Dilarang menambah tool ke-14 atau ke-15** (jangan tambahkan tool server health/ops atau drive). Murni klasterisasi 13 tools Agnes.

---

### 4. 📊 Hyera v0.2.3 Alya — *Live Interactive MCP Query (Bapenda Telemetry Stream)*

* **Latar Belakang Masalah:**  
  Data Bapenda saat ini hanya ditarik pasif di Morning Briefing atau berupa mock data fallback. Pimpinan belum bisa bertanya dinamis bolak-balik via chat.
* **Micro-Goals (Target Spesifik):**
  1. Menghubungkan endpoint MCP `http://host.docker.internal:8082/mcp/sse?token={{ $env.MCP_BAPENDA_TOKEN }}` ke dalam **Cluster Kedinasan** sebagai tool aktif.
  2. Implementasi skema tool interaktif dengan parameter wilayah:  
     `query_bapenda_realtime(sektor, tanggal, wilayah/cabang)`.
  3. Menambahkan *Graceful Fallback*: Jika server MCP offline, Hyera menjawab dengan santun: *"Koneksi telemetri MCP Bapenda sedang sinkronisasi. Terakhir tercatat: [Data Terakhir]."* tanpa melempar error teknis ke layar chat.
  4. Sanitasi Kredensial: Seluruh token MCP dipanggil dari environment variable, bukan hardcoded di file.
* **Definisi Selesai (DoD):**
  - [ ] Pimpinan mengetik: *"Hyera, berapa realisasi penerimaan pajak cabang X hari ini?"* $\rightarrow$ Hyera memanggil tool MCP dan menjawab dengan angka live riil!
* **🚫 Anti-Scope:**
  - Jangan membuat generator PDF resmi dulu (itu jatah v0.5.0 Aurel). Cukup balasan teks ringkas & presisi.

---

### 5. 📈 Hyera v0.2.4 Alya — *Executive Analytics & Week-over-Week (WoW) Variance*

* **Latar Belakang Masalah:**  
  Data angka mentah belum memberikan kesimpulan strategis bagi pimpinan (apakah angka hari ini bagus atau buruk dibanding tren?).
* **Micro-Goals (Target Spesifik):**
  1. Membuat logika kalkulasi varians mingguan (*Week-over-Week Variance*) di node Code n8n.
  2. Menghasilkan analisis komparasi otomatis:
     - Realisasi minggu ini vs minggu lalu (naik/turun berapa persen).
     - Sektor pajak dengan performa terbaik vs sektor yang mengalami perlambatan per wilayah.
     - Ringkasan portofolio mingguan (perubahan modal, floating gain/loss).
* **Definisi Selesai (DoD):**
  - [ ] Kueri data menyertakan konteks perbandingan otomatis: *"Realisasi BPHTB minggu ini Rp X Miliar (+12.4% WoW dibanding minggu lalu)."*
* **🚫 Anti-Scope:**
  - Jangan membuat proyeksi machine learning akhir tahun (itu jatah v1.5 Bridget).

---

### 6. 🏆 Hyera v0.2.5 Alya — *HTML Safe-Formatter, Production Audit & Milestone Lock*

* **Micro-Goals (Target Spesifik):**
  1. **Migrasi `parse_mode` Telegram ke HTML (Anti-Crash Formatter)**:  
     Mengganti legacy Markdown ke format **`HTML`** pada node pengiriman Telegram, dilengkapi dengan helper sanitasi sederhana di node Code untuk mencegah error *Bad Request entity parsing* akibat karakter underscore (`_`) pada nama tool atau tagar (#Kostkita, #Growfin).
  2. **Comprehensive Stress Testing**: Uji coba 30 skenario percakapan beruntun (campuran voice note, keuangan, kalender, brain dump, dan kueri Bapenda).
  3. **Token Cost Audit**: Mengukur efisiensi pengeluaran saldo OpenAI setelah implementasi Postgres Memory & 2-Cluster Tool Sub-Workflows.
  4. **Full Snapshot Backup**: Melakukan backup database SQLite (n8n) dan PostgreSQL (memori percakapan) ke direktori aman.
  5. **Release Tagging**: Lock commit dan beri release tag `v0.2.5` di GitHub sebagai penanda tuntasnya Era Alya.
* **Definisi Selesai (DoD):**
  - [ ] Seluruh alur (Morning Briefing, Personal Assistant, Evening Wrap-up, Task Nudge) berjalan 100% stabil dengan memori Postgres permanen dan format pesan HTML bebas error.

---

## 📌 Checklist Disiplin Pengembang (Keep on Track!)

| Sub-Versi | Fokus Inti | Status | Aturan Anti-Offtrack |
| :--- | :--- | :---: | :--- |
| **v0.2.0** | Persistent Postgres Memory | ✅ Selesai | **Hanya sentuh lapisan memori (Postgres Chat Memory).** Gunakan format `sessionKey` thread-safe. |
| **v0.2.1** | Hybrid Domain Routing & Isolation | ✅ Selesai | **Letakkan Router POST-WHISPER.** Pakai Deterministic Regex switch! |
| **v0.2.2** | 2-Cluster Tool Modularization | ✅ Selesai *(tag `v0.2.2`)* | **Pecah jadi 2 Sub-Workflow (Workspace & Finance).** Dilarang tambah tool baru! |
| **v0.2.3** | Live MCP Bapenda Query | ⏳ *Next* | **Gunakan parameter wilayah.** Pakai `$env.MCP_BAPENDA_TOKEN`. |
| **v0.2.4** | Week-over-Week (WoW) Analytics | 📋 Pending | **Hanya hitung selisih minggu ini vs lalu.** Jangan buat model ML! |
| **v0.2.5** | HTML Formatter & Production Gate | 📋 Pending | **Migrasi Markdown ke HTML.** Audit token & kunci rilis v0.2.5! |
