# Progres — HYERA App Pure Sanctuary v1.0

Branch `feat/app-pure-sanctuary` (worktree `D:\Project\Hyera-app-design`). Brief: `agent-prompt-app-design-v1.0.md`. Jawaban owner D1–D6: default (brief §4.1).
Catatan: `git fetch` + rebase dilakukan terhadap `main` lokal, bukan `origin/main`, karena `main` lokal berisi commit dokumen yang belum di-push (rebase ke `origin/main` akan membuang commit itu).

Baseline (main @ 68cbf1f, 7 Des 2026): analyze 0 issue, test 146 lulus.

## VD-01 — Fondasi tema (7 Des 2026)

- `core/theme/app_tokens.dart`: `SanctuaryPalette` (light/dark dari `design-tokens.json`), `SanctuarySpacing`, `SanctuaryRadius`, `SanctuarySizes`, `SanctuaryMotion`, `SanctuaryEffects`. `AppSpacing/AppRadius/AppSizes/AppColors` lama tidak berubah (diuji).
- `core/theme/app_theme.dart`: `ColorScheme` eksplisit (bukan `fromSeed`), `TextTheme` dari peran tipografi (font sistem, D2), tema komponen (appbar, kartu, input, tombol, navigasi, dialog, snackbar).
- `core/theme/sanctuary_theme.dart` (baru): `ThemeExtension` dengan gradient latar, halo, awan, langit, kaca, bayangan; `copyWith`/`lerp`.
- `themeModeProvider` tidak diubah.
- Token turunan yang **tidak ada** di `design-tokens.json`: `errorContainer` (light `#FBE3E6`, dark `#4A2A38`) dan `scrim`; kontrasnya diuji. Dicatat sebagai usulan untuk paket desain.
- Test baru `test/sanctuary_theme_test.dart` (60): pemetaan light/dark, token lama tak berubah, kontras 13 pasangan palet + 13 pasangan `ColorScheme` per tema, `ThemeExtension`, ganti tema tanpa restart.
- Bukti: `flutter analyze` → `No issues found!`; `flutter test` → `+206: All tests passed!` (146 lama + 60 baru). Test lama tidak diubah.
- VQA-06 (pasangan solid) PASS; VQA-07 PASS.

## VD-02 — Persona dan brand (7 Des 2026)

- `assets/persona/png/neutral.png` disalin dari `docs/app/design/references/persona/neutral.png`; SHA-256 `703d96df9af167fda2aadc06c9fa0024af9c5bc64ec78600c751a1af66ef95fb` (cocok dengan `asset-manifest.json`); didaftarkan di `pubspec.yaml` (`flutter: assets:`). Tidak ada dependensi baru.
- `core/widgets/hyera_persona.dart`: `HyeraPersona` (`.hero` 205 dp, `.avatar` 40, `.chatAvatar` 32), `BoxFit.contain`, tanpa recolor/mirror/crop, halo = layer terpisah, `cacheWidth` mengikuti DPR, fallback ikon bila aset gagal, dekorasi dikeluarkan dari semantics.
- `core/widgets/sanctuary_background.dart`: gradient + awan `CustomPainter` statis; tanpa `BackdropFilter`, tanpa animasi.
- `features/start/presentation/start_screen.dart`: wordmark + persona + "Memeriksa sesi…", tanpa delay buatan. `router.dart` hanya diubah pada builder `/start` (+ import); redirect, daftar route, `sessionRedirect` tidak disentuh. Temuan dari test text scale 2,0: Row label meluap 246 px → diganti `Wrap`.
- Ikon launcher: isi `android-launcher-res.zip` (SHA-256 `002e7efa…2267`) disalin ke `android/app/src/main/res/` (file `ic_hyera*`, `hyera_icon_colors.xml`; file `ic_launcher` lama tidak dihapus). `AndroidManifest.xml`: `android:icon="@mipmap/ic_hyera"` + `android:roundIcon="@mipmap/ic_hyera_round"`; permission, `networkSecurityConfig`, atribut keamanan lain tidak berubah. Rollback: kembalikan `android:icon="@mipmap/ic_launcher"`.
- Test baru `test/persona_start_test.dart` (8): aset asli (ukuran byte), contain tanpa transformasi, semantics, ukuran avatar, fallback, StartScreen light/dark + kontras, layar 320×480 teks 2,0, background tanpa BackdropFilter/animasi.
- Bukti: `flutter analyze` → `No issues found!`; `flutter test` → `+214: All tests passed!`; `flutter build apk --debug` (mock) → `Built build\app\outputs\flutter-apk\app-debug.apk`, exit 0 (peringatan Kotlin dari plugin `mobile_scanner`, sudah ada sebelumnya).
- VQA-01, VQA-09, VQA-21, VQA-26: lihat tabel akhir di VD-07 (verifikasi visual di perangkat menunggu owner).

