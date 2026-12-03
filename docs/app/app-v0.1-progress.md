# HYERA App — Progres `app-v0.1.0` s.d. `app-v0.1.2`

> Catatan progres dan bukti eksekusi brief [agent-prompt-app-v0.1.md](agent-prompt-app-v0.1.md).
> Semua tanggal absolut. Status mengikuti [versioning.md §2.2](../versioning.md#22-status-lifecycle); tidak ada yang `VERIFIED` sebelum owner menyatakannya.

| Atribut | Keterangan |
| :--- | :--- |
| Branch kerja | `claude/hyera-app-v0-1-0-v0-1-2-a996e2` (worktree, bukan `main`) |
| Basis | `origin/main` `93e9f44` (Core `v0.3.0` di-tag) + commit docs lokal |
| Pelaksana | Agen Claude Code (laptop Windows owner) |

---

## Fase 0 — Preflight dan keputusan owner ✅ (3 Desember 2026)

### Toolchain (`flutter doctor -v`)

| Komponen | Hasil |
| :--- | :--- |
| Flutter | 3.41.6 stable (framework `db50e20168`, engine `425cfb54d0`) |
| Dart | 3.11.4 |
| Android SDK | 36.1.0, platform `android-36.1`, build-tools 36.1.0, emulator 36.5.10 |
| JDK | OpenJDK 21.0.10 (JBR bawaan Android Studio). `java` tidak ada di PATH, tetapi Flutter memakai JBR ini secara otomatis. |
| Lisensi Android | Awalnya sebagian belum diterima. Owner menjalankan `flutter doctor --android-licenses` sendiri ("All SDK package licenses accepted"). Cek ulang: `[√] Android toolchain`. |

### Keputusan owner (dijawab di chat, 3 Desember 2026)

1. **Perangkat target:** Tecno Camon 40 Pro (owner menulis "Techno Camon 40 Pro (TechonCM7)"), Android 16 / API 36.
2. **`minSdk`:** 26 (Android 8.0), sesuai usulan agen. Owner tidak meminta nilai lain.
3. **Monorepo** `apps/hyera_app/` dan package name `id.my.hyera.app`: **disetujui**.
4. **ADR-APP-001 → `Accepted`:** **disetujui** dan sudah dicatat di [ADR-APP-001](ADR-APP-001-flutter-foundation.md).
5. Owner meminta agar pekerjaan berlangsung di branch tersendiri, bukan `main`.

---

## Fase 1 — `app-v0.1.0` Init proyek ✅ (3 Desember 2026)

| Item | Hasil |
| :--- | :--- |
| Perintah | `flutter create --org id.my.hyera --project-name hyera_app --platforms android apps/hyera_app` (Android saja) |
| `applicationId` | `id.my.hyera.app`. `namespace` Gradle dan package `MainActivity.kt` (boilerplate hasil generate) tetap `id.my.hyera.hyera_app` supaya file Kotlin tidak perlu dipindah atau diubah. |
| `minSdk` / `targetSdk` | 26 / 36 (dari `aapt dump badging`: `sdkVersion:'26'`, `compileSdkVersion='36'`) |
| Nama aplikasi | `HYERA` (`application-label:'HYERA'`) |
| Versi | `0.1.0+1` → `versionName='0.1.0'`, `versionCode='1'` |
| Dependensi | Hanya `flutter`, `flutter_test`, dan `flutter_lints ^6.0.0`. `cupertino_icons` bawaan template **dihapus** karena tidak ada di daftar yang diizinkan. |
| Lint | `analysis_options.yaml`: `flutter_lints` + `strict-casts`/`strict-inference`/`strict-raw-types` + aturan tambahan (`avoid_print`, `unawaited_futures`, `prefer_single_quotes`, `require_trailing_commas`, dll.) |
| Konfigurasi | `AppConfig` membaca `--dart-define=HYERA_API_BASE_URL`, default `http://localhost` |
| `.gitignore` | Bawaan Flutter (`build/`, `.dart_tool/`, `local.properties`, `key.properties`, `*.jks`/`*.keystore`, `.idea/`, `*.iml`) |

**Bukti:**

```text
$ flutter analyze
No issues found! (ran in 59.8s)

$ flutter test
00:00 +3: All tests passed!     # 2 unit test AppConfig + 1 widget smoke test

$ flutter build apk --debug
√ Built build\app\outputs\flutter-apk\app-debug.apk   # 144.526.720 byte (debug, semua ABI + JIT)
```

Uji pemasangan di HP target dilakukan owner di STOP Fase 3, dengan APK terbaru.
