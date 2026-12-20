# 👑 HYERA Roadmap — Era 0 — Namespace A (v0.1–v0.7)

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 6. Era 0 — Namespace A

**Reliable Personal Intelligence** — target: asisten personal yang stabil, memahami sumber data, membantu mencapai tujuan, dan menyediakan insight keuangan yang dapat diverifikasi. n8n tetap menjadi platform utama. Setiap keluarga versi ditutup dengan acceptance test dan regression terhadap rutinitas sebelumnya.

### 6.1 🌸 v0.1 Agnes — Personal Assistant Foundation

**Status:** HISTORICAL. Baseline pendahulu Alya: v0.1.5.

| Sub-versi | Fokus historis |
| :--- | :--- |
| v0.1.0 | Telegram conversational chat, whitelist, Morning Briefing 07:30 WIB, persona HYERA, deployment Docker/n8n portable; pernah mencakup eksperimen MCP. |
| v0.1.1 | Webhook/tunnel discovery dan monitoring `GET /healthz` (tercatat di roadmap awal; status detail implementasi tidak diaudit). |
| v0.1.2 | Perluasan mekanisme whitelist (tercatat di roadmap awal). |
| v0.1.3 | Perbaikan format pesan Telegram (tercatat di roadmap awal). |
| v0.1.4 | Milestone historis release workflow; catatan teknis diarsipkan, bukan backlog fitur. Rincian perubahan belum tersedia. |
| v0.1.5 | Baseline personal workspace dan finance tools, voice transcription, sebelum migrasi memori dan klasterisasi Alya. |

**Outcome historis:** fondasi integrasi aplikasi personal tersedia. Riwayat Git tetap menjadi rujukan persis perubahan per tag; tabel ini tidak merekonstruksi detail yang belum terdokumentasi.

### 6.2 💎 v0.2 Alya — Architectural Maturity & Proactive Intelligence

**Status:** v0.2.4 VERIFIED; v0.2.5 RELEASED 30 November 2026. Alya locked. Detail evidence §3.9.

#### v0.2.0 — Persistent Memory Engine [VERIFIED / historical]

- Migrasi dari memory buffer in-memory ke PostgreSQL; tabel `hyera_chat_histories`, context window 12 pesan.
- Standardisasi namespace logis `session:{domain}:{chatId}[:{threadId}]` untuk pemisahan riwayat; implementasi aktual memiliki awalan `=` sesuai bagian 3.8.
- **Outcome:** percakapan bertahan melewati restart; tidak mengklaim seluruh riwayat selalu tersedia sebagai konteks model.

#### v0.2.1 — Domain Routing & Context Isolation [VERIFIED / historical]

- Router setelah transkripsi voice dan penyatuan input teks.
- Routing deterministik berdasarkan keyword/regex pada export v0.2.2; fallback LLM di blueprint lama tidak terkonfirmasi.
- **Outcome:** jalur personal terpisah dari eksperimen lain. Isolasi session tetap relevan meski eksperimen dipensiunkan.

#### v0.2.2 — Modular Tool Clustering [RELEASED / historical]

- Pemisahan Workspace & Notes dan Finance & Market sebagai specialist sub-workflow.
- Personal Supervisor mendelegasikan instruksi yang lengkap, termasuk parameter periode dan konteks permintaan.
- **Outcome:** supervisor–specialist architecture tersedia, tag v0.2.2 tercatat pada blueprint. Target lama penurunan token/latensi adalah sasaran desain, bukan hasil benchmark yang sudah dipastikan.

#### v0.2.3 — Legacy Live MCP Experiment [ARCHIVED / RESERVED]

- Sebelumnya direncanakan untuk menguji integrasi MCP dengan sistem kedinasan; ditunda 25 November 2026.
- Berdasarkan keputusan product scope terbaru, tidak lagi menjadi milestone inti. Nomor v0.2.3 tidak digunakan kembali.
- Tidak ada dependensi ke rilis Alya atau era berikutnya. MCP dapat dievaluasi kembali untuk kebutuhan personal dengan nomor baru dan scope terpisah.

#### v0.2.4 — Expanded Financial & Proactive Intelligence [VERIFIED]

Scope final mencakup empat deliverables yang telah lulus checklist: Cashflow WoW Analytics, Weekly Review, Proactive Task Progress, Financial Check-in.

Peningkatan terkait: reschedule/reopen task, penyatuan konteks pesan terjadwal dengan memori, validasi input unsupported, normalisasi akun, fallback Telegram, error alert, dan konsolidasi rutinitas. Max iterations personal 10, legacy agent 5.

