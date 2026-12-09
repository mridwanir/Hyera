# Prompt Eksekusi — Desain App `app-design-v1.2` (chip sumber bertipe + rapikan backlog, untuk agen desain App)

> Status brief: DIJALANKAN 9 Desember 2026, hasil: tag `app-design-v1.2` (`c354c2f`)

> Dokumen ini adalah **brief** yang dibaca agen desain App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 9 Desember 2026:**
> - Desain `app-design-v1.1` sudah dirilis (tag → `f400c33`), begitu juga Core `v0.3.8` (RAG, tag → `461292b`).
> - Owner menyetujui keputusan **D7 opsi A** pada 8 Desember 2026, lewat kolaborasi dengan ChatGPT (`HYERA-COLLAB-002/003`): chip sumber memakai locator bertipe `hlm.` (halaman) / `bagian`.
> - Agen App sedang mengerjakan `app-v0.2.0` di branch `feat/app-v0.2.0`. Pekerjaan itu tidak memakai D7 dan **tidak menyentuh `docs/app/design/`**. Sebaliknya, brief ini tidak menyentuh `apps/`.

## Cara menjalankan

Sesi Claude Code **baru dengan worktree sendiri** dari `main` terbaru (aturan-pengembangan §9.1). Usulan branch: `design/app-v1.2`.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-design-v1.2.md beserta sumber kebenarannya, lalu susun rencana per bagian. Jangan mengubah apa pun.` |
| 2 (inti) | `Kerjakan desain app-design-v1.2 sesuai brief docs/app/agent-prompt-app-design-v1.2.md. Berhenti di titik STOP review owner.` |

---

Kamu adalah agen desain HYERA App. Tugasmu kecil dan terarah. Pertama, perbarui spesifikasi **D7 chip sumber** supaya cocok dengan format sitasi Core `v0.3.8` yang sebenarnya, karena sitasi bisa menunjuk halaman **atau** bagian. Kedua, rapikan catatan backlog yang sudah usang. Kamu **tidak** menulis kode Flutter.

## 0. Sumber kebenaran (urut prioritas)

1. **Format sitasi Core `v0.3.8`** (keadaan saat tag, dari prompt agen PA aturan 12 dan uji owner):
   - Bentuk `[<nama sumber>, <locator>]`, satu sitasi per kurung siku.
   - Locator `bagian N` untuk dokumen teks (Docs, `.md`, `.txt`) dan Brain Dump, misalnya `[Rincian SPP Uji.md, bagian 1]` dan `[Brain Dump, bagian 3]`.
   - Locator `hlm. N` untuk PDF berteks, misalnya `[Polis Asuransi.pdf, hlm. 2]`.
   - Yang teramati hanya satu angka per sitasi. Rentang (`bagian 2–3`, `hlm. 8–10`) **belum pernah teramati dan tidak dijamin**, jadi harus tetap aman lewat fallback.
   - Label dibuat tool pencarian secara deterministik, lalu disalin model. Nama sumber berupa nama file atau `Brain Dump`. Bukti ada di `docs/alana/v0.3.8-design.md` §9.7 (mis. eksekusi `2615`, `2618`, `2631`).
2. **Keputusan owner D7 opsi A**, dengan aturan dari ChatGPT yang disetujui:
   - **Tampilan:** satu `SourceChipRow` dengan locator bertipe `page` / `section`, tampil `nama · hlm. N` atau `nama · bagian N`.
   - **Token dan ukuran:** token yang ada; ikon dokumen 16; chip tidak bisa diketuk; tinggi minimum 32, boleh tumbuh saat teks diperbesar; `Wrap` dengan jarak 8; nama dipotong di tengah sampai 28 karakter; maksimal 3 chip + "+N lainnya" dengan target sentuh 48 dp.
   - **Label pembaca layar:** `Sumber: <nama>, halaman N` atau `Sumber: <nama>, bagian N`.
   - **Dedup:** berdasarkan nama asli + jenis locator + nilai locator yang dinormalkan. Halaman dan bagian **tidak** disamakan. Urutan kemunculan pertama dipertahankan.
   - **Yang tidak diurai:** isi code span, blok kode, dan URL.
   - **Fallback:** format yang tidak dikenali dibiarkan tetap di teks, tidak dihapus. Bila mencabut sitasi membuat badan jawaban kosong, tampilkan teks asli.
   - **Nama dan Salin:** nama yang mirip id tetap disamarkan menjadi "Dokumen", seperti D7 v1.1. Salin tetap menyalin teks asli lengkap (R5); teks tidak dirakit ulang dari chip.
   - **Bukan sumber valid:** status `error` / `empty_source`. Status `partial` diberi catatan sesuai D7.
   - **Larangan:** tidak mengarang sumber, locator, atau tautan. Chip baru bisa diketuk setelah K-4.
3. Paket desain `docs/app/design/`, khususnya:
   - `screen-specifications.md` §D7 (regex acuan sekarang hanya mengenal `hlm/hal/halaman/p.`);
   - `component-specifications.md` `SourceChipRow`;
   - `localization-copy.json` (`"{file} · hlm {page}"`);
   - `visual-qa-checklist.md` VQA-38;
   - `design-backlog.md`.
4. Kondisi App nyata (**hanya dibaca**): `docs/app/README.md` §3–§4, `docs/status.md`, `docs/app/app-v0.1-progress.md`.
5. Prototipe `docs/app/design/references/prototype-v0.2.html`. Fungsi `parseSources` dan regex `CITE` di dalamnya perlu diperbarui.

## 1. Kepemilikan file

| Area | Agen desain | Lainnya |
| :--- | :---: | :--- |
| `docs/app/design/**` (spesifikasi, copy, backlog, QA, CHANGELOG paket, prototipe v0.2) | ✏️ | — |
| `docs/app/app-design-v1.2-progress.md` (baru) | ✏️ | — |
| `apps/**` (sedang dikerjakan agen App), `docs/app/` selain di atas, `docs/status.md`, `docs/findings.md`, `README.md`, `CHANGELOG.md` | – | agen App / supervisor |

## 2. Wewenang (sudah disetujui owner)

- Mengubah file di area ✏️ §1, termasuk memperbarui `prototype-v0.2.html`. Tetap berdiri sendiri, tanpa CDN, data sintetis.
- Menambah kunci copy baru (mis. locator bagian, label pembaca layar). Kunci lama tidak dihapus; tandai usang bila diganti.
- **Tidak ada token baru.** Bila ternyata dibutuhkan, tanya dulu.
- Commit lokal di branch sendiri dengan stage eksplisit. **Tanpa push, merge, atau tag.**

**Tidak termasuk wewenang:** kode/test Flutter, dependensi, aset persona atau font, kontrak API, keputusan scope, dan mengubah spesifikasi D1–D6 maupun R8 kecuali typo atau tautan.

## 3. Pekerjaan

| # | Item | Selesai bila |
| :--- | :--- | :--- |
| P1 | **D7 locator bertipe.** Perbarui §D7 di `screen-specifications.md` (aturan parser, regex acuan yang mengenal `bagian`, dedup, pengecualian kode/URL, fallback), `SourceChipRow` di `component-specifications.md`, dan copy di `localization-copy.json` (`nama · hlm. N`, `nama · bagian N`, label pembaca layar halaman/bagian). | Spesifikasi bisa diimplementasikan tanpa menebak. Tiap aturan punya contoh sintetis input → tampilan. |
| P2 | **Tabel contoh sintetis** di §D7, minimal: halaman tunggal; bagian tunggal; campuran halaman + bagian; duplikat persis; nama sama dengan locator berbeda; lebih dari 3 sumber; nama panjang; nama mirip id; sitasi di dalam URL atau code span; format rusak atau tidak dikenal; jawaban yang isinya hanya sitasi; status `partial`; rentang (`hlm. 8–10`, `bagian 2–3`) sebagai *didukung bila muncul, aman bila tidak*. | Setiap baris berisi input persis, chip yang tampil, sisa teks, dan teks yang disalin. |
| P3 | **QA D7.** Perluas VQA-38 atau tambah baris baru (mulai VQA-42) untuk kasus P2 + terang/gelap, skala teks 200%, TalkBack, dan target "+N lainnya" 48 dp. | Tiap kasus P2 tercakup minimal satu baris QA. |
| P4 | **Prototipe.** Perbarui `parseSources`/`CITE` di `prototype-v0.2.html` sesuai P1. Tambah tombol demo untuk sitasi `bagian` dan campuran. Data sintetis saja. | Contoh P2 bisa dicoba di prototipe; tanpa error console di lebar 360 dan 412, terang dan gelap. |
| P5 | **Rapikan backlog** `design-backlog.md`. Contoh: VD-B05 (chat nyata sudah ada sejak `app-v0.1.4`), VD-B08 (kartu konfirmasi Ya/Batal sudah ada), VD-B10 (golden sudah ada; uji visual di HP tetap per rilis), VD-B14 (usulan `text` di atas gradient). Perbarui kalimatnya sesuai bukti di `docs/app/README.md` / `app-v0.1-progress.md`. **Jangan menutup** item yang buktinya tidak ada; tulis "sebagian" beserta sisanya. Tambahkan baris VD-B baru bila perlu (mulai VD-B21). | Tiap perubahan status punya tautan bukti. |

## 4. Tahapan

1. **Rencana** (pesan 1): daftar perubahan per file untuk P1–P5. Sebutkan juga konflik bila ada (mis. aturan dedup vs. contoh di v1.1).
2. **Kerjakan** P1–P5.
3. **STOP — review owner.** Kirim ringkasan:
   - tabel contoh P2;
   - perubahan backlog P5;
   - path prototipe. Supervisor akan menerbitkan prototipe sebagai halaman pratinjau pribadi.

   Lalu revisi sesuai masukan.
4. **Penutupan:**
   - `docs/app/design/CHANGELOG.md` entri `app-design-v1.2`;
   - `docs/app/app-design-v1.2-progress.md` (ringkasan, keputusan owner, sisa *butuh kontrak*: K-1, K-2, K-4).

   Commit, lalu laporkan hash dan branch.

## 5. Aturan keras

- Tetap pada sistem *Pure Sanctuary*. Tidak ada gaya, token, atau komponen baru selain yang dibutuhkan D7.
- Tidak menampilkan teks internal (id Drive, UUID, `[Konteks …]`).
- Data sintetis saja. Tidak ada URL server, tailnet, token, chat ID, atau nama file/isi dokumen pribadi owner. Nama di contoh wajib fiktif, mis. `Panduan Contoh.pdf`, `Catatan Rapat Contoh.md`.
- Bahasa Indonesia sederhana untuk teks UI dan laporan.

## 6. Kondisi berhenti

- Aturan D7 dari owner/ChatGPT bertentangan dengan spesifikasi v1.1 yang sudah dirilis, dan tidak bisa diselesaikan tanpa keputusan → tanya.
- Butuh token, dependensi, aset, atau perubahan kontrak → tanya.
- Bukti untuk menutup item backlog tidak ditemukan → tulis "sebagian", jangan menebak.
