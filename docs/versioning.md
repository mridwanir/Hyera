# 👑 HYERA (하이라) — Architecture & Versioning Specification
> **Hybrid Executive & Routine Assistant**  
> *Sistem Tata Kelola Penamaan Versi (Namespace & Semantic Versioning Roadmap)*

---

## 📐 Aturan & Filosofi Penamaan (Namespace Rules)

Penamaan rilis HYERA mengikuti aturan semantik terstruktur yang bersih:
1. **Angka Kepala Versi (Major Version)** menentukan **Huruf Awal Namespace**:
   - **Kepala `0.` (v0.x)** $\rightarrow$ **Namespace A** *(Era Fondasi & Pembuktian Konsep)*
   - **Kepala `1.` (v1.x)** $\rightarrow$ **Namespace B** *(Era Co-Pilot Mandiri & Interaksi Suara)*
   - **Kepala `2.` (v2.x)** $\rightarrow$ **Namespace C** *(Era Pasukan Multi-Agent & Kedaulatan AI)*
   - **Kepala `3.` (v3.x)** $\rightarrow$ **Namespace D** *(Era Ekosistem Otonom Lintas Instansi)*
2. **Karakter Nama (Chic & Wise)**:
   - Terinspirasi dari nama-nama wanita yang elegan, cerdas, dan hangat, selaras dengan filosofi kata Korea:
     - **Hye (혜)**: Kebijaksanaan, kejelian analisis (*wisdom & discernment*).
     - **Ra (라)**: Kehangatan, pesona personal (*elegance & approachable touch*).
3. **Format Standar Rilis**:
   ```text
   Hyera [Major].[Minor] [Codename] — [Feature Goals]
   ```

---

## 🗺️ Master Roadmap & Breakdown Sub-Versi

```
v0.1 [Agnes] ──► v0.2 [Alya] ──► v0.3 [Alana] ──► v0.4 [Astrid] ──► v0.5 [Aurel]
                                                                        │
v2.0 [Catrine] ◄── v1.5 [Bridget] ◄── v1.3 [Brenda] ◄── v1.0 [Beatrice] ◄─┘
      │
v3.0 [Danielle]
```

---

## 🏛️ ERA 0: Fondasi & Pembuktian Konsep (Namespace A)

Fokus era ini adalah membangun kestabilan infrastruktur kontainer portable, konektivitas database/MCP dinas, dan integrasi persona eksekutif awal.

### 🌸 Hyera 0.1 Agnes — *Proactive Morning Briefing & Basic Conversational Chat*
*Status: **Active / Implemented***
* **v0.1.0**:
  - Pemicu cron terjadwal 07:30 WIB harian untuk eksekusi pagi otomatis.
  - Integrasi telemetri pendapatan harian Bapenda via MCP SSE (`port 8082`) dengan *fallback benchmark baseline*.
  - Integrasi model OpenAI (GPT-4o) dengan persona Hyera (*smart, chic, natural bilingual code-switching*).
  - Outbound dispatch ringkasan pagi ke Telegram pimpinan.
  - Inbound conversational chat Telegram dengan penyaring keamanan `TELEGRAM_CHAT_ID`.
  - Infrastruktur Docker *relative bind mount* (`./n8n-data`) zero-downtime untuk migrasi Ubuntu Server 24.04.
* **v0.1.1**:
  - Konfigurasi otomatis Webhook / tunnel discovery dan monitoring endpoint `GET /healthz`.
* **v0.1.2**:
  - Dukungan multi-whitelist chat ID (akses khusus pimpinan dan ajudan/staf pribadi).
* **v0.1.3**:
  - Peningkatan format pesan Telegram: tipografi rapi, bullet points terstruktur, dan tata emoji minimalis.

---

### 💎 Hyera 0.2 Alya — *Conversational Memory & Interactive Database/MCP Query*
* **v0.2.0**:
  - **Conversational Memory Buffer**: Penyimpanan konteks obrolan (10–15 pertukaran pesan terakhir) menggunakan memory state n8n/SQLite sehingga Hyera tidak amnesia saat diskusi berlanjut.
  - **Interactive Natural Query**: Pimpinan dapat bertanya data spesifik via chat (misal: *"Berapa realisasi BPHTB minggu ini?"*), Hyera otomatis memicu tool query MCP dan menjawab secara presisi.
