# 👑 HYERA (하이라) — Architecture & Versioning Specification
> **Hybrid Executive & Routine Assistant**  
> *Sistem Tata Kelola Penamaan Versi (Namespace & Semantic Versioning Roadmap)*  
> *Rilis Produksi Aktif: v0.1.0 Agnes on https://hyera.my.id*

---

## 📐 Aturan & Filosofi Penamaan (Namespace Rules)

Penamaan rilis HYERA mengikuti aturan semantik terstruktur yang bersih:
1. **Angka Kepala Versi (Major Version)** menentukan **Huruf Awal Namespace**:
   - **Kepala `0.` (v0.x)** $\rightarrow$ **Namespace A** *(Era Fondasi, Pembuktian Konsep & Resiliensi)*
   - **Kepala `1.` (v1.x)** $\rightarrow$ **Namespace B** *(Era Co-Pilot Mandiri, Observabilitas & Suara)*
   - **Kepala `2.` (v2.x)** $\rightarrow$ **Namespace C** *(Era Pasukan Multi-Agent, Evaluasi & Kedaulatan AI)*
   - **Kepala `3.` (v3.x)** $\rightarrow$ **Namespace D** *(Era Ekosistem Otonom Lintas Instansi)*
2. **Karakter Nama (Chic, Wise & Warm)**:
   - Terinspirasi dari nama-nama wanita yang elegan, cerdas, dan hangat, selaras dengan filosofi kata Korea:
     - **Hye (혜)**: Kebijaksanaan, kejelian analisis (*wisdom & discernment*).
     - **Ra (라)**: Kehangatan, pesona personal (*elegance & approachable touch*).
3. **Format Standar Rilis**:
   ```text
   Hyera [Major].[Minor].[Patch] [Codename] — [Feature Goals]
   ```

---

## 🛡️ Prinsip Keamanan & Isolasi Domain (Security & Context Isolation)

Sebelum melangkah ke fitur lanjutan, sistem HYERA menerapkan **3 Prinsip Isolasi Data**:

1. **Pemisahan Domain (Personal/Ventures vs Kedinasan Bapenda)**:
   - **Personal & Ventures Domain**: Google Calendar pribadi, Google Tasks, email, dan urusan bisnis personal (Kostkita, Growfin).
   - **Public Sector Domain**: Data penerimaan pajak daerah (PAD), target pendapatan, NIK/NPWPD, dan berkas dinas Bapenda.
   - **Mekanisme Isolasi**: Diterapkan via **Namespace Memory / `sessionKey` terpisah** (`personal_session_...` vs `bapenda_session_...`) atau bot/topic Telegram terpisah agar data tidak pernah bercampur dalam satu *context window*.
2. **Kedaulatan Data Wajib Pajak (Data Sovereignty Guardrail)**:
   - Data mentah wajib pajak, NIK/NPWPD individu, dan dokumen rahasia instansi **DILARANG KERAS** dikirim ke LLM publik (OpenAI / Anthropic).
   - Pada fase v0.x hingga v1.x, hanya **data agregat atau data anonim** (total angka, persentase target) yang diproses cloud LLM.
   - Pemrosesan data detail per wajib pajak baru dibuka pada fase **v2.5 Cassandra** menggunakan **Local LLM (Ollama/DeepSeek)** di server Ubuntu lokal tanpa akses internet luar (*air-gapped*).
3. **Guardrail Eksekusi & Biaya Token**:
   - Pembatasan ketat `maxIterations` (5–8 iterasi) pada seluruh node AI Agent untuk mencegah *infinite tool-call loop*.
   - Pemantauan penggunaan token secara berkelanjutan.

---

## 🗺️ Master Roadmap & Breakdown Sub-Versi

