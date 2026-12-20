# 💎 HYERA v0.2 Alya — Architectural Maturity & Proactive Intelligence
> **Implementation blueprint keluarga v0.2.x** (`docs/alya/alya.md`)  
> *Product identity: Personal Intelligent Assistant*  
> *Baseline pendahulu: v0.1.5 Agnes (personal workspace & finance tools, 13 tools monolitik)*

| Atribut | Keterangan |
| :--- | :--- |
| Status keluarga | **RELEASED** — keluarga Alya ditutup oleh `v0.2.5` (Production Reliability Gate & Alya Lock). Status, tag, dan tanggal per versi: [status.md](../status.md) |
| Acuan resmi | Arah produk: [docs/versioning.md](../versioning.md). Status rilis: [docs/status.md](../status.md). Fakta implementasi: export workflow aktual. Jika blueprint ini berbeda, kedua acuan tersebut yang berlaku. |
| Revisi | 30 November 2026: penutupan ALYA-025-10 dan rilis tag `v0.2.5` |

---

## 🎯 Visi & Batasan Strategis (Scope Boundary)

### Filosofi Nama: Alya (علیاء / Alia)
Nama **Alya** melambangkan *keluhuran, kejelasan struktur, dan ketajaman wawasan*. Jika era **Agnes** berfokus melengkapi alat kerja personal (Calendar, Tasks, Docs, Sheets, Voice), maka era **Alya** berfokus pada **kedewasaan arsitektur** dan langkah pertama menuju **asisten yang proaktif**:
1. **Memori Permanen**: tidak ada lagi amnesia saat kontainer di-reboot (PostgreSQL Chat Memory).
2. **Isolasi Konteks**: jalur personal terpisah dari jalur lain melalui session key per domain. Jalur eksperimen kedinasan kini berstatus *legacy* dan bukan target produk.
3. **Modular Tool Clustering**: supervisor mendelegasikan ke dua specialist (Workspace & Notes, Finance & Market) agar agent tidak kelebihan tool.
4. **Deterministic First, AI Second**: angka, tanggal, dan aturan bisnis dihitung kode; model bahasa memahami intent dan menarasikan.
5. **Proaktif, tidak mengganggu**: Hyera menyapa pada jam tertentu (Check-in, Weekly Review) dan balasan pengguna langsung ditindaklanjuti.