**DoD:** 11/11 acceptance test PASS (lihat bagian 3.5). Jangan mengubah status menjadi pending hanya karena dokumentasi lama belum diperbarui.

<a id="v025--production-reliability-gate--alya-lock-next"></a>

#### v0.2.5 — Production Reliability Gate & Alya Lock [RELEASED]

**Status aktual:** seluruh 10 micro-goals selesai, tag v0.2.5 dan 0 blocker P0/P1 menurut `alya.md`. Tabel dan rancangan di bawah dipertahankan sebagai spesifikasi historis (bukan daftar pekerjaan NEXT); lihat §3.9 untuk hasil.

**Tujuan:** hardening tanpa mengubah ruang lingkup bisnis v0.2.4. Gunakan n8n UI editor, Code/IF/Postgres nodes, konfigurasi credential, dan fixture QA; tidak perlu migrasi ke agent framework baru.

| ID | Micro-goal | Prioritas | Acceptance criteria |
| :--- | :--- | :---: | :--- |
| ALYA-025-01 | Baseline freeze & inventory | P0 | Export workflow terbaru, status active/inactive, node/tool inventory, prompt, model, max iterations, dan timezone didokumentasikan. Export disanitasi; snapshot disimpan sebelum perubahan. |
| ALYA-025-02 | Idempotent writes | P0 | Replay update Telegram atau retry setelah write tidak membuat transaksi/task/email kedua. Status write yang ambigu direkonsiliasi sebelum retry. |
| ALYA-025-03 | Check-in reply binding | P0 | Referensi task menggunakan task ID + Telegram message ID + chat/thread + session key efektif (termasuk awalan `=`). Uji balasan ke Check-in dan Weekly Review setelah window terlewati, ambigu, atau beda sesi; tidak ada salah update. |
| ALYA-025-04 | Basic action policy | P0 | Read/write tervalidasi; pengiriman eksternal atau perubahan berisiko memerlukan konfirmasi yang tepat; tidak ada auto-complete tanpa instruksi. |
| ALYA-025-05 | Data failure semantics | P0 | API error, data tidak lengkap, dan nol data dibedakan. Uji kedua jalur WoW dengan dua mode/periode, label baseline nol masing-masing, parser tanggal/nominal dan cakupan Tasks; tidak ada laporan nol akibat error sumber. |
| ALYA-025-06 | Telegram safe formatter | P1 | Evaluasi migrasi ke HTML ter-escape/allowlisted; pertahankan plain-text fallback, split pesan panjang, dan jangan ulang write karena kegagalan rendering. |
| ALYA-025-07 | Error handling & recovery | P1 | Audit alert existing, perluas sesuai workflow kritis; alert tidak berisi secret, dibatasi frekuensinya, menyediakan correlation ID dan status. |
| ALYA-025-08 | Token, latency & agent-loop audit | P1 | Ukur p50/p95 latency, model/tool calls, biaya token, loop termination; max iterations 10 bukan target penggunaan. |
| ALYA-025-09 | Backup & restore drill | P0 | Backup konfigurasi, workflow, database n8n sesuai backend aktual, PostgreSQL memory (session key persis termasuk `=`), dan encryption key secara aman; restore di nonproduction membuktikan lookup reactive, Check-in dan Weekly Review tetap nyambung. |
| ALYA-025-10 | Regression, documentation & tag | P0 | Jalankan 11 baseline test + minimal 30 skenario regression terdefinisi; tidak ada P0/P1 blocker; perbarui dokumentasi dan tag final setelah acceptance. |

**Rancangan state minimal (proposal, bukan skema existing):**

```text
hyera_checkin_state
  checkin_id, chat_id, thread_id, telegram_message_id,
  effective_session_key, session_type, task_references,
  created_at, expires_at, status

hyera_action_log
  action_id, idempotency_key, source_message_id, action_type,
  target_reference, payload_hash, status, result_reference,
  created_at, updated_at
```

Idempotency key dibentuk dari identitas event/action yang stabil, bukan hanya nominal dan deskripsi transaksi. Gunakan unique constraint dan state transisi. Untuk write lintas PostgreSQL dan Google Sheets, jangan mengklaim exactly-once hanya karena memiliki unique key lokal; gunakan external transaction reference atau mekanisme rekonsiliasi ketika hasil write tidak diketahui. Dua transaksi identik yang memang diminta terpisah harus tetap dapat dicatat.