```
v0.1 [Agnes] ──► v0.2 [Alya] ──► v0.3 [Alana] ──► v0.4 [Astrid] ──► v0.5 [Aurel]
                                                                        │
v1.5 [Bridget] ◄── v1.4 [Belvina] ◄── v1.3 [Brenda] ◄── v1.2 [Bella] ◄── v1.0 [Beatrice] ◄─┘
      │
v2.0 [Catrine] ──► v2.1 [Celine] ──► v2.2 [Clara] ──► v2.3 [Chloe] ──► v2.4 [Cordelia] ──► v2.5 [Cassandra]
                                                                                                 │
v3.2 [Daphne] ◄── v3.1 [Diana] ◄── v3.0 [Danielle] ◄────────────────────────────────────────────┘
```

---

## 🏛️ ERA 0: Fondasi, Pembuktian Konsep & Resiliensi (Namespace A)

Fokus era ini adalah membangun stabilitas kontainer portable, persistensi memori jangka panjang, arsitektur MCP modular, serta pemisahan domain personal vs kedinasan.

### 🌸 Hyera 0.1 Agnes — *Proactive Briefing, Personal Assistant & Operational Baseline*
*Status: **Production Release (v0.1.0 on hyera.my.id)***

* **v0.1.0 (Production Release)**:
  - **Core Briefing Engine**: Schedule Trigger 07:30 WIB otomatis menarik telemetri pendapatan harian Bapenda via MCP SSE (`port 8082`), watchlist pasar (IHSG, saham bank, USD/IDR), diproses OpenAI GPT-4o dengan persona Hyera, dan dikirimkan ke Telegram.
  - **Production Infrastructure**: Docker compose dengan *relative bind mount* (`./n8n-data`), mapping port `5678`, timezone `Asia/Jakarta`, serta permanent tunnel domain `https://hyera.my.id`.
  - **⭐ Early-Adopted Features (via Template Personal Assistant & Tunnel)**:
    - *Window Buffer Memory*: Retensi konteks percakapan multi-turn berbasis Telegram User ID.
    - *Google Workspace Tools*: Google Calendar Tool (membaca agenda & menambahkan event) dan Google Tasks.
    - *Inbound Voice Notes*: Transkripsi otomatis pesan suara Telegram via Whisper AI ke teks untuk dieksekusi AI Agent.
    - *Dual-Workflow Safety*: Workflow `hyera_personal_assistant.json` aktif melayani chat, sementara `hyera_basic_chat.json` dinonaktifkan (*unpublish*) agar tidak terjadi konflik *webhook polling*.
* **v0.1.1**:
  - Konfigurasi otomatis Webhook / tunnel discovery dan monitoring endpoint `GET /healthz`.
* **v0.1.2**:
  - Dukungan multi-whitelist chat ID (akses khusus pimpinan dan ajudan/staf pribadi).
* **v0.1.3**:
  - Peningkatan format pesan Telegram: tipografi rapi, bullet points terstruktur, dan tata emoji minimalis.
* **v0.1.4 (Ops, Resilience & Evening Routine)**:
  - **Automated SQLite Backup**: Cron job harian mencadangkan `database.sqlite` di `./n8n-data` ke direktori backup terkompresi untuk melindungi kredensial OAuth2 Google dan workflow aktif.
  - **Token & Cost Guardrail**: Pembatasan `maxIterations` (5–8 iterasi) pada node AI Agent untuk mencegah loop tak terbatas yang menguras kuota API OpenAI.
  - **Evening Executive Wrap-Up (20:00 WIB)**: Cron terjadwal malam hari untuk merangkum agenda yang selesai hari ini, tugas yang tertunda, dan jadwal prioritas besok pagi.

---

### 💎 Hyera 0.2 Alya — *Persistent Memory, Modular MCP & Domain Routing*
*Fokus Utama: Mengganti memori in-memory yang rentan hilang dengan penyimpanan permanen, serta memisahkan domain data.*

* **v0.2.0**:
  - **Persistent Long-Term Memory (PostgreSQL / Redis)**: Menggantikan *in-memory Window Buffer* bawaan yang hilang setiap kali kontainer n8n di-recreate/restart, sehingga riwayat percakapan pimpinan tersimpan permanen.
  - **Context Isolation & Domain Routing**: Pemisahan `sessionKey` memori antara domain pribadi (*Google Calendar/Tasks/Personal Ventures*) dan domain kedinasan (*Bapenda/PAD*).