## VD-03 — Shell dan tampilan status (7 Des 2026)

- `core/widgets/app_shell.dart`: kapsul `NavigationBar` mengambang (radius 32, inset 20 dp, safe area bawah, maks 480 dp) di bawah konten; tinggi dicadangkan lewat `Column` sehingga tidak menutupi konten; disembunyikan saat keyboard terbuka; `NavigationRail` tetap di lebar ≥ 840; `goBranch(index, initialLocation: index == currentIndex)` dan `StatefulShellRoute` tidak diubah. Label: **Beranda**, **Chat**, **Pengaturan**. `ContentWidth` tidak berubah.
- `core/widgets/state_views.dart`: ikon kosong/error dalam lingkaran lembut (`primaryContainer`/`errorContainer`), pesan memakai `onSurfaceVariant`. API widget tidak berubah.
- `core/widgets/not_found_screen.dart`: latar Sanctuary; teks dan aksi tetap.
- **Test lama yang diubah (hanya ekspektasi teks label navigasi, assertion perilaku sama):** `navigation_test.dart` — `'Settings'`→`'Pengaturan'`, `'Home'`→`'Beranda'` (label tab); `pairing_flow_test.dart` — tiga tap yang sama (logout, revoke, kembali ke Beranda). Alasan: label navigasi diindonesiakan (brief §4.1). Test redirect (`sessionRedirect`) tidak diubah.
- Test baru `test/shell_test.dart` (15): label, kapsul tidak menutupi konten, inset, keyboard menyembunyikan kapsul, lebar 320/360/390/430 (Beranda, Chat), text scale 2,0, rail ≥ 840 + konten ≤ 720, state cabang Chat dipertahankan, target sentuh/label (gelap), kontras state views + 404 light/dark, rute 404.
- **Temuan F-APP-DESIGN-01 (pra-ada, diperbaiki di VD-04):** `SettingsScreen` — tombol `TextButton.icon` "Cabut perangkat ini (meniru CLI revoke)" tidak membungkus baris dan meluap di lebar sempit (terlihat di mode mock; di test font Ahem melebih-lebihkan, tetapi pada text scale 2,0 di perangkat risikonya nyata). Cakupan lebar untuk Settings dipindah ke VD-04.
- Bukti: `flutter analyze` → `No issues found!`; `flutter test` → `+229: All tests passed!` (146 lama + 83 baru).

## VD-04 — Layar utama (7 Des 2026)

Hanya tampilan. `chat_controller.dart`, `session_controller`, `core/api|backend|session|config` tidak disentuh; `router.dart` tidak berubah sejak VD-02.

