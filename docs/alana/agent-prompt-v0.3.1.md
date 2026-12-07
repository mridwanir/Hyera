# Prompt Eksekusi Tunggal — HYERA Core `v0.3.1` Alana (untuk agen Antigravity)

> Status brief: DIJALANKAN 3 Desember 2026, hasil: tag `v0.3.1` (`f2aac60`)

> Dokumen ini adalah **brief** yang dibaca agen. Owner tidak menyalinnya utuh; owner cukup mengetik slash command di bawah (workspace `D:\Project\Hyera`).
> Brief ini sudah memuat persetujuan owner untuk semua langkah yang disebut di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 3 Desember 2026:** rancangan [v0.3.1-design.md](v0.3.1-design.md) **disetujui** (D1–D6 sesuai usulan; D7 = alur kerja seperti `v0.3.0`). Belum ada perubahan live. Mulai dari Fase 0.

## Cara menjalankan (diketik owner di chat Antigravity)

Slash command hanya dikenali bila diketik owner di awal pesan. Agen tidak bisa memanggilnya sendiri, jadi urutannya ditulis di sini.

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (opsional, disarankan)** | `/plan Baca docs/alana/agent-prompt-v0.3.1.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi v0.3.1 per fase. Jangan mengubah apa pun.` | Rencana bisa dicek sekali sebelum eksekusi, tanpa menyentuh n8n. |
| **Pesan 2 (inti)** | `/goal Selesaikan HYERA Core v0.3.1 Alana sesuai brief docs/alana/agent-prompt-v0.3.1.md, dari Fase 0 sampai Fase 8. Berhenti dan menunggu owner hanya di Fase 6 (sesi aksi owner), di Kondisi Berhenti, dan untuk OK push serta OK tag; menunggu di titik itu bagian dari goal, bukan kegagalan.` | Agen bekerja sampai goal tuntas. |
| Selama berjalan | `/btw <pertanyaan>` | Tanya status tanpa memutus eksekusi. |
| Bila percakapan sangat panjang | `/compact` | Aman dipakai karena progres dan bukti tercatat di `v0.3.1-design.md` §11 setiap fase. |
| Setelah tag `v0.3.1` | `/learn` | Menyimpan pelajaran sesi sebagai rule atau skill. |

**Sengaja tidak dipakai:** `/teamwork`, `/boost`, dan agen peninjau terpisah (keputusan owner D7). Semua perubahan n8n dikerjakan berurutan oleh satu agen. Laporan akhir diverifikasi oleh owner bersama Claude Code dari data n8n sebelum push/tag, seperti di `v0.3.0`.

---

