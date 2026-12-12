# Prompt Eksekusi — Desain App `app-design-v1.3` (perbaikan parser chip sumber + Tulis ulang, untuk agen desain App)

> Status brief: DIJALANKAN 9–12 Desember 2026, hasil: tag `app-design-v1.3` (`f3fb643`)

> Dokumen ini adalah **brief** yang dibaca agen desain App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 9 Desember 2026:**
> - `app-design-v1.2` sudah di-tag (`c354c2f`).
> - ChatGPT me-review paket itu di `HYERA-COLLAB-005` dan menemukan beberapa kasus tepi parser D7. Supervisor menjalankan ulang 6 kasus pada kode prototipe, dan semuanya terbukti (tabel §2).
> - Owner menyetujui triase pada 9 Desember 2026: perbaikan masuk `app-design-v1.3` **sebelum** brief `app-v0.2.2` ditulis.
> - Agen workflow (`v0.3.9`) dan agen App (`app-v0.2.1`) sedang bekerja. Keduanya tidak menyentuh `docs/app/design/**`, dan brief ini tidak menyentuh `apps/`.

## Cara menjalankan

Sesi Claude Code **baru dengan worktree sendiri** dari `main` terbaru (aturan-pengembangan §9.1).

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-design-v1.3.md beserta sumber kebenarannya, lalu susun rencana per bagian dan STOP. Jangan mengubah apa pun.` |
| 2 (inti) | `Kerjakan app-design-v1.3 sesuai brief docs/app/agent-prompt-app-design-v1.3.md. Berhenti di titik STOP review owner.` |

**Pesan 1 adalah titik STOP wajib.** Jangan mengubah file sebelum rencana disetujui (pelajaran `F-APP-25`).

---

Kamu adalah agen desain HYERA App. Tugasmu: memperbaiki aturan parser chip sumber (D7) supaya **tidak pernah merusak teks atau tautan**, dan menetapkan perilaku "Tulis ulang" saat kotak tulis sudah berisi draf. Prinsipnya: **kalau ragu, tampilkan teks asli apa adanya** (fallback) daripada menebak. Kamu **tidak** menulis kode Flutter dan **tidak** membuat renderer Markdown.

## 0. Sumber kebenaran

1. `docs/app/design/screen-specifications.md` §D7 (D7-B aturan parser, D7-E tabel contoh P2), `component-specifications.md` `SourceChipRow`, `visual-qa-checklist.md` (VQA-38, VQA-42–49), `localization-copy.json`, `design-backlog.md`.
2. Prototipe `docs/app/design/references/prototype-v0.2.html`: fungsi `parseSources`, `CITE`, `PROTECT`.
3. [app-design-v1.2-progress.md](app-design-v1.2-progress.md): keputusan D7 opsi A, penyelesaian konflik dengan v1.1, dan VD-B21.
4. Format sitasi Core `v0.3.8`: `[<nama>, bagian N]` dan `[<nama>, hlm. N]`, satu sitasi per kurung siku. Rentang dan dua sumber dalam satu kurung belum pernah teramati.
5. Spesifikasi D2 "Tulis ulang" (`screen-specifications.md` tabel D2, R2 di `app-design-v1.1-progress.md` §3) dan [app-v0.2-progress.md](app-v0.2-progress.md) Fase 1, catatan Tulis ulang.
6. Perilaku tautan App (`F-APP-20`/`21`): pola `label (https://…)` tampil sebagai label yang bisa diketuk. Tidak berubah.

## 1. Kepemilikan file

| Area | Agen desain | Lainnya |
| :--- | :---: | :--- |
| `docs/app/design/**` (spesifikasi, copy, QA, backlog, CHANGELOG paket, prototipe v0.2) | ✏️ | — |
| `docs/app/app-design-v1.3-progress.md` (baru) | ✏️ | — |
| `apps/**`, `docs/app/` lainnya, `docs/status.md`, `docs/findings.md`, `README.md`, `CHANGELOG.md` | – | agen App / supervisor |

## 2. Temuan yang diperbaiki (terverifikasi supervisor pada prototipe `c354c2f`)

| ID | Severity | Input persis | Keluaran sekarang (salah) | Harapan |
| :--- | :--- | :--- | :--- | :--- |
| T1 | **P1** | `Baca [Panduan.pdf, hlm. 2](https://contoh.test/file).` | `Baca(https://contoh.test/file).` + chip | Tautan Markdown `[…](…)` dilindungi utuh, tanpa chip dari labelnya, dan badan teks tetap asli. |
| T2 | P2 | `Lihat HTTPS://contoh.test/q=[A.pdf,hlm.2] dan lanjut.` | `Lihat HTTPS://contoh.test/q= dan lanjut.` + chip | Skema URL tidak peka huruf besar/kecil. URL tidak boleh diubah, dan tidak ada chip dari isi URL. |
| T3 | P2 | `Contoh [[Panduan.pdf, hlm. 2]].` | `Contoh [].` + chip | Kurung bersarang/ter-escape → fallback, teks asli. |
| T4 | P2 | `Iuran Rp50.000  [Panduan.pdf, hlm. 2].` | `Iuran Rp50.000 .` | Rapikan spasi hanya di batas pencabutan: `Iuran Rp50.000.` |
| T5 | P2 | `A [A.pdf, hlm. 1], [B.pdf, hlm. 2].` | `A,.` | Kelompok sitasi berurutan yang dipisah tanda baca dirapikan. Bila hasilnya ambigu atau rusak → fallback teks asli. |
| T6 | P3 | `Sumber: [Panduan.pdf, hlm. 2]` | `Sumber:` (label yatim) | Label pengantar sumber yang tersisa tanpa narasi → fallback konservatif, atau buang label bila aturannya jelas. Pilih salah satu dan jelaskan. |
| T7 | P2 | Blok kode berisi baris dengan spasi di akhir, lalu sitasi valid di luar blok | Spasi di akhir baris kode hilang | Byte di daerah kode/URL yang dilindungi tidak pernah diubah. |
| T8 | P2 | Jawaban berstatus `partial` tanpa sitasi valid | Tidak ada catatan partial | Catatan "Sebagian sumber tidak terbaca." tidak bergantung pada ada atau tidaknya chip. Bila tanpa chip, catatan tampil di bawah jawaban, tanpa label "Sumber" kosong. |
| T9 | P3 | Contoh P2-06 di tabel D7-E | Input diawali elipsis, badan tidak | Koreksi agar input dan output konsisten. |

Contoh positif yang **harus tetap** berhasil: `Data [Laporan, Desember.pdf, hlm. 3].` → chip `Laporan, Desember.pdf · hlm. 3`, badan `Data.` (nama berisi koma).

## 3. Pekerjaan

| # | Item | Selesai bila |
| :--- | :--- | :--- |
| P1 | **Aturan parser D7-B diperbarui** untuk T1–T8. Pertahankan prinsip v1.2 (dedup, halaman ≠ bagian, urutan pertama, nama mirip id → "Dokumen", Salin = teks asli). | Aturan bisa diimplementasikan tanpa menebak. Setiap aturan baru punya contoh. |
| P2 | **Tabel contoh D7-E** ditambah baris T1–T8, contoh positif nama berkoma, serta fixture usulan ChatGPT: nama unicode/emoji panjang (potong di batas grapheme), CRLF dan NBSP, fence kode belum ditutup, dan beberapa sitasi pada satu baris. Koreksi P2-06 (T9). | Setiap baris berisi input persis, chip, badan, dan teks disalin. |
| P3 | **Aksesibilitas `SourceChipRow`** diperluas: satu node pembaca layar per chip (ikon tidak dibaca terpisah); fokus TalkBack tetap logis saat "+N lainnya" hilang setelah diketuk; skala teks 200% di 320/360 dp dengan nama 28 karakter + locator panjang; status "diperluas" bertahan per pesan selama sesi; catatan `partial` dibaca setelah daftar chip. | Ditambahkan ke spesifikasi komponen dan baris VQA baru (mulai VQA-50). |
| P4 | **VD-B22 "Tulis ulang" vs draf** (usulan ChatGPT A, P2): bila kotak tulis berisi draf lain yang tidak kosong dan berbeda, "Tulis ulang" tidak boleh menimpanya diam-diam. Tetapkan perilaku: pilihan ganti/pertahankan, dialog konfirmasi lokal, atau alternatif yang lebih sederhana. Tetap tanpa kirim otomatis. | Spesifikasi D2 + copy + baris VQA. Implementasinya di patch App berikutnya, bukan di `app-v0.2.1`. |
| P5 | **Prototipe** `prototype-v0.2.html`: `parseSources` mengikuti P1, dan semua baris baru P2 bisa dicoba lewat dropdown contoh D7. Demo VD-B22 bila sederhana. | Tidak ada error console di lebar 360 dan 412, terang dan gelap. Semua contoh P2 sesuai tabel. |
| P6 | **Backlog:** catat VD-B22. Perluas VD-B10 dengan bukti visual font asli (screenshot HP dengan data contoh) untuk state D1–D4 yang belum punya golden, untuk paket `SYNC_003`. Perbarui VD-B21 bila aturan rentang atau kurung ganda berubah. | Setiap perubahan status punya tautan bukti. |

## 4. Tahapan

1. **Rencana** (pesan 1, **STOP**): perubahan per file untuk P1–P6. Sebutkan juga aturan yang saling bertentangan dan pilihanmu, terutama T5, T6, dan P4.
2. **Kerjakan** P1–P6.
3. **STOP — review owner.** Kirim tabel contoh baru, keputusan T5/T6/P4, dan path prototipe. Supervisor menerbitkan prototipe sebagai halaman pratinjau. Lalu revisi sesuai masukan.
4. **Penutupan:** `docs/app/design/CHANGELOG.md` entri `app-design-v1.3`, dan `docs/app/app-design-v1.3-progress.md` (ringkasan, keputusan owner, temuan T1–T9 dengan sumber `HYERA-COLLAB-005`). Commit, lalu laporkan hash dan branch. Tanpa push, merge, atau tag.

## 5. Aturan keras

- **Fallback lebih baik daripada menebak.** Parser tidak boleh mengubah teks di luar sitasi yang dicabut, kecuali perapian spasi/tanda baca lokal yang ditetapkan aturan.
- Bukan renderer Markdown. Yang dikenali hanya pola yang perlu **dilindungi**: kode, URL, dan tautan `[…](…)`.
- Tetap pada sistem *Pure Sanctuary*. **Tidak ada token baru**; bila dibutuhkan, tanya dulu.
- Data sintetis dan nama fiktif saja. Tidak ada URL server, token, chat ID, atau isi dokumen owner.
- Bahasa Indonesia sederhana untuk teks UI dan laporan.

## 6. Kondisi berhenti

- Perbaikan butuh perubahan format sitasi Core, kontrak, atau dependensi → tanya.
- Aturan baru bertentangan dengan keputusan owner D7 opsi A atau R5 (Salin = teks asli) → tanya.
- Kasus tidak bisa diselesaikan tanpa menebak → pilih fallback dan catat.
