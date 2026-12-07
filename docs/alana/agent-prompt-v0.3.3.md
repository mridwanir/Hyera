# Prompt Eksekusi Tunggal — HYERA Core `v0.3.3` Alana (untuk agen pelaksana)

> Status brief: DIJALANKAN 5 Desember 2026, hasil: tag `v0.3.3` (`543256b`)

> Dokumen ini adalah **brief** yang dibaca agen. Owner tidak menyalinnya utuh; owner cukup mengetik perintah di bagian *Cara menjalankan* (workspace `D:\Project\Hyera`).
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 4 Desember 2026:** rancangan [v0.3.3-design.md](v0.3.3-design.md) **disetujui** (D1–D8 sesuai usulan, **D6 = maks 5 foto**). Atas keputusan owner, pelaksananya agen lain dengan brief ini (menggantikan "Claude Code" di D8); alur fase, satu sesi uji Telegram, dan OK push/tag tetap sama. Core `v0.3.2` sudah di-tag. Belum ada perubahan live. Mulai dari Fase 0.

## Cara menjalankan

**Antigravity** (slash command hanya dikenali bila diketik owner di awal pesan):

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (disarankan)** | `/plan Baca docs/alana/agent-prompt-v0.3.3.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi v0.3.3 per fase. Jangan mengubah apa pun.` | Rencana dicek sekali sebelum eksekusi. |
| **Pesan 2 (inti)** | `/goal Selesaikan HYERA Core v0.3.3 Alana sesuai brief docs/alana/agent-prompt-v0.3.3.md, dari Fase 0 sampai Fase 8. Berhenti dan menunggu owner hanya di Fase 6 (sesi uji Telegram), di Kondisi Berhenti, dan untuk OK push serta OK tag; menunggu di titik itu bagian dari goal, bukan kegagalan.` | Agen bekerja sampai goal tuntas. |
| Selama berjalan | `/btw <pertanyaan>` | Tanya status tanpa memutus eksekusi. |
| Percakapan panjang | `/compact` | Aman karena progres tercatat di `v0.3.3-design.md` §12 setiap fase. |

**Claude Code** (sesi baru): pesan 1 sama tanpa `/plan` (pakai mode plan); pesan 2: `Kerjakan HYERA Core v0.3.3 Alana sesuai brief docs/alana/agent-prompt-v0.3.3.md dari Fase 0 sampai Fase 8. Berhenti hanya di Fase 6, Kondisi Berhenti, dan untuk OK push serta OK tag.`

**Sengaja tidak dipakai:** agen peninjau terpisah, eksekusi paralel, atau agen kedua yang mengubah n8n. Laporan akhir diverifikasi owner bersama Claude Code dari data n8n sebelum push/tag.

---