* **v0.2.1**:
  - *Resilient Graceful Fallback*: Penanganan pintar jika server MCP lokal sedang restart tanpa memutus alur chat user.
* **v0.2.2**:
  - *Week-over-Week Variance Calculation*: Analisis persentase perbandingan pendapatan minggu berjalan terhadap minggu sebelumnya.

---

### 📑 Hyera 0.3 Alana — *Document Intelligence & File Parsing (PDF/Excel Analysis)*
* **v0.3.0**:
  - **Telegram Document Ingestion**: Kemampuan menerima dokumen lampiran (file PDF dan spreadsheet Excel laporan keuangan/pajak) langsung di chat.
  - **Instant Executive Synthesis**: Ekstraksi tabel data otomatis, perangkuman 3 temuan kunci, dan deteksi selisih angka sebelum penandatanganan berkas.
* **v0.3.1**:
  - Optical Character Recognition (OCR) sederhana untuk membaca lampiran foto/scan dokumen.
* **v0.3.2**:
  - Export balik ringkasan analisa ke file Excel berformat rapi langsung ke Telegram.

---

### ⏳ Hyera 0.4 Astrid — *Executive Calendar Sync & Pre-Meeting Briefing*
* **v0.4.0**:
  - **Calendar Sync (Google Calendar / Outlook 365)**: Sinkronisasi agenda dinas dan pertemuan pimpinan.
  - **Pre-Meeting Dossier (H-30 Menit)**: Otomatis mengirimkan briefing singkat 30 menit sebelum rapat (profil peserta rapat, poin bahasan, dan data pendukung).
  - **Evening Executive Wrap-Up (20:00 WIB)**: Rangkuman penutup hari berisi tugas yang tuntas, follow-up yang tertunda, dan prioritas esok pagi.
* **v0.4.1**:
  - *Schedule Conflict Detector*: Peringatan dini instan jika terdapat agenda atau jadwal dinas yang saling bertabrakan.
* **v0.4.2**:
  - Tombol aksi cepat Telegram (*Inline Buttons*) untuk konfirmasi kehadiran: `[ Hadir ]`, `[ Tunda ]`, `[ Delegasikan ]`.

---

### 🛡️ Hyera 0.5 Aurel — *Automated Official PDF Reports & Multi-Channel Dispatch*
* **v0.5.0**:
  - **Official PDF Report Engine**: Otomatisasi pembuatan dokumen laporan resmi berlogo instansi dalam format PDF siap cetak.
  - **Multi-Channel Broadcast**: Pengiriman tembusan laporan secara serentak ke Telegram, Email dinas (SMTP), dan channel Slack eksekutif.
* **v0.5.1**:
  - *Automated Infrastructure Health Alert*: Notifikasi otomatis ke admin jika terjadi gangguan pada kontainer atau database.
* **v0.5.2**:
  - Backup otomatis berkala untuk database n8n (`database.sqlite`) ke storage cadangan.

---

## 🚀 ERA 1: Co-Pilot Mandiri & Interaksi Suara (Namespace B)

Era transformasi HYERA dari asisten berbasis teks menjadi mitra eksekutif multimodal berbasis suara dan dashboard interaktif.

### 🎙️ Hyera 1.0 Beatrice — *The Autonomous Co-Pilot (Bidirectional Voice Notes & Mini App)*
* **v1.0.0**:
  - **Bidirectional Voice Notes**:
    - Penerimaan voice note Telegram saat pimpinan sedang bermobilitas/menyetir (transkripsi via Whisper AI).
    - Balasan berbasis voice note suara audio (*Text-to-Speech*) wanita cerdas, hangat, dan berwibawa (*ElevenLabs / OpenAI Audio*).
  - **Telegram Mini App Dashboard**: Visualisasi grafik interaktif penerimaan PAD yang bisa dibuka langsung di dalam Telegram tanpa instalasi aplikasi luar.
* **v1.0.1**:
  - Peningkatan latensi pemrosesan audio voice note menjadi di bawah 3 detik.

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
  - Log audit trail pencatatan setiap tombol persetujuan yang diklik pimpinan.

---