- **Home** (`home_screen.dart`): header (avatar + wordmark), sapaan menurut jam lokal (`greetingForHour`, jam bisa di-override lewat `homeClockProvider` di test) + nama dari `me`, hero persona 205 dp di wilayah 244 dp, status koneksi ringkas dari data nyata (health + me; error aman + "Coba lagi" tetap), kartu "Mode demo" hanya di mock. `text_chat: true` → tombol "Tanya HYERA…" yang hanya pindah ke tab Chat (tanpa draft, tidak mengirim); `text_chat: false` → "Chat belum tersedia" + panduan Telegram, tanpa composer; capabilities belum diketahui → tidak menampilkan apa pun. Tidak ada kartu insight, badge, shortcut, mic, lampiran. Kontrak API dan nama perangkat pindah ke Pengaturan.
- **Chat** (`chat_screen.dart`): user bubble tinted (`primaryContainer`), jawaban asisten sebagai teks bersih + avatar 32 dp (tanpa bubble), `SelectionArea` untuk salin teks, composer pil radius 30, status job memakai enum yang sudah ada, kartu error + "Kirim ulang" (`canResend`) tetap. Judul "Chat (demo)" kini hanya di mock; pesan kosong "dijawab mock" hanya di mock (di mode nyata: "Tulis pesan untuk memulai.").
- **Pengaturan** (`settings_screen.dart`): grup *Tampilan* (Sistem/Terang/Gelap), *Perangkat*, *Simulasi mock* (hanya mock), *Tentang dan sistem*, lalu Logout (dialog konfirmasi dan teks pencabutan tidak berubah). Memperbaiki **F-APP-DESIGN-01**: tombol mock yang meluap → `ListTile`.
- **Pairing** (`pairing_screen.dart`): latar Sanctuary, persona 128 dp hanya bila tinggi efektif ≥ 700 dp (layar pendek/keyboard terbuka memprioritaskan form), ikon pada pesan error (status tidak hanya warna). Judul tetap "Hubungkan HP" (paket desain menyarankan "Terhubung dengan HYERA"; dipertahankan karena dipakai test dan tidak ada alasan kontrak).
- **Pindai QR** (`qr_scan_screen.dart` + baru `qr_scanner_frame.dart`): bingkai sudut, petunjuk, tombol "Ketik kode manual" (= tombol kembali), pesan QR ditolak pindah ke atas dengan ikon. `MobileScannerController`, `evaluateQrValues`, dan siklus kamera tidak diubah.
- **Temuan kontras (VQA-06 gradient aktual):** judul grup Settings memakai `textMuted` di atas gradient (`sky`) = 4,24 < 4,5 → diganti warna teks utama. Menunjukkan bahwa teks `textMuted` tidak boleh ditempatkan langsung di atas bagian atas gradient; usulan untuk paket desain (proposed, tidak mengubah paket).
- **Test lama yang diubah (hanya ekspektasi teks/interaksi visual; assertion perilaku sama):**
  - `find.text('Selamat datang')` → `find.textContaining('Selamat ')` (smoke_test, navigation_test ×3, pairing_flow_test ×4, app_config_test): sapaan kini mengikuti jam.
  - `navigation_test`: "kartu Buka Chat" → "tombol Tanya HYERA…" (teks tombol).
  - `pairing_flow_test`: `'Owner Demo (HP Owner)'` → `'Owner Demo'` di Home, ditambah cek `'HP Owner'` di Pengaturan → Perangkat setelah pairing (cakupan nama perangkat tidak berkurang); dua test logout menggulir dulu ke tombol Logout (di bawah lipatan viewport uji 600 dp).
  - `chat_screen_test`: "Home menampilkan versi kontrak" → "Pengaturan menampilkan versi kontrak" (kontrak pindah ke Pengaturan, scroll dulu); "Home: respons rusak" diakhiri `'Terhubung ke HYERA'` alih-alih `'Kontrak API: v1'` dan memanggil `ensureVisible` sebelum tap "Coba lagi".
  - Tidak ada assertion yang dihapus atau dilemahkan; test redirect di `pairing_flow_test.dart` (`sessionRedirect`) tidak disentuh.
- Test baru `test/screens_vd04_test.dart` (22): sapaan per jam, nama dari `me`, gating `text_chat` (true/false, tanpa kirim), tanpa fitur palsu, label mode demo, info teknis tidak di Home, lebar 320/360/430 × teks 2,0 untuk Home/Settings, grup Settings, Chat (tanpa bubble asisten, judul demo, pesan panjang di 320 dp teks 2,0), Pairing (320 dp teks 2,0; persona di layar tinggi), `QrScannerFrame`, kontras teks + target sentuh di tiga tab light dan dark.
- Bukti: `flutter analyze` → `No issues found!`; `flutter test` → `+251: All tests passed!` (146 lama, sebagian ekspektasi visual diubah + 105 baru).
- VQA-12 (QR/pairing), 13 (capability false), 14–17 (offline/submit/job/logout): test perilaku lama lulus; verifikasi di perangkat tetap menunggu owner (lihat VD-07).

## VD-06 — Aksesibilitas (tanpa D3) (7 Des 2026)

D3 (lokalisasi) ditunda sesuai §4.1, jadi hanya bagian aksesibilitas. **VQA-08 (ID/EN): SKIP** — string tetap Indonesia; tidak ada `flutter_localizations`/`intl`.

