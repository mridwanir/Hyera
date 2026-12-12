# Prompt Eksekusi — HYERA App `app-v0.2.2` Chip Sumber D7 + Tulis Ulang vs Draf (untuk agen Claude Code App)

> Status brief: DIJALANKAN 12–13 Desember 2026, hasil: tag `app-v0.2.2` (`7bf4d85`)

> Dokumen ini adalah **brief** yang dibaca agen App. Owner membuka sesi Claude Code baru di folder project `D:\Project\Hyera`; worktree dibuat otomatis di `.claude/worktrees/`.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 12 Desember 2026:**
> - Sudah di-tag: `app-v0.2.1` (`07f91b1`), `app-design-v1.3` (`f3fb643`), Core `v0.3.9`, `gateway-v0.2.0`.
> - Brief ini **tidak punya pasangan Core**. Core `v0.3.8`+ sudah menulis sitasi `[nama file, hlm. N]` / `[nama, bagian N]` di jawaban dan mengisi `source_status`.
> - Kontrak **tidak berubah**: `result.text` dan `result.source_status` sudah ada (`api-v1-contract-draft.md`, `gateway-v0.2-design.md` §4).

## Cara menjalankan

| Kapan | Ketik |
| :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca docs/app/agent-prompt-app-v0.2.2.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| **Pesan 2 (inti)** | `Kerjakan app-v0.2.2 sesuai brief mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` |

**Fase 0 adalah titik STOP wajib.** Jangan mengubah kode, test, atau dokumen sebelum supervisor/owner menyetujui laporan Fase 0. Di `app-v0.2.0` titik ini terlewat (`F-APP-25`).

---

Kamu adalah agen pelaksana **HYERA App `app-v0.2.2`**: chip sumber **D7** (`app-design-v1.2` + `v1.3`), **VD-B22** Tulis ulang vs draf (§D2-B), dan perbaikan **`F-APP-26`**. App tetap hanya antarmuka: parser D7 adalah **presentasi saja**, tidak memanggil apa pun dan tidak mengubah data.

## 0. Sumber kebenaran

1. Paket desain `docs/app/design/`:
   - `screen-specifications.md`: **§D7** (D7-A s.d. D7-E, termasuk tabel 51 contoh P2-01 s.d. P2-32) dan **§D2-B**;
   - `component-specifications.md`: `SourceChipRow` (termasuk aksesibilitas `app-design-v1.3`), `SanctuarySheet`, `MessageProblemCard`;
   - `localization-copy.json` (kunci sumber D7 dan `rewriteConflict*`, `rewriteHint`);
   - `visual-qa-checklist.md`: VQA-38, VQA-42–59;
   - `motion-guidelines.md`.
   - Prototipe `references/prototype-v0.2.html`: fungsi `parseSources` adalah **kode acuan**. Supervisor sudah memverifikasi kode itu cocok dengan tabel D7-E 51/51 (Node, 12 Des 2026).
2. [app-design-v1.3-progress.md](app-design-v1.3-progress.md): keputusan owner T5, T6, VD-B22 (§3).
3. [app-v0.2-progress.md](app-v0.2-progress.md): kondisi kode setelah `app-v0.2.1`, termasuk `F-APP-26` dan catatan "regex sitasi D7-B dipakai cuplikan balasan".
4. `docs/app/api-v1-contract-draft.md` (`result.source_status`). **Tidak diubah.**
5. `docs/aturan-pengembangan.md` §8.3.

## 1. Lingkup