* **v0.2.1**:
  - **Modular MCP Integration (Layer 1)**: Pengelompokan tools ke dalam modular MCP (`mcp-workspace` vs `mcp-database`) agar agent utama tetap ringan dan akurasi *tool calling* tetap tinggi (>95%).
* **v0.2.2**:
  - **Live Interactive Database/MCP Query**: Pimpinan dapat bertanya langsung via chat (*"Berapa realisasi BPHTB minggu ini?"*), Hyera otomatis memanggil tool MCP Bapenda dan menjawab dengan angka presisi.
* **v0.2.3**:
  - *Week-over-Week Variance Calculation*: Analisis persentase perbandingan pendapatan minggu berjalan terhadap minggu sebelumnya.

---

### 📑 Hyera 0.3 Alana — *Document Intelligence & File Parsing (PDF/Excel Analysis)*
*Fokus Utama: Pemrosesan berkas keuangan dan laporan kedinasan.*

* **v0.3.0**:
  - **Telegram Document Ingestion**: Menerima berkas lampiran (PDF laporan realisasi, Excel rekap setoran, draft SKPD) langsung dari chat Telegram.
  - **Instant Executive Synthesis**: Ekstraksi tabel data otomatis, perangkuman 3 temuan kunci, dan deteksi selisih angka sebelum penandatanganan berkas.
* **v0.3.1**:
  - Optical Character Recognition (OCR) sederhana untuk membaca lampiran foto/scan dokumen fisik.
* **v0.3.2**:
  - Export balik ringkasan analisa ke file Excel berformat rapi langsung ke Telegram.
* **v0.3.3**:
  - *Data Masking Pipeline*: Penyamaran otomatis NIK/NPWPD dan data pribadi wajib pajak sebelum teks dikirim ke cloud LLM untuk sintesis.

---

### ⏳ Hyera 0.4 Astrid — *Executive Schedule Optimization & Proactive Meeting Briefing*
*Fokus Utama: Optimalisasi kalender eksekutif dan koordinasi rapat tingkat lanjut.*

* **v0.4.0**:
  - **Pre-Meeting Dossier (H-30 Menit)**: Otomatis mengirimkan briefing singkat 30 menit sebelum rapat (profil peserta, topik bahasan, dan berkas data pendukung).
  - **Schedule Conflict Resolution**: Deteksi dini jika terdapat agenda rapat dinas yang saling bertabrakan dengan usulan opsi pemindahan jadwal.
* **v0.4.1**:
  - Tombol aksi cepat Telegram (*Inline Buttons*) untuk disposisi rapat: `[ Hadir ]`, `[ Tunda ]`, `[ Delegasikan ke Kabid ]`.
* **v0.4.2**:
  - Auto-draft agenda rapat dan pengiriman undangan otomatis ke Google Calendar peserta.

---

### 🛡️ Hyera 0.5 Aurel — *Automated Formal Reports & Multi-Channel Dispatch*
*Fokus Utama: Pelaporan resmi lintas kanal dan audit trail.*

* **v0.5.0**:
  - **Official PDF Report Engine**: Otomatisasi pembuatan dokumen laporan resmi mingguan/bulanan berlogo instansi dalam format PDF siap cetak.
  - **Multi-Channel Broadcast**: Pengiriman tembusan laporan secara serentak ke Telegram, Email dinas (SMTP), dan channel Slack eksekutif.
* **v0.5.1**:
  - *Automated Infrastructure Health Alert*: Notifikasi otomatis ke admin jika terjadi gangguan pada kontainer, database, atau tunnel.
* **v0.5.2**:
  - *Unified Audit Trail*: Pencatatan log seluruh aksi delegasi dan persetujuan eksekutif ke dalam database internal.

---

## 🚀 ERA 1: Co-Pilot Mandiri, Observabilitas & Suara (Namespace B)

