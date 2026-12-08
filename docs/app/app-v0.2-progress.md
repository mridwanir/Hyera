# Progres — HYERA App `app-v0.2.0` (Chat yang andal)

| Atribut | Keterangan |
| :--- | :--- |
| Brief | [agent-prompt-app-v0.2.0.md](agent-prompt-app-v0.2.0.md) |
| Scope | [app-v0.2-scope.md](app-v0.2-scope.md) §2 baris `app-v0.2.0` |
| Desain | `app-design-v1.1` ([app-design-v1.1-progress.md](app-design-v1.1-progress.md), R1–R8) |
| Branch | `feat/app-v0.2.0` dari `main` @ `9798eee` (memuat tag `v0.3.8`), worktree `.claude/worktrees/app-v0-2-0-fase-1-d6ea6b` |
| Status | Fase 1 (D1 + D2) dan Fase 2 (D3 + D4) selesai, commit lokal. Fase 3 berikutnya. |
| Kontrak | Tidak berubah: gateway-v0.2-design §4–§4.7, fixture `test/fixtures/v1_*.json` tidak disentuh. |

## Baseline (`main` @ `9798eee`)

| Perintah | Hasil |
| :--- | :--- |
| `flutter analyze` | No issues found |
| `flutter test` | 416 lulus |

## Fase 1 — D1 status per pesan + D2 kirim ulang aman

### Yang dikerjakan

| Item | Perubahan | Berkas |
| :--- | :--- | :--- |
| Token | 4 token container v1.1 (`errorContainer`, `onErrorContainer`, `warningContainer`, `onWarningContainer`) masuk `SanctuaryPalette`; `errorContainer` sebelumnya diturunkan lokal di `app_theme.dart` (nilai sama). `warning`/`warningContainer`/`onWarningContainer` tersedia di `SanctuaryTheme` (tidak ada peran warning di `ColorScheme`). | `lib/core/theme/app_tokens.dart`, `app_theme.dart`, `sanctuary_theme.dart` |
| D1 | `MessageDisplayStatus` + `ChatEntry.displayStatus`, diturunkan dari status yang ada: Mengirim… / Terkirim / Diproses… / Menghentikan… / Gagal terkirim / Gagal diproses / Hasil belum pasti / Dihentikan. Pesan selesai tanpa label (R1); pesan riwayat aktif/selesai tanpa label (K-1 tidak dikerjakan). `MessageStatusLine` (ikon 16 + label 12/600 warna `text`; merah/kuning hanya ikon). Live region hanya untuk gagal/belum pasti. Label hilang dengan fade 180 ms (`AnimatedSwitcher`, 0 ms bila reduced motion). Ikon "Diproses…" statis. | `domain/chat_entry.dart`, `presentation/chat_widgets.dart`, `chat_screen.dart` |
| D2 gagal terkirim | Bubble tetap, tepi 1,5 dp `error` (`UserBubble.failed`). `FailedMessageActions`: penjelas ("Tidak ada koneksi." / "Terlalu banyak pesan dalam waktu singkat." + "Belum sampai ke HYERA. Kirim ulang aman: …") dan tombol pill 48 dp "Kirim ulang". Tidak `retryable` → `safe_message` saja, tanpa tombol. Ada pesan aktif lain → tombol nonaktif + "Tunggu balasan sebelumnya selesai." | `chat_widgets.dart` |
| D2 `429` | `ChatEntry.resendAfter` = jam chat + `Retry-After`. Tombol nonaktif "Kirim ulang (n)" menghitung mundur (timer 1 dtk, berhenti di 0). `ChatController.resend()` juga menolak sebelum waktunya (penjaga di controller, bukan hanya UI). | `chat_controller.dart`, `chat_widgets.dart` |
| D2 setelah `202` | `MessageProblemCard` menggantikan `ProblemCard`. Gagal diproses (job `failed`, `outcome_unknown: false`; ditandai `ChatEntry.processFailed`): kartu `errorContainer` + "Tulis ulang" (R2: hanya mengisi kotak tulis + fokus + SnackBar petunjuk; pesan baru dengan key baru hanya bila Kirim ditekan). Hasil belum pasti (`outcome_unknown`, status `unknown`, batas polling, `cancelled` + `outcome_unknown`, atau `GET /jobs` gagal setelah `202`): kartu `warningContainer` + "Muat ulang riwayat" saja. | `chat_widgets.dart`, `chat_screen.dart` |
| D2 kode bantuan | `correlation_id` tidak tampil default; "Detail" membuka "Kode bantuan: …" (`SelectableText`). Teks `ID: …` lama dihapus. | `chat_widgets.dart` |
| Aturan gradient | `notice` "Gagal menghentikan: …" dulu teks merah di atas gradient → kini teks `text` + ikon `error`. | `chat_screen.dart` |

Idempotency tetap: kirim ulang memakai `client_message_id` yang sama, tidak ada kirim ulang otomatis, tidak ada kirim ulang setelah `202` atau saat hasil belum pasti.

