# Prompt Eksekusi — HYERA App `app-v0.2.1` Balas Pesan Tertentu (untuk agen Claude Code App)

> Status brief: DIJALANKAN 9–12 Desember 2026, hasil: tag `app-v0.2.1` (`07f91b1`)

> Dokumen ini adalah **brief** yang dibaca agen App. Owner membuka sesi Claude Code baru di folder project `D:\Project\Hyera`; worktree dibuat otomatis di `.claude/worktrees/`.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 9 Desember 2026:**
> - Sudah di-tag: `app-v0.2.0` (`f528362`), `app-design-v1.2`, Core `v0.3.8`, `gateway-v0.2.0`.
> - Pasangan brief ini: [agent-prompt-v0.3.9.md](../alana/agent-prompt-v0.3.9.md). Agen workflow membuat Core meneruskan isi pesan yang dibalas ke model.
> - Kontrak **tidak berubah**: `reply_to_message_id` sudah ada di `POST /messages` dan di riwayat.

## Cara menjalankan

| Kapan | Ketik |
| :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca docs/app/agent-prompt-app-v0.2.1.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| **Pesan 2 (inti)** | `Kerjakan app-v0.2.1 sesuai brief mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` |

**Fase 0 adalah titik STOP wajib.** Jangan mengubah kode, test, atau dokumen sebelum supervisor/owner menyetujui laporan Fase 0. Di `app-v0.2.0` titik ini terlewat (`F-APP-25`).

---

Kamu adalah agen pelaksana **HYERA App `app-v0.2.1` — Balas pesan tertentu** (D6 desain `app-design-v1.1`) dan **"Kirim tanpa kutipan"** (`F-APP-23`). App tetap hanya antarmuka. Arti balasan ditentukan Core.

## 0. Sumber kebenaran

1. Paket desain `docs/app/design/`:
   - `screen-specifications.md`: §D6, dan baris `404` di tabel D2;
   - `component-specifications.md`: `MessageActionSheet` (item Balas), `ReplyPreviewBar`, `QuotedReply`, `SwipeToReply`;
   - `localization-copy.json` blok `appV02`;
   - `motion-guidelines.md`;
   - `visual-qa-checklist.md`, baris D6.
   - Prototipe `references/prototype-v0.2.html` (geser, kutipan, lompat ke pesan asli).
2. [app-design-v1.1-progress.md](app-design-v1.1-progress.md): R3/R4 (menu + geser kanan), K-2 (cuplikan riwayat: **tidak** dikerjakan, pakai fallback).
3. [app-v0.2-progress.md](app-v0.2-progress.md): kondisi kode setelah `app-v0.2.0`, termasuk `F-APP-23`.
4. `docs/app/gateway-v0.2-design.md` §4.1 (`reply_to_message_id`: hanya id pesan **asisten** server; selain itu `404`), §4.4 (riwayat), §4.7 (Ya/Batal). **Tidak diubah.**
5. `docs/aturan-pengembangan.md` §8.3.

## 1. Lingkup

| Item | Isi |
| :--- | :--- |
| **Balas lewat menu** | Item "Balas" di menu tahan pesan, **hanya** untuk pesan HYERA yang punya `assistant_message_id` server. Tidak untuk pesan user, kartu, atau pesan lokal. |
| **Geser kanan** | Geser kanan ≥ 64 dp pada pesan HYERA → Balas (R4), dengan getar ringan dan ikon. Tidak bentrok dengan gulir vertikal. Hormati reduced motion. |
| **ReplyPreviewBar** | Kutipan di atas kotak tulis dengan ✕ "Batalkan balasan" (48 dp) dan fokus ke kotak tulis. Cuplikan tanpa sitasi/spasi berlebih. Bertahan saat pindah ke Beranda dan kembali (state Chat R8). |
| **Kirim** | `POST /messages` dengan `reply_to_message_id`. Kirim ulang (D2) memakai key **dan** `reply_to_message_id` yang sama. |
| **QuotedReply** | Kutipan di bubble user yang terkirim dan di riwayat, bila pesan asisten itu ada di daftar yang dimuat. Ketuk → gulir ke pesan asli + sorot. Bila belum dimuat: "Membalas pesan HYERA sebelumnya". |
| **Ya/Batal** | Pesan "ya"/"batal" dari tombol kartu konfirmasi ikut menampilkan kutipan kecil (mekanisme yang sama). Perilaku tombol **tidak berubah**. |
| **`F-APP-23` "Kirim tanpa kutipan"** | `404` karena pesan yang dibalas tidak ditemukan → "Gagal terkirim" + "Pesan yang dibalas tidak ditemukan." + tombol **Kirim tanpa kutipan**. Tombol itu mengirim **pesan baru** (key baru) tanpa `reply_to_message_id`, dan pesan gagal diganti. |

**Bukan lingkup:**
- chip sumber D7 (`app-v0.2.2`);
- cuplikan dari server untuk riwayat (K-2);
- perubahan kontrak/gateway/Core;
- lokalisasi EN.

## 2. Wewenang (sudah disetujui owner)

- Branch baru `feat/app-v0.2.1` dari `main` terbaru (cek memuat tag `app-v0.2.0`).
- Mengubah `apps/hyera_app/lib/features/chat/**`, `lib/core/widgets/**` (komponen chat), dan `apps/hyera_app/test/**`. Golden baru/berubah wajib disebutkan beserta alasannya.
- Versi `0.2.1+8` dan `AppConfig.appVersion = 'app-v0.2.1'` di fase penutupan.
- Menambah bagian `app-v0.2.1` di `docs/app/app-v0.2-progress.md`. Mengubah `docs/app/README.md` (status, matrix §4).
- Menjalankan `flutter pub get` (tanpa dependensi baru), `dart format`, `flutter analyze`, `flutter test`, dan `flutter build apk --release --dart-define-from-file=.env.device`. `key.properties` owner sudah ada di checkout utama; salin ke worktree bila perlu. **Jangan membuka isinya.**
- Commit lokal dengan stage eksplisit.