- `SanctuaryMotion.resolve(context, duration)`: durasi nol bila sistem meminta animasi dimatikan (`MediaQuery.disableAnimations`); dipakai oleh `AnimatedSize` kartu status Home. Satu-satunya animasi dekoratif di kode redesign; tidak ada loop berjalan terus (`CircularProgressIndicator` hanya untuk loading nyata).
- Persona dekoratif dikeluarkan dari semantics; sapaan = header; judul grup Settings = header; label navigasi dari `NavigationDestination`; status job punya label "Status pesan: …" (kode lama).
- Test baru `test/accessibility_test.dart` (13): text scale 1,0 / 1,3 / 2,0 pada 360×640 untuk tiga tab dan Pairing tanpa overflow; judul kritis tetap ada; `androidTapTargetGuideline` + `labeledTapTargetGuideline` di tiga tab; sapaan = header dan persona tanpa label; reduced motion → durasi nol; tidak ada animasi berjalan di Beranda.
- Bukti: `flutter analyze` → `No issues found!`; `flutter test` → `+264: All tests passed!`.
- Belum bisa diverifikasi tanpa perangkat: TalkBack sungguhan (urutan fokus), pengaturan "Hapus animasi" Android. Masuk daftar cek owner di VD-07.

## VD-05 — Interaksi chat nyata: N/A

Tidak dikerjakan: menunggu `gateway-v0.2.0` + `app-v0.1.4` (GW19: `app-v0.1.4` baru dimulai sesudah branch ini di-merge). Tidak ada aksi demo yang dihubungkan ke endpoint.

## VD-07 — QA dan serah terima (7 Des 2026)

### Perintah dan hasil (dari `apps/hyera_app/`)

| Perintah | Hasil |
| :--- | :--- |
| `dart format lib test` | `Formatted 56 files (0 changed)` |
| `flutter analyze` | `No issues found!` |
| `flutter test` | `+274: All tests passed!` (baseline 146; +128 baru; tanpa test yang dilewati) |
| `flutter build apk --debug` (mock, tanpa `--dart-define` URL) | `Built build\app\outputs\flutter-apk\app-debug.apk` |

Rincian test baru (dihitung per berkas): tema 60, persona/start 8, shell 15, layar VD-04 22, aksesibilitas 13, golden 10 = 128 (274 − 146). Tidak ada test lama yang dihapus atau digantikan.
Golden sintetis: `test/goldens/{home,chat,settings,pairing,error}_{light,dark}.png` (10 berkas, 720×1560, mock, jam 09:00, tanpa data nyata). Font uji = Ahem, jadi golden hanya menjaga layout/warna/komposisi; jangan diregenerasi untuk menyembunyikan regresi.

### Tabel VQA

Build/commit: lihat `git log` branch; perangkat: **belum ada** (semua bukti di bawah dari widget test, golden sintetis, dan analisis kode). Tema: light dan dark. Locale: id.