Era transformasi HYERA menjadi mitra eksekutif multimodal berbasis suara 2 arah, dasbor interaktif, serta pengawasan biaya token yang ketat.

### 🎙️ Hyera 1.0 Beatrice — *The Autonomous Co-Pilot (Outbound Voice & Telegram Mini App)*
* **v1.0.0**:
  - **Bidirectional Voice Intelligence (Outbound Audio)**: Melengkapi fitur *Whisper inbound* yang sudah ada sejak v0.1.0 dengan balasan suara audio (*Text-to-Speech*) wanita cerdas, hangat, dan berwibawa (*ElevenLabs / OpenAI Audio*).
  - **Telegram Mini App Dashboard**: Visualisasi grafik interaktif penerimaan PAD yang bisa dibuka langsung di dalam Telegram tanpa instalasi aplikasi luar.
* **v1.0.1**:
  - Optimasi latensi pemrosesan audio voice note menjadi di bawah 3 detik.

---

### 🎵 Hyera 1.1 Bianca — *Voice Tone & Expressive Speech Personalization*
* **v1.1.0**:
  - Pengaturan kecepatan intonasi suara (1x, 1.25x, 1.5x) sesuai preferensi pimpinan.
  - Transkrip teks otomatis menyertai setiap balasan voice note.
* **v1.1.1**:
  - Penyesuaian aksen natural bahasa Indonesia-Inggris bisnis (*Jaksel executive code-switching*).

---

### 🎛️ Hyera 1.2 Bella — *Interactive Inline Buttons & One-Click Action Approvals*
* **v1.2.0**:
  - Tombol interaktif dinamis pada setiap notifikasi (*Inline Keyboards*).
  - Sistem persetujuan satu klik (*One-Click Approvals*) untuk disposisi surat atau approval berkas staf.
* **v1.2.1**:
  - Verifikasi keamanan PIN/Password untuk tindakan eksekutif berisiko tinggi.

---

### 🏢 Hyera 1.3 Brenda — *Multi-Platform Hub (Telegram + Web Dashboard + Slack Sync)*
* **v1.3.0**:
  - Portal web eksekutif mandiri (*Executive Web Portal*) untuk pemantauan historis dari laptop.
  - Sinkronisasi dua arah antara Telegram dan Slack dinas.
* **v1.3.1**:
  - *Role-Based Access Control (RBAC)*: Pemisahan hak akses antara akun Pimpinan (akses penuh) dan Staf/Ajudan (akses jadwal saja).

---

### 📊 Hyera 1.4 Belvina — *Observability, Token Cost Tracker & Execution Guardrails*
*Fokus Utama: Pengawasan performa LLM, tracking biaya, dan pencegahan error.*

* **v1.4.0**:
  - **Token & Cost Dashboard**: Pelacakan biaya API OpenAI/Anthropic harian dan bulanan secara transparan.
  - **LLM Observability (Langfuse / OpenTelemetry)**: Pemantauan trace eksekusi setiap node, latensi model, dan identifikasi bottleneck alur n8n.
* **v1.4.1**:
  - *Circuit Breaker & Fallback Routing*: Otomatis mengalihkan ke model sekunder jika model utama mengalami lonjakan latensi atau *rate limit*.

---

### 📈 Hyera 1.5 Bridget — *Predictive Revenue Analytics & Early Warning System (EWS)*
*Fokus Utama: Proyeksi cerdas pendapatan dan peringatan dini.*

* **v1.5.0**:
  - **Predictive ML Projection**: Proyeksi probabilitas pencapaian target PAD akhir tahun berdasarkan tren historis dan musiman.
  - **Early Warning System (EWS)**: Notifikasi dini otomatis jika terjadi tren penurunan setoran pada sektor pajak utama.
* **v1.5.1**:
  - Simulasi dampak tren makro ekonomi lokal terhadap elastisitas penerimaan pajak hotel dan restoran.

---

## 👑 ERA 2: Pasukan Multi-Agent, Evaluasi & Kedaulatan AI (Namespace C)

