# Progres — HYERA App `app-v0.2.0` (Chat yang andal)

| Atribut | Keterangan |
| :--- | :--- |
| Brief | [agent-prompt-app-v0.2.0.md](agent-prompt-app-v0.2.0.md) |
| Scope | [app-v0.2-scope.md](app-v0.2-scope.md) §2 baris `app-v0.2.0` |
| Desain | `app-design-v1.1` ([app-design-v1.1-progress.md](app-design-v1.1-progress.md), R1–R8) |
| Branch | `feat/app-v0.2.0` dari `main` @ `9798eee` (memuat tag `v0.3.8`), worktree `.claude/worktrees/app-v0-2-0-fase-1-d6ea6b` |
| Status | `DIRILIS` 9–13 Des 2026 (tag `app-v0.2.0`, `app-v0.2.1`, `app-v0.2.2`) · **Dirilis 9 Desember 2026 (tag `app-v0.2.0`).** Fase 1–6 selesai; uji HP owner H1–H9 lulus (9 Des 2026); supervisor: 483/483 test diulang, server H2 (eks `2718`/`2719`) dan H3 (eks `2714`–`2717`) tanpa duplikat. |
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

## Fase 3 — D5 tema tersimpan + R8 Chat layar penuh

### Yang dikerjakan

| Item | Perubahan | Berkas |
| :--- | :--- | :--- |
| D5 simpan (R6/R7) | `ThemePreferenceStore`: mode server → `flutter_secure_storage` (dependensi yang sudah ada) kunci `hyera_theme_mode`, terpisah dari token; mode mock dan konfigurasi build yang ditolak → in-memory. Hanya nilai `system`/`light`/`dark`; tanpa isi chat, tanpa data pribadi (ADR-APP-005 tetap). | `core/theme/theme_mode_provider.dart` |
| D5 baca saat mulai | Dibaca saat `themeModeProvider` dibuat. Tanpa kilatan tema salah: frame pertama ditahan (`deferFirstFrame`/`allowFirstFrame`) maksimal 500 ms hanya untuk penyimpanan Keystore. Gagal/kosong/nilai tak dikenal → Sistem tanpa pesan. Pilihan pengguna di sesi ini tidak ditimpa nilai tersimpan yang terlambat. | `theme_mode_provider.dart` |
| D5 gagal simpan | Tema tetap dipakai sesi ini; `ThemePersistenceNote` (`warningContainer`, live region) tampil di Pengaturan sampai penyimpanan berikutnya berhasil. Teks bantu grup Tampilan: "Pilihan tema disimpan di HP ini." | `settings/presentation/settings_screen.dart` |
| D5 Keluar | `SessionController.logout` hanya menghapus kunci token (`SecureTokenStore.clear` → `delete(key: token)`), tema tetap. `lib/core/session/**` tidak diubah. | — |
| R8 | HP (< 840): Chat tanpa kapsul navigasi; ← "Kembali ke Beranda" (48 dp) di header Chat (juga di layar Chat tidak tersedia). Back Android di Chat → Beranda (`PopScope`), App tidak keluar; lembar/halaman di atasnya (menu pesan, Pilih teks) tertutup lebih dulu. Draf, posisi, dan job berjalan tetap (`indexedStack`). Layar lebar (≥ 840): rail tetap, tanpa ←. `router.dart` tidak diubah. | `core/widgets/app_shell.dart`, `chat_screen.dart` |
| Temuan saat R8 | Chat kini sampai dasar layar: SnackBar "Tulis ulang" (tidak mengambang) menutupi tombol Kirim. Semua SnackBar Chat kini memakai `chatSnackBar` (mengambang 88 dp di atas dasar, seperti "Disalin"). | `message_actions.dart`, `chat_screen.dart` |

### Test

| Perintah | Hasil |
| :--- | :--- |
| `dart format lib test` | bersih |
| `flutter analyze` | No issues found |
| `flutter test` | **481 lulus** (469 + 12 di `test/app_v020_theme_chat_nav_test.dart`) |