**Legacy handling:** inventarisasi jalur eksperimen kedinasan dan isolasi dari default personal; opsional nonaktifkan setelah memastikan tidak merusak routing/memory. Jangan menghapus data historis tanpa persetujuan. Tidak perlu memperbaiki prompt legacy atau membuka kembali MCP untuk menutup Alya.

**DoD:** semua P0 lulus, P1 diselesaikan atau dicatat sebagai non-blocking dengan alasan, backup-restore terbukti, regression lulus, dokumentasi dan tag selaras. Plain-text fallback yang sudah berjalan adalah baseline; HTML bukan alasan untuk menunda release jika desain alternatif terbukti lebih aman dan keputusan dicatat.

**Anti-scope:** Drive, OCR, long-term semantic memory, CLI, life telemetry, predictive ML, migrasi runtime penuh atau integrasi Hermes ke production. Discovery Hermes boleh dimulai setelah Alya lock; tidak menjadi blocker v0.2.5.

---

### 6.3 📚 v0.3 Alana — Knowledge & Document Intelligence

**Status:** IN PROGRESS (keluarga) — **`v0.3.0` ✅ RELEASED 3 Desember 2026 (tag `v0.3.0`)**: gate `G0`–`G5` lulus, `0` P0/P1. **`v0.3.1` ✅ RELEASED 3 Desember 2026 (tag `v0.3.1`)**: `BL-FIN-01`, `BL-FIN-02`, dan `F-ALANA-06` Finance selesai; `F-ALANA-06b` (4 write tool non-Finance) dan `F-ALANA-11`–`16` di backlog ([rancangan & bukti v0.3.1](../alana/v0.3.1-design.md)). **`v0.3.2` ✅ RELEASED 4 Desember 2026 (tag `v0.3.2`)**: uji Telegram 8/8, `0` P0/P1; `F-ALANA-17`/`18` di backlog ([rancangan & bukti v0.3.2](../alana/v0.3.2-design.md)). **`v0.3.3` ✅ RELEASED 5 Desember 2026 (tag `v0.3.3`)**: OCR & Image Understanding, `0` P0/P1; `F-ALANA-20`–`25` di backlog ([rancangan & bukti v0.3.3](../alana/v0.3.3-design.md)). **`v0.3.4` ✅ RELEASED 5 Desember 2026 (tag `v0.3.4`)**: Google Drive `Hyera` (cari, baca, arsip Telegram, simpan & rapikan, link share orang lain sebagai shortcut), `0` P0/P1; `F-ALANA-14`/`23`/`27`/`28`/`30` ditutup ([rancangan & bukti v0.3.4](../alana/v0.3.4-design.md)). **`v0.3.5` ✅ RELEASED 7 Desember 2026 (tag `v0.3.5`)**: hotfix kategori cashflow dari kamus (`Lainnya` hanya bila disebut owner), arsip riwayat chat lama, prompt ramah cache; `F-ALANA-37`–`39` dibawa ([catatan & bukti](../alana/v0.3.5-design.md)). **Blueprint:** [docs/alana/alana.md](../alana/alana.md). **Dependensi:** Alya lock; file intake dan storage policy.

