# Color & Typography Specification

`design-tokens.json` adalah sumber numerik; Flutter boleh menghasilkan konstanta Dart dari JSON atau memelihara mapping manual yang diuji parity. Hex RGB, alpha terpisah; jangan menyalin CSS px menjadi ukuran fisik Android.

## Color roles
`background` scaffold; `surface` card/input; `surfaceSubtle` section; `surfaceElevated` selected/secondary; `text` heading/body; `textMuted` supporting; `primary/onPrimary` actionable pair; accent/pink/cloud/sky decorative only; `outlineStrong` control boundary; `border` decorative; `focus` keyboard; semantic roles success/warning/error/info disertai label/icon. Gunakan surface solid di belakang teks kritis. Brand lama tetap untuk persona; jangan recolor master. Royal Lavender #7961CC adalah concept accent, bukan otomatis pasangan white text; action light memakai #7055BC (dari prototype) untuk kontras. Dark memakai lavender terang dengan onPrimary gelap; prototype menggunakan tombol ungu gelap/putih pada kedua tema, mapping ini refinement implementasi.

| Theme | Gradient hero | Surface treatment |
|---|---|---|
| Daylight | cream → orchid/periwinkle, pink highlight | white 92%, diffuse purple shadow |
| Moonlight | midnight → deep orchid/sky, lavender highlight | surface 91%, shadow gelap |

Decorative border boleh rendah kontras; boundary yang diperlukan untuk mengenali control memakai outlineStrong. Disabled state tidak menjadi satu-satunya penanda capability; tampilkan alasan. Jangan memakai warna sendiri untuk status. Validasi hasil compositing pada kedua tema dan ukuran teks aktual.

## Contrast evidence
Perhitungan WCAG relative luminance untuk warna solid (tanpa alpha) dilakukan saat paket dibuat. Hasil di JSON; bukan sertifikasi seluruh UI.

| Theme | Pair | Ratio | Minimum | Status |
|---|---|---:|---:|---|
| light | text / background | 8.49:1 | 4.5 | PASS |
| light | textMuted / background | 5.16:1 | 4.5 | PASS |
| light | text / surface | 8.91:1 | 4.5 | PASS |
| light | textMuted / surface | 5.41:1 | 4.5 | PASS |
| light | text / surfaceElevated | 6.66:1 | 4.5 | PASS |
| light | onPrimary / primary | 5.65:1 | 4.5 | PASS |
| light | primary / background | 5.39:1 | 4.5 | PASS |
| light | outlineStrong / background | 3.78:1 | 3 | PASS |
| light | focus / surface | 5.65:1 | 3 | PASS |
| light | success / background | 4.91:1 | 4.5 | PASS |
| light | warning / background | 5.82:1 | 4.5 | PASS |
| light | error / background | 5.27:1 | 4.5 | PASS |
| light | info / background | 6.26:1 | 4.5 | PASS |
| dark | text / background | 15.89:1 | 4.5 | PASS |
| dark | textMuted / background | 9.01:1 | 4.5 | PASS |
| dark | text / surface | 13.73:1 | 4.5 | PASS |
| dark | textMuted / surface | 7.79:1 | 4.5 | PASS |
| dark | text / surfaceElevated | 11.01:1 | 4.5 | PASS |
| dark | onPrimary / primary | 7.73:1 | 4.5 | PASS |
| dark | primary / background | 8.12:1 | 4.5 | PASS |
| dark | outlineStrong / background | 5.65:1 | 3 | PASS |
| dark | focus / surface | 7.01:1 | 3 | PASS |
| dark | success / background | 10.05:1 | 4.5 | PASS |
| dark | warning / background | 12.29:1 | 4.5 | PASS |
| dark | error / background | 10.22:1 | 4.5 | PASS |
| dark | info / background | 10.21:1 | 4.5 | PASS |

## Typography
Heading/display Nunito 600–700; body Plus Jakarta Sans 400–600; labels 12sp minimum normal UI, caption 11sp hanya metadata nonkritis. Chat body 16sp lebih disukai, line height 1.5. Jangan hardcode line breaks pada terjemahan atau mengecilkan teks untuk muat. Angka keuangan tabular jika font mendukung; gunakan locale-aware formatting; tidak menghitung ulang nilai backend. Font binary tidak disertakan; gunakan platform sans-serif fallback hingga font lokal berlisensi tersedia dan dependency/asset registration disetujui. Prototype memakai system-ui, sehingga font target adalah proposal implementasi, bukan font yang sudah diuji owner.

## App v0.2 — token container dan kontras tambahan (`app-design-v1.1`, 8 Des 2026)

Token baru (token lama tidak berubah): `errorContainer` (light `#FBE3E6`, dark `#4A2A38` — nilai yang sudah dipakai App sejak VD-01, menutup VD-B13), `onErrorContainer` (light = `text`, dark = `error`), `warningContainer` (light `#FBEBD3`, dark `#43361F`), `onWarningContainer` (light = `text`, dark = `warning`). Dipakai oleh `MessageProblemCard` dan `ThemePersistenceNote`. Merah = gagal pasti; kuning = hasil belum pasti (jangan kirim lagi).