| Item | Isi |
| :--- | :--- |
| **Parser D7** | Port `parseSources` prototipe ke Dart sebagai fungsi murni (mis. `lib/features/chat/domain/source_parser.dart`), mengikuti aturan D7-B 1–12. Prinsip: **kalau ragu, tampilkan teks asli apa adanya.** Jalan hanya sesuai D7-A (`ok`/`partial`/`null`/item riwayat). |
| **Fixture D7-E** | Ke-51 kasus tabel D7-E menjadi fixture test (mis. `test/fixtures/d7e_cases.json`, data sintetis dari tabel, notasi `⏎ ␍ ␣ ⍽` diubah ke karakter sebenarnya). Test membandingkan **badan teks, daftar chip (nama, jenis, locator), dan catatan `partial`** untuk setiap kasus. Target: **51/51**. |
| **`SourceChipRow`** | Chip "nama · hlm. N" / "nama · bagian N" / rentang; maks 3 + "+N lainnya" (status diperluas per pesan, VQA-57); nama mirip id → "Dokumen"; potong tengah 28 karakter **di batas grapheme** (VQA-54); catatan `partial` (D7-C, VQA-53); aksesibilitas `app-design-v1.3` (satu node per chip, fokus ke chip berikutnya setelah "+N", skala 2,0). |
| **Salin teks** | Tetap menyalin `result.text` asli (VQA-47). Tidak dirakit dari chip. |
| **Cuplikan balasan** | Cuplikan `ReplyPreviewBar`/`QuotedReply` (`app-v0.2.1`) sebaiknya memakai parser yang sama untuk membuang sitasi. Perilaku yang sudah diuji tidak boleh berubah; bila ada beda, laporkan di Fase 0. |
| **VD-B22 (§D2-B)** | Tulis ulang di `MessageProblemCard`: kotak kosong/sama → seperti sekarang; draf lain → `SanctuarySheet` lokal, fokus awal **Pertahankan draf**, menutup = mempertahankan, **Ganti draf** mengganti + `rewriteHint`. Tanpa kirim otomatis, satu ketukan satu aksi. |
| **`F-APP-26`** | `AnimatedSize` kartu status Beranda: lewati animasi saat durasi 0 (reduced motion) supaya assertion debug tidak muncul. Tambah test reduced motion untuk Beranda. |
| **Paket `characters`** | **Keputusan supervisor:** jadikan `characters` dependensi langsung di `pubspec.yaml` dengan versi yang **sama** dengan yang sudah terkunci di `pubspec.lock` (saat ini transitive dari Flutter SDK). Tidak ada paket baru yang diunduh. Dipakai untuk potong nama per grapheme. |

**Bukan lingkup:**
- perubahan kontrak, gateway, atau Core (format sitasi ditentukan Core);
- membuka dokumen sumber dari chip (chip tidak bisa diketuk untuk membuka file, kecuali desain menyebut lain);
- pesan proaktif di App (App v0.4);
- lokalisasi EN.

## 2. Wewenang (sudah disetujui owner)