| ID | Hasil | Bukti / catatan |
| :--- | :--- | :--- |
| VQA-01 | PASS (sintetis) | golden `home_light/dark`, `persona_start_test` (aset asli, contain, tanpa transform). Cek di perangkat: menunggu owner |
| VQA-02 | PASS | `shell_test` 320/360/390/430; `screens_vd04_test` Home/Settings 320/360/430 + teks 2,0; Pairing 320 |
| VQA-03 | PASS | `shell_test`: rail ≥ 840, tanpa kapsul, konten ≤ 720 |
| VQA-04 | PASS | `accessibility_test`: skala 1,0/1,3/2,0 untuk tiga tab dan Pairing |
| VQA-05 | PASS (otomatis) / SKIP (TalkBack) | label + target 48 dp lulus di tiga tab; urutan fokus TalkBack nyata perlu perangkat |
| VQA-06 | PASS | `sanctuary_theme_test` (13 pasangan palet + 13 pasangan scheme × 2 tema) dan `textContrastGuideline` pada layar nyata di atas gradient (menemukan dan memperbaiki F-APP-DESIGN-02) |
| VQA-07 | PASS | `sanctuary_theme_test`: ganti System/Terang/Gelap tanpa restart; `navigation_test` lama lulus |
| VQA-08 | SKIP | D3: lokalisasi ditunda sesuai §4.1 |
| VQA-09 | PASS (otomatis) / SKIP (perangkat) | durasi nol saat `disableAnimations`; tanpa delay buatan di `/start`; tanpa animasi berjalan. "Hapus animasi" Android perlu perangkat |
| VQA-10 | PASS | `shell_test`: kapsul tidak menutupi konten, state cabang Chat dipertahankan; `navigation_test` lama lulus |
| VQA-11 | PASS | `pairing_flow_test` (redirect `sessionRedirect`, 401/revoke) tanpa perubahan assertion; router hanya ganti builder `/start` |
| VQA-12 | PASS (otomatis) / SKIP (kamera) | `evaluateQrValues` + alur Pairing lulus; validator dan siklus kamera tidak diubah. Izin kamera ditolak di perangkat: menunggu owner |
| VQA-13 | PASS | `text_chat` false → "Chat belum tersedia", tanpa composer/aksi (Home dan Chat); `me` loading/error terpisah |
| VQA-14 | PASS (mock) | skenario mock jaringan gagal/respons rusak → pesan aman + coba lagi. Tailscale nyata: perangkat |
| VQA-15 | PASS | `chat_controller_test`/`chat_screen_test` (resend dengan ID sama, `canResend`) lulus; controller tidak diubah |
| VQA-16 | PASS | status job memakai enum lama; `chat_controller_test` lulus; tanpa progres/sukses palsu |
| VQA-17 | PASS | dua test logout (online/offline) lulus, teks pencabutan server tidak berubah |
| VQA-18 | N/A | konfirmasi: fitur masa depan |
| VQA-19 | PASS | tidak ada mic/lampiran/notifikasi di Home/Chat (`screens_vd04_test`) |
| VQA-20 | PASS (widget) / SKIP (keyboard nyata) | kapsul disembunyikan saat keyboard terbuka, pesan panjang di 320 dp teks 2,0 tanpa overflow. Keyboard nyata: perangkat |
| VQA-21 | PASS | `persona_start_test`: aset gagal → fallback ikon, tanpa crash. SVG/Lottie: N/A (tidak dipakai) |
| VQA-22 | SKIP | profil performa perlu `flutter run --profile` di perangkat |
| VQA-23 | PASS | grep diff: tidak ada `*.ts.net`, token, kode pairing, chat ID; kartu/teks demo hanya di mode mock (pesan kosong Chat mode nyata tidak menyebut mock) |
| VQA-24 | PASS | 10 golden sintetis light/dark: Home, Chat, Pengaturan, Pairing, state error |
| VQA-25 | PASS | 146 test lama tetap ada, tidak ada assertion dihapus/dilemahkan; ekspektasi teks yang diubah dicatat per fase (VD-03, VD-04) |
| VQA-26 | SKIP (tampilan) | build APK dan manifest ter-merge memakai `@mipmap/ic_hyera` + `ic_hyera_round`; tampilan adaptive/round perlu perangkat |

### Berkas yang berubah (terhadap merge-base `29c3a4c`)

- Tema/widget: `core/theme/{app_tokens,app_theme}.dart` (diubah), `core/theme/sanctuary_theme.dart` (baru), `core/widgets/{app_shell,state_views,not_found_screen}.dart` (diubah), `core/widgets/{hyera_persona,sanctuary_background}.dart` (baru).
- Fitur: `features/{home,chat,settings,pairing}/presentation/*` (diubah; `chat_controller.dart` tidak), `features/start/presentation/start_screen.dart` dan `features/pairing/presentation/qr_scanner_frame.dart` (baru). `app/router.dart`: hanya builder `/start`.
- Aset/Android: `assets/persona/png/neutral.png`, `pubspec.yaml` (`assets:` saja), `android/app/src/main/res/**/ic_hyera*`, `values/hyera_icon_colors.xml`, `AndroidManifest.xml` (hanya `android:icon` dan `android:roundIcon`).
- Test: 7 berkas baru (tema, persona/start, shell, layar VD-04, aksesibilitas, golden) + 5 berkas lama dengan ekspektasi visual yang diubah (`app_config`, `chat_screen`, `navigation`, `pairing_flow`, `smoke`).
- Dokumen: `docs/app/app-design-v1.0-progress.md`, tiga baris *proposed* di `docs/app/design/design-backlog.md`.
- Tidak disentuh: `chat_controller.dart`, `core/api|backend|session|config`, dependensi (`pubspec.lock` tidak berubah), `CHANGELOG.md`, `docs/versioning.md`, `services/`, `db/`, `workflows/`, n8n.

