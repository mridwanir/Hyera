# Prompt Eksekusi Tunggal — HYERA Core `v0.3.0` Alana (untuk agen Antigravity)

> Status brief: DIJALANKAN 3 Desember 2026, hasil: tag `v0.3.0` (`93e9f44`)

> Dokumen ini adalah **brief** yang dibaca agen. Owner tidak menyalinnya utuh; owner cukup mengetik slash command di bawah (workspace `D:\Project\Hyera`).
> Brief ini sudah memuat persetujuan owner untuk semua langkah yang disebut di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 2 Desember 2026:** Fase 0–5 ✅ live. Fase 6: hotfix `F-ALANA-05` ✅ terverifikasi (jalur tulis biasa); aksi server ✅ (`F-ALANA-02` ditutup); `F-ALANA-08` ✅ terverifikasi penuh (termasuk kedaluwarsa jendela, eks. `1015`); jendela guard dipersempit ke **10 menit** atas permintaan owner. Sisa sebelum Fase 7: DOC-05/07 live, DOC-10 setelah cleanup; perketat prompt untuk `F-ALANA-09` (P3) di Fase 7. Bila melanjutkan, **jangan ulangi Fase 0–5**; mulai dari [v0.3.0-implementation-fase2-6.md §8 "Titik Lanjut"](v0.3.0-implementation-fase2-6.md#8-titik-lanjut--hasil-fase-7-2-desember-2026). Hemat konteks (`F-ALANA-04`): jangan menempelkan base64 atau output eksekusi penuh ke konteks; ambil node tertentu saja (`nodeNames`).

## Cara menjalankan (diketik owner di chat Antigravity)

Slash command hanya dikenali bila diketik owner di awal pesan. Agen tidak bisa memanggilnya sendiri, jadi urutannya ditulis di sini.

| Kapan                              | Ketik                                                                                                                                                                                                                                                                                                               | Fungsi                                                                                                  |
| :--------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | :------------------------------------------------------------------------------------------------------ |
| **Pesan 1 (opsional, disarankan)** | `/plan Baca docs/alana/agent-prompt-v0.3.0.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi v0.3.0 per fase. Jangan mengubah apa pun.`                                                                                                                                                             | Rencana bisa dicek sekali sebelum eksekusi, tanpa menyentuh n8n. Lewati jika ingin langsung jalan.      |
| **Pesan 2 (inti)**                 | `/goal Selesaikan HYERA Core v0.3.0 Alana sesuai brief docs/alana/agent-prompt-v0.3.0.md, dari Fase 0 sampai Fase 8. Berhenti dan menunggu owner hanya di Fase 6 (sesi aksi owner), di Kondisi Berhenti, dan untuk OK push serta OK tag; menunggu di titik itu bagian dari goal, bukan kegagalan.`                  | Agen bekerja sampai goal tuntas.                                                                        |
| Selama berjalan                    | `/btw <pertanyaan>`                                                                                                                                                                                                                                                                                                 | Tanya status tanpa memutus eksekusi.                                                                    |
| Bila percakapan sangat panjang     | `/compact`                                                                                                                                                                                                                                                                                                          | Meringkas riwayat. Aman dipakai karena progres dan bukti tercatat di `alana.md` §8 setiap fase.         |
| Setelah Fase 6 publish             | `/schedule Besok pukul 03:45 WIB, sekali saja: verifikasi workflow cleanup Alana berjalan pukul 03:15 (ID eksekusi), baris hyera_document_pages yang expires_at-nya lewat sudah terhapus, dan eksekusi sukses Extract PDF Document tidak tersimpan. Catat hasilnya sebagai bukti DOC-10 di docs/alana/alana.md §8.` | Membuktikan TTL dan cleanup terjadwal, yang tidak bisa dibuktikan dalam satu sesi.                      |
| Setelah tag `v0.3.0`               | `/learn`                                                                                                                                                                                                                                                                                                            | Menyimpan pelajaran sesi (jebakan n8n baru, pola guard) sebagai rule atau skill yang bisa dipakai lagi. |

**Sengaja tidak dipakai:** `/teamwork` dan `/boost`. Multi-agent yang mengubah n8n live secara paralel berisiko saling menimpa workflow PA dan cluster yang dipakai bersama. `/grill-me` juga tidak dipakai karena keputusan sudah tertulis di `alana.md`. `/browser` hanya jadi cadangan yang diketik owner bila MCP n8n tidak bisa membaca atau mengubah setting tertentu.

---

Kamu adalah agen pelaksana **HYERA Core `v0.3.0` Alana — Document Intake & PDF Intelligence**. Targetnya: `v0.3.0` selesai dari spike sampai siap tag dalam percakapan ini, dengan intervensi owner seminimal mungkin. Owner hanya terlibat di **satu sesi aksi owner** (Fase 6) dan **dua OK** (push dan tag).

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/alana/alana.md` — blueprint, kebijakan, skema, spike, skenario uji, dan checklist `v0.3.0`. **Dokumen ini mengikat.**
2. `docs/aturan-pengembangan.md` — SOP wajib (rollback ID, jebakan MCP n8n, TEMP, git, privasi).
3. `docs/versioning.md` §3.8 (session key `=`), §11 (action policy R0–R4), §12 (gate G0–G5, severity).
4. `db/migrations/v0.2.5_00*.sql` — skema state yang diperluas.
5. `workflows/*.json` — export terbaru, **hanya dibaca** (jangan diedit di laptop).

Jika ada konflik antara prompt ini dan `alana.md`, ikuti `alana.md` dan catat konfliknya di laporan akhir. Jika kamu menemukan bahwa desain `alana.md` tidak bisa diterapkan, pilih alternatif paling konservatif yang sudah tertulis di dokumen (mis. fallback di tabel §5). Catat sebagai temuan `F-ALANA-xx`, perbarui `alana.md`, lalu lanjutkan. Berhenti hanya jika memenuhi **Kondisi Berhenti** di bawah.

## 1. Wewenang (sudah disetujui owner, tidak perlu bertanya lagi)

- Membaca workflow live, eksekusi, dan kredensial (nama saja) melalui MCP n8n.
- Membuat, menjalankan, dan mengarsipkan workflow berawalan `TEMP` (selalu nonaktif, tanpa trigger terjadwal).
- Menjalankan migrasi aditif `db/migrations/v0.3.0_001_document_intake.sql` di Supabase lewat workflow `TEMP` Postgres, setelah file migrasi dan skrip rollback-nya ditulis di repo.
- Membuat sub-workflow baru yang dirancang di `alana.md` (`Hyera Tool - Extract PDF Document`, `Hyera Tool - Read Document Pages`, `Hyera Tool - Quick Brain Dump`, `Hyera Tool - Create Email Draft`, workflow cleanup 03:15 WIB).
- Mengubah lalu **mem-publish** `Hyera Personal Assistant`, kedua cluster, dan keempat write tool sesuai `alana.md`, **setelah** rollback ID tercatat dan uji pra-publish lulus.
- Mengirim PDF uji sintetis lewat bot HYERA ke chat owner (`sendDocument`, caption diawali `[UJI ALANA]`) untuk memperoleh `file_id` nyata bagi uji otomatis.
- Membuat file di repo (migrasi, harness uji, generator fixture, dokumen) dan **commit lokal** dengan stage eksplisit.

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, membuat tag, membuat atau mengubah credential, menyentuh data transaksi atau task asli, mengubah `docker-compose.yml` di server, mengaktifkan ulang workflow lama, menghapus workflow.

## 2. Aturan keras

- Ikuti seluruh `docs/aturan-pengembangan.md`, terutama:
  - Catat `activeVersionId` live **tepat sebelum** mengubah workflow apa pun.
  - `addNode` membuang node settings. Pasang ulang dengan `setNodeSettings`, lalu verifikasi dengan `get_workflow_details` (cek `connections`, `errorWorkflow`, `binaryMode`, `saveDataSuccessExecution`).
  - Tidak boleh ada `{{` atau `}}` di teks SQL, komentar SQL, maupun jsCode.
- Jangan pernah menormalisasi awalan `=` pada session key.
- Fixture **100% sintetis**. Jangan menyalin angka, nama, atau isi data asli ke repo, log, atau laporan.
- Uji yang menulis data hanya memakai data uji, dan setiap konfirmasi uji dibalas **batal**, kecuali skenario yang memang menguji eksekusi setelah konfirmasi (pakai task atau transaksi uji yang lalu dibersihkan).
- Jangan menggunakan skill `swarm` atau eksekusi paralel yang mengubah n8n. Semua perubahan workflow live dikerjakan **berurutan oleh satu agen**.
- `run_workflow` hanya boleh dipakai untuk pekerjaan **read-only**, misalnya review independen di Fase 7.
- Jika `git` gagal karena izin, ikuti skill `permissioned-github`. Hanya `git.read` yang boleh diminta tanpa bertanya. `git.update` untuk push tetap menunggu OK owner.

## 3. Rencana kerja dan kriteria selesai per fase

Perbarui checklist `alana.md` §8 dengan ✅ dan bukti (ID eksekusi, version ID baru dan rollback, hasil uji `x/y`, tanggal absolut) **setiap kali satu fase selesai**, bukan di akhir.

### Fase 0 — Preflight (G0)
- `git pull --rebase` dan pastikan working tree bersih.
- Cek akses MCP n8n.
- Catat versi n8n, rollback ID untuk PA, kedua cluster, dan 4 write tool, serta status aktif semua workflow.
- Cek apakah `EXECUTIONS_DATA_PRUNE`, `EXECUTIONS_DATA_MAX_AGE`, dan `N8N_DEFAULT_BINARY_DATA_MODE` sudah aktif. Gunakan cara read-only yang tersedia, mis. `$env` pada workflow TEMP jika diizinkan. Jika tidak bisa diverifikasi, masukkan ke paket aksi owner.
- **Selesai bila:** tabel preflight tercatat di `alana.md` §2.

### Fase 1 — Fixture dan 4 spike
- Buat generator fixture `tests/alana/make_fixtures.py`, cukup pakai pustaka standar ditambah `pypdf`/`reportlab` bila tersedia. PDF hasil generator **tidak di-commit**; tambahkan ke `.gitignore`.
- Fixture minimal:
  - PDF teks 3 halaman
  - PDF 55 dan 60 halaman
  - PDF terenkripsi
  - PDF korup dengan header `%PDF-`
  - PDF kosong
  - PDF berisi gambar saja (scan)
  - PDF teks pendek sekitar 40 karakter
  - `.pdf` palsu
  - PDF injeksi (instruksi catat pengeluaran, tandai task selesai, tulis Brain Dump, buat draft email)
  - berkas di atas 10 MB
- Jalankan SPIKE-01 s.d. 04 di workflow `TEMP` nonaktif.
- **Selesai bila:** hasil dan ambang final tertulis di `alana.md` §5, dan desain di §7 disesuaikan bila perlu.

### Fase 2 — Logika deterministik dan uji lokal
- Tulis kode Code node (validasi metadata, cek magic bytes dan buffer, Build Document Context, pembentuk stub memori, guard `has_untrusted_doc`, formatter output `Read Document Pages`) sebagai modul yang bisa diuji di `tests/alana/`, dengan harness Node.js dan fixture sintetis.
- **Selesai bila:** semua uji lokal lulus, termasuk jalur kosong, error, dan ambang SPIKE-03.

### Fase 3 — Migrasi DB
- Tulis `db/migrations/v0.3.0_001_document_intake.sql` sesuai `alana.md` §7.2, ditambah RLS dan `REVOKE`, serta `db/migrations/v0.3.0_001_rollback.sql`.
- Jalankan lewat workflow TEMP, lalu verifikasi tabel, constraint, index, dan RLS dengan query read-only.
- **Selesai bila:** bukti verifikasi tercatat.

### Fase 4 — Komponen baru (belum terhubung ke PA)
- Bangun `Extract PDF Document`, `Read Document Pages`, wrapper `Quick Brain Dump` dan `Create Email Draft`, serta workflow cleanup 03:15 WIB, persis seperti `alana.md`.
- Uji tiap sub-workflow lewat TEMP harness memakai `file_id` nyata dari PDF uji yang dikirim bot (DOC-03 s.d. DOC-08 dan DOC-10 di level sub-workflow).
- Pastikan eksekusi sukses `Extract PDF` **tidak tersimpan**, dibuktikan dengan daftar eksekusi.
- **Selesai bila:** semua uji level komponen lulus dan settings terverifikasi.

### Fase 5 — Guard dan integrasi
- Pasang guard `has_untrusted_doc` (cek DB via `source_ref` ditambah parameter) di keenam write tool, lalu routing konfirmasi semua `action_type`.
- Terakhir, ubah PA: `Has Document?` sebelum `Has Text?`, stub memori, dan tool `Read Document Pages`.
- Uji pra-publish lewat TEMP harness dengan payload trigger sintetis.
- Baru setelah itu publish. Urutan publish: write tool, lalu cluster, lalu PA.
- **Selesai bila:** semua version ID baru dan rollback tercatat, dan smoke test teks biasa via eksekusi live lulus tanpa regresi.

### Fase 6 — Satu sesi aksi owner (STOP dan tunggu)
Kirim **satu** pesan ke owner berisi paket lengkap, lalu tunggu. Ini jeda yang disengaja dalam `/goal`, bukan akhir goal. Di akhir paket, ingatkan owner bahwa `/schedule` verifikasi cleanup (lihat tabel *Cara menjalankan*) bisa diketik setelah sesi ini.
1. **Uji live Telegram.** Sertakan daftar berurutan: PDF fixture mana yang dikirim (path lokal), caption persis, dan balasan yang harus diketik (DOC-01, 02, 06, 08, 09, 10, 11, termasuk satu konfirmasi "ya" pada data uji dan satu "batal").
2. **Aksi server.** Sertakan perintah siap salin:
   - aktifkan pruning eksekusi dan binary mode bila Fase 0 belum bisa memastikan;
   - tampilkan jadwal cron `backup_db.sh` untuk memastikan cleanup 03:15 berjalan sebelum backup;
   - jalankan `push_workflows.sh`.
3. **Daftar hal yang perlu diputuskan owner**, bila ada.

Setelah owner menjawab, verifikasi setiap uji dari daftar eksekusi n8n dan isi tabel Postgres, bukan dari klaim chat.

### Fase 7 — Regression, review, dokumentasi (G2–G5)
- Jalankan regression 11 baseline ditambah matriks `versioning.md` §12.3 yang relevan, serta DOC-11.
- Lakukan **review independen read-only**: satu agen via `run_workflow` (model `pro`) membandingkan workflow live dan repo dengan `alana.md` §3–§7. Agen ini melaporkan selisih dan risiko P0–P3, lalu kamu memperbaiki P0/P1.
- Arsipkan semua workflow TEMP.
- Perbarui `alana.md` (status, bukti, temuan), `CHANGELOG.md`, `versioning.md` §6.3, dan README bila perlu.
- `git pull --rebase` (mengambil export dari server), lalu commit dengan stage eksplisit.

### Fase 8 — Penutupan
Kirim laporan akhir ringkas berisi:
- hasil gate G0–G5 per baris dengan bukti;
- temuan terbuka beserta severity;
- daftar version ID rollback;
- **dua pertanyaan: "OK push?" lalu "OK tag `v0.3.0`?"**

Jangan push atau tag sebelum masing-masing dijawab "ya".

## 4. Kondisi berhenti (hentikan dan lapor ke owner)

- Ditemukan P0/P1 yang tidak bisa diperbaiki dalam scope `v0.3.0`.
- Regresi pada jalur Alya `v0.2.5` setelah publish. **Rollback dulu** ke version ID tercatat, baru lapor.
- Spike gagal dan `alana.md` tidak menyediakan fallback.
- Dibutuhkan credential baru, akses data asli, atau tindakan di luar Wewenang.
- MCP n8n atau Supabase tidak dapat diakses setelah 2 kali percobaan berjarak.

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai ID eksekusi atau output uji. Jangan menulis yang direncanakan seolah sudah jadi. Status `VERIFIED` hanya diberikan owner.