Era di mana HYERA berevolusi menjadi *Chief of Staff* yang memimpin orkestrasi beberapa agen spesialis, dengan benchmark ketat dan kedaulatan data lokal 100%.

### 🧠 Hyera 2.0 Catrine — *The Multi-Agent Swarm Orchestrator*
* **v2.0.0**:
  - **Chief of Staff Architecture**: Hyera bertindak sebagai konduktor utama yang mendelegasikan tugas analisis ke sub-agen spesialis di belakang layar.
  - **Shared Agent Memory Pool**: Sinkronisasi konteks dan hasil temuan antar sub-agen secara real-time.
* **v2.0.1**:
  - Dynamic agent routing: Memilih sub-agen yang paling kompeten berdasarkan intent pertanyaan eksekutif.

---

### 🔍 Hyera 2.1 Celine — *Tax & Revenue Scout Agent*
* **v2.1.0**:
  - Sub-agen spesialis yang memantau database PAD 24/7.
  - Deteksi anomali kepatuhan wajib pajak dan peringatan dini potensi kebocoran pajak daerah.
* **v2.1.1**:
  - Pembuatan profil risiko (*Risk Profiling*) wajib pajak secara otomatis.

---

### 🌐 Hyera 2.2 Clara — *Macro Economy & Market Scout Agent*
* **v2.2.0**:
  - Sub-agen spesialis pemantau indikator makro: BI Rate, kurs Rupiah, inflasi regional, dan sentimen pasar modal.
  - Analisis korelasi kebijakan fiskal pusat terhadap potensi belanja daerah.
* **v2.2.1**:
  - Kurasi berita ekonomi terpenting harian yang disesuaikan dengan fokus instansi.

---

### 📋 Hyera 2.3 Chloe — *Executive Secretary & Task Delegation Agent*
* **v2.3.0**:
  - Sub-agen spesialis pengawasan tugas internal tim/staf.
  - Pembuatan notulensi rapat otomatis dari rekaman suara dan penugasan *Action Items* ke staf terkait.
* **v2.3.1**:
  - Pengingat otomatis (*Automated Follow-Up Nudge*) ke staf menjelang tenggat waktu tugas.

---

### 🧪 Hyera 2.4 Cordelia — *Evaluation Suite, Benchmark & Quality Gate*
*Fokus Utama: Validasi kualitas output AI sebelum transisi ke model lokal.*

* **v2.4.0**:
  - **Automated Agent Benchmark**: Pengujian akurasi *tool calling*, kepatuhan persona, dan deteksi halusinasi data angka keuangan.
  - **Pre-Flight Migration Gate**: Evaluasi performa model lokal vs model cloud untuk memastikan tidak ada penurunan akurasi sebelum cut-off.
* **v2.4.1**:
  - *Automated Regression Testing* untuk seluruh workflow n8n setelah update versi.

---

### 🔒 Hyera 2.5 Cassandra — *Air-Gapped Local Inference (100% Data Sovereignty)*
*Fokus Utama: Kedaulatan penuh data instansi dan wajib pajak.*

* **v2.5.0**:
  - **Local LLM Engine (Ollama / DeepSeek / Llama 3)**: Seluruh analisis data keuangan sensitif dan NIK/NPWPD wajib pajak diproses 100% di server Ubuntu on-premise tanpa menyentuh internet luar (*air-gapped*).
  - Sanitasi otomatis: Data pribadi wajib pajak disamarkan (*masked*) sebelum pemrosesan.
* **v2.5.1**:
  - Optimasi *inference speed* pada server dengan akselerasi GPU/vLLM.

---

## 🌐 ERA 3: Ekosistem Otonom Lintas Instansi (Namespace D)

Era ekosistem kecerdasan otonom enterprise tingkat tinggi yang mampu belajar mandiri dan beroperasi lintas organisasi.

### 🏛️ Hyera 3.0 Danielle — *The Enterprise Autonomous Ecosystem (Self-Evolving Intelligence)*
* **v3.0.0**:
  - Ekosistem AI yang mampu menyempurnakan alur kerja (*self-healing & self-optimizing workflows*) secara mandiri berdasarkan pola kerja harian pimpinan.