Alana memperluas HYERA dari pengelola data terstruktur menjadi asisten yang memahami dokumen dan pengetahuan personal. Brain Dump tidak diganti; ia menjadi salah satu sumber knowledge yang dapat dicari. *(Pengecualian kebijakan privasi dokumen: lihat `ADR-ALANA-001` di [docs/alana/alana.md](../alana/alana.md) dan catatan pada §11.2.)*

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.3.0 — Document Intake & PDF Intelligence | Terima PDF via Telegram; validasi MIME, ukuran, timeout; ekstraksi teks halaman; ringkas isi, action item, kutip halaman/sumber. Simpan metadata, bukan seluruh lampiran secara default. | PDF valid terbaca; dokumen rusak, kosong, berpassword, terlalu besar ditolak dengan jelas; ringkasan dapat dilacak ke halaman. |
| v0.3.1 — Cashflow Correction & Category Governance ([rancangan](../alana/v0.3.1-design.md)) | Edit/hapus transaksi tercatat lewat `Ref` (termasuk `Akun`/metode pembayaran) dengan preview sebelum/sesudah dan konfirmasi; master kategori yang dapat ditambah; kategori tak dikenal memicu pertanyaan "buat kategori baru atau pilih yang ada", bukan default `Lainnya`. | Koreksi tercatat sekali (idempoten) dan dapat diaudit; baris lain tidak tersentuh; kategori baru hanya dibuat setelah konfirmasi dan langsung terbaca oleh Query/Analytics/Weekly Review. |
| v0.3.2 — Spreadsheet Intelligence ([rancangan](../alana/v0.3.2-design.md)) | Terima XLSX/CSV, baca header dan tipe data, analisis tabel, hitung total/variance dengan kode, tandai formula kosong/error; jangan menjalankan macro. | Hasil cocok dengan fixture, sheet/range disebutkan, formula atau format ambigu dilaporkan. |
| v0.3.3 — OCR & Image Understanding ([rancangan](../alana/v0.3.3-design.md)) | Deteksi PDF scan, foto dokumen, kuitansi; fallback OCR/vision; ekstrak kandidat tanggal/nominal dengan confidence dan sumber. | Dokumen scan dapat diproses; nilai tidak jelas meminta klarifikasi; hasil kuitansi tidak otomatis ditulis ke ledger. |
| v0.3.4 — Google Drive `Hyera` ([rancangan & bukti](../alana/v0.3.4-design.md)) | List/search folder/file, baca Docs/PDF/Sheets/Slides/gambar di folder `Hyera`, metadata perubahan, deep link; arsip otomatis file Telegram; "simpan file …" merapikan per kategori; link share orang lain dibaca bila ditempel dan disimpan sebagai shortcut (D11). | Hanya folder yang diizinkan dapat dibaca; hasil kosong dibedakan dari gagal akses; file yang tidak diizinkan tidak terbaca. |
| v0.3.5 — Hotfix kategori cashflow & latensi ([catatan & bukti](../alana/v0.3.5-design.md)) | Kategori dari kamus resmi + pencocokan nama hampir sama; daftar kategori dari kamus; arsip riwayat chat lama (memori cepat); prompt ramah cache. | Kategori jelas tidak ditanya ulang; kategori baru tetap ditanya; memori < 0,5 dtk per pemuatan. |
| v0.3.6 — App intake adapter (pasangan `gateway-v0.2.0`, [rancangan](../app/gateway-v0.2-design.md)) | `Hyera App Intake`, pintu App di PA, konfirmasi bersumber `app:`; jalur Telegram tidak berubah. | Harness kontrak inti PA lulus; regresi Telegram lulus. |
| v0.3.7 — Document Generation & Export | Hasil ringkasan menjadi PDF, Markdown, XLSX atau format dokumen sesuai kebutuhan; template personal, validasi file sebelum dikirim. | File dapat dibuka, angka identik dengan sumber, nama file dan format benar, tidak menimpa file asal. |
| v0.3.8 — Personal Knowledge Retrieval | Index dokumen yang diizinkan, chunk + metadata, lexical/semantic retrieval, provenance, reindex dan penghapusan; evaluasi RAG sebelum memilih vector store. | Pertanyaan dijawab dengan sumber relevan; versi lama tidak tertukar; dokumen yang dihapus/izin dicabut tidak lagi ditemukan; jawaban tanpa bukti diberi batasan. |

**Arsitektur target:** Telegram/file trigger → validate → extract → deterministic parsing → optional index → Knowledge tool/cluster → Supervisor. Buat specialist cluster hanya jika jumlah tool dan konteks membenarkan.

**DoD keluarga Alana:** dapat menerima, mencari, membaca, menganalisis, mengekspor, dan menemukan kembali pengetahuan personal; provenance, akses, dan lifecycle file teruji.

**Anti-scope:** mengeksekusi instruksi dalam dokumen, akses seluruh Drive tanpa batas, mengubah dokumen sumber tanpa izin, atau menjadikan OCR sebagai otoritas angka tanpa validasi.

---

### 6.4 🎯 v0.4 Astrid — Goal, Project & Productivity Intelligence

**Status:** IN PROGRESS (`v0.4.0` live, tag setelah observasi; lihat [status.md](../status.md)). **Dependensi:** task/calendar existing, action state Alya, knowledge Alana jika diperlukan.