- Branch baru `feat/app-v0.2.2` dari `main` terbaru (cek memuat tag `app-v0.2.1` dan `app-design-v1.3`).
- Mengubah `apps/hyera_app/lib/features/chat/**`, `lib/features/home/presentation/home_screen.dart` (hanya `F-APP-26`), `lib/core/widgets/**`, dan `apps/hyera_app/test/**` (termasuk fixture baru D7-E). Golden baru/berubah wajib disebutkan beserta alasannya.
- `pubspec.yaml`: **hanya** menambah `characters` sesuai baris di atas, dan versi di fase penutupan.
- Versi `0.2.2+9` dan `AppConfig.appVersion = 'app-v0.2.2'` di fase penutupan. Golden Pengaturan ikut diperbarui karena label versi.
- Menambah bagian `app-v0.2.2` di `docs/app/app-v0.2-progress.md`. Mengubah `docs/app/README.md` (status, matrix §4).
- Menjalankan `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, dan `flutter build apk --release --dart-define-from-file=.env.device`. `.env.device` dan `key.properties` owner ada di checkout utama; salin ke worktree bila perlu. **Jangan membuka isinya.**
- Menjalankan `parseSources` prototipe dengan Node secara lokal untuk membandingkan hasil (tanpa memanggil jaringan).
- Commit lokal dengan stage eksplisit.

**Tidak termasuk (wajib tanya):**
- push, merge, tag;
- dependensi lain selain `characters`;
- `lib/core/api/**`, `lib/core/session/**`, `router.dart`, `AndroidManifest.xml`, `build.gradle.kts`;
- fixture kontrak `test/fixtures/v1_*.json`;
- `docs/app/design/**` (bila tabel D7-E tampak salah, **laporkan**, jangan ubah tabel atau menyesuaikan test agar lulus);
- `services/`, `workflows/`, n8n;
- `CHANGELOG.md`, `README.md` root, `docs/status.md`, `docs/findings.md`.

## 3. Aturan keras

- **Aturan `app-v0.2.0`/`v0.2.1` tetap berlaku:** idempotency, satu pesan aktif, tanpa penyimpanan lokal isi chat, tanpa rahasia di repo, App tidak memutuskan arti balasan.
- **Parser tidak boleh menghilangkan teks.** Setiap kasus yang tidak dikenali → teks asli apa adanya (VQA-45, VQA-50 = P0).
- **Fixture hanya data sintetis** dari tabel D7-E. Tidak memakai jawaban nyata owner atau nama dokumen nyata.
- **Desain dipatuhi:** kontras AA, target 48 dp, TalkBack sesuai VQA-49/55, reduced motion.
- **Test lama tidak dilemahkan.**

## 4. Fase

### Fase 0 — Preflight dan rencana (**STOP wajib**)
- Jalankan `flutter analyze` + `flutter test` di `main` (baseline **514**).
- Jalankan `parseSources` prototipe pada 51 kasus D7-E dengan Node; laporkan hasilnya (harapan 51/51).
- Laporkan:
  - struktur parser Dart dan file yang akan disentuh;
  - format fixture D7-E dan cara membandingkan;
  - hubungan parser dengan cuplikan balasan `app-v0.2.1`;
  - letak `SourceChipRow` di bubble dan riwayat;
  - rencana VD-B22 dan `F-APP-26`;
  - test dan golden yang direncanakan;
  - hal yang tidak cocok antara desain dan kode/kontrak.
- **STOP.**

### Fase 1 — Parser D7 + fixture D7-E
Test unit: 51/51 kasus D7-E (badan, chip, `partial`), ditambah D7-A (status `empty_source`/`error` → tanpa parser), dedup, "Dokumen", potong grapheme (emoji tidak terbelah).

### Fase 2 — `SourceChipRow` + aksesibilitas
Test widget: chip dan "+N lainnya" (status diperluas per pesan, bertahan saat ganti tab), catatan `partial` dengan/tanpa chip, Salin = teks asli, semantics satu node per chip dan fokus setelah "+N", lebar 320/360/412 + skala 2,0 tanpa overflow. Golden baru `chat_sources_light/dark.png` (atau nama setara).

### Fase 3 — VD-B22 + `F-APP-26`
Test: tiga baris tabel §D2-B; semua cara menutup sheet = pertahankan (draf utuh, tidak ada `POST`, fokus kembali ke "Tulis ulang"); Ganti draf + `rewriteHint`; ketuk ganda satu aksi; sheet di 320 dp + skala 2,0; Beranda dengan reduced motion tanpa assertion.

### Fase 4 — Uji HP owner (**STOP**)
Bangun APK rilis (sertifikat harus sama `fbcf02fa…`, bisa dipasang menimpa `app-v0.2.1` tanpa pairing ulang). Uji memakai Core asli dengan dokumen yang **sudah ada** di knowledge owner; agen tidak mengunggah dokumen.

| # | Skenario | Harapan |
| :--- | :--- | :--- |
| H17 | Tanya sesuatu yang dijawab dari dokumen (Knowledge Search) | Chip sumber rapi di bawah jawaban; badan tanpa `[…]` sitasi |
| H18 | Jawaban dengan > 3 sumber (bila bisa dipancing) | "+N lainnya" → semua chip; tetap diperluas setelah ganti tab |
| H19 | Salin teks jawaban bersumber | Teks yang disalin memuat sitasi asli |
| H20 | Jawaban biasa tanpa sumber, dan jawaban dengan tautan | Tampil seperti `app-v0.2.1`, tidak ada teks hilang |
| H21 | Pesan gagal → isi kotak dengan teks lain → Tulis ulang | Sheet muncul; Pertahankan → draf utuh; ulangi, Ganti → draf diganti |
| H22 | TalkBack pada chip dan sheet VD-B22 | Sesuai VQA-55 dan VQA-59 |

VQA-50–59 yang tidak bisa dipicu dengan Core asli cukup dibuktikan lewat test (kasus D7-E) dan disebut di laporan.

### Fase 5 — Penutupan (**STOP**)
- Versi `0.2.2+9`, `AppConfig.appVersion = 'app-v0.2.2'`, golden Pengaturan diperbarui.
- Progres dengan hasil H17–H22, hasil fixture 51/51, golden yang berubah, temuan `F-APP-27`+.
- Matrix `app-v0.2.2` ↔ `gateway-v0.2.0` ↔ Core `v0.3.9`.
- `flutter analyze` bersih dan `flutter test` lulus.
- APK rilis **dibangun ulang setelah kenaikan versi** (pelajaran `app-v0.2.1`: label versi di APK uji salah).
- Commit, lalu tunggu OK lewat supervisor.

## 5. Kondisi berhenti

- Port Dart tidak bisa mencapai 51/51 tanpa menyimpang dari aturan D7-B, atau tabel D7-E tampak bertentangan dengan aturannya: **stop dan laporkan** (jangan ubah desain atau melemahkan test).
- Butuh kontrak baru, dependensi selain `characters`, atau file di luar wewenang.
- Uji HP menunjukkan teks jawaban hilang, tautan rusak, atau sitasi tampil ganda: **stop dan laporkan segera**.
- Test lama gagal dan perbaikannya berarti melemahkan assertion.

## 6. Gaya laporan

Bahasa Indonesia, ringkas: apa yang dikerjakan, bukti (perintah + hasil, jumlah test, skor fixture D7-E), golden yang berubah, temuan baru, dan satu pertanyaan bila butuh keputusan.
