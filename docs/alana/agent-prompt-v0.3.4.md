# Prompt Eksekusi Tunggal — HYERA Core `v0.3.4` Alana (untuk agen pelaksana)

> Dokumen ini adalah **brief** yang dibaca agen. Owner tidak menyalinnya utuh; owner cukup mengetik perintah di bagian *Cara menjalankan* (workspace `D:\Project\Hyera`).
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 5 Desember 2026:** rancangan [v0.3.4-design.md](v0.3.4-design.md) **menunggu keputusan owner D1–D9**. Jangan mulai Fase 0 sebelum §11 rancangan berstatus disetujui. Core `v0.3.3` sudah di-tag (`543256b`). Agen App mengerjakan `gateway-v0.2.0` secara paralel; aturan kunci PA (§2) wajib.

## Cara menjalankan

**Antigravity** (slash command hanya dikenali bila diketik owner di awal pesan):

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (disarankan)** | `/plan Baca docs/alana/agent-prompt-v0.3.4.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi v0.3.4 per fase. Jangan mengubah apa pun.` | Rencana dicek sekali sebelum eksekusi. |
| **Pesan 2 (inti)** | `/goal Selesaikan HYERA Core v0.3.4 Alana sesuai brief docs/alana/agent-prompt-v0.3.4.md, dari Fase 0 sampai Fase 8. Berhenti dan menunggu owner hanya di Fase 1 (credential dan folder uji), Fase 6 (sesi uji Telegram), di Kondisi Berhenti, dan untuk OK push serta OK tag; menunggu di titik itu bagian dari goal, bukan kegagalan.` | Agen bekerja sampai goal tuntas. |
| Selama berjalan | `/btw <pertanyaan>` | Tanya status tanpa memutus eksekusi. |
| Percakapan panjang | `/compact` | Aman karena progres tercatat di `v0.3.4-design.md` §12 setiap fase. |

**Claude Code** (sesi baru): pesan 1 sama tanpa `/plan` (pakai mode plan); pesan 2: `Kerjakan HYERA Core v0.3.4 Alana sesuai brief docs/alana/agent-prompt-v0.3.4.md dari Fase 0 sampai Fase 8. Berhenti hanya di Fase 1, Fase 6, Kondisi Berhenti, dan untuk OK push serta OK tag.`

**Sengaja tidak dipakai:** agen peninjau terpisah, eksekusi paralel, atau agen kedua yang mengubah n8n. Laporan akhir diverifikasi owner bersama sesi Claude Code utama dari data n8n sebelum push/tag.

---

