# Progres Desain `app-design-v1.3` — Perbaikan parser chip sumber + Tulis ulang vs draf

**Status: Dirilis 12 Desember 2026 (tag `app-design-v1.3`).** Brief: [agent-prompt-app-design-v1.3.md](agent-prompt-app-design-v1.3.md). Basis `main` @ `9a0336b`. Dikerjakan agen desain App 9 Desember 2026 (P1–P6); ditutup supervisor 12 Desember 2026. Tanpa kode Flutter, tanpa token baru, tanpa perubahan kontrak.

## 1. Ringkasan

| # | Item | Hasil | File |
| :--- | :--- | :--- | :--- |
| P1 | Aturan parser D7-B | Daerah terlindungi (kode, URL tanpa peka huruf, tautan `[…](…)`), kurung bersarang → fallback, spasi lokal, kelompok sitasi + pagar tanda baca, label yatim, catatan `partial` mandiri | `design/screen-specifications.md` §D7-B |
| P2 | Tabel D7-E | 51 contoh (P2-01 s.d. P2-32), P2-06 dikoreksi | `design/screen-specifications.md` §D7-E |
| P3 | Aksesibilitas `SourceChipRow` | Satu node per chip, fokus setelah "+N", skala 200%, status diperluas per pesan, catatan `partial` setelah chip | `design/component-specifications.md`, VQA-55–57 |
| P4 | VD-B22 Tulis ulang vs draf | §D2-B: sheet "Ganti draf" / "Pertahankan draf", menutup = pertahankan, tanpa kirim otomatis | `design/screen-specifications.md` §D2-B, `design/localization-copy.json`, VQA-58–59 |
| P5 | Prototipe | `parseSources` baru, semua kasus P2 di pemilih D7, demo VD-B22 | `design/references/prototype-v0.2.html` |
| P6 | Backlog | VD-B22 dirancang, VD-B10 diperluas, VD-B21 diperbarui | `design/design-backlog.md` |

## 2. Temuan yang diperbaiki (sumber `HYERA-COLLAB-005`)

| ID | Severity | Ringkas | Contoh D7-E |
| :--- | :--- | :--- | :--- |
| T1 | P1 | Label tautan Markdown dijadikan chip dan tautan rusak | P2-19a/b |
| T2 | P2 | URL berskema huruf besar tidak dilindungi | P2-20 |
| T3 | P2 | Kurung bersarang menyisakan `[]` | P2-21a/b |
| T4 | P2 | Spasi ganda tersisa sebelum tanda baca | P2-22a/b |
| T5 | P2 | Kelompok sitasi berderet menyisakan `,.` | P2-23a/b/c |
| T6 | P3 | Label "Sumber:" yatim | P2-24a/b |
| T7 | P2 | Spasi di akhir baris kode hilang | P2-25 |
| T8 | P2 | Catatan `partial` hilang bila tanpa chip | P2-26a/b |
| T9 | P3 | Input dan output P2-06 tidak konsisten | P2-06 |

## 3. Keputusan owner (12 Desember 2026)

- **T5:** sitasi berurutan yang hanya dipisah satu `,`/`;` dicabut sebagai satu kelompok; bila pencabutan membuat tanda baca bertumpuk, seluruh jawaban tampil apa adanya.
- **T6:** baris yang berakhir `:` setelah pencabutan → sitasi tetap di teks dan tidak menjadi chip (tanpa daftar kata label).
- **VD-B22 (P4):** draf lain yang tidak kosong dan berbeda tidak ditimpa diam-diam; sheet lokal dengan fokus awal "Pertahankan draf"; tetap tanpa kirim otomatis.

## 4. Bukti

- **Parser vs tabel D7-E (supervisor, 12 Des 2026):** kode `parseSources` diambil dari prototipe dan dijalankan dengan Node pada 51 kasus; badan teks cocok dengan tabel 51/51 (notasi `⏎ ␍ ␣ ⍽` dinormalisasi).
- **Prototipe di browser:** lebar 360 dan 412, terang dan gelap, semua kasus D7 + demo VD-B22: 0 error JS, tanpa overflow horizontal. Pratinjau diterbitkan sebagai artifact untuk review owner.
- `localization-copy.json` tetap JSON valid.

## 5. Implementasi berikutnya

`app-v0.2.2`: D7 (chip sumber) memakai §D7-E sebagai fixture parser, dan VD-B22. Uji HP mengikuti VQA-50–59.
