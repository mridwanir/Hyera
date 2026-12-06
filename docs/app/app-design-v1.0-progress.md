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