Astrid tidak membangun ulang Google Tasks atau calendar integration. Fokusnya menghubungkan aktivitas harian dengan prioritas, milestone dan tujuan personal.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.4.0 — Executive Morning | Registry proyek, rencana harian beralasan + Morning Briefing, saran blok waktu, status proyek berbasis bukti (diperluas menjadi "Astrid Sekretaris"). Rincian dan bukti: [astrid.md](../astrid/astrid.md), [v0.4.0-design.md](../astrid/v0.4.0-design.md). Tag setelah observasi 21–27 Des 2026. | Acceptance Astrid MVP di [ADR-ROADMAP-001](ADR-ROADMAP-001-percepatan-dan-capability-mapping.md): briefing 7 hari berturut-turut, prioritas beralasan dari data, 0 blok bertabrakan, 0 konflik status registry vs Google Tasks, status proyek HYERA cocok dengan tag Git. |
| v0.4.1 — Calendar Conflict & Time Blocking | Deteksi overlap dan buffer, saran jadwal, time-block task dengan durasi estimasi; integrasi kalender tambahan opsional. | Konflik dideteksi berdasarkan interval/zone benar; perubahan agenda membutuhkan instruksi atau approval; recurrent event aman. |
| v0.4.2 — Goal & Project Registry | *Registry proyek dasar sudah ada sejak `v0.4.0`; sisa: goal, milestone, progres.* Definisikan `goal_id`, `project_id`, milestone, deadline, status, next action; mapping ke task ID existing; progress dengan aturan eksplisit. | Task dapat ditautkan ke proyek tanpa duplikasi; progres dihitung dari data dan tidak ditebak model; task selesai tidak otomatis menutup project. |
| v0.4.3 — Prioritization & Commitment Tracking | Ranking berdasarkan deadline, prioritas pengguna, estimasi effort, dependensi; ekstrak kandidat komitmen dari chat dan Brain Dump; konfirmasi sebelum membuat task. **Perluasan (ADR-ROADMAP-003, 20 Des 2026):** perencanaan mingguan lintas proyek, slice A–C ([rancangan](../astrid/weekly-planning-design.md)). | Prioritas memiliki alasan; pengguna dapat override; komitmen tidak menjadi task otomatis tanpa kebijakan yang mengizinkan. |
| v0.4.4 — Weekly & Monthly Productivity Review | Ringkasan task done/open/overdue, progres goal, carry-over, agenda berikutnya; bedakan dari Weekly Financial Review. **Perluasan (ADR-ROADMAP-003):** durasi aktual sukarela + kalibrasi estimasi, slice D. | Metrik sesuai sumber; task tak bertanggal diperlakukan sesuai aturan; review menghasilkan actionable next steps. |
| v0.4.5 — Adaptive Check-in & Quick Actions | Tambah quiet hours, snooze/mute, daily confirmation state, dedup reminder; action cepat risiko rendah jika aman (approval UI lengkap di Bella). | Check-in tidak berulang setelah konfirmasi; jadwal dasar dapat dipulihkan; tidak menekan pengguna dengan pesan berlebih. |

**Backlog setelah `v0.4.4`:** Pre-Meeting Dossier (isi lama `v0.4.0`): dossier H-30 sebelum agenda terpilih, konteks agenda/notes yang diizinkan, opt-out per agenda; pesan tiba sesuai jadwal, event batal tidak mengirim pengingat lama, tidak mengarang profil peserta. Ditunda per [ADR-ROADMAP-002](ADR-ROADMAP-002-read-model-dan-app-first.md) (urutan kerja butir 4).

**Contoh penggunaan:** "Hyera, bantu atur minggu depan agar project personal A mencapai milestone, tanpa mengganggu agenda yang sudah ada." HYERA membaca agenda, task dan deadline, mengusulkan rencana, lalu melakukan perubahan hanya sesuai izin.

**DoD keluarga Astrid:** task tetap akurat, proyek memiliki referensi yang dapat ditelusuri, review mengukur progres nyata, notifikasi dapat dikendalikan, perubahan jadwal aman.

**Anti-scope:** pengawasan produktivitas orang lain, scoring perilaku yang tidak transparan, auto-complete berdasarkan dugaan, dan scheduling agresif tanpa izin.

---

### 6.5 🛡️ v0.5 Aurel — Operational Excellence & Personal Reporting