### Test

| Perintah | Hasil |
| :--- | :--- |
| `dart format lib test` | bersih |
| `flutter analyze` | No issues found |
| `flutter test` | **455 lulus** (416 baseline + 31 di `test/chat_v020_status_resend_test.dart` + 8 cek kontras/pemetaan token di `test/sanctuary_theme_test.dart`) |

Test baru `test/chat_v020_status_resend_test.dart`:
- pemetaan `displayStatus` untuk setiap state D1 (aktif, selesai, riwayat, gagal terkirim, gagal diproses, belum pasti, `GET /jobs` gagal, dihentikan, dihentikan + `outcome_unknown`);
- controller (mock): urutan Mengirim → Terkirim → Diproses → tanpa label; tanpa koneksi; `429` ditahan sampai `Retry-After` lalu satu pesan tersimpan; job `failed`/`job_timeout` tidak bisa dikirim ulang;
- **kontrak HTTP (adapter palsu)**: gagal jaringan → kirim ulang = dua `POST` dengan `Idempotency-Key` dan `client_message_id` sama (`msg-demo-001`); `429` + `Retry-After: 12` → tidak ada `POST` sebelum 12 dtk, sesudahnya key sama; job `failed` dan `GET /jobs` gagal → tidak ada `POST` kedua;
- widget: label + semantik + live region tiap status; warna label `text` (bukan merah) di dua tema; layar Chat: "Diproses…" tanpa persen, gagal terkirim → kirim ulang → satu jawaban, hitung mundur `429` (30 → 12 → aktif), alasan saat ada pesan aktif, `413` tanpa tombol + kode bantuan di Detail, gagal diproses → Tulis ulang tidak mengirim (jumlah pesan tetap 1, lalu 2 setelah Kirim), belum pasti → kartu kuning tanpa Kirim ulang/Tulis ulang.

Test lama yang berubah karena perilaku desain v1.1 (diganti assertion setara atau lebih ketat, tidak dilemahkan):

| Test | Dulu | Sekarang |
| :--- | :--- | :--- |
| `chat_screen_test` kirim mock | `Selesai` tampil | R1: tidak ada label Mengirim/Terkirim/Diproses/Gagal terkirim setelah jawaban |
| `chat_screen_test` jaringan gagal | `Gagal` + "Tidak dapat terhubung" | "Gagal terkirim" + penjelas lengkap + bubble tetap; setelah kirim ulang: jawaban, label & tombol hilang, 1 pesan tersimpan |
| `chat_screen_v1_test` Hentikan | `Dibatalkan` | Mock membatalkan dengan `outcome_unknown: true` → "Hasil belum pasti" + isi kartu kuning, tanpa Kirim/Tulis ulang, 1 pesan tersimpan |
| `chat_screen_v1_test` VQA-16 | "Status belum diketahui" | "Hasil belum pasti" + isi kartu, tanpa Kirim ulang/Tulis ulang, tetap ada Muat ulang riwayat, tanpa `%` |
| `chat_screen_v1_test` job_timeout | `outcomeUnknownText` | isi kartu kuning, tanpa judul merah, tanpa Kirim/Tulis ulang, ada Muat ulang riwayat |
| `chat_controller_v1_test` `429` | kirim ulang langsung berhasil | kirim ulang sebelum `Retry-After` diabaikan (0 pesan), setelah 30 dtk berhasil dengan id sama (1 pesan) |

### Golden yang berubah (10)

Semua karena desain v1.1, data sintetis tetap:

| Golden | Alasan |
| :--- | :--- |
| `chat_light/dark.png` | Label "Selesai" di bawah pesan user hilang (R1) |
| `chat_history_light/dark.png` | Label status pesan riwayat hilang (R1/K-1) |
| `chat_confirmation_light/dark.png`, `chat_confirmation_expired_light/dark.png` | Label "Selesai" hilang (R1) |
| `chat_outcome_unknown_light/dark.png` | Status "Hasil belum pasti" (ikon kuning) + kartu `warningContainer` dengan Detail + Muat ulang riwayat, menggantikan kartu merah + `ID: …` |

Catatan golden: font uji Ahem membuat label "Muat ulang riwayat" terlipat dua baris di kartu (setiap huruf 14 dp); dengan font sistem muat satu baris.

### Temuan

| ID | Prioritas | Temuan | Usulan |
| :--- | :--- | :--- | :--- |
| F-APP-23 | P3 | Baris D2 "`404` pesan yang dibalas tidak ditemukan → Kirim tanpa kutipan" milik alur D6 (`app-v0.2.1`). Di `app-v0.2.0` satu-satunya pengirim `reply_to_message_id` adalah tombol Ya/Batal kartu konfirmasi; `404` di sana tampil sebagai "Gagal terkirim" + `safe_message` tanpa tombol (tidak `retryable`), dan kartu bisa dijawab lagi (perilaku `v0.1.4`). | Kerjakan "Kirim tanpa kutipan" bersama D6 di `app-v0.2.1`. |
| — | Catatan | "Tulis ulang" mengganti isi kotak tulis dengan teks pesan yang gagal (draf lain yang sedang diketik ikut terganti). Desain tidak mengatur kasus ini. | Pertahankan; tinjau bila owner keberatan saat uji HP. |