> [!NOTE]
> **Aturan anti-feature creep (historis, v0.2.0–v0.2.2):** selama memori, routing, dan clustering belum stabil, Alya dilarang menambah tool baru. Klasterisasi v0.2.2 murni memakai 13 tools Agnes. Aturan ini **gugur setelah v0.2.2 selesai**; v0.2.4 menambah tool WoW Analytics secara terencana. Sejak v0.2.5, disiplin scope mengikuti [versioning.md §2.3](../versioning.md#23-disiplin-scope).

---

## 🗺️ Peta Progresi Sub-Versi Alya (v0.2.0 — v0.2.5)

```
[v0.1.5 Agnes] ──► [v0.2.0 Alya] ──► [v0.2.1 Alya] ──► [v0.2.2 Alya] ──► [v0.2.3 Alya] ──► [v0.2.4 Alya] ──► [v0.2.5 Alya]
 (Monolitik 13 Tools) (Postgres Memory) (Hybrid Routing) (2 Sub-Clusters)    (Archived)    (WoW + Proaktif)  (Reliability Gate)
```

---

## 📋 Breakdown Rinci Micro-Goals per Sub-Versi

---

### 1. 🧱 Hyera v0.2.0 Alya — *The Foundation of Continuity: Persistent Memory Engine*

> **Status: ✅ VERIFIED (historis).** Kotak DoD di bawah adalah rencana awal dan tidak diaudit ulang satu per satu.  
> **Catatan implementasi:** session key efektif memiliki awalan literal `=` (contoh `=session:personal:<chatId>`). Format logis di bawah bukan alasan untuk menormalisasi key produksi; lihat [versioning.md §3.8](../roadmap/baseline-alya.md#38-session-key-compatibility--awalan-).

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

> **Status: ✅ VERIFIED (historis).** Implementasi aktual hanya memakai **routing deterministik** (keyword/regex di node `Domain Router`). Jalur cadangan LLM classifier di bawah tidak pernah terkonfirmasi ada. Domain `bapenda` kini berstatus *legacy experiment*; isolasi session tetap relevan.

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

> **Status: ✅ RELEASED (tag `v0.2.2`).** Export v0.2.2 berisi **9 tools** Workspace (bukan 7 seperti rencana) dan **6 tools** Finance. Target penurunan latensi 30–50% dan skema <900 token adalah sasaran desain, **bukan hasil benchmark**; pengukurannya dijadwalkan di ALYA-025-08.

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

> [!WARNING]
> **Status: 🗄️ ARCHIVED / RESERVED (keputusan 27 November 2026).**  
> Ditunda 25 November 2026 karena dokumentasi MCP BeStrong belum lengkap. Setelah itu, arah produk HYERA ditetapkan sebagai **asisten personal**, jadi integrasi sistem kedinasan bukan lagi milestone inti. Nomor `v0.2.3` tidak dipakai ulang dan tidak menjadi dependensi rilis mana pun. MCP untuk kebutuhan personal bisa dievaluasi lagi dengan nomor dan scope baru (lihat Angela v0.7 di [versioning.md](../versioning.md)). Isi di bawah ini disimpan sebagai catatan historis.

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

### 5. 📈 Hyera v0.2.4 Alya — *Expanded Financial & Proactive Intelligence*

> [!NOTE]
> **Status: ✅ VERIFIED, 11/11 skenario lulus (dinyatakan pemilik proyek, 27 November 2026).**  
> Bagian ini mendokumentasikan **implementasi aktual** di n8n. Rancangan awal tanggal 25 November (parameter `week_offset`, `delta_pct` numerik, Weekly Review Senin 07:00 yang memanggil sub-workflow WoW) **digantikan** oleh kontrak di bawah.

* **Latar Belakang Masalah:**  
  Angka cashflow mentah belum memberi kesimpulan mingguan, dan sub-agent Finance sebelumnya menghitung sendiri (rawan halusinasi angka). Selain itu Hyera masih pasif: progres task dan transaksi yang belum tercatat hanya muncul jika pengguna yang memulai.
* **Prinsip Desain — *Deterministic First, AI Second*:**  
  Hari kerja, task jatuh tempo, ada/tidaknya transaksi, dan semua angka WoW dihitung **kode** (node Code n8n). Model bahasa hanya menulis pesan dari angka yang sudah jadi. Data task dan kalender hanya dikirim ke model pada sesi yang memang membutuhkannya.

#### 5.1 Empat deliverable

| Deliverable | Workflow | Ringkasan |
| :--- | :--- | :--- |
| Cashflow WoW Analytics (on-demand) | `Hyera Tool - WoW Analytics` (3 node, tanpa LLM) | Tool ke-7 di Cluster Finance & Market. Dipanggil saat pengguna bertanya perbandingan mingguan. |
| Automated Weekly Review | `Hyera Weekly Review (v0.2.4 Alya)` (11 node) | Minggu 22:00 WIB (cron `0 22 * * 0`), plus manual trigger untuk uji. Kalkulasinya mandiri, tidak memanggil tool WoW. |
| Proactive Task Progress | Proactive Check-in | Menanyakan task jatuh tempo hari ini atau terlambat, **hanya di hari kerja**. |
| Financial Check-in | Proactive Check-in | Menanyakan arus kas **setiap hari** sambil menyebut transaksi yang sudah tercatat. |

#### 5.2 Kontrak `Hyera Tool - WoW Analytics`

```
When Executed by Another Workflow ─► Read Cashflow ─► Compute WoW
```

| `mode` | Rentang utama | Rentang pembanding |
| :--- | :--- | :--- |
| `minggu_ini` (default) | Senin minggu berjalan s.d. hari ini (WIB, inklusif) | Senin minggu lalu s.d. hari yang sama |
| `minggu_lalu` | Senin–Minggu minggu terakhir yang selesai | Senin–Minggu satu minggu sebelumnya |

* Output: `mode`, `periodeIni`, `periodePembanding`, `pengeluaran` dan `pemasukan` (masing-masing `ini` / `pembanding` / `perubahan`), `jumlahTransaksi`, `perKategoriPengeluaran`, `hariTanpaCatatan`, dan `catatan` (`ok` atau jumlah baris bertanggal tak terbaca).
* Nominal dikembalikan sebagai **string rupiah** (misal `"Rp100.000"`). Persentase dibulatkan ke bilangan bulat dan bertanda (`+25%`, `-20%`, `+0%`).
* Baseline nol dikembalikan sebagai **teks**, bukan `null`: `sama (keduanya 0)` atau `baru ada, periode pembanding 0`.
* Net cashflow, rata-rata harian, rincian per akun, dan `delta_pct` numerik **bukan** bagian output. Jangan meminta LLM mengarangnya.
* Contoh JSON sintetis lengkap: [versioning.md §3.6](../roadmap/baseline-alya.md#36-kontrak-aktual--hyera-tool---wow-analytics).

#### 5.3 Kontrak `Hyera Weekly Review (v0.2.4 Alya)`

```
Weekly Review Schedule / Run Manually ─► Get Next Week Events ─► Get Tasks ─► Read Cashflow
  ─► Build Weekly Review ─► Compose Weekly Review (LLM) ─► Send Telegram ─► Save to Chat Memory
```

* **Jadwal:** Minggu 22:00 WIB, karena pukul 19:00 pengeluaran biasanya belum lengkap. Minggu berjalan (Senin–Minggu) dibanding minggu sebelumnya, berdasarkan catatan sampai waktu eksekusi. Jika dijalankan manual di hari lain, rentangnya hari setara (seperti `minggu_ini`).
* **Isi pesan:** pengeluaran dan pemasukan vs minggu lalu, top 3 kategori, hingga 2 kategori naik dan 2 turun, hari tanpa catatan; task selesai, terlambat, dan jatuh tempo minggu depan; agenda minggu depan; satu saran fokus dan satu pertanyaan penutup. Teks biasa, maksimal ±16 baris.
* Label baseline nol: `sama (keduanya 0)` atau **`baru ada, minggu lalu 0`**. Label ini berbeda dari tool on-demand, dan perbedaan itu bagian dari kontrak yang berlaku. Jangan disamakan diam-diam.
* Node sumber (Calendar, Tasks, Sheets) memakai retry 3× dengan jeda 5 detik. Pesan baru disimpan ke memori percakapan **setelah** Telegram berhasil terkirim, sehingga balasan pengguna bisa langsung memperbarui task atau mencatat transaksi.

#### 5.4 Proactive Check-in

| Sesi (WIB) | Perilaku |
| :--- | :--- |
| 12:00 | Bila kemarin 0 transaksi: *"beneran kemarin ga ada uang keluar?"* |
| 17:00 & 20:00 | Progres task (hari kerja) dan arus kas |
| 22:30 | Penutup pencatatan. Bila besok hari kerja dan belum ada task, ingatkan membuat minimal satu |

* Balasan pengguna langsung dipakai untuk memperbarui task atau mencatat arus kas.
* Nol catatan **bukan bukti** pengguna tidak bertransaksi. Kegagalan membaca sumber tidak boleh dianggap nol transaksi.

#### 5.5 Peningkatan terkait

* Input lokasi, foto, dan stiker dibalas sopan (sebelumnya salah masuk jalur voice).
* Pesan Check-in dan Weekly Review masuk ke memori Postgres yang sama dengan chat reaktif.
* Fallback ke teks biasa bila format pesan Telegram gagal tampil.
* Workspace: reschedule dan reopen task. Task hanya ditandai selesai bila pengguna menyatakannya.
* Kolom `Akun` memakai daftar baku (`Umum` bila tidak disebut):
  * Expense: Cash, QRIS BJB, QRIS Jago, Bank Jago, Bank Saqu, Qris Bank Saqu, Gopay, Dana, Qris Dana, Qris Gopay.
  * Income: Bank BJB, Bank Jago, Bibit Reksadana, Bibit Saham, Crypto.
* Alert error ke Telegram (nama workflow, node, ringkasan error, tautan eksekusi) di Check-in, Personal Assistant, Morning Briefing, dan Weekly Review.
* Max iterations agent 10 (Supervisor, Workspace, Finance). Agent legacy Bapenda tetap 5.
* Peralihan rutinitas: Check-in aktif. Evening Wrap-Up dan Task Nudge **dinonaktifkan, tidak dihapus**. Morning Briefing tetap berjalan.
* Session key efektif memiliki awalan literal `=` (contoh `=session:personal:<chatId>`). Awalan ini **wajib dipertahankan** pada backup, restore, dan reply binding; lihat [versioning.md §3.8](../roadmap/baseline-alya.md#38-session-key-compatibility--awalan-).

#### 5.6 Definisi Selesai (DoD) — 11/11 PASS

- [x] Check-in 17:00 dan 20:00.
- [x] Reschedule Google Tasks.
- [x] Memori terhubung dengan pesan check-in.
- [x] Check-in 12:00 pada hari kerja, termasuk pertanyaan transaksi kemarin.
- [x] Check-in 22:30 dan reminder task besok.
- [x] Perilaku check-in pada akhir pekan.
- [x] Plain-text fallback Telegram.
- [x] Standardisasi akun transaksi, termasuk `Qris Gopay`.
- [x] Reopen task tanpa kesalahan status.
- [x] Cashflow WoW Analytics.
- [x] Automated Weekly Review.

**Belum teramati live (bukan kegagalan acceptance):** Weekly Review terjadwal pertama (Minggu, 29 November 2026 22:00 WIB) dan tool WoW lewat percakapan Telegram. Perbandingan WoW baru bermakna setelah ada satu minggu penuh data; sheet baru berisi data sejak 21 November 2026.

#### 5.7 Technical debt yang dicatat

* Parser dan logika WoW **diduplikasi** di tool WoW dan Weekly Review. Ini perlu regression parity di v0.2.5 (ALYA-025-05/10). Jangan refactor hanya demi menyamakan nama field.
* Kedua export berflag `availableInMCP: true`. Audit flag ini sebelum membuka gateway apa pun; flag tersebut bukan bukti akses eksternal sudah aman.
* Validasi enum `mode`, validasi nominal/tanggal yang lebih ketat, dan audit limit/pagination Tasks (limit 100) adalah kandidat hardening.

* **🚫 Anti-Scope v0.2.4 (tetap berlaku):** WoW portofolio, WoW kedinasan, proyeksi ML, dan migrasi `parse_mode` ke HTML.

---

### 6. 🏆 Hyera v0.2.5 Alya — *Production Reliability Gate & Alya Lock*

> **Status: RELEASED** ([status](../status.md)). Spesifikasi lengkap (tujuan, acceptance criteria, rancangan state, DoD) ada di [versioning.md §6.2](../roadmap/era-0.md#v025--production-reliability-gate--alya-lock-released). Ringkasan di bawah hanya peta kerja.

Hardening tanpa mengubah ruang lingkup bisnis v0.2.4, tetap di n8n UI editor (Code, IF, dan Postgres node) tanpa migrasi framework.

| ID | Micro-goal | Prioritas |
| :--- | :--- | :---: |
| ALYA-025-01 | Baseline freeze & inventory (export, status aktif, tool, prompt, model, timezone) · ✅ [hasil inventory](v0.2.5-baseline-inventory.md) | P0 |
| ALYA-025-02 | Idempotent writes: replay/retry tidak membuat transaksi/task/email ganda · ✅ live dan teruji pemilik, Log Cashflow + Create Task + intake dedup ([rancangan & bukti](v0.2.5-design-025-02-03.md#9-status-implementasi)) | P0 |
| ALYA-025-03 | Check-in reply binding (task ID + Telegram message ID + chat/thread + session key ber-`=`) · ✅ live dan teruji pemilik 27 Nov (reply ke Check-in → task yang tepat lewat id) ([rancangan & bukti](v0.2.5-design-025-02-03.md#97-uji-live-pertama-dan-perbaikan-session-key-27-november-2026)) | P0 |
| ALYA-025-04 | Basic action policy (konfirmasi untuk aksi eksternal/berisiko) · ✅ selesai & lulus regression (Update Task Status ber-guard, kosakata adaptif, konfirmasi 3+ task, Create Calendar Event tervalidasi, aturan konten tidak tepercaya, Gmail API aktif, F18/C6 diperbaiki 30 Nov di PA `cdde431f` `exec 748–750`, L2/L3/L6 lulus harness `exec 727/744`) ([rancangan & bukti](v0.2.5-design-025-04.md#9-status-implementasi)) | P0 |
| ALYA-025-05 | Data failure semantics: error sumber ≠ nol data; parity kedua jalur WoW · ✅ **VERIFIED 30 Nov** (L-d: Weekly Review 29 Nov 22.00 terkirim normal, 19 task selesai sesuai chat); disetujui 28 Nov; langkah 0–6 live dan lulus uji otomatis (status sumber ok/partial/empty_source/error di WoW, Weekly Review, Check-in; parity 5/5; tidak ada nol dari error, termasuk nudge task besok; List Tasks menggantikan Get many tasks, 21/21 task, E2E 5/5; Cashflow Query menghitung total dengan kode, paritas dengan WoW, E2E 4/4; aturan F11 di Supervisor 5/5 tanpa aksi tulis; 127 uji lokal); uji live pemilik 28 Nov: Cashflow Query (L-b) dan F11 (L-c) ✅; List Tasks lewat Telegram terpanggil; F15 ("selesai minggu ini" dihitung dari tenggat) ditemukan dan diperbaiki (filter tanggal selesai, E2E 4/4, dikonfirmasi pemilik lewat Telegram: 19); F14 (P3) tetap backlog ([rancangan & bukti](v0.2.5-design-025-05.md#99-l-d-dan-status-verified-2930-nov-2026)) | P0 |
| ALYA-025-06 | Telegram safe formatter (evaluasi HTML ter-escape, fallback teks dipertahankan) · ✅ semua langkah live & teruji 30 Nov (PA & Morning Briefing HTML ter-escape 49/49, fallback berurutan; F16 & F17 diperbaiki; Morning Briefing `1bc20831` fix `temperature` sukses `exec 754`; Check-in/Weekly Review live 30 Nov; F10 lulus harness `exec 727/744`) ([rancangan & bukti](v0.2.5-design-025-06.md#9-status-implementasi)) | P1 |
| ALYA-025-07 | Error handling & recovery (alert tanpa secret, rate limit, correlation ID) · ✅ semua langkah live & teruji 30 Nov (Error Alert v2, redaksi 42/42, retry, `errorWorkflow` E1 di 4 workflow, rate limiter E3 `hyera_alert_log` 30 menit fail-open, alert degraded E4 di PA/Check-in/Weekly Review, menangkap error live `exec 751`) ([rancangan & bukti](v0.2.5-design-025-07.md#9-status-implementasi)) | P1 |
| ALYA-025-08 | Token, latency & agent-loop audit (p50/p95) · ✅ audit read-only selesai & diterima 29 Nov (PA p50 19,1 dtk / p95 36,4 dtk; Workspace p50 7,0 dtk; Finance p50 8,9 dtk; 4+ LLM calls & ~10k–13k token/turn pada single-cluster; F8 terkonfirmasi di 5 workflow, **ditutup 30 Nov** oleh Jalur B (semua node LLM membaca `OPENAI_MODEL`, terverifikasi `gpt-6-luna`); `maxIterations: 10`, usulan aman `7–8` Supervisor / `6` Cluster, pemangkasan prompt ditunda pasca-025-10) ([rancangan & hasil audit](v0.2.5-design-025-08.md)) | P1 |
| ALYA-025-09 | Backup & restore drill (termasuk `hyera_chat_histories` byte-for-byte) · ✅ **VERIFIED** 29 Nov (SQLite + Supabase `pg_dump` + `.env`/`docker-compose.yml` terenkripsi OpenSSL + `SHA256SUMS`; restore drill B3–B4 lulus: 58 workflow, 418 baris Postgres / 417 ber-`=`, RTO n8n 89s + Postgres 39s, RPO 24j; F5 pin `2.48.7`, F7 `127.0.0.1:5678` + `N8N_SECURE_COOKIE=true`) ([rancangan & bukti](v0.2.5-design-025-09.md#7-status-implementasi)) | P0 |
| ALYA-025-10 | Regression (11 baseline + ≥30 skenario), dokumentasi & tag `v0.2.5` · ✅ **Selesai 30 Nov** (0 blocker P0/P1, tag `v0.2.5`) ([laporan gate](v0.2.5-regression-025-10.md)) | P0 |

* **🚫 Anti-Scope:** Drive, OCR, long-term semantic memory, CLI, life telemetry, predictive ML, migrasi runtime, atau integrasi Hermes ke production. Membuka kembali MCP kedinasan juga bukan syarat menutup Alya.

---

## 📌 Checklist Disiplin Pengembang (Keep on Track!)

| Sub-Versi | Fokus Inti | Status | Aturan Anti-Offtrack |
| :--- | :--- | :---: | :--- |
| **v0.2.0** | Persistent Postgres Memory | **VERIFIED** ([status](../status.md)) | **Hanya sentuh lapisan memori (Postgres Chat Memory).** Gunakan format `sessionKey` thread-safe. |
| **v0.2.1** | Hybrid Domain Routing & Isolation | **VERIFIED** ([status](../status.md)) | **Letakkan Router POST-WHISPER.** Pakai Deterministic Regex switch! |
| **v0.2.2** | 2-Cluster Tool Modularization | **RELEASED** ([status](../status.md)) | **Pecah jadi 2 Sub-Workflow (Workspace & Finance).** Dilarang tambah tool baru! |
| **v0.2.3** | Live MCP Query (eksperimen kedinasan) | **ARCHIVED** ([status](../status.md)) | **Nomor tidak dipakai ulang.** Bukan dependensi rilis mana pun. |
| **v0.2.4** | Expanded Financial & Proactive Intelligence | **VERIFIED** 11/11 ([status](../status.md)) | **Hitung di node Code, bukan LLM.** Pertahankan label baseline nol dan awalan `=` session key. |
| **v0.2.5** | Production Reliability Gate & Alya Lock | **RELEASED** ([status](../status.md)) | **Hardening, bukan fitur baru.** Semua P0 lulus, restore drill terbukti, baru tag `v0.2.5`. |