**Status:** PLANNED. **Dependensi:** hardening Alya; export Alana; data produktivitas Astrid. Reliability dasar tidak boleh menunggu Aurel.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.5.0 — Personal Report Engine | Komposisi laporan keuangan, produktivitas, atau project update dari sumber deterministik; template personal; delivery Telegram atau email yang diizinkan. | Laporan dapat dibuka dan cocok dengan sumber; penerima benar; tidak ada dispatch ganda. |
| v0.5.1 — Infrastructure Health Monitoring | Monitor health n8n, database, queue, provider quota, schedule heartbeat, credential expiry; alert redacted dan rate-limited. | Simulasi outage dan missed schedule terdeteksi; alert tidak flooding; status recovery dikirim. |
| v0.5.2 — Automated Backup & Disaster Recovery | Backup terjadwal terenkripsi, retensi, verifikasi integritas, salinan off-host yang diizinkan, restore drill dan recovery runbook. | Restore dari snapshot bersih berhasil; RPO/RTO aktual tercatat; backup gagal memicu alert. |
| v0.5.3 — Centralized Observability | Correlation ID lintas supervisor/cluster, event log, tool latency, error category, token/cost telemetry, dashboard operasional minimum. | Execution dapat ditelusuri end-to-end; tidak ada secret/isi chat mentah di log tanpa kebutuhan; metrik biaya dapat direkonsiliasi. |
| v0.5.4 — Production Security & Portability | Pin dependency/container version, review credential scope, TLS/reverse proxy, akses editor, patching, staging, rollback dan audit export. | Deployment ulang dan rollback lulus; credential tidak bocor; workflow tetap berjalan setelah restart. |

**DoD keluarga Aurel:** operasi rutin dapat dipantau dan dipulihkan; report tidak mengubah sumber data; reliability memiliki indikator yang diukur dan runbook yang diuji.

**Anti-scope:** auto-remediation yang mengubah production secara bebas, pemindahan infrastruktur tanpa backup, dan platform observability yang berlebihan untuk single-user.

---

### 6.6 💰 v0.6 Amara — Personal Finance & Wealth Planning [NEW]

**Status:** PLANNED. **Dependensi:** cashflow Alya, kualitas data dan reliability Aurel. **Alasan codename baru:** financial intelligence merupakan pilar utama HYERA; analisis mingguan tidak cukup untuk budgeting, rekonsiliasi, dan perencanaan aset. Ini bukan pengulangan kemampuan membaca portofolio yang sudah tersedia.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.6.0 — Cashflow Data Integrity & Monthly Close | Data dictionary, stable transaction ID, validasi tanggal/nominal/akun, klasifikasi transfer internal dan koreksi, rekonsiliasi bulan; migrasi skema kompatibel. | Transfer antar akun tidak dihitung sebagai pendapatan/pengeluaran ganda; data lama tidak hilang; saldo awal dan transaksi koreksi memiliki jejak. |
| v0.6.1 — Budget & Spending Intelligence | Anggaran bulanan per kategori, actual vs budget, recurring expense, threshold alert; gunakan kode untuk agregasi dan sisa budget. | Nilai aktual dan sisa budget cocok; pengingat terkontrol; data belum lengkap disebutkan. |
| v0.6.2 — Asset, Liability & Net Worth | Perluas summary existing dengan kas, investasi, kewajiban, sumber valuasi, tanggal harga; bedakan saldo bank, kanal pembayaran, dan posisi aset. | Net worth = aset - kewajiban tanpa double count; harga/saldo stale ditandai; data tidak diketahui tidak diasumsikan nol. |
| v0.6.3 — Portfolio & Wealth Snapshots | Snapshot periodik, basis biaya dan cash contribution jika tersedia, alokasi, return dan perubahan nilai; pisahkan realized/unrealized jika datanya cukup. | Snapshot repeat-safe; pertumbuhan nilai tidak disamakan dengan return jika ada setoran; metrik dengan data kurang tidak ditampilkan sebagai fakta. |
| v0.6.4 — Savings Goals & Financial Review | Target tabungan, sinking funds, proyeksi sederhana berbasis asumsi, monthly review, skenario alokasi anggaran. | Target dapat diubah; kalkulasi deterministik; asumsi dan tanggal sumber terlihat; tidak ada transaksi finansial otomatis. |
| v0.6.5 — Financial Reconciliation Assist | Import statement yang diberikan pengguna atau API read-only yang resmi dan diizinkan (opsional); matching transaksi, kandidat missing entry, dedup; approval sebelum impor. | Rekonsiliasi dapat diaudit; false match dapat diperbaiki; import berulang tidak menggandakan ledger; credential bank tidak dibagikan ke LLM. |

**Data model target:** ledger, account master, balance snapshot, valuation snapshot, budget, savings goal, reconciliation event. Google Sheets boleh tetap menjadi sumber utama selama cocok; migrasi database hanya melalui ADR dan uji rekonsiliasi. `QRIS`/wallet adalah kanal atau akun menurut skema existing; pemetaan ke rekening sumber harus eksplisit saat membuat net worth.

**DoD keluarga Amara:** laporan cashflow, budget, posisi aset/kewajiban, dan progres tujuan dapat diverifikasi; histori dapat dipertahankan tanpa mencampur return dengan arus setoran.

