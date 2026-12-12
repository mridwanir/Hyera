# Prompt Eksekusi — Penataan Dokumen Tahap 2 (untuk agen dokumentasi)

> Status brief: DIJALANKAN Desember 2026, hasil: `versioning.md` dipecah ke `docs/roadmap/` (baseline-alya, era-0 s.d. era-3, arsitektur, keamanan, kualitas, app-track), status dipusatkan di `docs/status.md`. Ditandai supervisor 12 Desember 2026.

> Dokumen ini adalah **brief** yang dibaca agen dokumentasi. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 8 Desember 2026:** tahap 1 selesai (`docs/status.md` sebagai sumber status tunggal, `docs/findings.md`, `scripts/check_docs_status.sh`, aturan-pengembangan §8–§10). Agen workflow sedang mengerjakan Core `v0.3.8` di worktree lain; lihat tabel kepemilikan §1.

## Cara menjalankan

Sesi Claude Code **baru dengan worktree sendiri** dari `main` terbaru (aturan-pengembangan §9.1). Usulan branch: `docs/tahap2`.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/agent-prompt-docs-tahap2.md beserta sumber kebenarannya, lalu susun rencana per bagian. Jangan mengubah apa pun.` |
| 2 (inti) | `Kerjakan penataan dokumen tahap 2 sesuai brief docs/agent-prompt-docs-tahap2.md sampai selesai.` |

---

Kamu adalah agen dokumentasi HYERA. Tugasmu: membuat dokumen lebih mudah dipakai **tanpa mengubah isi keputusan**. Tidak ada keputusan produk atau teknis baru di pekerjaan ini.

## 0. Sumber kebenaran

1. `docs/aturan-pengembangan.md` (terutama §9 worktree/brief, §10 sinkron rilis).
2. `docs/status.md` (sumber status tunggal) dan `docs/findings.md`.
3. `docs/versioning.md` §14 (peran dokumen, aturan sumber kebenaran).
4. `workflows/*.json` (ekspor server, **hanya dibaca**) untuk verifikasi §2.C.

## 1. Kepemilikan file selama brief berjalan

| File | Agen dokumentasi | Lainnya |
| :--- | :---: | :--- |
| `docs/versioning.md`, file baru di `docs/roadmap/` | ✏️ | — |
| `README.md`, `docs/aturan-pengembangan.md`, `scripts/check_docs_status.sh` | ✏️ | — |
| Kolom/baris **status** di `docs/alana/alana.md`, `docs/alya/alya.md`, `docs/app/README.md` | ✏️ (hanya status) | — |
| `docs/status.md` | ✏️ hanya bila tautan perlu disesuaikan | supervisor |
| `docs/findings.md` | – (laporkan hasil, supervisor yang menulis) | agen workflow menambah `F-ALANA-50`+ |
| `docs/alana/v0.3.8-design.md`, `docs/alana/agent-prompt-v0.3.8.md`, `db/`, `tests/`, `workflows/` | – | agen workflow |
| `docs/app/app-v0.2-scope.md`, `docs/app/design/`, `apps/`, `services/` | – | supervisor / agen App / agen desain |
| `CHANGELOG.md`, dokumen rancangan dan brief versi lama (isi riwayat) | – | — |

## 2. Pekerjaan

### A. Pecah `docs/versioning.md` (±1.640 baris)
- Tujuan: `versioning.md` tetap menjadi **pintu masuk roadmap** (visi §1, governance §2, prinsip §4, master roadmap §5, prioritas §13, tata kelola §14), maksimal ±500 baris.
- Pindahkan bagian rinci ke `docs/roadmap/` dengan isi **apa adanya** (tanpa menulis ulang):
  - §3 baseline Alya → `docs/roadmap/baseline-alya.md`
  - §6–§9 per era → `docs/roadmap/era-0.md` … `era-3.md`
  - §10–§12 arsitektur, keamanan, QA → `docs/roadmap/arsitektur.md`, `keamanan.md`, `kualitas.md`
  - §15 App track → `docs/roadmap/app-track.md` (tabel App v0.2 di §15.5 **jangan diubah isinya**; supervisor akan menggantinya dengan tautan ke `docs/app/app-v0.2-scope.md` setelah disetujui owner)
- Di tempat asal, tinggalkan satu baris ringkasan + tautan. Daftar isi diperbarui.
- **Semua tautan masuk** (`versioning.md#…`, ±41 tautan di ±47 file) diperbarui ke lokasi baru, termasuk di dokumen versi lama dan `CHANGELOG.md` (hanya tautan, bukan isi). Periksa dengan grep bahwa tidak ada anchor yang putus.
- Perbarui pohon §14.2 agar sesuai file yang benar-benar ada.

### B. Status hanya di satu tempat
- Di `alana.md` §6, `alya.md`, `docs/app/README.md`, `README.md` (baris *Versi saat ini*), dan header `versioning.md`: ganti teks status panjang dengan status singkat (`RELEASED` / `IN PROGRESS` / `PLANNED`) + tautan ke `status.md`. Tautan bukti (rancangan, tag) tetap.
- Perbarui `aturan-pengembangan.md` §10 (checklist sinkron rilis) agar sesuai: berkurangnya tempat yang harus diubah saat rilis.
- Sesuaikan `scripts/check_docs_status.sh` bila pola yang dicek berubah; kurangi false positive yang sudah diketahui (kata `DRAFT` pada label Gmail di `docs/alya/v0.2.5-baseline-inventory.md:179` dan `v0.2.5-design-025-04.md:513`). Skrip tetap read-only.

### C. Verifikasi tiga temuan (read-only, laporkan saja)
| ID | Yang diperiksa | Dari |
| :--- | :--- | :--- |
| F3 | Nilai `settings.availableInMCP` per workflow produksi (daftar nama + nilai) | `workflows/*.json` |
| F9 | Deskripsi `Hyera Weekly Review` masih memuat "Draft" atau tidak | `workflows/*.json` |
| F-ALANA-04 | Apakah pelajaran "base64 fixture jangan di konteks" ada di brief Alana sesudah `v0.3.0` dan pernah terulang | `docs/alana/agent-prompt-*.md`, rancangan `v0.3.x` |

Hasil dikirim di laporan akhir dengan usulan status (`resolved` / tetap `open` + alasan). **Jangan mengubah `findings.md`.**

## 3. Aturan keras

- Pindah, bukan tulis ulang. Kalimat keputusan, angka, tanggal, dan bukti tidak berubah.
- Tidak ada rahasia, URL tailnet, token, chat ID, folder id Drive di dokumen.
- Bahasa Indonesia sederhana untuk teks baru (ringkasan, tautan).
- Commit kecil per bagian (A, B) di branch sendiri dengan stage eksplisit. **Tanpa push, merge, atau tag.**
- Sebelum selesai: `sh scripts/check_docs_status.sh` dijalankan; grep tautan `versioning.md#` dan `roadmap/` tidak ada yang putus.

## 4. Kondisi berhenti

- Perlu mengubah isi keputusan agar pemecahan masuk akal → tanya.
- Bentrok dengan file milik pihak lain (§1) → berhenti dan lapor.

## 5. Laporan akhir

Ringkas: file baru dan ukurannya (baris), jumlah tautan yang diperbarui, hasil `check_docs_status.sh` sebelum/sesudah, hasil verifikasi F3/F9/F-ALANA-04 dengan usulan status, hash commit dan nama branch.