### 🏢 Hyera 1.3 Brenda — *Multi-Platform Hub (Telegram + Web Dashboard + Slack Sync)*
* **v1.3.0**:
  - Portal web eksekutif mandiri (*Executive Web Portal*) untuk pemantauan historis dari laptop.
  - Sinkronisasi dua arah antara Telegram dan Slack dinas.
* **v1.3.1**:
  - *Role-Based Access Control (RBAC)*: Pemisahan hak akses antara akun Pimpinan (akses penuh) dan Staf/Ajudan (akses jadwal saja).

---

### 📈 Hyera 1.5 Bridget — *Predictive Revenue Analytics & Early Warning System (EWS)*
* **v1.5.0**:
  - **Predictive ML Projection**: Proyeksi probabilitas pencapaian target PAD akhir tahun berdasarkan tren historis dan musiman.
  - **Early Warning System (EWS)**: Notifikasi dini otomatis jika terjadi tren penurunan setoran pada sektor pajak utama.
* **v1.5.1**:
  - Simulasi dampak tren makro ekonomi lokal terhadap elastisitas penerimaan pajak hotel dan restoran.

---

## 👑 ERA 2: Pasukan Multi-Agent & Kedaulatan AI Lokal (Namespace C)

Era di mana HYERA berevolusi menjadi *Chief of Staff* yang memimpin orkestrasi beberapa agen kecerdasan buatan spesialis secara otonom.

### 🧠 Hyera 2.0 Catrine — *The Multi-Agent Swarm & Local Sovereign AI Engine*
* **v2.0.0**:
  - **Chief of Staff Orchestrator**: Hyera bertindak sebagai konduktor utama yang mendelegasikan tugas analisis ke sub-agen spesialis di belakang layar.
  - **Hybrid Inference Architecture**: Pembagian tugas cerdas antara cloud LLM untuk obrolan umum dan model AI lokal untuk data sensitif.
* **v2.0.1**:
  - Manajemen *Shared Agent State* untuk konsistensi memori antar sub-agen.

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

### 🔒 Hyera 2.5 Cassandra — *Air-Gapped Local Inference (100% Data Sovereignty)*
* **v2.5.0**:
  - **Local LLM Engine (Ollama / DeepSeek / Llama 3)**: Seluruh analisis data keuangan sensitif dan NIK/NPWPD wajib pajak diproses 100% di server Ubuntu on-premise tanpa menyentuh internet.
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

| Versi | Codename | Namespace | Fokus Utama (Goals) |
| :--- | :--- | :---: | :--- |
| **v0.1** | **Agnes** | **A** | Proactive Morning Briefing & Basic Conversational Chat |
| **v0.2** | **Alya** | **A** | Conversational Memory & Interactive Database/MCP Query |
| **v0.3** | **Alana** | **A** | Document Intelligence & File Parsing (PDF/Excel) |
| **v0.4** | **Astrid** | **A** | Executive Calendar Sync & Pre-Meeting Briefing |
| **v0.5** | **Aurel** | **A** | Automated Official PDF Reports & Multi-Channel Dispatch |
| **v1.0** | **Beatrice**| **B** | The Autonomous Co-Pilot (Voice Notes & Mini App) |
| **v1.1** | **Bianca** | **B** | Voice Tone & Speech Personalization |
| **v1.2** | **Bella** | **B** | Interactive Inline Buttons & One-Click Approvals |
| **v1.3** | **Brenda** | **B** | Multi-Platform Hub (Telegram + Web Dashboard + Slack) |
| **v1.5** | **Bridget** | **B** | Predictive Revenue Analytics & Early Warning System |
| **v2.0** | **Catrine** | **C** | The Multi-Agent Swarm & Local Sovereign AI Engine |
| **v2.1** | **Celine** | **C** | Tax & Revenue Scout Agent |
| **v2.2** | **Clara** | **C** | Macro Economy & Market Scout Agent |
| **v2.3** | **Chloe** | **C** | Executive Secretary & Task Follow-Up Agent |
| **v2.5** | **Cassandra**| **C** | Air-Gapped Local Inference (100% Data Sovereignty) |
| **v3.0** | **Danielle**| **D** | The Enterprise Autonomous Ecosystem |
| **v3.1** | **Diana** | **D** | Cross-Agency Interoperability (Integrasi Lintas SKPD) |
| **v3.2** | **Daphne** | **D** | Automated Strategic Policy Simulator |