Test baru: tema tersimpan Gelap dipakai saat dibuka; pilih Gelap → tersimpan, tetap setelah Keluar (token terhapus) dan saat App dibuka ulang; gagal simpan → tema tetap + catatan, hilang setelah simpan berikutnya berhasil; gagal membaca → Sistem tanpa pesan; nilai terlambat tidak menimpa pilihan pengguna; Keystore (mock): kunci tema terpisah, `SecureTokenStore.clear` tidak menghapus tema; nilai tak dikenal → kosong. R8: HP tanpa `NavigationBar` di Chat, ← ≥ 48 dp → Beranda; `handlePopRoute` di Chat → Beranda tanpa `SystemNavigator.pop`; menu pesan terbuka → back menutup menu dulu, tetap di Chat; draf + job berjalan tetap setelah keluar-masuk; layar lebar rail tetap tanpa ←.

Test lama yang berubah (setara, alasan: R8 menghapus kapsul di Chat): `navigation_test`, `shell_test` (loop lebar layar dan VQA-10 draf), `accessibility_test`, `screens_vd04_test` kini berpindah tab lewat helper `test/helpers/navigation.dart` (`goToTab`: dari Chat ketuk ← dulu, seperti pengguna). Asersi tidak dikurangi; `navigation_test` menambah asersi tidak ada `NavigationBar` di Chat.

### Golden yang berubah (12)

| Berkas | Alasan |
| :--- | :--- |
| `chat_light/dark` | R8: tanpa kapsul, ← di header, kotak tulis di dasar layar |
| `chat_history_*`, `chat_confirmation_*`, `chat_confirmation_expired_*`, `chat_outcome_unknown_*` (light/dark) | sama (R8) |
| `settings_light/dark` | D5: teks bantu "Pilihan tema disimpan di HP ini." di grup Tampilan |

Diperiksa visual: `chat_light`, `settings_dark`.

## Fase 4 — APK rilis (F-APP-04) + jejak `ACCESS_NETWORK_STATE` (F-APP-11)

### F-APP-04 — tanda tangan rilis