## Fase 2 — D3 salin teks + D4 posisi baca

### Yang dikerjakan

| Item | Perubahan | Berkas |
| :--- | :--- | :--- |
| D3 (R3) | `SelectionArea` di seluruh daftar dihapus. Tahan pesan (bubble user atau jawaban HYERA, 500 ms bawaan `onLongPress`) → haptic ringan + `MessageActionSheet` (radius 28, handle, pratinjau 2 baris, baris 56 dp **Salin teks** / **Pilih teks**). "Balas" belum tampil (D6). Pesan `sending` tidak membuka menu; kartu konfirmasi/kartu masalah tidak dibungkus. | `presentation/message_actions.dart` (baru), `chat_screen.dart` |
| D3 Salin | `Clipboard.setData` dengan teks asli (`text` / `result.text` riwayat), termasuk URL dan sitasi apa adanya; label tautan F-APP-21 tidak mengubah yang disalin. SnackBar mengambang "Disalin" 2 dtk tanpa aksi. | `message_actions.dart` |
| D3 Pilih teks | Halaman penuh (`fullscreenDialog`, root navigator) judul "Pilih teks", tombol Tutup 48 dp, `SelectableText` `bodyLarge`. | `message_actions.dart` |
| D3 TalkBack | Aksi kustom "Salin teks" di node semantik bubble user dan jawaban HYERA (tanpa harus menahan). | `chat_widgets.dart` |
| D4 | `_followTail` diganti `_trackChanges`: posisi "di dasar" (≤ 160 dp) dicatat dari gulir pengguna. Jawaban/status baru saat di dasar → ikut ke dasar; saat di atas → posisi tetap + `NewMessagesPill`. Memuat riwayat lama (entri hanya bertambah di atas) → tanpa pill. Kirim / Kirim ulang / Ya-Batal → selalu ke dasar dan pill hilang. | `chat_screen.dart` |
| D4 pill | Pill `primary`/`onPrimary` tinggi 40 dalam area 48, 12 dp di atas kotak tulis, fade + geser 8 dp 180 ms (reduced motion langsung). Ketuk → gulir halus 280 ms (reduced motion lompat) ke dasar; bila jawaban baru lebih tinggi dari layar, ditampilkan dari awalnya. Hilang saat diketuk atau saat pengguna sendiri sampai di dasar. Semantik: tombol + live region "Pesan baru dari HYERA" (diumumkan saat muncul). | `chat_widgets.dart`, `chat_screen.dart` |
| D4 ketahanan | `maxScrollExtent` di `ListView.builder` adalah perkiraan: lompat ke dasar diulang sampai benar-benar di dasar (maks 4 frame), dan berhenti bila pengguna mulai menggulir sendiri (`UserScrollNotification`). | `chat_screen.dart` |

### Test

| Perintah | Hasil |
| :--- | :--- |
| `dart format lib test` | bersih |
| `flutter analyze` | No issues found |
| `flutter test` | **469 lulus** (455 + 14 di `test/chat_v020_copy_position_test.dart`) |

Test baru: tanpa `SelectionArea`; menu tahan pesan user → Salin (papan klip identik, termasuk URL dan sitasi) + "Disalin", tanpa "Balas"; jawaban HYERA → teks asli lengkap; tautan berlabel → teks mentah tersalin walau URL tidak terlihat; Pilih teks → `SelectableText` berisi teks penuh, Tutup ≥ 48 dp kembali ke Chat; pesan `sending` dan kartu konfirmasi tidak membuka menu; aksi kustom TalkBack "Salin teks" ada di bubble user & HYERA dan menyalin saat dijalankan. D4: di atas → jawaban datang → posisi tidak bergeser + pill → ketuk → dasar, pill hilang; pill hilang saat menggulir sendiri ke dasar; di dasar → ikut ke dasar tanpa pill; kirim saat di atas → ke dasar tanpa pill; memuat riwayat lama tidak memunculkan pill; pill 48 dp + live region + tombol.

Test lama yang berubah: tidak ada. Golden yang berubah: tidak ada (menghapus `SelectionArea` tidak mengubah render).

Catatan: "App kembali ke depan + riwayat dimuat ulang" memakai jalur yang sama (perubahan isi entri terakhir), tanpa test terpisah.

## Log

- 9 Des 2026 — Fase 1: D1 + D2, token container v1.1. 455 test lulus, analyze bersih. Commit lokal.
- 9 Des 2026 — Fase 2: D3 + D4. 469 test lulus, analyze bersih. Commit lokal.