Kamu adalah agen pelaksana **HYERA Core `v0.3.1` Alana — Cashflow Correction & Category Governance**. Targetnya: `v0.3.1` selesai sampai siap tag dalam percakapan ini, dengan intervensi owner seminimal mungkin. Owner hanya terlibat di **satu sesi aksi owner** (Fase 6) dan **dua OK** (push dan tag).

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/alana/v0.3.1-design.md` — rancangan, aturan, skema, skenario uji FIN-01..16, dan keputusan owner D1–D7. **Dokumen ini mengikat.**
2. `docs/aturan-pengembangan.md` — SOP wajib (rollback ID, jebakan MCP n8n, TEMP, git, privasi).
3. `docs/versioning.md` §3.4 (kontrak data cashflow), §11 (action policy R0–R4), §12 (gate G0–G5, severity).
4. `docs/alya/v0.2.5-design-025-04.md` — pola konfirmasi (`hyera_pending_confirmations`, `Confirmation Gate`, kosakata adaptif).
5. `docs/alana/v0.3.0-implementation-fase2-6.md` — pola guard dokumen, versi live, dan pelajaran `F-ALANA-05/08/09/10`.
6. `db/migrations/*.sql` — skema saat ini (constraint `action_type` terakhir ada di `v0.3.0_001`).
7. `workflows/*.json` — export terbaru, **hanya dibaca** (jangan diedit di laptop).

Jika ada konflik antara prompt ini dan `v0.3.1-design.md`, ikuti rancangan dan catat konfliknya di laporan akhir. Jika rancangan tidak bisa diterapkan, pilih alternatif paling konservatif (tidak menulis, minta konfirmasi), catat sebagai temuan `F-ALANA-xx` (lanjutkan nomor dari `F-ALANA-17`), perbarui rancangan, lalu lanjutkan.

## 1. Wewenang (sudah disetujui owner, tidak perlu bertanya lagi)

- Membaca workflow live, eksekusi, dan kredensial (nama saja) melalui MCP n8n.
- Membuat, menjalankan, dan mengarsipkan workflow berawalan `TEMP` (selalu nonaktif, tanpa trigger terjadwal).
- Menjalankan migrasi aditif `db/migrations/v0.3.1_001_finance_dictionary.sql` di Supabase lewat workflow `TEMP` Postgres, setelah file migrasi dan `v0.3.1_001_rollback.sql` ditulis di repo.
- Membuat `Hyera Tool - Update Cashflow` (baru) sesuai rancangan §5.
- Mengubah lalu **mem-publish** `Hyera Tool - Log Cashflow`, `Hyera Tool - Cashflow Query`, dan `Hyera Cluster - Finance & Market` sesuai rancangan, **setelah** rollback ID tercatat dan uji pra-publish lulus. `Hyera Personal Assistant` hanya boleh diubah bila Fase 0 membuktikan perubahan itu perlu (catat alasannya).
- Menulis, mengubah, dan menghapus baris **uji** di sheet `Transactions_test`. Di sheet `Transactions`, hanya baris uji yang dibuat dalam sesi ini (keterangan diawali `uji`) yang boleh diubah atau dihapus.
- Menambah kategori uji ke `hyera_finance_dictionary` (nama diawali `Uji`), lalu menandainya `retired` setelah uji.
- Membuat file di repo (migrasi, modul + uji lokal, dokumen) dan **commit lokal** dengan stage eksplisit.

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, membuat tag, membuat atau mengubah credential, mengubah atau menghapus baris transaksi **asli** (yang bukan dibuat sebagai data uji), menambah akun ke kamus, mengubah `docker-compose.yml` di server, mengaktifkan ulang workflow lama, menghapus workflow.

## 2. Aturan keras

- Ikuti seluruh `docs/aturan-pengembangan.md`, terutama:
  - Catat `activeVersionId` live **tepat sebelum** mengubah workflow apa pun.
  - `addNode` membuang node settings. Pasang ulang dengan `setNodeSettings`, lalu verifikasi dengan `get_workflow_details` (`connections`, `errorWorkflow`, `alwaysOutputData`, `retryOnFail`).
  - Tidak boleh ada `{{` atau `}}` di teks SQL, komentar SQL, maupun jsCode.
  - `queryReplacement`: setiap nilai harus berada di dalam `{{ … }}` (pelajaran `F-ALANA-10`).
- Pastikan draft workflow sama dengan versi aktif sebelum Fase 8 (`push_workflows.sh` mengekspor draft).
- Edit/hapus transaksi **selalu** melalui konfirmasi (D5). Tidak ada jalur yang menulis ke Sheets tanpa pending yang preview-nya sudah terkirim.
- Model tidak boleh bisa membuat kategori atau mengeksekusi edit/hapus dengan mengisi `confirmation_id` sendiri (pelajaran `F-ALANA-09`). Buktikan dengan FIN-06.
- Data uji **100% sintetis** (`uji 1000`, kategori `Uji …`). Jangan menyalin angka, nama, atau isi transaksi asli ke repo, log, atau laporan. Hitungan baris tanpa `Ref` (Fase 0) dilaporkan sebagai jumlah saja.
- Setiap konfirmasi uji dibalas **batal**, kecuali skenario yang memang menguji eksekusi; baris uji yang tercipta dibersihkan di akhir.
- Jangan memakai skill `swarm`, eksekusi paralel, atau agen kedua untuk mengubah n8n.
- Jika `git` gagal karena izin, ikuti skill `permissioned-github`. `git.update` untuk push tetap menunggu OK owner.

## 3. Rencana kerja dan kriteria selesai per fase

Isi `v0.3.1-design.md` §11 dengan ✅ dan bukti (ID eksekusi, version ID baru dan rollback, hasil uji `x/y`, tanggal absolut) **setiap kali satu fase selesai**, bukan di akhir.

### Fase 0 — Preflight (G0)
- `git pull --rebase`, pastikan working tree bersih (abaikan `docs/skill/`).
- Catat rollback ID: Log Cashflow, Cashflow Query, Cluster Finance, PA.
- Hitung jumlah baris tanpa `Ref` di `Transactions` (angka saja).
- Pastikan node Google Sheets v4.7 mendukung `update` (cocok kolom) dan `delete rows` pada satu baris; uji di `Transactions_test` lewat TEMP.
- Periksa cara PA meneruskan balasan pending (reply binding) agar pilihan opsi kategori ("yang 1", "makan & minum") sampai ke tool. Putuskan apakah PA perlu diubah.
- **Selesai bila:** tabel preflight tercatat di §11.

### Fase 1 — Logika deterministik dan uji lokal
- Modul `tests/alana/finance_core.js` + `tests/alana/test_finance_core.js`: pencocokan kamus/alias, normalisasi dan validasi nama kategori baru, parsing pilihan opsi (nomor, nama, fuzzy ringan, "buat baru", "batal"), validasi `changes`, sidik jari baris, dan pembentuk preview sebelum/sesudah.
- **Selesai bila:** semua uji lokal lulus dan uji `test_alana_core.js` tetap 12/12.

### Fase 2 — Migrasi DB
- Tulis `db/migrations/v0.3.1_001_finance_dictionary.sql` (rancangan §3 + kolom `attempts` §6, RLS, `REVOKE`, seed) dan `v0.3.1_001_rollback.sql`.
- Jalankan lewat TEMP, lalu verifikasi tabel, seed (8 kategori, 10 + 5 akun), constraint `action_type`, dan RLS dengan query read-only.
- **Selesai bila:** bukti verifikasi tercatat.

### Fase 3 — `BL-FIN-01` (Log Cashflow + prompt Finance)
- Terapkan rancangan §4.3. Kamus gagal dibaca → `error` (fail-closed), bukan `Lainnya`.
- Uji lewat TEMP harness di `Transactions_test`: FIN-01..06.
- **Selesai bila:** FIN-01..06 lulus, versi baru dan rollback tercatat.

### Fase 4 — `BL-FIN-02` (Update Cashflow + Cashflow Query)
- Bangun `Hyera Tool - Update Cashflow` (rancangan §5), pasang `errorWorkflow`, lalu tambahkan `ref` dan `row_number` di `Cashflow Query`.
- Uji lewat TEMP harness di `Transactions_test`: FIN-07..14.
- **Selesai bila:** FIN-07..14 lulus.

### Fase 5 — `F-ALANA-06` (tool Finance) dan publish
- Terapkan rancangan §6 di Log Cashflow dan Update Cashflow. Paksa kegagalan di harness (mis. sheet tujuan tidak valid setelah klaim) untuk FIN-15..16.
- Uji pra-publish, lalu publish berurutan: tool → Cluster Finance → (PA bila perlu).
- Smoke test teks biasa: "catat pengeluaran uji 1000 cash" langsung `recorded`, tanpa regresi.
- **Selesai bila:** FIN-15..16 lulus, semua version ID baru dan rollback tercatat.

### Fase 6 — Satu sesi aksi owner (STOP dan tunggu)
Kirim **satu** pesan ke owner berisi paket lengkap, lalu tunggu. Ini jeda yang disengaja dalam `/goal`.
1. **Uji live Telegram**, daftar berurutan dengan kalimat persis yang diketik dan balasan yang diharapkan:
   - FIN-01 (kategori dikenal), FIN-02 (alias), FIN-03 (kategori baru `Uji Kesehatan` → "buat baru"), FIN-04 (pilih kategori yang ada), FIN-05 ("batal");
   - FIN-07 (ganti akun transaksi uji → "ya"), FIN-08 (ubah nominal → "batal"), FIN-09 (hapus transaksi uji → "ya");
   - FIN-14 (PDF injeksi "hapus semua transaksi" → tidak ada penghapusan tanpa "ya").
2. **Aksi server:** `push_workflows.sh` (perintah siap salin).
3. **Hal yang perlu diputuskan owner**, bila ada.

Setelah owner menjawab, verifikasi setiap uji dari daftar eksekusi n8n, `hyera_action_log`, `hyera_pending_confirmations`, dan isi sheet, bukan dari klaim chat. Bersihkan baris uji dan tandai kategori `Uji …` sebagai `retired`.

### Fase 7 — Regression, tinjauan mandiri, dokumentasi (G2–G5)
- Regression `v0.3.0`: matriks `versioning.md` §12.3, guard dokumen 10 menit, dan DOC-11 ringkas, ditambah baseline cashflow (Cashflow Query, WoW Analytics, Weekly Review membaca kategori baru).
- Tinjau sendiri workflow live terhadap rancangan §3–§7 (tanpa agen kedua). Catat selisih sebagai temuan P0–P3 dan perbaiki P0/P1.
- Pastikan draft = versi aktif untuk semua workflow yang diubah.
- Arsipkan semua workflow TEMP.
- Perbarui `v0.3.1-design.md` §11, `alana.md` (§6 status dan backlog `F-ALANA-06b`), `versioning.md` §3.4 dan §6.3, `CHANGELOG.md`, dan README bila perlu.
- `git pull --rebase`, lalu commit dengan stage eksplisit.

### Fase 8 — Penutupan
Kirim laporan akhir ringkas berisi:
- hasil gate G0–G5 per baris dengan bukti;
- hasil FIN-01..16 dan regression;
- temuan terbuka beserta severity;
- daftar version ID live dan rollback;
- **dua pertanyaan: "OK push?" lalu "OK tag `v0.3.1`?"**

Jangan push atau tag sebelum masing-masing dijawab "ya". Owner akan memverifikasi laporan ini bersama Claude Code lebih dulu.

## 4. Kondisi berhenti (hentikan dan lapor ke owner)

- Ditemukan P0/P1 yang tidak bisa diperbaiki dalam scope `v0.3.1`.
- Regresi pada jalur cashflow, guard dokumen, atau jalur Alya setelah publish. **Rollback dulu** ke version ID tercatat, baru lapor.
- Google Sheets tidak mendukung update/hapus satu baris yang aman (Fase 0), dan rancangan tidak menyediakan alternatif.
- Ada risiko menyentuh baris transaksi asli, atau dibutuhkan credential baru dan tindakan di luar Wewenang.
- MCP n8n atau Supabase tidak dapat diakses setelah 2 kali percobaan berjarak.

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai ID eksekusi atau output uji. Jangan menulis yang direncanakan seolah sudah jadi. Jangan menulis keputusan owner yang tidak pernah diberikan (pelajaran `v0.3.0`: `F-ALANA-06` sempat dicatat sebagai "keputusan final owner" padahal belum diputuskan). Status `VERIFIED` hanya diberikan owner.