`android/app/build.gradle.kts`: `signingConfigs.release` dibuat dari `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) bila file itu ada. Bila tidak ada, `release` memakai debug key dan Gradle menulis peringatan "android/key.properties tidak ada; APK rilis ditandatangani debug key". `key.properties`, `*.jks`, `*.keystore` sudah diabaikan Git (`android/.gitignore`, dicek `git check-ignore`). Agen tidak membuka atau mencetak isi `key.properties`; hanya Gradle yang membacanya saat build.

`android/key.properties` **ada** di worktree ini. Atas izin owner (9 Des 2026), `flutter build apk --release` dijalankan: berhasil, `build/app/outputs/flutter-apk/app-release.apk` (66,6 MB), tanpa peringatan fallback debug.

`apksigner verify --print-certs` (build-tools terbaru, keluaran disaring): verifikasi lulus (exit 0), sertifikat **bukan** "Android Debug".

| Sertifikat penanda tangan (V2) | SHA-256 |
| :--- | :--- |
| Keystore owner | `fbcf02fad4d7a007a88f8179e13d434ba30f12040b2e8ae7657130a702ad22ea` |

### F-APP-11 — `ACCESS_NETWORK_STATE`

Ditelusuri read-only dengan `gradlew :app:processReleaseManifest` (laporan `build/app/outputs/logs/manifest-merger-release-report.txt`) dan `gradlew :app:dependencies --configuration releaseRuntimeClasspath`.

| Temuan | Bukti |
| :--- | :--- |
| Sumber izin | `com.google.android.datatransport:transport-backend-cct:2.3.3` (ADDED), juga `transport-runtime:2.2.6` (MERGED) |
| Jalur dependensi | `mobile_scanner` (pindai QR pairing) → `com.google.android.gms:play-services-mlkit-barcode-scanning:18.3.1` / `com.google.mlkit:vision-common` → `datatransport` |
| Dipakai oleh kode App? | Tidak. Dipakai `datatransport` (pengiriman log/telemetri ML Kit milik Google Play services) untuk memeriksa jaringan sebelum mengirim. |
| Jenis izin | *Normal* (diberikan saat pasang, tanpa dialog runtime). Tidak memberi akses ke data pengguna. |

**Usulan: pertahankan.** Menghapusnya (`tools:node="remove"`) adalah perubahan manifest (perlu izin owner) dan berisiko `SecurityException` di `datatransport` saat ML Kit memeriksa konektivitas, sementara manfaat privasinya kecil (izin normal). Bila ingin mengurangi telemetri ML Kit, itu keputusan terpisah (mis. varian `mobile_scanner` tanpa ML Kit bundel), bukan bagian `app-v0.2.0`. Manifest tidak diubah.

### Test dan build

| Perintah | Hasil |
| :--- | :--- |
| `flutter analyze` | No issues found |
| `flutter test` | **481 lulus** |
| `flutter build apk --debug` | berhasil, `build/app/outputs/flutter-apk/app-debug.apk` (± 168 MB, debug). Peringatan Kotlin KT-73255 berasal dari sumber plugin `mobile_scanner`, bukan kode App. |

## Fase 5 — Uji HP owner

APK rilis (konfigurasi server dari `.env.device` owner, SHA-256 sertifikat `fbcf02fa…22ea`). Hasil owner: H1–H9 lulus, dengan satu catatan di H7.

| # | Hasil |
| :--- | :--- |
| H1–H6, H8, H9 | Lulus (laporan owner) |
| H7 | Lulus lewat "Tanya HYERA". **Gagal** lewat kapsul navigasi langsung setelah App dibuka: back Android menutup App. Diperbaiki (F-APP-24); **uji ulang owner lulus** dengan APK rilis baru (kapsul dan "Tanya HYERA"). |

### F-APP-24 (P2, diperbaiki) — back keluar App dari Chat (predictive back)

Penyebab: Android 16 dengan targetSdk 36 memakai *predictive back* secara bawaan, sehingga sistem memutuskan sendiri apakah back ditangani App lewat `SystemNavigator.setFrameworkHandlesBack`. Navigator cabang Chat yang baru dibuat melaporkan `NavigationNotification(canHandlePop: false)` setelah `PopScope` melapor `true`, sehingga laporan terakhir ke sistem adalah "App tidak menangani back" dan App keluar. `tester.binding.handlePopRoute` (test R8 lama) melewati mekanisme ini, jadi test lama tetap hijau.

Perbaikan: `AppShell` memasang `NotificationListener<NavigationNotification>`. Saat di Chat, laporan `canHandlePop: false` dari cabang diganti `true`. Di luar Chat tidak berubah (back di Beranda tetap keluar App). Berkas: `core/widgets/app_shell.dart`.

Test baru (2, di `test/app_v020_theme_chat_nav_test.dart`): masuk Chat lewat kapsul dan lewat "Tanya HYERA" segera setelah App dibuka → `setFrameworkHandlesBack` terakhir `true`; kembali ke Beranda → `false`. Sebelum perbaikan keduanya gagal (`Expected: true, Actual: false`). `flutter test`: **483 lulus**, analyze bersih. APK rilis dibangun ulang, sertifikat sama.

## Fase 6 — Penutupan

| Item | Nilai |
| :--- | :--- |
| Versi | `pubspec.yaml` `0.2.0+7`; `AppConfig.appVersion = 'app-v0.2.0'` |
| Matrix | `docs/app/README.md` §4: `app-v0.2.0` ↔ `gateway-v0.2.0` ↔ Core `v0.3.8`, `/api/v1` tidak berubah |
| Kontrak | Tidak berubah; fixture `test/fixtures/v1_*.json` tidak disentuh |
| Test | `flutter analyze` 0 issue; `flutter test` **483 lulus** (baseline 416 → +67) |
| Golden berubah | 12 berkas unik: 10 golden Chat (diubah di Fase 1 dan lagi di Fase 3) + `settings_light/dark` (Fase 3) |
| Uji HP | H1–H9 lulus (H7 setelah perbaikan F-APP-24) |
| APK rilis | Ditandatangani keystore owner, SHA-256 `fbcf02fa…22ea`; konfigurasi server dari `.env.device` owner |
| Temuan baru | F-APP-23 (P3, ke `app-v0.2.1`), F-APP-24 (P2, diperbaiki). F-APP-11: usul pertahankan izin, manifest tidak diubah |
| Belum dikerjakan | Push, merge ke `main`, tag `app-v0.2.0`: menunggu OK owner |

## Log

- 9 Des 2026 — Fase 1: D1 + D2, token container v1.1. 455 test lulus, analyze bersih. Commit lokal.
- 9 Des 2026 — Fase 2: D3 + D4. 469 test lulus, analyze bersih. Commit lokal.
- 9 Des 2026 — Fase 3: D5 + R8. 481 test lulus, analyze bersih. Commit lokal.
- 9 Des 2026 — Fase 4: signing rilis dari `key.properties` (fallback debug + peringatan); F-APP-11 ditelusuri (usul pertahankan). APK debug dibangun. STOP Fase 5.
- 9 Des 2026 — APK rilis dibangun atas izin owner; tanda tangan terverifikasi (SHA-256 di Fase 4). STOP Fase 5 menunggu hasil H1–H9.
- 9 Des 2026 — Koreksi: APK rilis pertama dibangun tanpa `--dart-define-from-file=.env.device` sehingga berjalan mode mock (pairing asli ditolak "kode tidak valid" di HP owner). Dibangun ulang dengan `.env.device` milik owner (isi tidak dibaca agen); sertifikat sama (SHA-256 `fbcf02fa…22ea`), bisa dipasang sebagai pembaruan.
- 9 Des 2026 — Uji HP: H1–H9 lulus kecuali H7 lewat kapsul navigasi (F-APP-24). Diperbaiki, 483 test lulus, APK rilis dibangun ulang. Menunggu uji ulang H7.
- 9 Des 2026 — Uji ulang H7 lulus. Fase 6: versi `0.2.0+7`, matrix README. 483 test lulus. Menunggu OK push/merge/tag.

---

# Progres — HYERA App `app-v0.2.1` (Balas pesan tertentu)

| Atribut | Keterangan |
| :--- | :--- |
| Brief | [agent-prompt-app-v0.2.1.md](agent-prompt-app-v0.2.1.md) |
| Desain | `app-design-v1.1` D6 + D2 baris `404` (`F-APP-23`) |
| Branch | `feat/app-v0.2.1` dari `main` @ `aeeb7d6` (memuat tag `app-v0.2.0`), worktree `.claude/worktrees/agent-prompt-app-fase-0-921708` |
| Pasangan | Core `v0.3.9` ([agent-prompt-v0.3.9.md](../alana/agent-prompt-v0.3.9.md)): isi pesan yang dibalas diteruskan ke model |
| Status | **Dirilis 12 Desember 2026 (tag `app-v0.2.1`).** Fase 0–3 selesai; uji HP owner H10–H16 lulus (H12 dan H16 diterima owner tanpa bukti server terpisah); supervisor mengulang `flutter test` sebelum merge. |
| Kontrak | Tidak berubah: `reply_to_message_id` (gateway-v0.2-design §4.1/§4.4/§4.7). Fixture `test/fixtures/v1_*.json` tidak disentuh. |

## Fase 0 — Preflight (9 Des 2026)

Baseline `main` @ `cf058e2`: `flutter analyze` bersih, `flutter test` **483 lulus**. Rencana disetujui supervisor/owner, termasuk:

| Usul | Keputusan |
| :--- | :--- |
| 1 | **Tanpa** "Kirim tanpa kutipan" untuk jawaban Ya/Batal: "ya" tanpa kutipan tidak boleh dikirim. `404` pada jawaban kartu tetap seperti `app-v0.2.0` (Gagal terkirim + `safe_message`, kartu bisa dijawab lagi). |
| 2 | **Tanpa** Balas pada pesan HYERA yang membawa pratinjau konfirmasi (dijawab lewat tombol). Sejalan dengan Core `v0.3.9` Bagian A. |
| 3 | Cuplikan memakai regex sitasi D7-B hanya untuk membuang sitasi (parser chip D7 tetap di `app-v0.2.2`). |
| 4 | Lompat ke pesan asli di daftar malas: perkiraan offset dari indeks, lalu `ensureVisible`. |
| 5 | "Kirim tanpa kutipan": entri gagal dihapus, pesan baru ditambahkan di akhir (seperti prototipe). |

## Fase 1–2 — Balas: menu, geser, bar, kirim, kutipan, lompat, `F-APP-23`

### Yang dikerjakan

| Item | Perubahan | Berkas |
| :--- | :--- | :--- |
| Aturan Balas | `ChatEntry.canReply`: jawaban `done` dengan `assistant_message_id` server, tanpa `confirmation`. Pesan user, kartu, pratinjau konfirmasi, dan entri tanpa id: tanpa Balas (baris menu tidak tampil, geser tidak aktif, tanpa aksi TalkBack). | `domain/chat_entry.dart` |
| Target balasan | `chatReplyTargetProvider` (in-memory, `{assistantMessageId, excerpt}`): bertahan saat ke Beranda dan kembali (R8), dikosongkan saat sesi berakhir. Tidak disimpan di perangkat. | `presentation/chat_controller.dart` |
| Menu (R3) | Baris "Balas" di `MessageActionSheet` + aksi kustom TalkBack "Balas" di node jawaban HYERA. | `presentation/message_actions.dart`, `chat_screen.dart` |
| Geser (R4) | `SwipeToReply`: recognizer drag yang hanya menang bila arah ke kanan dan sudut < 30°, sehingga gulir vertikal dan tahan 500 ms tidak terganggu. Pesan mengikuti jari (maks 72 dp), ikon balas memudar masuk, getar ringan sekali di 64 dp, kembali 180 ms (reduced motion langsung). | `presentation/reply_widgets.dart` (baru) |
| `ReplyPreviewBar` | Di atas kotak tulis: "Membalas HYERA" + cuplikan (1 baris; 2 bila lebar ≥ 412 atau teks diperbesar), ✕ 48 dp "Batalkan balasan" (draf tetap), fokus ke kotak tulis setelah Balas. Semantics "Membalas: <cuplikan>". Muncul/hilang 180 ms (reduced motion langsung). Saat ada pesan aktif bar tetap bisa disiapkan, Kirim nonaktif. | `reply_widgets.dart`, `chat_screen.dart` |
| Cuplikan | `replyExcerpt`: sitasi `[…, hlm. N]`/`[…, bagian N]` dan spasi berlebih dibuang, maks 200 karakter; bila sisanya tanpa huruf/angka → teks asli. | `reply_widgets.dart` |
| Kirim | `send(text, replyToMessageId:)`: `text` tetap teks pengguna saja. Kirim ulang (D2) memakai key dan `reply_to_message_id` yang sama (jalur `_submit` yang ada). | `chat_controller.dart` |
| `QuotedReply` | Di bubble user (terkirim, gagal, riwayat) bila `reply_to_message_id` ada: cuplikan pesan asisten dari daftar yang dimuat, atau "Membalas pesan HYERA sebelumnya" (K-2, tidak bisa diketuk). Ya/Batal memakai mekanisme yang sama (perilaku tombol tidak berubah). | `chat_widgets.dart`, `reply_widgets.dart` |
| Lompat + sorot | Ketuk kutipan → gulir ke jawaban asli (perkiraan offset untuk daftar malas, lalu `ensureVisible` 280 ms), sorot `surfaceElevated` memudar 1 dtk (reduced motion: tanpa sorot), fokus pembaca layar pindah ke pesan itu. Selama lompat, riwayat lama tidak dimuat (ditemukan lewat test: pemuatan di tengah gulir menggagalkan lompat ke pesan teratas). | `chat_screen.dart` |
| `F-APP-23` | `404 not_found` sebelum `202` untuk pesan yang membalas (bukan jawaban kartu) → "Gagal terkirim" + "Pesan yang dibalas tidak ditemukan." + tombol 48 dp **Kirim tanpa kutipan**: entri gagal dihapus, pesan **baru** dengan key baru tanpa `reply_to_message_id`. Nonaktif + alasan saat ada pesan aktif. | `chat_controller.dart` (`sendWithoutQuote`), `chat_widgets.dart` |

### Test

| Perintah | Hasil |
| :--- | :--- |
| `dart format lib test` | bersih |
| `flutter analyze` | No issues found |
| `flutter test` | **514 lulus** (483 + 29 di `test/chat_v021_reply_test.dart` + 2 golden di `test/golden_chat_v021_test.dart`) |

Test baru: cuplikan (sitasi/spasi dibuang, hanya sitasi → teks asli, dipotong); `canReply`/`isReplyTargetMissing`; menu → bar + fokus → kirim membawa `assistant_message_id`; tanpa Balas untuk pesan user dan pratinjau konfirmasi (menu & geser); aksi TalkBack "Balas" hanya di jawaban yang bisa dibalas dan menjalankan Balas; geser ≥ 64 dp membalas, 40 dp/kiri/miring tidak; gulir vertikal tetap jalan; ✕ (≥ 48 dp) membatalkan, draf tetap, ganti target; bertahan ke Beranda dan kembali; hilang saat logout; pesan aktif → bar ada, Kirim nonaktif. **Kontrak HTTP (adapter palsu):** `reply_to_message_id` dan `text` di body; kirim ulang = dua `POST` dengan `Idempotency-Key`, `client_message_id`, dan `reply_to_message_id` sama; `404` → Kirim tanpa kutipan = `POST` kedua dengan key baru (`msg-demo-002`) tanpa `reply_to_message_id`, entri gagal diganti; `404` jawaban Ya → tidak ada Kirim tanpa kutipan, tidak ada `POST` ketiga, kartu bisa dijawab lagi. Widget: kutipan di riwayat setelah Chat dibuka ulang; generik bila pesan asli di luar halaman; ketuk → pesan teratas terlihat + sorot; reduced motion tanpa sorot; Ya/Batal berkutipan; `404` → penjelas + tombol → satu pesan baru tanpa kutipan; tanpa teks internal/uuid; lebar 320/412 + skala teks 2,0 tanpa overflow.

Test lama yang berubah: **tidak ada**.

### Golden

| Berkas | Alasan |
| :--- | :--- |
| `chat_reply_light/dark.png` (**baru**) | D6: bubble berkutipan, bubble gagal `404` dengan kutipan generik + "Kirim tanpa kutipan", `ReplyPreviewBar` di atas kotak tulis |

Golden lama tidak berubah. Diperiksa visual: `chat_reply_light`, `chat_reply_dark`.

### Temuan

| ID | Prioritas | Temuan | Usulan |
| :--- | :--- | :--- | :--- |
| F-APP-26 | P3 | `AnimatedSize` di kartu status Beranda (`features/home/presentation/home_screen.dart`) memakai `SanctuaryMotion.resolve` → durasi 0 saat reduced motion, yang melempar assertion "RenderAnimatedSize was mutated in its own performLayout" (mode debug/test). Ditemukan saat menulis test reduced motion; di `app-v0.2.1` bar kutipan sengaja tidak memakai `AnimatedSize` berdurasi 0. Di build rilis assertion mati, jadi dampak di HP kemungkinan tidak terlihat. Berkas di luar wewenang brief. | Perbaiki di rilis berikut (lewati `AnimatedSize` saat durasi 0). |
| — | Catatan | Geser kanan yang dimulai dari tepi kiri layar dipakai gesture back sistem Android (→ Beranda, R8), bukan Balas. Tidak bisa dicegah App. | Amati di H10. |

## Fase 3 — Uji HP owner (STOP)

APK rilis: `flutter build apk --release --dart-define-from-file=.env.device` (konfigurasi server dari `.env.device` owner, isi tidak dibaca agen; `key.properties` disalin dari checkout utama tanpa dibuka). Berhasil, `build/app/outputs/flutter-apk/app-release.apk` (66,6 MB). Gradle sempat mencatat kegagalan cache inkremental daemon Kotlin untuk plugin `url_launcher_android`/`mobile_scanner` (worktree baru); build tetap lulus.

`apksigner verify --print-certs`: lulus (exit 0), sertifikat V2 SHA-256 `fbcf02fa…22ea`, sama dengan `app-v0.2.0`, jadi bisa dipasang sebagai pembaruan tanpa pairing ulang. Versi App belum dinaikkan (fase penutupan).

| # | Hasil |
| :--- | :--- |
| H10 | Lulus. Balasan dari App tiba di server dengan `reply_to_message_id` jawaban HYERA yang dipilih (eks App Intake 2728–2777, 9 Des 2026). |
| H11 | Lulus. Kutipan tampil di riwayat, ketuk membawa ke pesan asli (uji owner). |
| H12 | Diterima owner (12 Des 2026) tanpa bukti server terpisah. |
| H13 | Lulus. Pratinjau konfirmasi → tombol Ya → aksi uji dijalankan sekali (hapus transaksi uji). |
| H14 | Lulus. Task yang dibalas dipindah ke tanggal yang diminta (eks 2732). Kualitas rujukan "ini/itu" di luar penilaian (Core `F-ALANA-58`). |
| H15 | Lulus. Jawaban jujur tanpa aksi (eks 2737). |
| H16 | Diterima owner (12 Des 2026). |

Data nyata yang berubah karena uji: satu transaksi uji terhapus (H13) dan satu task dipindah tanggal (H14), keduanya disetujui owner saat uji.

## Fase 4 — Penutupan (supervisor, 12 Des 2026)

- Versi `0.2.1+8`, `AppConfig.appVersion` = `app-v0.2.1`. APK yang diuji owner dibangun sebelum kenaikan versi (label di Settings masih `app-v0.2.0`); kode fitur identik. Build ulang APK rilis cukup bila owner ingin label versi yang benar.
- Diulang supervisor sebelum merge: `flutter analyze` No issues found; `flutter test` **514 lulus**. Golden `settings_light/dark.png` diperbarui karena label versi di Pengaturan berubah menjadi `app-v0.2.1` (selisih 0,50%, hanya baris versi; diperiksa visual).
- Temuan terbuka: `F-APP-26` (P3, `AnimatedSize` saat reduced motion). `F-APP-23` resolved.

---

# Progres — HYERA App `app-v0.2.2` (chip sumber D7 + Tulis ulang vs draf)

| Atribut | Keterangan |
| :--- | :--- |
| Brief | [agent-prompt-app-v0.2.2.md](agent-prompt-app-v0.2.2.md) |
| Desain | `app-design-v1.2` + `v1.3`: §D7, §D2-B |
| Branch | `feat/app-v0.2.2` dari `main` @ `5da4581` (memuat tag `app-v0.2.1`, `app-design-v1.3`), worktree `.claude/worktrees/agent-prompt-app-fase-0-276fb2` |
| Status | **Dirilis 13 Desember 2026 (tag `app-v0.2.2`).** Fase 0–5 selesai; uji HP owner H17–H22 lulus; supervisor: 602/602 test diulang sebelum merge. |
| Kontrak | Tidak berubah. Fixture `test/fixtures/v1_*.json` tidak disentuh. |

## Fase 0 — Preflight (12 Des 2026)

`flutter analyze` bersih, `flutter test` **514 lulus**. `parseSources` prototipe (Node) terhadap tabel D7-E: badan dan teks chip **51/51**. Rencana disetujui supervisor dengan keputusan:

| # | Keputusan |
| :--- | :--- |
| 1 | **Penyimpangan desain (VD-B14):** label "Sumber" dan catatan `partial` memakai warna `text`, bukan `textMuted`, karena berada di atas gradient (kontras AA). |
| 2 | Teks `partial` mengikuti D7-C ("Sebagian sumber tidak terbaca."), menggantikan "Sebagian (partial)". Kontrak tidak diubah. |
| 3 | Riwayat tanpa `source_status` diterima sebagai batas kontrak (kandidat `F-APP-27`). |
| 4 | Sheet VD-B22 tanpa ✕ (mengikuti §D2-B), memakai `showModalBottomSheet`. |
| 5 | Cuplikan balasan tetap mempertahankan URL; potongan 200 karakter tidak membelah emoji; sitasi yang dilindungi tetap tampil (D7-B aturan 11). |
| 6 | `characters: ^1.4.1` menjadi dependensi langsung (versi lock tidak berubah). |

## Fase 1–3

| Item | Perubahan | Berkas (di `apps/hyera_app/lib/`) |
| :--- | :--- | :--- |
| Parser D7 | `parseSources` port prototipe sebagai fungsi murni (D7-A, D7-B 1–10) | `features/chat/domain/source_parser.dart` (baru) |
| `SourceChipRow` | Chip halaman/bagian, "+N lainnya" (diperluas per pesan, di memori), catatan `partial` dengan/tanpa chip, satu node pembaca layar per chip, fokus ke chip ke-4 | `presentation/source_chip_row.dart` (baru), `chat_widgets.dart`, `chat_screen.dart`, `chat_controller.dart` |
| Salin | Tetap `result.text` asli | tidak berubah |
| Cuplikan balasan | Memakai parser yang sama + `source_status`; regex lama dihapus | `presentation/reply_widgets.dart` |
| VD-B22 | Sheet lokal saat draf lain; menutup = pertahankan, fokus kembali ke "Tulis ulang"; Ganti draf + `rewriteHint`; tanpa kirim otomatis | `presentation/rewrite_sheet.dart` (baru), `chat_screen.dart`, `chat_widgets.dart` |
| `F-APP-26` | Kartu status Beranda tidak memasang `AnimatedSize` saat durasi 0 (test baru gagal sebelum perbaikan) | `features/home/presentation/home_screen.dart` |

### Test

| Perintah | Hasil |
| :--- | :--- |
| `dart format lib test` | bersih |
| `flutter analyze` | No issues found |
| `flutter test` | **599 lulus** (baseline 514) |
| Fixture D7-E (`test/fixtures/d7e_cases.json`, diturunkan dari tabel desain) | **51/51**: badan, chip, label pembaca layar |

Berkas test baru: `source_parser_test.dart`, `chat_v022_sources_test.dart`, `chat_v022_rewrite_test.dart`, `home_reduced_motion_test.dart`, `golden_chat_v022_test.dart`, `helpers/seeded_chat.dart`. Test lama tidak diubah.

### Golden

| Berkas | Alasan |
| :--- | :--- |
| `chat_sources_light/dark.png` (**baru**) | D7: chip (nama panjang, "Dokumen"), "+N lainnya", `partial` dengan dan tanpa chip |

Golden lama tidak berubah.

### Temuan

| ID | Prioritas | Temuan | Usulan |
| :--- | :--- | :--- | :--- |
| F-APP-26 | P3 | `AnimatedSize` saat reduced motion | **Diperbaiki** di rilis ini. |
| F-APP-27 (kandidat) | P3 | Item riwayat tidak membawa `source_status`: setelah App dibuka ulang, catatan `partial` hilang dan jawaban `error`/`empty_source` ikut diurai (sesuai D7-A). | Pertimbangkan `source_status` di item riwayat pada perubahan kontrak berikutnya. |

## Fase 4 — Uji HP owner (STOP)

APK rilis dibangun 12 Des 2026 (`--dart-define-from-file=.env.device`; `.env.device` dan `key.properties` disalin dari checkout utama tanpa dibuka). Sertifikat V2 SHA-256 `fbcf02fa…22ea`, sama dengan `app-v0.2.1`. Versi belum dinaikkan saat diuji, jadi Pengaturan masih menulis `app-v0.2.1`. APK yang terpasang di HP identik dengan APK yang dibangun (sha256 sama).

**Hasil H17–H22: lulus menurut owner (13 Des 2026).** Pemeriksaan log server (eksekusi PA 2917, 2920, 2923, 2939, semua dipanggil App Intake):

| Yang terlihat di log | Hasil |
| :--- | :--- |
| Empat pesan dari App | semua `success`, tanpa node error; nihil crash App di logcat |
| Jawaban bersumber (2923) | parser memberi dua chip `PDF · hlm. 1` dan `Google Docs · hlm. 1`; teks dan tautan utuh |
| Jawaban tanpa sitasi (2917 bertautan, 2920, 2939) | tidak diperiksa per baris; tidak mengandung pola sitasi D7 yang terlihat |
| H18 (> 3 sumber), H19 (salin), H21 (Tulis ulang), H22 (TalkBack) | tidak tampak di log server; bukti = pernyataan owner + test |

## Tambahan sesudah uji — ikon dan menu sesuai prototype (permintaan owner, 13 Des 2026)

| Item | Perubahan |
| :--- | :--- |
| Ikon | Semua ikon Material diganti `HyeraIcon` (`core/widgets/hyera_icons.dart`, baru): path SVG disalin dari prototype v0.2; `spark`, `phone`, `scan` dari prototype v1.0. Tanpa dependensi baru. |
| Ikon tanpa padanan | `logout`, `storage`, `flask`, `keyboard`, `inbox`, `cloudDone` digambar baru dengan gaya garis yang sama. Catatan tema dan "Versi aplikasi" memakai `alert`. |
| Menu bawah | `SanctuaryNavBar` mengikuti `.nav` v0.2: ikon di atas label, seluruh tujuan terpilih berlatar `surfaceElevated`. Inset tetap 20 dp (spesifikasi; prototype memakai 16). Rail layar lebar tetap. |
| Menu pesan dan sheet VD-B22 | Ikon berwarna `primary`. |
| Pengaturan | Pilihan tema teks saja, tanpa ikon dan tanpa centang. |
| Tidak diubah | Susunan Beranda. Lonceng, mikrofon, dan Planner di prototype v1.0 adalah fitur yang belum ada, jadi tidak dipasang. |

Test: finder ikon dan `NavigationBar` di test lama diganti padanannya (`test/helpers/icons.dart`, `SanctuaryNavBar`); test inset kini mengukur kapsul yang tampak. Ketegasan assertion sama. Baru: `test/hyera_icons_test.dart`. `flutter analyze` bersih, `flutter test` **602 lulus**.

Golden: **semua 22 berkas diperbarui** karena ikon dan menu berubah; `settings_light/dark.png` juga karena pilihan tema dan label versi.

**Belum diuji di HP:** tampilan ikon dan menu baru.

## Temuan sesudah uji

| ID | Prioritas | Temuan | Usulan |
| :--- | :--- | :--- | :--- |
| F-APP-28 (kandidat, Core; didaftarkan sebagai `F-ALANA-64`) | P3 | Sitasi memakai jenis berkas sebagai nama (`[PDF, hal. 1]`), sehingga chip tidak menyebut judul dokumen. | Core menulis nama berkas di sitasi. |