**Anti-scope:** auto-trading, auto-transfer, scraping kredensial bank, prediksi market yang diperlakukan sebagai kepastian, atau rekomendasi keuangan tanpa menyatakan asumsi dan risiko.

---

### 6.7 🦉 v0.7 Angela — Hybrid Agent Runtime Integration [NEW / CONDITIONAL]

**Tujuan:** menguji dan, hanya jika terbukti bermanfaat, mengadopsi Hermes Agent (Nous Research) sebagai advanced agent runtime di dalam HYERA. HYERA tetap Personal Intelligent Assistant; n8n tetap automation backbone dan UI editor utama. Angela bukan migrasi total, fork Hermes, atau penggantian model OpenAI dengan model bernama Hermes. Hermes Agent adalah runtime yang memerlukan provider/model dan tool backend tersendiri.

**Dependensi:** Alya reliability lock, scoped personal tools, secret/network isolation, backup dan regression baseline. Aurel/Amara menyediakan kontrak dan operasional yang lebih matang. **Accelerated discovery:** PoC terisolasi boleh dimulai segera setelah v0.2.5 (branch/staging, data sintetis), paralel dengan Alana; production adoption tetap menunggu gate Angela. Jika pilot gagal, arsipkan hasil dan lanjutkan roadmap n8n-only tanpa memaksa adopsi. Jangan menunggu Angela untuk fitur personal yang dapat selesai di n8n.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.7.0 — Runtime discovery & isolated PoC | Pin versi Hermes, cek license/release, provider, resource Ubuntu/Docker, persona, memory/skills, research, local profile terisolasi. Bandingkan dengan n8n-only pada fixture yang sama; tanpa credential production. | Catat versi, kemampuan aktual, biaya/latensi, RAM/CPU, batas iterasi dan risiko; keputusan go/no-go terdokumentasi. Tidak ada akses host atau personal data nyata pada discovery. |
| v0.7.1 — HYERA–Hermes HTTP bridge | Buat sub-workflow `Hyera Tool - Hermes Agent` (nama usulan), HTTP Request privat terautentikasi, payload/schema adapter, timeout, correlation ID; capability discovery dan status handling. Mulai read-only research, tanpa terminal/file write. | Auth invalid ditolak; request/response valid; timeout, 429/5xx, incomplete/failed/cancelled dibedakan; tidak ada action ulang saat retry; n8n tetap melayani rutinitas ketika Hermes mati. |
| v0.7.2 — Personal MCP Tools Gateway | `Hyera MCP - Personal Tools Gateway` (usulan), MCP Server Trigger atau wrapper API sesuai versi n8n, expose hanya tool read-only berkontrak (WoW, portfolio summary, pending tasks, calendar, Brain Dump yang diizinkan). Audit `availableInMCP` existing, autentikasi dan tool allowlist. | Hermes memanggil hanya tool eksplisit; list tools tidak menampilkan akses write, workflow editor, legacy MCP atau raw credentials; hasil sama dengan n8n; invalid input dan scope ditolak di server, bukan hanya prompt. |
| v0.7.3 — Hybrid intent routing | n8n default untuk CRUD, scheduling, analytics dan check-in; Hermes opt-in untuk riset/planning kompleks. Route policy, bounded loop, stop/cancel, fallback aman, token budget. Satu Telegram gateway dan satu scheduler per rutinitas. | Intent rutin tidak memanggil Hermes; permintaan kompleks yang diizinkan dapat didelegasikan; tidak ada recursive call n8n–Hermes, duplicate bot response atau cron. Fallback tidak mengulang side effect. |
| v0.7.4 — Memory & session interoperability | Map `effective_session_key` HYERA (pertahankan `=`) ke session/profile Hermes. Postgres tetap sumber percakapan dan application state HYERA; Hermes menyimpan state job/skills di ruang terpisah. Selective context transfer, user consent, memory/skill write review, retention dan export. | Reply lama tetap terikat dengan task/check-in benar; session berbeda tidak tercampur; memory tidak disinkronkan dua arah secara buta; deletion/export diuji; restart mempertahankan mapping. |
| v0.7.5 — Security, evaluation & production gate | Canary read-only, test prompt injection, secret leakage, timeout, duplicate event, offline mode, cost cap, backup/restore dan rollback. Bandingkan kualitas, completion rate dan biaya terhadap baseline; pilih n8n-only, hybrid, atau evaluasi lebih lanjut lewat ADR. | Semua regression 11/11 dan P0 Alya tetap lulus; tidak ada akses/write tanpa izin; kill switch dan rollback ke n8n-only teruji; pemilik menyetujui scope. Tidak ada terminal atau write production pada Angela. |