---

### 🔄 Hyera 3.1 Diana — *Cross-Agency Interoperability*
* **v3.1.0**:
  - Interoperabilitas data aman dengan sistem instansi lain (Bappeda, BPKAD, Dinas Perizinan, Perbankan RKUD).

---

### 🔮 Hyera 3.2 Daphne — *Automated Strategic Policy Simulator*
* **v3.2.0**:
  - Simulasi dampak kebijakan (*What-If Policy Simulation*): Memproyeksikan efek perubahan tarif perda pajak terhadap proyeksi PAD 1–3 tahun ke depan sebelum perda disahkan.

---

## 📋 Tabel Ringkasan Rilis (Quick Reference)

| Versi | Codename | Namespace | Status / Target | Fokus Utama (Goals) |
| :--- | :--- | :---: | :---: | :--- |
| **v0.1** | **Agnes** | **A** | **Production** | Morning Briefing, Personal Assistant (Calendar/Voice), hyera.my.id, Backup & Evening Routine |
| **v0.2** | **Alya** | **A** | Planned | Persistent Redis/Postgres Memory, Modular MCP & Personal vs Bapenda Domain Routing |
| **v0.3** | **Alana** | **A** | Planned | Document Intelligence (PDF/Excel), Table Extraction & Anomaly Discrepancy Check |
| **v0.4** | **Astrid** | **A** | Planned | Schedule Conflict Resolution, Pre-Meeting Dossier (H-30 min) & Action Delegation |
| **v0.5** | **Aurel** | **A** | Planned | Automated Official PDF Reports, Multi-Channel Broadcast & Unified Audit Trail |
| **v1.0** | **Beatrice**| **B** | Planned | The Autonomous Co-Pilot (Outbound Voice Notes TTS & Telegram Mini App BI) |
| **v1.1** | **Bianca** | **B** | Planned | Voice Tone & Speech Personalization (Speed 1x–1.5x & Bilingual Polish) |
| **v1.2** | **Bella** | **B** | Planned | Interactive Inline Buttons & One-Click Executive Approvals |
| **v1.3** | **Brenda** | **B** | Planned | Multi-Platform Hub (Telegram + Web Dashboard + Slack Sync) & RBAC |
| **v1.4** | **Belvina** | **B** | Planned | Observability, Token Cost Tracker & Execution Guardrails (Langfuse/OpenTelemetry) |
| **v1.5** | **Bridget** | **B** | Planned | Predictive Revenue Analytics & Early Warning Alert System (EWS) |
| **v2.0** | **Catrine** | **C** | Planned | The Multi-Agent Swarm Orchestrator (Chief of Staff Architecture) |
| **v2.1** | **Celine** | **C** | Planned | Tax & Revenue Scout Agent (24/7 PAD Audit & Leakage Detection) |
| **v2.2** | **Clara** | **C** | Planned | Macro Economy & Market Scout Agent (BI Rate, FX, Sentimen Pasar) |
| **v2.3** | **Chloe** | **C** | Planned | Executive Secretary Agent (Auto Notulensi Rapat & Follow-Up Staf) |
| **v2.4** | **Cordelia**| **C** | Planned | Evaluation Suite, Prompt Regression Testing & Agent Benchmark Suite |
| **v2.5** | **Cassandra**| **C** | Planned | Air-Gapped Local Inference Engine (100% On-Premise Data Sovereignty via Ollama) |
| **v3.0** | **Danielle**| **D** | Planned | The Enterprise Autonomous Ecosystem (Self-Healing & Continuous Learning) |
| **v3.1** | **Diana** | **D** | Planned | Cross-Agency Interoperability (Integrasi Lintas SKPD: BPKAD, Bappeda, Bank) |
| **v3.2** | **Daphne** | **D** | Planned | Automated Strategic Policy Simulator (What-If Policy Simulation) |