| Theme | Pair | Ratio | Minimum | Status |
|---|---|---:|---:|---|
| light | onErrorContainer / errorContainer | 7.31:1 | 4.5 | PASS |
| light | error (ikon) / errorContainer | 4.54:1 | 3 | PASS |
| light | onWarningContainer / warningContainer | 7.61:1 | 4.5 | PASS |
| light | warning (ikon) / warningContainer | 5.22:1 | 3 | PASS |
| light | text (label status) / sky | 6.66:1 | 4.5 | PASS |
| light | error (ikon/tepi) / sky | 4.14:1 | 3 | PASS — **tidak** untuk teks kecil |
| light | warning (ikon) / sky | 4.57:1 | 3 | PASS |
| light | primary / surfaceSubtle (garis kutipan, ✕) | 5.07:1 | 4.5 | PASS |
| light | textMuted / surfaceSubtle (cuplikan, chip) | 4.85:1 | 4.5 | PASS |
| light | primary / surfaceElevated | 4.23:1 | 4.5 | FAIL untuk teks → label "HYERA" di kutipan bubble memakai `text` |
| dark | onErrorContainer / errorContainer | 7.30:1 | 4.5 | PASS |
| dark | text / errorContainer | 11.35:1 | 4.5 | PASS |
| dark | onWarningContainer / warningContainer | 8.26:1 | 4.5 | PASS |
| dark | text / warningContainer | 10.67:1 | 4.5 | PASS |
| dark | text (label status) / sky | 9.85:1 | 4.5 | PASS |
| dark | error (ikon/tepi) / sky | 6.34:1 | 3 | PASS |
| dark | warning (ikon) / sky | 7.62:1 | 3 | PASS |
| dark | primary / surfaceSubtle | 6.62:1 | 4.5 | PASS |
| dark | textMuted / surfaceSubtle | 7.36:1 | 4.5 | PASS |

Aturan: label status di atas latar gradient memakai `text`; warna semantik untuk ikon/tepi saja. Perhitungan WCAG relative luminance warna solid (sama dengan v1.0); hasil compositing nyata tetap diuji di VQA-06.

## Aurora Hybrid — atmosfer dan material (`app-design-v2.0`, 13 Des 2026)

Aurora memakai token yang sudah ada. Tipografi, spacing, dan radius tidak berubah.

### Pemetaan kandidat Aurora → token resmi

| Kandidat (`aurora-design-spec.md` §2) | Terang / gelap | Token | Catatan |
|---|---|---|---|
| warm cream | `#FFF8F6` | `background` | sama |
| orchid | `#E5D9FF` | `surfaceElevated` / `sky` | sama |
| periwinkle | `#B8B9FF` | `accent` | sama; hanya cahaya dekoratif |
| petal | `#FFD6E8` | `pink` = `auroraBloom` (terang) | sama |
| ice mist | `#D6E9FF` | **baru** `auroraMist` (terang) | dekoratif |
| plum foreground / primary | `#5A4065` / `#7055BC` | `text` / `primary` | sama |
| Moonlight base, surface, elevated | `#1C1726`, `#2B2238`, `#3D304E` | `background`, `surface`, `surfaceElevated` | sama |
| foreground, muted, accent | `#F7F2FC`, `#C4B4D3`, `#B8A5F5` | `text`, `textMuted`, `primary` | sama |
| atmosphere | `#353052`, `#58344F` | **baru** `auroraMist`, `auroraBloom` (gelap) | dekoratif |

### Gradient atmosfer

Statis, tanpa animasi. Terang: `background` → `surfaceElevated` → `auroraBloom` → `auroraMist`, plus cahaya `accent` di belakang persona (bukan di belakang teks). Gelap: `background` → `auroraMist` → `auroraBloom`. Chat memakai versi yang sangat tipis: hanya dua stop di bagian atas, memudar ke `background` sebelum daftar pesan.

### Aturan teks di atas atmosfer

- Langsung di atas gradient hanya warna **`text`**. `textMuted`, `primary`, dan warna semantik **tidak** boleh untuk teks kecil di sana (`textMuted` di terang: 2,94 di `accent`, 4,05 di `surfaceElevated`, 4,13 di `auroraBloom`, 4,37 di `auroraMist`).
- Sapaan, kalimat Beranda, pemisah tanggal Chat di atas gradient: `text`.
- Ikon semantik di atas gradient diberi permukaan solid di belakangnya.

### Material — aturan dari pengukuran HP owner (13 Des 2026)

Anggaran 8,3 ms per frame (120 Hz). Angka lengkap: brief `app-v0.3.0` §2.

| Boleh | Dilarang |
|---|---|
| Latar mesh **statis** | Mesh beranimasi |
| Frosted (blur) lewat **satu grup backdrop bersama per layar**: kapsul nav + paling banyak 4 kartu | Blur terpisah per kartu |
| Permukaan solid; tembus pandang tanpa blur | Blur per baris daftar |

| Material | Isi | Dipakai untuk |
|---|---|---|
| **Solid** (`surface`, `surfaceSubtle`, container) | tanpa alpha | jawaban panjang, angka keuangan, error, izin, konfirmasi, kartu masalah, baris daftar, kotak tulis, baki lampiran, perekam, drawer, sheet, spanduk Mode contoh |
| **Frosted** | `surface` opacity `surfaceOpacityLight` 0,92 / `surfaceOpacityDark` 0,91, tepi `border` 0,5, blur ≤ `blurSigmaMax` 12 dari grup bersama | kapsul nav dan kartu ringkasan (Home, kepala Planner/Finance) |

### Sakelar "Kurangi efek"

Di Pengaturan, **mati** secara bawaan, disimpan seperti tema. Saat aktif: semua permukaan solid, tanpa blur, latar `background` polos (tanpa mesh dan cahaya). Aktif juga bila platform melaporkan `highContrast`. Bila pengukuran di HP owner melewati anggaran walau aturan di atas dipatuhi, bawaan implementasi turun ke solid.

Kontras frosted dihitung tanpa blur (komposit warna) dan semua pasangan teks ≥ 4,5:1 (baris `added: "2.0"` di `design-tokens.json`; minimum terang 4,93, gelap 6,81), jadi mematikan efek tidak menurunkan kontras. Kontras pada rendering nyata diuji di perangkat (VQA-61).
