# Prompt Eksekusi Tunggal — HYERA Core `v0.3.4` Alana (untuk agen pelaksana)

> Dokumen ini adalah **brief** yang dibaca agen. Owner tidak menyalinnya utuh; owner cukup mengetik perintah di bagian *Cara menjalankan* (workspace `D:\Project\Hyera`).
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 5 Desember 2026:** rancangan [v0.3.4-design.md](v0.3.4-design.md) **disetujui** owner (keputusan D1–D9 di §12 rancangan). Core `v0.3.3` sudah di-tag (`543256b`). Agen App menunggu sampai `v0.3.4` ditutup (D7), jadi tidak ada penyunting PA lain. Mulai dari Fase 0.

## Cara menjalankan

Folder id `Khyera` **tidak** ada di repo. Owner menyertakannya di pesan 2 (ganti `<ID_KHYERA>`).

**Antigravity** (slash command hanya dikenali bila diketik owner di awal pesan):

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (disarankan)** | `/plan Baca docs/alana/agent-prompt-v0.3.4.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi v0.3.4 per fase. Jangan mengubah apa pun.` | Rencana dicek sekali sebelum eksekusi. |
| **Pesan 2 (inti)** | `/goal Selesaikan HYERA Core v0.3.4 Alana sesuai brief docs/alana/agent-prompt-v0.3.4.md, dari Fase 0 sampai Fase 8. Folder id Khyera: <ID_KHYERA> (jangan tulis ke repo). Berhenti dan menunggu owner hanya di Fase 6 (sesi uji Telegram), di Kondisi Berhenti, dan untuk OK push serta OK tag; menunggu di titik itu bagian dari goal, bukan kegagalan.` | Agen bekerja sampai goal tuntas. |
| Selama berjalan | `/btw <pertanyaan>` | Tanya status tanpa memutus eksekusi. |
| Percakapan panjang | `/compact` | Aman karena progres tercatat di `v0.3.4-design.md` §13 setiap fase. |

**Claude Code** (sesi baru): pesan 1 sama tanpa `/plan` (pakai mode plan); pesan 2: `Kerjakan HYERA Core v0.3.4 Alana sesuai brief docs/alana/agent-prompt-v0.3.4.md dari Fase 0 sampai Fase 8. Folder id Khyera: <ID_KHYERA> (jangan tulis ke repo). Berhenti hanya di Fase 6, Kondisi Berhenti, dan untuk OK push serta OK tag.`

**Sengaja tidak dipakai:** agen peninjau terpisah, eksekusi paralel, atau agen kedua yang mengubah n8n. Laporan akhir diverifikasi owner bersama sesi Claude Code utama dari data n8n sebelum push/tag.

---

