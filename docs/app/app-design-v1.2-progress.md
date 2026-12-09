# Progres Desain `app-design-v1.2` — Chip sumber bertipe + rapikan backlog

**Status: Dirilis 9 Desember 2026 (tag `app-design-v1.2`).** Brief: [agent-prompt-app-design-v1.2.md](agent-prompt-app-design-v1.2.md). Basis `main` @ `ded5b74`. Dikerjakan 9 Desember 2026 oleh agen desain App. Tanpa kode Flutter, tanpa token baru, tanpa perubahan kontrak.

## 1. Ringkasan

| # | Item | Hasil | File |
| :--- | :--- | :--- | :--- |
| P1 | D7 locator bertipe | Aturan parser baru (D7-A s.d. D7-D): locator `hlm.`/`bagian`, regex acuan, kode/URL tidak diurai, dedup nama asli + jenis + nilai, fallback. `SourceChipRow` dan copy disesuaikan. | `design/screen-specifications.md` §D7, `design/component-specifications.md`, `design/localization-copy.json` |
| P2 | Tabel contoh sintetis | 29 contoh (P2-01 s.d. P2-18), tiap baris: input persis → chip → badan tampil → teks disalin. Dicek dengan implementasi acuan. | `design/screen-specifications.md` §D7-E |
| P3 | QA D7 | VQA-38 diperluas; VQA-42 s.d. VQA-49 baru. Semua kasus P2 tercakup, plus terang/gelap, skala teks 2,0, TalkBack, "+N" 48 dp, Salin. | `design/visual-qa-checklist.md` |
| P4 | Prototipe | `parseSources`/`CITE` diganti (kode sama dengan spesifikasi). Tombol demo sitasi bagian dan campuran, pemilih "Contoh sitasi D7" berisi semua kasus P2. | `design/references/prototype-v0.2.html` |
| P5 | Rapikan backlog | VD-B05 selesai; VD-B08, VD-B10, VD-B14 sebagian (sisa ditulis); VD-B18 selesai di sisi desain; VD-B21 baru. Tiap perubahan bertautan bukti. | `design/design-backlog.md` |

Penutupan: entri `1.2` di [design/CHANGELOG.md](design/CHANGELOG.md).

## 2. Bukti

- **Parser vs. tabel P2:** semua 29 input dijalankan di implementasi acuan (Node, lalu di prototipe). Chip, label pembaca layar, dan badan teks cocok dengan §D7-E.
- **Prototipe di browser (Playwright, 9 Des 2026):** lebar 360 dan 412 dp, tema terang dan gelap. Semua kasus P2 + tombol bagian/campuran/format asing dijalankan: 0 error JS, tanpa overflow horizontal (halaman dan daftar pesan), tinggi chip 32, "+N lainnya" 48. Satu-satunya pesan console adalah 404 `favicon.ico` dari server lokal uji, bukan dari prototipe.
- **Perbaikan selama uji:** chip yang sebaris dengan "+N lainnya" ikut melar ke 48 dp → `Wrap` rata tengah (prototipe `.chips{align-items:center}`; spesifikasi `SourceChipRow` ditambah catatan yang sama).
- `localization-copy.json` tetap JSON valid.

## 3. Keputusan

- **Owner, 8 Des 2026:** D7 opsi A (lewat kolaborasi ChatGPT `HYERA-COLLAB-002/003`): satu `SourceChipRow`, locator bertipe `page`/`section`, aturan tampilan, label pembaca layar, dedup, pengecualian kode/URL, fallback, nama mirip id → "Dokumen", Salin = teks asli.
- **Owner, 9 Des 2026:** tabel P2, perubahan backlog, dan prototipe ditinjau; owner meminta lanjut ke penutupan tanpa revisi.
- **Penyelesaian konflik dengan v1.1 (tanpa keputusan baru):** v1.1 menulis "teks di dalam blok kode/URL → fallback". Di v1.2 hanya sitasi yang bersinggungan dengan kode/URL yang dibiarkan di teks; sitasi valid lain di jawaban yang sama tetap jadi chip (P2-11b/c). Kunci copy lama tidak dihapus, ditandai `deprecated`.
- **Default desain (bukan keputusan owner terpisah):** dua sitasi dalam satu kurung, kata locator lain (`slide`, `bab`), angka 0, dan rentang terbalik dibiarkan di teks. Label pembaca layar memakai nama utuh (tetap disamarkan bila mirip id).

## 4. Sisa *butuh kontrak*

| ID | Kebutuhan | Sifat | Tanpa itu |
| :--- | :--- | :--- | :--- |
| K-1 | Status job di item riwayat (§4.4) | Opsional (VD-B16) | Pesan dari riwayat tanpa label status. |
| K-2 | Cuplikan pesan yang dibalas di item riwayat | Opsional (VD-B17) | Kutipan generik "Membalas pesan HYERA sebelumnya". |
| K-4 | Pemetaan chip sumber → tautan aman | Opsional, v0.3+ (VD-B19) | Chip tidak bisa diketuk; tautan tetap di badan teks. |

K-3 (format sitasi final) selesai di sisi desain lewat rilis ini; implementasi di `app-v0.2.2`.