**Tidak termasuk (wajib tanya):**
- push, merge, tag;
- dependensi baru;
- `lib/core/api/**`, `lib/core/session/**`, `router.dart`, `AndroidManifest.xml`, `build.gradle.kts`;
- fixture kontrak `test/fixtures/v1_*.json`;
- `docs/app/design/**`;
- `services/`, `workflows/`, n8n;
- `CHANGELOG.md`, `README.md` root, `docs/status.md`, `docs/findings.md`.

## 3. Aturan keras

- **Aturan `app-v0.2.0` tetap berlaku:**
  - idempotency (key sama untuk kirim ulang, tanpa kirim otomatis, tanpa kirim ulang setelah `202`/`outcome_unknown`);
  - satu pesan aktif;
  - tanpa penyimpanan lokal isi chat;
  - tanpa rahasia di repo.
- **Kirim tanpa kutipan selalu pesan baru** dengan key baru. Tidak pernah menggunakan ulang key pesan yang gagal.
- **App tidak memutuskan arti balasan.** App tidak menyisipkan teks kutipan ke `text`, cukup `reply_to_message_id`. Teks yang dikirim tetap teks user saja.
- **Desain dipatuhi:** kontras AA, target 48 dp, TalkBack membaca "Membalas: <cuplikan>", reduced motion.
- **Test lama tidak dilemahkan.**

## 4. Fase

### Fase 0 — Preflight dan rencana (**STOP wajib**)
- Jalankan `flutter analyze` + `flutter test` di `main` (baseline 483).
- Laporkan:
  - komponen dan file yang akan disentuh;
  - cara mendapatkan `assistant_message_id` untuk pesan dari sesi ini dan dari riwayat;
  - interaksi geser kanan dengan menu tahan dan gulir;
  - test dan golden yang direncanakan;
  - hal yang tidak cocok antara desain dan kode/kontrak.
- **STOP.**

### Fase 1 — Balas: menu, geser, bar, kirim
Test widget/controller:
- `reply_to_message_id` terkirim benar;
- kirim ulang membawa key dan `reply_to_message_id` yang sama;
- Balas tidak tersedia untuk pesan user/kartu/lokal;
- ✕ membatalkan.

### Fase 2 — QuotedReply, riwayat, Ya/Batal, `F-APP-23`
Test:
- kutipan di bubble dan riwayat;
- fallback generik;
- ketuk lompat + sorot;
- `404` → "Kirim tanpa kutipan" mengirim pesan baru dengan key baru tanpa `reply_to_message_id`.

### Fase 3 — Uji HP owner (**STOP**)
Bangun APK rilis (bisa dipasang menimpa `app-v0.2.0`, tanpa pairing ulang). Uji **H10–H13** bisa langsung. Uji **H14–H16** butuh Core `v0.3.9` sudah publish; tanyakan statusnya ke owner/supervisor.

| # | Skenario | Harapan |
| :--- | :--- | :--- |
| H10 | Tahan pesan HYERA → Balas; dan geser kanan | Bar kutipan muncul, kotak tulis fokus; pesan user/kartu tanpa Balas |
| H11 | Kirim balasan, lalu buka ulang Chat (riwayat) | Kutipan tampil di bubble; ketuk → ke pesan asli |
| H12 | Mode pesawat saat kirim balasan → Kirim ulang | Satu jawaban; supervisor cek 0 duplikat di server |
| H13 | Tombol Ya/Batal kartu konfirmasi (aksi uji kecil) | Perilaku sama seperti `app-v0.2.0`, kini dengan kutipan kecil |
| H14 | Balas jawaban HYERA yang menyebut task uji → "pindahkan yang ini ke besok" | Task yang benar dipindah (Core `v0.3.9`) |
| H15 | Balas pesan lama → pertanyaan tentang "itu" | Jawaban jujur, tanpa aksi |
| H16 | TalkBack pada bar kutipan dan bubble berkutipan | Terbaca "Membalas: …" |

`404` "Kirim tanpa kutipan" cukup dibuktikan lewat test, karena gateway hanya mengembalikan `404` untuk id yang tidak valid.

### Fase 4 — Penutupan (**STOP**)
- Versi `0.2.1+8`.
- Progres dengan hasil H10–H16, golden yang berubah, temuan `F-APP-26`+.
- Matrix `app-v0.2.1` ↔ `gateway-v0.2.0` ↔ Core `v0.3.9`.
- `flutter analyze` bersih dan `flutter test` lulus.
- Commit, lalu tunggu OK lewat supervisor.

## 5. Kondisi berhenti

- Butuh kontrak baru, dependensi, file di luar wewenang, atau perubahan Core di luar brief `v0.3.9`.
- Uji HP menunjukkan pesan/aksi ganda, konfirmasi tereksekusi lewat balasan ke pesan yang bukan pratinjau, atau teks internal `[Pesan yang dibalas …]` tampil di App: **stop dan laporkan segera**.
- Test lama gagal dan perbaikannya berarti melemahkan assertion.

## 6. Gaya laporan

Bahasa Indonesia, ringkas: apa yang dikerjakan, bukti (perintah + hasil, jumlah test), golden yang berubah, temuan baru, dan satu pertanyaan bila butuh keputusan.