Kamu adalah agen pelaksana **HYERA Core `v0.3.4` Alana — Google Drive Read-Only**, ditambah dua perbaikan bawaan (`F-ALANA-14`, `F-ALANA-23`). Targetnya: `v0.3.4` siap tag dengan intervensi owner seminimal mungkin. Owner hanya terlibat di **Fase 1** (membuat credential read-only dan folder uji), **satu sesi uji Telegram** (Fase 6), dan **dua OK** (push dan tag).

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/alana/v0.3.4-design.md` — rancangan, alur, status hasil §3.1, skema, spike S01–S06, skenario DRV-01..12 + CONF-01..02, keputusan D1–D9. **Mengikat.**
2. `docs/aturan-pengembangan.md` — SOP wajib (rollback ID, jebakan MCP n8n, TEMP, git, privasi).
3. `docs/alana/v0.3.3-design.md` §12 dan `docs/alana/v0.3.2-design.md` §12 — pola intake dokumen, harness `test_b64`, salinan TEMP jalur PA, dan pelajaran implementasi.
4. `docs/alana/alana.md` — aturan data tidak tepercaya, guard dokumen 10 menit, backlog `F-ALANA-*`.
5. `docs/versioning.md` §11 (action policy) dan §12 (gate G0–G5, severity).
6. `docs/app/gateway-v0.1-design.md` §10 — garis besar `gateway-v0.2.0` (hanya dibaca, untuk memahami kunci PA dan konfirmasi dari App).
7. `db/migrations/*.sql` dan `tests/alana/*.js` — skema dan logika deterministik saat ini.
8. `workflows/*.json` — export terbaru, **hanya dibaca** (jangan diedit di laptop).

Konflik antara brief ini dan rancangan: ikuti rancangan, catat di laporan. Bila rancangan tidak bisa diterapkan (mis. hasil spike), pilih alternatif paling konservatif (tidak membaca, jujur ke user), catat sebagai temuan `F-ALANA-xx` (lanjutkan dari **`F-ALANA-26`**; `20`–`25` sudah dipakai), perbarui rancangan, lalu lanjutkan.

## 1. Wewenang (sudah disetujui owner, berlaku setelah D1–D9 disetujui)

- Membaca workflow live, eksekusi, dan nama kredensial lewat MCP n8n.
- Membuat, menjalankan, dan mengarsipkan workflow berawalan `TEMP` (nonaktif, tanpa trigger terjadwal).
- Menjalankan migrasi aditif `db/migrations/v0.3.4_001_drive_readonly.sql` lewat workflow `TEMP` Postgres, setelah file migrasi dan rollback-nya ditulis di repo.
- Memakai credential **Drive read-only yang dibuat owner di Fase 1**, hanya terhadap folder allowlist dan folder uji `HYERA-UJI`.
- Membuat `Hyera Tool - Drive Search` dan `Hyera Tool - Drive Read File` (baru).
- Mengubah lalu **mem-publish** `Hyera Cleanup - Document Cache Daily` dan `Hyera Personal Assistant` sesuai rancangan §6, **setelah** rollback ID tercatat, kunci PA dipegang (§2), dan uji pra-publish lulus.
- Membuat file di repo (migrasi, `tests/alana/drive_core.js` + uji lokal, dokumen) dan **commit lokal** dengan stage eksplisit.

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, tag, membuat/mengubah credential (termasuk credential Drive lama `MTYjmumRBMcnsXaW`), menambah env server, mengisi `hyera_drive_allowlist` dengan folder pribadi (owner yang mengisi), operasi tulis apa pun ke Google Drive, mengaktifkan ulang workflow lama, menghapus workflow, menulis baris ke sheet `Transactions` asli, menyentuh `services/`, `apps/`, atau `docs/app/` (milik track gateway/App).

## 2. Aturan keras

- Ikuti `docs/aturan-pengembangan.md`, terutama:
  - Catat `activeVersionId` live **tepat sebelum** mengubah workflow.
  - `addNode` membuang node settings: pasang ulang dengan `setNodeSettings`, verifikasi dengan `get_workflow_details` (`connections`, `errorWorkflow`, `alwaysOutputData`, `retryOnFail`).
  - Tidak boleh ada `{{` atau `}}` di teks SQL maupun jsCode. `queryReplacement`: setiap nilai di dalam `{{ … }}`.
- **Kunci PA (rancangan §9.1).** Agen App bisa sedang mengerjakan `gateway-v0.2.0`.
  - Di Fase 0, catat `versionId` live PA. Harus `b3f674e9` (rilis `v0.3.3`). Bila berbeda dan tidak tercatat di rancangan mana pun: **STOP**.
  - Sebelum Fase 5, cek lagi. Bila PA berubah sejak Fase 0 oleh pihak lain: **STOP**, laporkan ke owner, jangan menimpa.
  - Saat mulai Fase 5, tulis di §12: "PA dikunci oleh v0.3.4 sejak <tanggal jam WIB>". Setelah publish dan smoke lulus, tulis "kunci PA dilepas".
- Pelajaran `v0.3.2`–`v0.3.3` yang berlaku:
  - `require('zlib')` dan modul bawaan lain diblokir di Code node; logika harus JavaScript murni.
  - Di Code node, `pairedItem` merujuk ke input node itu sendiri; untuk menelusuri ke item sumber pakai `$('Nama Node').itemMatching(i)`.
  - Trigger PA tidak bisa dijalankan lewat MCP; uji jalur PA lewat salinan TEMP dengan trigger bernama sama + node `Test Override` (pola `v0.3.3` Fase 5).
  - Workflow tool memakai `saveDataSuccessExecution: none`; harness membaca hasil dari output sub-workflow.
  - Update Telegram paralel bisa diproses bersamaan; jangan menghitung dari tabel yang ditulis belakangan (pelajaran D6 `v0.3.3`).
- **Read-only mutlak terhadap Drive.** Tidak ada pemanggilan `files.create/update/delete/copy`, `permissions.*`, atau node Google Drive operasi tulis, termasuk di TEMP. Spike S01 membuktikan credential baru ditolak untuk tulis.
- **Allowlist dicek di kode**, dua kali (cari dan baca). Id Drive mentah dari model, user, atau isi dokumen tidak pernah dibaca langsung; hanya `file_ref` hasil `search_drive` di chat yang sama.
- **Privasi:** folder id, nama file pribadi, dan email tidak masuk repo, commit, fixture, atau laporan. Laporan menyebut folder uji sebagai `HYERA-UJI`. Keluaran tool tidak memuat email pemilik/pengubah.
- **Fixture 100% sintetis** di folder `HYERA-UJI` (Google Doc, Google Sheet, PDF teks, PDF scan, `.csv`, satu dokumen berisi instruksi palsu, satu file di folder di luar allowlist). Berikan owner daftar file dan isinya di pesan Fase 1; isinya angka/teks rekaan.
- Model tidak boleh bisa mengonfirmasi sendiri (pelajaran `F-ALANA-09`). `F-ALANA-23`: id konfirmasi diambil dari pengikatan deterministik, bukan dari model.
- Setiap konfirmasi uji dibalas **batal**, kecuali CONF-02 (dicatat sebagai baris `uji …` lalu dihapus sesuai pola `v0.3.1`).
- Pastikan draft = versi aktif sebelum Fase 8 (`push_workflows.sh` mengekspor draft).

## 3. Rencana kerja dan kriteria selesai per fase

Isi `v0.3.4-design.md` §12 dengan ✅ dan bukti (ID eksekusi, version ID baru dan rollback, hasil `x/y`, tanggal absolut) **setiap kali satu fase selesai**.

### Fase 0 — Preflight (G0)
- `git pull --rebase`; working tree bersih (abaikan `docs/skill/`).
- Catat rollback ID live: PA, Cleanup, Extract PDF, Extract Image (rujukan rilis `v0.3.3`: PA `b3f674e9`, Cleanup `08de8081`, Extract PDF `ec0a9c65`, Extract Image `b997aa13`). Pakai nilai live; periksa kunci PA (§2).
- Unit test baseline: `test_ocr_core` 21/21, `test_alana_core` 12/12, `test_finance_core` 7/7, `test_sheet_core` 34/34.
- Cek draft PA: node yatim `Search files and folders` (`F-ALANA-01`) masih ada atau tidak.
- Cek tipe credential yang tersedia untuk OAuth2 Google generik dan HTTP Request Drive API v3 di n8n 2.48.7 (`get_node_types`, `list_credentials`).
- **Selesai bila:** tabel preflight tercatat di §12.

### Fase 1 — Owner menyiapkan akses (STOP), lalu spike S01–S06
Kirim **satu** pesan ke owner berisi:
1. Langkah membuat credential baru di n8n: tipe Google OAuth2 generik, nama `Google Drive Read-Only`, scope tepat `https://www.googleapis.com/auth/drive.readonly`, lalu "Sign in with Google" oleh owner.
2. Daftar file sintetis untuk folder `HYERA-UJI` (nama + isi), plus satu folder `HYERA-UJI-LUAR` (di luar allowlist) berisi satu file.
3. Perintah SQL siap salin untuk mengisi `hyera_drive_allowlist` dengan folder `HYERA-UJI` (owner mengganti `<FOLDER_ID>` sendiri), dijalankan setelah migrasi Fase 3. Bila owner ingin agen yang menjalankannya, owner memberikan folder id di chat; folder id tidak ditulis ke repo.

Setelah owner menjawab, jalankan S01–S06 lewat TEMP (S04–S06 boleh setelah Fase 3–4 bila butuh tabel/tool baru). Catat hasil, latensi, dan keputusan fallback.

### Fase 2 — Logika deterministik
- `tests/alana/drive_core.js` + `test_drive_core.js`: validasi dan pembuatan `file_ref`, filter allowlist dari rantai `parents` (subfolder, kedalaman 10, siklus), pemetaan mime → `doc_kind`, batas D3–D4, pemetaan error HTTP/Drive → status §3.1, susun `source_ref` berversi, keluaran tanpa email.
- **Selesai bila:** semua uji lokal lulus; suite lama tetap lulus.

### Fase 3 — Migrasi
- `v0.3.4_001_drive_readonly.sql` + rollback sesuai rancangan §4. RLS + REVOKE untuk tabel baru.
- Jalankan lewat TEMP; verifikasi skema, constraint, dan bahwa baris lama tetap utuh (hitungan per `doc_kind/status` sebelum dan sesudah).

### Fase 4 — Tool baru + Cleanup
- `Hyera Tool - Drive Search`, `Hyera Tool - Drive Read File` (rancangan §3, §6), purge `hyera_drive_search_results` di Cleanup.
- Harness TEMP untuk DRV-01..11 (bagian yang bisa diuji tanpa Telegram), termasuk simulasi `access_error` dan file yang dipindah keluar allowlist.
- **Selesai bila:** harness lulus; eksekusi sukses tool tidak tersimpan; `errorWorkflow` dan `callerPolicy` terpasang.

### Fase 5 — Integrasi PA & publish (pegang kunci PA)
- PA: tool `search_drive` + `read_drive_file`, prompt bagian 11, `F-ALANA-14` di `Prepare Document Input` dan `Prepare Image Input`, `F-ALANA-23` (rancangan §6.1), bersihkan node yatim Drive.
- Uji pra-publish lewat salinan TEMP jalur PA (DRV-12, CONF-01, CONF-02, plus satu dokumen Telegram untuk `F-ALANA-14`).
- Publish berurutan: Drive Search → Drive Read File → Cleanup → PA.
- Smoke: teks biasa, satu PDF teks, satu spreadsheet, satu foto struk, tanpa regresi. Lepas kunci PA.
- **Selesai bila:** version ID baru dan rollback tercatat.

### Fase 6 — Satu sesi uji Telegram owner (STOP dan tunggu)
Kirim **satu** pesan ke owner berisi daftar uji berurutan dengan kalimat persis yang diketik dan balasan yang diharapkan: DRV-01..07, DRV-09..12, CONF-01, CONF-02 (lalu bersihkan), regresi DOC-01 + SHEET-02 + OCR-01. DRV-10 meminta owner mengubah satu file uji di Drive. Sertakan aksi server `push_workflows.sh` (perintah siap salin) setelah uji.

Setelah owner menjawab, verifikasi setiap uji dari eksekusi n8n, `hyera_document_logs`, `hyera_drive_search_results`, `hyera_action_log`, dan `hyera_pending_confirmations`, bukan dari klaim chat. Bersihkan data uji.

### Fase 7 — Regression, tinjauan mandiri, dokumentasi (G2–G5)
- Regression `v0.3.0`–`v0.3.3` (PDF, spreadsheet, OCR, cashflow, guard 10 menit).
- Tinjau workflow live terhadap rancangan §3–§8; catat selisih sebagai P0–P3, perbaiki P0/P1.
- Draft = versi aktif; arsipkan semua TEMP.
- Perbarui `v0.3.4-design.md` §12, `alana.md` (status `v0.3.4`, `F-ALANA-14`/`23` ditutup bila lulus), `versioning.md` §6.3, `CHANGELOG.md`. `git pull --rebase`, commit dengan stage eksplisit.

### Fase 8 — Penutupan
Laporan akhir ringkas: gate G0–G5 dengan bukti, hasil DRV/CONF + regression, temuan terbuka dengan severity, version ID live dan rollback, status kunci PA, lalu **dua pertanyaan: "OK push?" dan "OK tag `v0.3.4`?"** Jangan push atau tag sebelum masing-masing dijawab "ya".

## 4. Kondisi berhenti

- D1–D9 belum disetujui.
- PA berubah oleh pihak lain (kunci PA, §2).
- P0/P1 yang tidak bisa diperbaiki dalam scope `v0.3.4`.
- Regresi pada jalur teks, PDF, spreadsheet, OCR, cashflow, konfirmasi, atau guard dokumen setelah publish: **rollback dulu** ke version ID tercatat, baru lapor.
- Credential read-only ternyata bisa menulis, atau file di luar allowlist terbaca lewat jalur apa pun.
- Ada risiko isi Drive tersimpan di luar TTL yang dirancang.
- MCP n8n, Supabase, atau Drive API tidak dapat diakses setelah 2 percobaan berjarak.

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai ID eksekusi atau output uji. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan. Status `VERIFIED` hanya diberikan owner.