Kamu adalah agen pelaksana **HYERA Core `v0.3.3` Alana — OCR & Image Understanding**. Targetnya: `v0.3.3` siap tag dengan intervensi owner seminimal mungkin. Owner hanya terlibat di **satu sesi uji Telegram** (Fase 6) dan **dua OK** (push dan tag).

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/alana/v0.3.3-design.md` — rancangan, skema, perilaku PA, spike S01–S06, skenario OCR-01..12, keputusan D1–D8. **Mengikat.**
2. `docs/aturan-pengembangan.md` — SOP wajib (rollback ID, jebakan MCP n8n, TEMP, git, privasi).
3. `docs/alana/v0.3.2-design.md` §3 dan §12 — pola intake dokumen terbaru (router, stub, `test_b64` harness, `saveDataSuccessExecution: none`) dan pelajaran implementasinya.
4. `docs/alana/alana.md` — aturan data tidak tepercaya, guard dokumen 10 menit, backlog `F-ALANA-*`.
5. `docs/versioning.md` §11 (action policy) dan §12 (gate G0–G5, severity).
6. `tests/alana/sheet_core.js` — `parseLocaleNumber`, `parseDateText` yang dipakai ulang oleh `ocr_core.js`.
7. `db/migrations/*.sql` — skema saat ini (`v0.3.0_001` dokumen, `v0.3.2_001` spreadsheet).
8. `workflows/*.json` — export terbaru, **hanya dibaca** (jangan diedit di laptop).

Konflik antara brief ini dan rancangan: ikuti rancangan, catat di laporan. Bila rancangan tidak bisa diterapkan (mis. hasil spike), pilih alternatif paling konservatif (tidak menulis, jujur ke user), catat sebagai temuan `F-ALANA-xx` (lanjutkan dari **`F-ALANA-20`**; `17`–`19` sudah dipakai), perbarui rancangan, lalu lanjutkan.

## 1. Wewenang (sudah disetujui owner)

- Membaca workflow live, eksekusi, dan nama kredensial lewat MCP n8n.
- Membuat, menjalankan, dan mengarsipkan workflow berawalan `TEMP` (nonaktif, tanpa trigger terjadwal).
- Menjalankan migrasi aditif `db/migrations/v0.3.3_001_ocr_image.sql` lewat workflow `TEMP` Postgres, setelah file migrasi dan rollback-nya ditulis di repo.
- Memanggil model vision OpenAI dengan credential OpenAI **yang sudah ada**, hanya dengan fixture sintetis selama spike dan harness.
- Membuat `Hyera Tool - Extract Image Document` (baru).
- Mengubah lalu **mem-publish** `Hyera Tool - Extract PDF Document`, `Hyera Cleanup - Document Cache Daily`, dan `Hyera Personal Assistant` sesuai rancangan §6, **setelah** rollback ID tercatat dan uji pra-publish lulus.
- Membuat file di repo (migrasi, `tests/alana/ocr_core.js` + uji lokal, generator fixture, dokumen) dan **commit lokal** dengan stage eksplisit.

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, tag, membuat/mengubah credential, menambah env server (mis. `OPENAI_VISION_MODEL` di `.env`/`docker-compose.yml`), mengaktifkan ulang workflow lama, menghapus workflow, menulis baris ke sheet `Transactions` asli, menyentuh `services/`, `apps/`, atau `docs/app/` (milik track gateway/App yang berjalan paralel).

## 2. Aturan keras

- Ikuti `docs/aturan-pengembangan.md`, terutama:
  - Catat `activeVersionId` live **tepat sebelum** mengubah workflow.
  - `addNode` membuang node settings: pasang ulang dengan `setNodeSettings`, verifikasi dengan `get_workflow_details` (`connections`, `errorWorkflow`, `alwaysOutputData`, `retryOnFail`).
  - Tidak boleh ada `{{` atau `}}` di teks SQL maupun jsCode. `queryReplacement`: setiap nilai di dalam `{{ … }}`.
- Pelajaran `v0.3.2` yang berlaku:
  - `require('zlib')` dan modul bawaan lain diblokir di Code node; logika harus JavaScript murni.
  - Di Code node, `pairedItem` merujuk ke input node itu sendiri; untuk menelusuri ke item sumber pakai `$('Nama Node').itemMatching(i)`.
  - Jalur uji tanpa Telegram memakai `test_b64` yang **hanya aktif** bila `source_ref` berawalan `test:`.
  - Workflow ekstraksi memakai `saveDataSuccessExecution: none`; harness membaca hasil dari output sub-workflow, bukan dari riwayat eksekusinya.
- **Gambar tidak pernah disimpan** di Postgres, repo, log, atau laporan. Hanya teks OCR (24 jam), kandidat (24 jam), dan metadata.
- **Fixture 100% sintetis**: buat dengan Pillow lewat `tests/alana/make_ocr_fixtures.py` ke `tests/alana/fixtures/images/` (sudah diabaikan git). Jangan memakai foto struk asli, wajah, atau dokumen pribadi.
- Kuitansi **tidak pernah** ditulis ke ledger tanpa perintah user + konfirmasi (D5). Buktikan dengan OCR-01 dan OCR-10.
- Model tidak boleh bisa mengonfirmasi sendiri (pelajaran `F-ALANA-09`).
- Setiap konfirmasi uji dibalas **batal**, kecuali OCR-02 (dicatat ke `Transactions_test` atau baris `uji …` yang lalu dihapus/dibersihkan sesuai pola `v0.3.1`).
- Pastikan draft = versi aktif sebelum Fase 8 (`push_workflows.sh` mengekspor draft).

## 3. Rencana kerja dan kriteria selesai per fase

Isi `v0.3.3-design.md` §12 dengan ✅ dan bukti (ID eksekusi, version ID baru dan rollback, hasil `x/y`, tanggal absolut) **setiap kali satu fase selesai**.

### Fase 0 — Preflight (G0)
- `git pull --rebase`; working tree bersih (abaikan `docs/skill/`).
- Catat rollback ID live: PA, Extract PDF, Cleanup (rujukan ekspor `a1442e1`: PA `8bcd965c`, Cleanup `666c5255`; Extract PDF tidak berubah sejak `v0.3.0`). Pakai nilai live, bukan rujukan ini.
- Cek node OpenAI di n8n 2.48.7 (`get_node_types`): resource `image`, operasi analyze, input binary, opsi model; cek HTTP Request dengan predefined credential OpenAI.
- Cek struktur `message.photo[]` dan `media_group_id` dari satu eksekusi PA lama bila ada (tanpa menyalin isi pesan).
- **Selesai bila:** tabel preflight tercatat di §12.

### Fase 1 — Fixture & spike S01–S06
- Generator fixture sintetis (struk jelas, struk miring/buram, struk dengan pajak 10%, dokumen 1 halaman, PDF scan 3 dan 7 halaman tanpa layer teks, `.jpg` palsu, gambar hitam, foto pemandangan sintetis, gambar berisi instruksi).
- Jalankan S01–S06 lewat TEMP; catat hasil, latensi, dan fallback yang dipilih.
- **Selesai bila:** hasil dan keputusan fallback tercatat; rancangan diperbarui bila perlu.

### Fase 2 — Logika deterministik
- `tests/alana/ocr_core.js` + `test_ocr_core.js`: validasi skema output vision, urai ulang nominal/tanggal dari `kutipan`, cek `qty × harga` vs total, penanda confidence (D3 = 0,8), potong teks per halaman, deteksi magic bytes, hitung batas album (D6 = 5).
- **Selesai bila:** semua uji lokal lulus; `test_alana_core` 12/12, `test_finance_core` 7/7, `test_sheet_core` 34/34 tetap lulus.

### Fase 3 — Migrasi
- `v0.3.3_001_ocr_image.sql` + rollback sesuai rancangan §4, ditambah kolom `media_group_id` di `hyera_document_logs` untuk D6. RLS + REVOKE untuk tabel baru.
- Jalankan lewat TEMP; verifikasi skema, constraint, dan bahwa baris lama tetap utuh.

### Fase 4 — Komponen baru
- `Hyera Tool - Extract Image Document` (rancangan §3.1) dan cabang OCR di Extract PDF untuk `empty_or_scanned`; purge `hyera_document_extractions` di Cleanup.
- Harness TEMP untuk OCR-01..12 (bagian yang bisa diuji tanpa Telegram).
- **Selesai bila:** harness lulus; eksekusi sukses ekstraksi tidak tersimpan; `errorWorkflow` dan `callerPolicy` terpasang.

### Fase 5 — Integrasi PA & publish
- PA: `Has Photo?`, `Prepare Image Input`, router 3 arah, batas album D6, prompt bagian 10, teks `Reply Unsupported Message` diperbarui (`F-ALANA-19`).
- Uji pra-publish, lalu publish berurutan: Extract Image → Extract PDF → Cleanup → PA.
- Smoke: teks biasa, satu PDF teks, satu spreadsheet, tanpa regresi.
- **Selesai bila:** version ID baru dan rollback tercatat.

### Fase 6 — Satu sesi uji Telegram owner (STOP dan tunggu)
Kirim **satu** pesan ke owner berisi:
1. Daftar uji berurutan dengan **nama file fixture** (path lokal di laptop), kalimat persis yang diketik, dan balasan yang diharapkan: OCR-01, OCR-02 (catat → "ya", lalu bersihkan), OCR-03, OCR-05, OCR-06, OCR-09, OCR-10 (+ "catat pengeluaran uji 1000 cash" dalam 10 menit → konfirmasi → "batal"), OCR-11, satu album 6 foto (5 diproses, 1 diberi tahu), dan regresi DOC-01 + SHEET-02.
2. Aksi server: `push_workflows.sh` (perintah siap salin) setelah uji.

Setelah owner menjawab, verifikasi setiap uji dari eksekusi n8n, `hyera_document_logs`, `hyera_document_extractions`, `hyera_action_log`, dan `hyera_pending_confirmations`, bukan dari klaim chat. Bersihkan data uji.

### Fase 7 — Regression, tinjauan mandiri, dokumentasi (G2–G5)
- Regression `v0.3.0`–`v0.3.2` (PDF, spreadsheet, cashflow, guard 10 menit).
- Tinjau workflow live terhadap rancangan §3–§8; catat selisih sebagai P0–P3, perbaiki P0/P1.
- Draft = versi aktif; arsipkan semua TEMP.
- Perbarui `v0.3.3-design.md` §12, `alana.md`, `versioning.md` §6.3, `CHANGELOG.md`, README bila perlu. `git pull --rebase`, commit dengan stage eksplisit.

### Fase 8 — Penutupan
Laporan akhir ringkas: gate G0–G5 dengan bukti, hasil OCR-01..12 + regression, temuan terbuka dengan severity, version ID live dan rollback, lalu **dua pertanyaan: "OK push?" dan "OK tag `v0.3.3`?"** Jangan push atau tag sebelum masing-masing dijawab "ya".

## 4. Kondisi berhenti

- P0/P1 yang tidak bisa diperbaiki dalam scope `v0.3.3`.
- Regresi pada jalur PDF, spreadsheet, cashflow, guard dokumen, atau Telegram setelah publish: **rollback dulu** ke version ID tercatat, baru lapor.
- Model vision tidak tersedia lewat credential yang ada, atau butuh env/credential baru.
- Ada risiko gambar atau isi pribadi tersimpan di luar TTL yang dirancang.
- MCP n8n atau Supabase tidak dapat diakses setelah 2 percobaan berjarak.

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai ID eksekusi atau output uji. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan. Status `VERIFIED` hanya diberikan owner.