### Before / after

- **Sebelum:** tema Material 3 dari seed Indigo `#3F51B5`, ikon launcher bawaan Flutter, `/start` berupa indikator putar, `NavigationBar` standar berlabel Home/Chat/Settings, Home berisi teks "Selamat datang" + kartu teknis (kontrak API, nama perangkat) + kartu "Buka Chat", Chat dengan dua bubble, Settings daftar datar.
- **Sesudah:** Pure Sanctuary (palet/token dari paket desain, `ColorScheme` eksplisit, font sistem), persona asli + halo, `/start` bermerek, kapsul navigasi mengambang berlabel Beranda/Chat/Pengaturan, Home dengan sapaan jam lokal + status nyata + "Tanya HYERA…" (hanya bila `text_chat`), Chat dengan teks asisten bersih, Settings berkelompok, Pairing/QR dengan overlay. Perilaku tidak berubah.

### Temuan

| ID | Status | Isi |
| :--- | :--- | :--- |
| F-APP-DESIGN-01 | diperbaiki (VD-04) | tombol mock di Settings tidak membungkus baris dan meluap di lebar sempit/teks besar (pra-ada) |
| F-APP-DESIGN-02 | diperbaiki (VD-04) | teks `textMuted` di atas gradient (`sky`) 4,24:1 < 4,5; usulan paket: VD-B14 |
| F-APP-DESIGN-03 | proposed | token `errorContainer`/`scrim` tidak ada di paket; nilai sementara di `app_theme.dart`; VD-B13 |
| F-APP-DESIGN-04 | catatan | Pairing menyembunyikan persona bila tinggi efektif < 700 dp agar form tetap terjangkau; Home di layar pendek perlu menggulir untuk melihat status/tombol "Coba lagi" |

### Daftar cek di HP Tecno Camon 40 Pro (owner)

Bangun APK mock (tanpa URL server) dan pasang:

```powershell
cd D:\Project\Hyera-app-design\apps\hyera_app
flutter build apk --debug
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

Cek: (1) ikon launcher adaptive + round tampil benar; (2) `/start` → Pairing (mock: "Buat kode" lalu "Hubungkan") → Beranda; (3) tema Sistem/Terang/Gelap, ikuti pengaturan sistem; (4) ukuran font sistem 1,0 / 1,3 / terbesar di Beranda, Chat, Pengaturan; (5) keyboard di Chat: composer terlihat, kapsul menyembunyikan diri lalu kembali; (6) izin kamera ditolak di Pindai QR → kembali dan ketik manual; (7) mode pesawat: pesan error aman + "Coba lagi"; (8) TalkBack: urutan fokus dan label tiga tab; (9) setelan "Hapus animasi" aktif; (10) logout → Pairing dengan pesan. Uji dengan server sungguhan hanya bila owner memintanya dan owner yang mengetik URL-nya.

### Rencana rollback

Setiap fase satu commit; urutan revert dari terbaru: VD-07 (golden + dokumen) → VD-06 → VD-04 → VD-03 → VD-02 → VD-01 (VD-03/04 bergantung pada VD-01/02, jadi revert berurutan). `main` tidak tersentuh. Tolak seluruhnya: hapus worktree dan branch; `app-v0.1.3` utuh. Ikon: kembalikan `android:icon="@mipmap/ic_launcher"`.

### Keputusan owner yang dibutuhkan

1. OK push branch `feat/app-pure-sanctuary`?
2. OK merge ke `main`?
3. Nomor tag App? (D1: tidak memakai `app-v0.1.4`.)

### Uji perangkat owner (7 Des 2026)

Owner memasang APK debug mock di HP Tecno Camon 40 Pro dan menjalankan daftar cek di atas; laporan owner: **semuanya lulus** (tanpa rincian per butir). Dicatat sebagai bukti perangkat untuk baris VQA yang sebelumnya SKIP karena membutuhkan perangkat: VQA-05 (TalkBack), 09 (hapus animasi), 12 (kamera ditolak), 20 (keyboard), 26 (ikon launcher). VQA-22 (profil performa, `flutter run --profile`) tidak ada dalam daftar cek dan tetap SKIP; VQA-08 tetap SKIP (D3). Tidak ada temuan baru.