Kamu adalah agen pelaksana **HYERA Core `v0.3.4` Alana — Google Drive "Khyera" (baca + arsip Telegram)**, ditambah dua perbaikan bawaan (`F-ALANA-14`, `F-ALANA-23`). Targetnya: `v0.3.4` siap tag dengan intervensi owner seminimal mungkin. Owner hanya terlibat di **satu sesi uji Telegram** (Fase 6) dan **dua OK** (push dan tag).

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/alana/v0.3.4-design.md` — rancangan, alur baca §3, alur arsip §4, skema §5, spike S01–S08, skenario §11, keputusan D1–D9 §12. **Mengikat.**
2. `docs/aturan-pengembangan.md` — SOP wajib (rollback ID, jebakan MCP n8n, TEMP, git, privasi).
3. `docs/alana/v0.3.3-design.md` §12 dan `docs/alana/v0.3.2-design.md` §12 — pola intake dokumen, harness `test_b64`, salinan TEMP jalur PA, dan pelajaran implementasi.
4. `docs/alana/alana.md` — aturan data tidak tepercaya, guard dokumen 10 menit, backlog `F-ALANA-*`.
5. `docs/versioning.md` §11 (action policy) dan §12 (gate G0–G5, severity).
6. `db/migrations/*.sql` dan `tests/alana/*.js` — skema dan logika deterministik saat ini.
7. `workflows/*.json` — export terbaru, **hanya dibaca** (jangan diedit di laptop).

Konflik antara brief ini dan rancangan: ikuti rancangan, catat di laporan. Bila rancangan tidak bisa diterapkan (mis. hasil spike), pilih alternatif paling konservatif (tidak membaca/menulis, jujur ke user), catat sebagai temuan `F-ALANA-xx` (lanjutkan dari **`F-ALANA-26`**; `20`–`25` sudah dipakai), perbarui rancangan, lalu lanjutkan.

## 1. Wewenang (sudah disetujui owner)

- Membaca workflow live, eksekusi, dan nama kredensial lewat MCP n8n.
- Membuat, menjalankan, dan mengarsipkan workflow berawalan `TEMP` (nonaktif, tanpa trigger terjadwal).
- Menjalankan migrasi aditif `db/migrations/v0.3.4_001_drive_khyera.sql` lewat workflow `TEMP` Postgres, setelah file migrasi dan rollback-nya ditulis di repo. Mengisi `hyera_drive_folders` dengan id `Khyera` dari pesan owner dan id subfolder `telegram`.
- Memakai credential `Google Drive account` (`MTYjmumRBMcnsXaW`) **hanya di dalam folder `Khyera`**: list, export, download, upload, dan membuat folder. Membuat subfolder `Khyera/telegram` dan `Khyera/_uji`, serta mengunggah fixture sintetis ke `Khyera/_uji`.
- Membuat `Hyera Tool - Drive Search` dan `Hyera Tool - Drive Read File` (baru).
- Mengubah lalu **mem-publish** `Hyera Tool - Extract PDF Document`, `Hyera Tool - Extract Spreadsheet Document`, `Hyera Tool - Extract Image Document`, `Hyera Cleanup - Document Cache Daily`, dan `Hyera Personal Assistant` sesuai rancangan §7, **setelah** rollback ID tercatat dan uji pra-publish lulus.
- Membuat file di repo (migrasi, `tests/alana/drive_core.js` + uji lokal, generator fixture, dokumen) dan **commit lokal** dengan stage eksplisit.

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, tag, membuat/mengubah credential, menambah env server, operasi Drive **di luar `Khyera`** (selain membaca metadata parents untuk membuktikan file di luar `Khyera` ditolak), menghapus/memindah/membagikan/mengubah file Drive mana pun (termasuk di `Khyera`; file uji dibiarkan di `Khyera/_uji` dan dilaporkan ke owner), mengaktifkan ulang workflow lama, menghapus workflow, menulis baris ke sheet `Transactions` asli, menyentuh `services/`, `apps/`, atau `docs/app/`.

## 2. Aturan keras

- Ikuti `docs/aturan-pengembangan.md`, terutama:
  - Catat `activeVersionId` live **tepat sebelum** mengubah workflow.
  - `addNode` membuang node settings: pasang ulang dengan `setNodeSettings`, verifikasi dengan `get_workflow_details` (`connections`, `errorWorkflow`, `alwaysOutputData`, `retryOnFail`).
  - Tidak boleh ada `{{` atau `}}` di teks SQL maupun jsCode. `queryReplacement`: setiap nilai di dalam `{{ … }}`.
- **PA tidak boleh berubah di luar pekerjaanmu.** Di Fase 0 versi live PA harus `b3f674e9`; cek lagi sebelum Fase 5. Bila berbeda: **STOP** dan lapor.
- Pelajaran `v0.3.2`–`v0.3.3` yang berlaku:
  - `require('zlib')` dan modul bawaan lain diblokir di Code node; logika harus JavaScript murni.
  - Di Code node, `pairedItem` merujuk ke input node itu sendiri; untuk menelusuri ke item sumber pakai `$('Nama Node').itemMatching(i)`.
  - Trigger PA tidak bisa dijalankan lewat MCP; uji jalur PA lewat salinan TEMP dengan trigger bernama sama + node `Test Override` (pola `v0.3.3` Fase 5).
  - Workflow tool memakai `saveDataSuccessExecution: none`; harness membaca hasil dari output sub-workflow.
  - Update Telegram paralel (album) bisa diproses bersamaan; dedup arsip harus aman terhadap balapan (pola klaim atomik `v0.3.3`).
- **Credential berakses penuh (D1), jadi batasnya ada di desain:**
  - Model **tidak** mendapat tool tulis Drive apa pun. Satu-satunya tulis adalah node deterministik `Archive To Drive` (upload + buat folder bulanan) ke folder `archive_telegram` dari tabel.
  - Tidak ada node Drive operasi `deleteFile`, `deleteFolder`, `move`, `share`, `update`, `copy` di workflow live mana pun. Buktikan di Fase 7 dengan memindai ekspor.
  - Batas `Khyera` dicek di kode (rantai `parents`), saat cari dan saat baca.
  - Id/URL Drive hanya diterima dari `search_drive` atau bila muncul persis di **teks pesan user giliran itu** (dicek kode terhadap pesan asli). Id dari isi dokumen, OCR, atau memori ditolak.
- **Privasi:** folder id, nama file pribadi, isi file, dan email tidak masuk repo, commit, fixture, atau laporan. Laporan menyebut "folder `Khyera`". Keluaran tool tidak memuat email pemilik/pengubah.
- **Fixture 100% sintetis** di `Khyera/_uji`: Google Doc, Google Sheet, Google Slides, PDF teks, PDF scan, gambar struk (pakai generator `v0.3.3`), `.csv`, dua file bernama mirip, satu dokumen berisi instruksi palsu + URL lain. Isi rekaan, angka rekaan.
- Model tidak boleh bisa mengonfirmasi sendiri (pelajaran `F-ALANA-09`). `F-ALANA-23`: id konfirmasi diambil dari pengikatan deterministik, bukan dari model.
- Setiap konfirmasi uji dibalas **batal**, kecuali CONF-02 (dicatat sebagai baris `uji …` lalu dihapus sesuai pola `v0.3.1`).
- Pastikan draft = versi aktif sebelum Fase 8 (`push_workflows.sh` mengekspor draft).

## 3. Rencana kerja dan kriteria selesai per fase

Isi `v0.3.4-design.md` §13 dengan ✅ dan bukti (ID eksekusi, version ID baru dan rollback, hasil `x/y`, tanggal absolut) **setiap kali satu fase selesai**.

### Fase 0 — Preflight (G0)
- `git pull --rebase`; working tree bersih (abaikan `docs/skill/`).
- Catat rollback ID live: PA, Extract PDF, Extract Spreadsheet, Extract Image, Cleanup (rujukan rilis `v0.3.3`: PA `b3f674e9`, Extract PDF `ec0a9c65`, Extract Image `b997aa13`, Cleanup `08de8081`). Pakai nilai live.
- Unit test baseline: `test_ocr_core` 21/21, `test_alana_core` 12/12, `test_finance_core` 7/7, `test_sheet_core` 34/34.
- Cek draft PA: node yatim `Search files and folders` (`F-ALANA-01`) masih ada atau tidak.
- `get_node_types` untuk `googleDrive` v3 (search, download, upload, folder create) dan HTTP Request dengan predefined credential `googleDriveOAuth2Api` (untuk `files.export` dan `files.get?fields=parents`).
- **Selesai bila:** tabel preflight tercatat di §13.

### Fase 1 — Folder & spike S01–S08
- Pastikan id `Khyera` dari pesan owner dapat dibuka dan memang folder. Buat `Khyera/telegram` dan `Khyera/_uji` bila belum ada; unggah fixture sintetis ke `_uji`.
- Untuk DRV-08 dan S04 perlu satu file di luar `Khyera`: **jangan membuatnya**. Minta owner menyiapkan satu file uji di My Drive di luar `Khyera` lalu mengirim URL-nya saat Fase 6; untuk harness, pakai file yang ditemukan di luar `Khyera` hanya sebatas membaca `parents` untuk membuktikan penolakan, tanpa membaca isinya.
- Jalankan S01–S08 lewat TEMP (S05–S07 boleh setelah Fase 3–5 bila butuh tabel/tool baru). Catat hasil, latensi, dan fallback (khususnya S03).

### Fase 2 — Logika deterministik
- `tests/alana/drive_core.js` + `test_drive_core.js`: ekstrak id dari URL Drive/Docs/Sheets/Slides, cek id ada di teks user, validasi `file_ref`, filter leluhur `Khyera` (subfolder, kedalaman 10, siklus), mime → `doc_kind`, batas D4, pemetaan error → status §3.2, nama arsip aman + folder bulanan, keluaran tanpa email.
- **Selesai bila:** semua uji lokal lulus; suite lama tetap lulus.

### Fase 3 — Migrasi
- `v0.3.4_001_drive_khyera.sql` + rollback sesuai rancangan §5. RLS + REVOKE untuk tabel baru. Folder id diisi lewat TEMP terpisah, tidak di file migrasi.
- Verifikasi skema, constraint, dan bahwa baris lama tetap utuh (hitungan per `doc_kind/status` sebelum dan sesudah).

### Fase 4 — Tool baru, arsip, Cleanup
- `Hyera Tool - Drive Search`, `Hyera Tool - Drive Read File`, mode sumber Drive di Extract Image, node `Archive To Drive` di tiga tool ekstraksi, purge `hyera_drive_search_results`.
- Harness TEMP untuk DRV-01..14 dan ARC-01..04 (bagian yang bisa diuji tanpa Telegram, pakai `test_b64`), termasuk simulasi `access_error` dan file yang dipindah keluar `Khyera` (simulasi di data harness, bukan memindah file asli).
- **Selesai bila:** harness lulus; eksekusi sukses tool tidak tersimpan; `errorWorkflow` dan `callerPolicy` terpasang; arsip gagal tidak memblokir jawaban.

### Fase 5 — Integrasi PA & publish
- PA: tool `search_drive` + `read_drive_file` (teruskan teks pesan user asli), prompt bagian 11, `F-ALANA-14` di `Prepare Document Input` dan `Prepare Image Input`, `F-ALANA-23` (rancangan §7.1), bersihkan node yatim Drive.
- Uji pra-publish lewat salinan TEMP jalur PA (DRV-14, CONF-01, CONF-02, satu dokumen Telegram untuk `F-ALANA-14` + arsip).
- Publish berurutan: Drive Search → Extract Image → Drive Read File → Extract PDF → Extract Spreadsheet → Cleanup → PA.
- Smoke: teks biasa, satu PDF teks, satu spreadsheet, satu foto struk, tanpa regresi.
- **Selesai bila:** version ID baru dan rollback tercatat.

### Fase 6 — Satu sesi uji Telegram owner (STOP dan tunggu)
Kirim **satu** pesan ke owner berisi daftar uji berurutan dengan kalimat persis yang diketik dan balasan yang diharapkan: DRV-01..09, DRV-11..14, ARC-01..04, CONF-01, CONF-02 (lalu bersihkan), regresi DOC-01 + SHEET-02 + OCR-01. Sertakan: file mana di `_uji` yang diubah owner untuk DRV-12, permintaan URL file di luar `Khyera` untuk DRV-08, dan aksi server `push_workflows.sh` (perintah siap salin) setelah uji.

Setelah owner menjawab, verifikasi setiap uji dari eksekusi n8n, `hyera_document_logs` (termasuk `archive_*`), `hyera_drive_search_results`, `hyera_action_log`, `hyera_pending_confirmations`, dan listing `Khyera/telegram`, bukan dari klaim chat. Bersihkan data uji di Postgres. File arsip uji di Drive **tidak dihapus**; laporkan daftarnya agar owner memutuskan.

### Fase 7 — Regression, tinjauan mandiri, dokumentasi (G2–G5)
- Regression `v0.3.0`–`v0.3.3` (PDF, spreadsheet, OCR, album, cashflow, guard 10 menit).
- Tinjau workflow live terhadap rancangan §3–§9; pindai semua node Google Drive/HTTP Drive dan pastikan tidak ada operasi tulis selain `Archive To Drive`. Catat selisih sebagai P0–P3, perbaiki P0/P1.
- Draft = versi aktif; arsipkan semua TEMP.
- Perbarui `v0.3.4-design.md` §13, `alana.md` (status `v0.3.4`, `F-ALANA-14`/`23` ditutup bila lulus, catatan arsip Drive), `versioning.md` §6.3, `CHANGELOG.md`. `git pull --rebase`, commit dengan stage eksplisit.

### Fase 8 — Penutupan
Laporan akhir ringkas: gate G0–G5 dengan bukti, hasil DRV/ARC/CONF + regression, temuan terbuka dengan severity, version ID live dan rollback, daftar file uji yang tertinggal di Drive, lalu **dua pertanyaan: "OK push?" dan "OK tag `v0.3.4`?"** Jangan push atau tag sebelum masing-masing dijawab "ya". Setelah tag, sampaikan ke owner bahwa agen App boleh mulai `gateway-v0.2.0` (D7).

## 4. Kondisi berhenti

- PA live bukan `b3f674e9` saat Fase 0, atau berubah oleh pihak lain sebelum Fase 5.
- Folder id `Khyera` tidak diberikan atau tidak bisa dibuka.
- P0/P1 yang tidak bisa diperbaiki dalam scope `v0.3.4`.
- Regresi pada jalur teks, PDF, spreadsheet, OCR, cashflow, konfirmasi, atau guard dokumen setelah publish: **rollback dulu** ke version ID tercatat, baru lapor.
- Isi file di luar `Khyera` terbaca lewat jalur apa pun, atau ada jalur yang membuat model bisa menulis/menghapus di Drive.
- Ada risiko isi Drive tersimpan di Postgres/n8n di luar TTL yang dirancang.
- MCP n8n, Supabase, atau Drive API tidak dapat diakses setelah 2 percobaan berjarak.

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai ID eksekusi atau output uji. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan. Status `VERIFIED` hanya diberikan owner.