**Candidate capabilities — bukan klaim sudah terpasang:** dokumentasi Hermes menyediakan API server OpenAI-compatible, MCP client, session/memory, skills dan mekanisme approval. Kemampuan tepat bergantung versi dan konfigurasi yang dipin. Referensi upstream: [API Server](https://hermes-agent.nousresearch.com/docs/user-guide/features/api-server), [MCP](https://hermes-agent.nousresearch.com/docs/user-guide/features/mcp), [Configuration](https://hermes-agent.nousresearch.com/docs/user-guide/configuration), [Security](https://hermes-agent.nousresearch.com/docs/user-guide/security), [Repository](https://github.com/NousResearch/hermes-agent) (ditinjau 27 November 2026; cek ulang saat implementasi). Untuk gateway n8n, verifikasi dukungan MCP Server Trigger dan auth pada versi terpasang.

**Kontrak bridge usulan:** `request_id`, `effective_session_key` internal (jangan diteruskan mentah bila tidak perlu), `hermes_session_id`, `intent`, `allowed_tool_scope`, `sanitized_context`, `deadline`, `budget`; hasil `status`, `run_id`, `answer`, `evidence_refs`, `usage`, `error`. Gunakan `POST /v1/chat/completions` untuk pilot sinkron; evaluasi `/v1/runs` atau `/v1/responses` bila tersedia di versi dipin untuk pekerjaan panjang, status, pembatalan dan polling. HTTP auth melalui credential terpisah; periksa terminal status dan dukungan idempotency aktual. Jangan menjadikan endpoint agent sebagai pengganti Chat Model Node secara langsung karena ia dapat menjalankan tool loop sendiri.

**Pembagian ownership:** n8n menguasai Telegram production, schedule, OAuth Workspace, ledger, deterministic rules, action state dan audit. Hermes menerima scope sempit untuk reasoning/research; upstream memory/skills bukan otoritas atas transaksi, tugas, kebijakan atau preferensi yang sudah disetujui. Hanya satu executor berwenang untuk setiap write. Jangan expose editor n8n, Docker socket, filesystem host, token global atau database langsung kepada Hermes. Isolasi profil, credential, egress dan toolset; API server dapat menjalankan tools sehingga prompt 'read-only' saja tidak cukup. Nonaktifkan terminal/file write, scheduler dan gateway Telegram Hermes pada pilot production; enforce read-only di kedua sisi.

**DoD Angela:** jalur delegasi read-only terbukti aman, bermanfaat, observable dan reversible; n8n-only tetap berfungsi. Adopsi Hermes dinyatakan `CONDITIONAL` sampai benchmark dan persetujuan selesai. Jika go/no-go menyatakan tidak layak, simpan ADR dan nonaktifkan bridge; tidak menghambat Era 1.

**Anti-scope:** migrasi Supervisor penuh, menulis database memory langsung antar-runtime, auto-sync memory tanpa review, self-modifying production, akses CLI/SSH bebas, duplicate scheduler, transaksi finansial otomatis. Write dan coding execution menunggu Bella/Brianna.

### 6.8 Era 0 exit gate — Foundation locked

App Track mulai setelah Alya lock, tidak harus menunggu Angela. App v0.1–v0.5 dijalankan paralel berdasarkan kapasitas; tidak ada tanggal atau pasangan minor yang wajib sama. Gate Beatrice membutuhkan App readiness, bukan semua eksperimen Hermes/IoT berhasil. Lihat §15 untuk backlog dan acceptance App.

- [x] v0.2.4 tetap 11/11 valid dan Alya v0.2.5 release gate selesai (sesuai laporan pemilik).
- [ ] App foundation, security gate, native chat dan multi-channel regression lulus; App v0.5 ready untuk Beatrice.
- [ ] Routine, knowledge, productivity, reporting, dan personal finance core berfungsi end-to-end.
- [ ] Data lineage, action state, permission, backup, recovery dan audit telah diuji.
- [ ] Angela memiliki keputusan go/no-go dan rollback; jika diadopsi, read-only gateway dan session isolation lulus. Jika ditolak, n8n-only tetap memenuhi gate.
- [ ] Scope opsional yang ditunda mempunyai alasan dan tidak menjadi ketergantungan tersembunyi.
- [ ] Tidak ada P0/P1 blocker terbuka; pemilik proyek menyetujui milestone `v1.0.0`.
