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

---

## Fase 2 — `app-v0.1.1` Shell UI ✅ (3 Desember 2026)

| Item | Hasil |
| :--- | :--- |
| Dependensi baru | `flutter_riverpod 3.3.2`, `go_router 17.5.0` (versi dari `pubspec.lock`) |
| Design system | `lib/core/theme/`: token warna (seed Material 3), spacing, radius, ukuran sentuh 48 dp, breakpoint 840 dp; tema light/dark; pilihan tema Sistem/Terang/Gelap di Settings, disimpan in-memory saja (tanpa penyimpanan lokal, ADR-APP-005) |
| Navigasi | GoRouter `StatefulShellRoute.indexedStack`: `/` Home, `/chat` Chat, `/settings` Settings. Rute tak dikenal menampilkan `NotFoundScreen` (404) dengan tombol kembali ke Home. |
| Layout responsif | `NavigationBar` di HP; `NavigationRail` di layar ≥ 840 dp; lebar konten maksimum 720 dp |
| Struktur | Feature-first: `lib/features/{home,chat,settings}/presentation`, `lib/core/{config,theme,widgets}`, `lib/app/{app,router}.dart` |
| State reusable | `LoadingView`, `EmptyView`, `ErrorView` (pesan aman + "Coba lagi"), `AsyncValueView` (memetakan `AsyncValue` Riverpod ke tiga state; detail exception tidak pernah ditampilkan) |
| Aksesibilitas | `Semantics` live region pada loading/error, `semanticLabel` pada ikon state, `MaterialTapTargetSize.padded`, uji guideline `androidTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline` (light & dark) |
| Versi | `0.1.1+2` |

**Bukti:**

```text
$ flutter analyze
No issues found! (ran in 8.4s)

$ flutter test
00:02 +17: All tests passed!
# navigation_test (6): Home→Chat→Settings→Home, kartu Buka Chat, 404 + kembali,
#   NavigationRail di layar lebar, tema Gelap, target sentuh 48dp
# state_views_test (8): loading/empty/error, onRetry, kontras light/dark,
#   AsyncValueView loading/empty/error-tanpa-detail/data
# + app_config_test (2), smoke_test (1)

$ flutter build apk --debug
√ Built build\app\outputs\flutter-apk\app-debug.apk   # 147.570.368 byte
package: name='id.my.hyera.app' versionCode='2' versionName='0.1.1'
```

Navigasi tiga layar sudah diverifikasi lewat widget test. Uji langsung di HP target digabung ke STOP Fase 3.

---

## Fase 3 — `app-v0.1.2` Repository, Dio, mock, contract test ✅ (3 Desember 2026)

| Item | Hasil |
| :--- | :--- |
| Dependensi baru | `dio 5.11.1`, `flutter_secure_storage 11.2.0` (versi dari `pubspec.lock`) |
| Model kontrak | `lib/core/backend/models.dart`: `HealthStatus`, `Me`, `SubmitMessageRequest`, `JobAccepted`, `Job`, `JobStatus`. Parser ketat (`JsonReader`); versi kontrak dideteksi dari `api_contract_version`. |
| Dio + interceptor | `lib/core/api/dio_client.dart`: `X-Correlation-ID` per request, `Idempotency-Key` stabil per pesan (submit tanpa key ditolak sebelum keluar), timeout 10/10/15 s, `ErrorRedactionInterceptor` → `ApiFailure` teredaksi. Tanpa `badCertificateCallback` dan tanpa logging. |
| Token | `TokenStore` + `SecureTokenStore` (Flutter Secure Storage) disiapkan, **tidak dipakai dan tidak berisi**. |
| Repository | Antarmuka `HyeraRepository` dengan dua implementasi: `MockHyeraRepository` (default; in-memory, fixture sintetis, latensi 400 ms, skenario simulasi) dan `HttpHyeraRepository` (hanya diuji dengan adapter palsu). Implementasi dipilih di `hyeraRepositoryProvider` (`--dart-define=HYERA_REPOSITORY=mock\|http`, default `mock`). UI hanya bergantung pada antarmuka. |
| Chat | Kirim → `queued` → poll (`retry_after_ms`/backoff) → `Selesai`/`Gagal`. "Kirim ulang" hanya muncul bila gagal sebelum job diterima, dengan `Idempotency-Key` yang sama. |
| Skenario mock (Settings) | Normal, Jaringan gagal, Respons kirim hilang (timeout), Job gagal, Respons rusak |
| Home/Settings | Home menampilkan status layanan dan versi kontrak dari `health`/`me`; Settings menampilkan versi app, sumber data, versi kontrak, dan pilihan skenario mock |
| Retry otomatis | Auto-retry bawaan Riverpod 3 dimatikan (`ProviderScope(retry: …)`); request hanya diulang lewat "Coba lagi" atau "Kirim ulang" |
| Draft kontrak | [api-v1-contract-draft.md](api-v1-contract-draft.md) |
| Versi | `0.1.2+3` |

**Bukti:**

```text
$ flutter analyze
No issues found! (ran in 3.9s)

$ flutter test
00:04 +62: All tests passed!
#  contract/api_v1_contract_test   29  valid health/me/submit/job; header Idempotency-Key &
#                                      X-Correlation-ID; tanpa Authorization/user_id/chat_id;
#                                      field hilang, tipe salah, versi hilang/tak dikenal,
#                                      JSON rusak, body array/kosong; 409 body aman; 500 HTML
#                                      tidak bocor; 401/403/404/413/422/429/503; timeout;
#                                      offline; TLS; submit tanpa key ditolak
#  chat_controller_test            11  queued→running→done; ack hilang + kirim ulang key sama
#                                      = 1 pesan; offline; job gagal; respons rusak; replay
#                                      key sama = job sama; payload beda = 409; PollPolicy
#  chat_screen_test                 5  kirim sampai balasan, tombol nonaktif, offline + kirim
#                                      ulang, versi kontrak di Home, respons rusak + coba lagi
#  navigation_test 6, state_views_test 8, app_config_test 2, smoke_test 1

$ flutter build apk --debug
√ Built build\app\outputs\flutter-apk\app-debug.apk   # 156.061.080 byte
package: name='id.my.hyera.app' versionCode='3' versionName='0.1.2'  sdkVersion:'26'
sha1 5ae4a8278eb4d6d3e6eb4ae0e41705fb0d34ce2d
```

Pemindaian source (`hyera.my.id`, email, bearer, API key, password, `badCertificateCallback`, `print(`) di `lib/`, `test/`, dan `android/`: tidak ada temuan selain komentar yang menyatakan `badCertificateCallback` tidak dipakai.

**Uji HP owner (3 Desember 2026):** owner memasang APK `0.1.2` (sha1 `5ae4a827…`) di Tecno Camon 40 Pro (Android 16) dan menjalankan daftar uji STOP Fase 3: buka aplikasi, navigasi tiga layar, kirim pesan mock, mode pesawat, skenario jaringan gagal + kirim ulang. Laporan owner: "sudah saya uji di hp saya dan semuanya berjalan lancar".

Catatan uji mode pesawat: mock tidak memakai jaringan sama sekali, jadi mode pesawat membuktikan aplikasi tidak menghubungi jaringan dan pesan tetap selesai. Jalur error jaringan diuji lewat skenario mock "Jaringan gagal" (F-APP-02).

---

## Fase 4 — Penutupan (3 Desember 2026)

### Ringkasan per sub-rilis

| Sub-rilis | Commit | Versi APK | Bukti |
| :--- | :--- | :--- | :--- |
| `app-v0.1.0` | `9e18522` + `c5e4981` | `0.1.0` / versionCode 1 | analyze 0 issue, 3/3 test, APK debug terbentuk |
| `app-v0.1.1` | `6d5967a` | `0.1.1` / versionCode 2 | analyze 0 issue, 17/17 test, APK debug terbentuk |
| `app-v0.1.2` | `3cbc2f3` + commit penutupan ini | `0.1.2` / versionCode 3 | analyze 0 issue, 62/62 test, APK diuji owner di HP |

Tag belum dibuat dan branch belum di-push; keduanya menunggu OK owner.

### Dependensi (`pubspec.lock`)

| Paket | Versi | Jenis |
| :--- | :--- | :--- |
| Flutter SDK / Dart | 3.41.6 / 3.11.4 | SDK |
| `flutter_riverpod` (+ `riverpod`) | 3.3.2 | runtime |
| `go_router` | 17.5.0 | runtime |
| `dio` | 5.11.1 | runtime |
| `flutter_secure_storage` | 11.2.0 | runtime (belum dipakai) |
| `flutter_lints` | ^6.0.0 | dev |
| `flutter_test` | SDK | dev |

Tidak ada dependensi di luar daftar brief. `cupertino_icons` bawaan template dihapus. Tidak ada Kotlin custom: `MainActivity.kt` adalah boilerplate `flutter create` tanpa perubahan.

### Keputusan owner yang tercatat

1. Perangkat target Tecno Camon 40 Pro, Android 16 (3 Des 2026)
2. `minSdk` 26 sesuai usulan, tanpa keberatan owner (3 Des 2026)
3. Monorepo `apps/hyera_app/` dan package `id.my.hyera.app` disetujui (3 Des 2026)
4. ADR-APP-001 → `Accepted` disetujui (3 Des 2026)
5. Kerja di branch tersendiri, bukan `main` (3 Des 2026)
6. Uji HP `app-v0.1.2` lancar (3 Des 2026)

ADR-APP-002 s.d. 005 tetap `Proposed`. Keputusan README §5 no. 2–5 belum diminta dan tidak dibutuhkan di rentang ini.

### Temuan

| ID | Temuan | Status |
| :--- | :--- | :--- |
| F-APP-01 | versioning.md §15.4 belum menetapkan cara mendeteksi versi kontrak. Client mengusulkan field top-level `api_contract_version` di setiap respons; respons tanpa field ini ditolak. | resolved (`app-v0.1.3`: gateway-v0.1.0 mengirim `api_contract_version` di setiap respons, §6). Semula: open, diputuskan di ADR-APP-002/004 sebelum kontrak dibekukan |
| F-APP-02 | Uji manual brief "mode pesawat → error aman" tidak berlaku untuk mock tanpa jaringan. Diganti skenario mock "Jaringan gagal"; mode pesawat tetap diuji sebagai bukti tanpa jaringan. | resolved (deviasi dicatat) |
| F-APP-03 | Konflik kecil di brief: perintah `flutter create --org id.my.hyera --project-name hyera_app` menghasilkan `id.my.hyera.hyera_app`, padahal package yang disetujui `id.my.hyera.app`. `applicationId` diset ke `id.my.hyera.app`; `namespace` Gradle dan package `MainActivity.kt` dibiarkan `id.my.hyera.hyera_app` agar boilerplate Kotlin tidak diubah. Tidak berpengaruh pada identitas aplikasi di HP. | deferred (opsional dirapikan kelak) |
| F-APP-04 | Build type `release` masih ditandatangani debug key (bawaan template). Perlu signing config dan keystore di luar repo sebelum signed internal build (`app-v0.1.5`). | open |
| F-APP-05 | `AndroidManifest.xml` utama belum memuat izin `INTERNET`; izin itu hanya ada di manifest debug/profile bawaan Flutter. Wajib ditambah, beserta kebijakan cleartext (HTTPS saja), saat `HttpHyeraRepository` dipakai di `app-v0.1.3`. | resolved (`app-v0.1.3`: `INTERNET` di manifest utama + `network_security_config` tanpa cleartext) |
| F-APP-06 | Riverpod 3 secara default mengulang provider yang gagal secara otomatis. Fitur ini dimatikan global agar request ke backend hanya diulang atas aksi pengguna. | resolved |
| F-APP-07 | Branch worktree tidak punya upstream, jadi `git pull --rebase` diganti `git fetch` + rebase ke `origin/main` sebelum tiap commit. `origin/main` tetap di `93e9f44` selama sesi, tanpa konflik dengan pekerjaan Core `v0.3.1`. | resolved |

---

# `app-v0.1.3` — Auth & Enrollment

> Brief: [agent-prompt-app-v0.1.3.md](agent-prompt-app-v0.1.3.md). Kontrak server: [gateway-v0.1-design.md](gateway-v0.1-design.md) §5–§6.
> Branch kerja: `claude/hyera-app-v0-1-3` (worktree), dibuat dari `main` lokal `96d368f`, di-rebase ke `main` lokal `6029270`.
> Catatan: Fase 1–3 sempat dikerjakan ganda di branch `claude/eloquent-nightingale-0b3501`. Atas arahan owner branch itu dibuang; satu perbaikan diambil darinya (Chat menampilkan loading / ErrorView + coba lagi saat `me` belum termuat atau gagal).

## Fase 0 — Preflight ✅ (4 Desember 2026)

- `main` lokal memuat `origin/main` (`a1442e1`) plus commit owner yang belum di-push, termasuk `96d368f` (rancangan gateway + brief ini) dan `a5f5cdd` (keputusan gateway, pairing QR). Branch di-rebase ke `a5f5cdd`. Working tree bersih.
- Sesuai rancangan gateway §11, agen App memperbarui README App §5 no. 2–6 (terjawab), ADR-APP-002 → `Accepted`, dan mencatat GW4 di ADR-APP-003 (tetap `Proposed` sampai pemetaan diuji di `gateway-v0.2.0`).
- Baseline: `flutter analyze` → `No issues found!`; `flutter test` → `00:04 +62: All tests passed!`.
- **Keputusan owner GW1–GW8 (dijawab di chat, 4 Desember 2026):** "akses jaringan via tailscale" (GW1); "gateway FastApi di docker dengan batas memori 256MB" (GW2); "one-tim Pairing via QR" (GW3; rancangan gateway dan brief diperbarui di `a5f5cdd` menjadi QR `hyera-pair:v1:<KODE>` + kode teks cadangan, dengan `mobile_scanner` + izin `CAMERA` disetujui); "Riwayat chat: 1 memori dengan telegram" (GW4); "keputusan lainnya juga saya setuju dengan usulan yang ada di dokumen" (GW5–GW8).

## Fase 1 — Manifest & jaringan ✅ (4 Desember 2026)

| Item | Hasil |
| :--- | :--- |
| `INTERNET` | Ditambahkan ke `src/main/AndroidManifest.xml` (menutup F-APP-05 bagian izin) |
| `network_security_config.xml` | `base-config cleartextTrafficPermitted="false"`, trust anchor hanya `system`, tanpa `debug-overrides`; berlaku untuk debug dan release |
| `AppConfig` | Mode ditentukan oleh `HYERA_API_BASE_URL`: kosong → mock (tanpa jaringan); terisi → server. Server wajib `https://` + host, tanpa kredensial, path, query, atau fragment. Selain itu aplikasi menampilkan layar "Konfigurasi build tidak valid" dan tidak membuat client jaringan. `--dart-define=HYERA_REPOSITORY` dihapus. |

**Bukti:** `flutter analyze` → `No issues found!`; `flutter test` → `00:04 +72: All tests passed!` (baru: 8 uji `AppConfig`, 2 uji file konfigurasi Android, 1 widget test layar config tidak valid).

## Fase 2 — Auth di repository dan Dio ✅ (4 Desember 2026)

| Item | Hasil |
| :--- | :--- |
| Model | `EnrollRequest`/`EnrollResult` (wajib `token_type: "Bearer"`, `expires_at` ISO 8601; `toString` tanpa token), `Me` bentuk baru dengan `device` (`device_id`, `device_name`, `enrolled_at`, `expires_at`), `LogoutResult` (`status: "logged_out"`) |
| Error | `pairing_invalid`, `device_limit`, `unauthorized`, `rate_limited` + `Retry-After` (detik → `ApiFailure.retryAfter`). `code` dari server dipakai bila termasuk daftar kode §6; selain itu dipetakan dari status HTTP. |
| `AuthInterceptor` | Memasang `Authorization: Bearer` hanya untuk path ber-auth (semua `/api/v1/*` kecuali `health` dan `auth/enroll`) dan hanya bila origin request sama dengan base URL. Header `Authorization` dari pemanggil di endpoint publik dibuang. Endpoint ber-auth tanpa token ditolak sebelum request keluar. `ErrorRedactionInterceptor` membuang header `Authorization` dan body dari error. |
| `401` | `SessionAwareRepository` → `SessionController.onUnauthorized()`: token lokal dihapus, sesi `signedOut` dengan pesan "pairing ulang". Tanpa retry otomatis. |
| `TokenStore` | Mode server: `SecureTokenStore` (Flutter Secure Storage). Mode mock: `InMemoryTokenStore`, sehingga token demo tidak pernah ditulis ke Keystore. |
| Mock gateway | Meniru §5–§6: kode sekali pakai 10 menit, 5 percobaan salah → hangus, maks 2 perangkat (`409`), logout/revoke → `401`, token 90 hari, enroll > 10 per 15 menit → `429` + `Retry-After`. Ada juga skenario Settings "Rate limit (429)", plus `issuePairingCode()`/`revokeDevice()` yang meniru CLI. Pesan/job mock kini juga ber-auth. |
| Chat | Riwayat in-memory dikosongkan saat sesi berakhir |

**Bukti:** `flutter analyze` → `No issues found!`; `flutter test` → `00:04 +129: All tests passed!`. Uji baru:
- `contract/auth_contract_test` (24): enroll valid/401/409/429±Retry-After/field hilang/tipe salah/versi tak dikenal; `me` valid/`device` hilang/tanggal rusak/401/tanpa token; logout valid/status salah/401; Bearer tidak ke `health`, tidak ke host lain, header palsu dibuang, error tanpa header Authorization
- `mock_gateway_test` (11), `session_test` (7), `pairing_code_test` (19)

## Fase 3 — UI pairing dan sesi ✅ (4 Desember 2026)

| Item | Hasil |
| :--- | :--- |
| Dependensi baru | `mobile_scanner 7.5.0` (disetujui di brief untuk QR, GW3). Izin `CAMERA` + `uses-feature camera required=false`. |
| Layar Pairing | Tombol **Pindai QR** membuka layar pemindai (kamera hanya hidup di layar itu dan dihentikan begitu kode valid terbaca). Hanya teks `hyera-pair:v1:<8 Crockford>` yang diterima; QR lain menampilkan "QR ini bukan kode pairing HYERA" dan tidak pernah dibuka. Izin kamera ditolak → pesan untuk mengetik manual. Cadangan input manual `XXXX-XXXX` (huruf besar, buang spasi/strip, I/L → 1, O → 0). Nama perangkat 1–40 karakter (default `HP Android`). Pesan error aman per `code`, `429` dengan waktu tunggu. Mode mock: tombol "Buat kode" (meniru CLI). |
| Router | `/start` (memeriksa token) → tanpa token `/pairing`, dengan token Home. `401` atau logout langsung mengarahkan ke `/pairing` dengan pesan. |
| Settings | Nama perangkat, `device_id` pendek, tanggal berlaku; **Logout** dengan konfirmasi (server lalu hapus token; bila server tak terjangkau, token tetap dihapus dan muncul instruksi `python -m gateway revoke`). Mode mock: "Cabut perangkat ini (meniru CLI revoke)". |
| Chat | Hanya aktif bila `me.capabilities.text_chat` = `true` (mock demo). Server `gateway-v0.1.0` mengirim `false`, sehingga Chat menampilkan "Chat belum tersedia" dan tidak pernah mengirim pesan ke server sungguhan. Saat `me` dimuat → loading; `me` gagal → ErrorView + coba lagi. |
| Versi | `0.1.3+4` (`AppConfig.appVersion = app-v0.1.3`) |

**Bukti:**

```text
$ flutter analyze
No issues found! (ran in 4.5s)

$ flutter test
00:08 +146: All tests passed!
# pairing_flow_test (17): tanpa token → Pairing; pairing manual sukses → Home + nama dari me;
#   kode salah; rate limit + waktu tunggu; kode tidak lengkap; mode demo; logout online;
#   logout offline + instruksi CLI; revoke (401) → Pairing; text_chat false → Chat nonaktif;
#   evaluateQrValues (4); sessionRedirect (3)

$ flutter build apk --debug          # tanpa HYERA_API_BASE_URL → mode mock
√ Built build\app\outputs\flutter-apk\app-debug.apk   # 174.838.985 byte
package: name='id.my.hyera.app' versionCode='4' versionName='0.1.3'  sdkVersion:'26'
uses-permission: INTERNET, CAMERA, ACCESS_NETWORK_STATE (transitif, F-APP-11)
```

Pemindaian source (`ts.net`, `hyera.my.id`, email, API key, password, `badCertificateCallback`, `print`/`log`): tidak ada temuan. Satu-satunya awalan `hyr_` di `lib/` adalah token mock sintetis `hyr_mock_<acak>`.

## Fase 4 — Uji di HP owner ✅ (4 Desember 2026)

Server: `gateway-v0.1.0` (tag di `fbe9c3e`) ter-deploy di server lewat Tailscale. APK debug dibuild owner dengan `--dart-define=HYERA_API_BASE_URL=<alamat https tailnet>`; alamatnya tidak dicatat di repo.

| Uji | Hasil | Bukti |
| :--- | :--- | :--- |
| Smoke test gateway lewat tailnet (health, TLS valid, enroll salah `401`, 5× salah → kode hangus, `409 device_limit`, logout → token `401`, revoke CLI → `401`, `429` + `Retry-After`) | PASS 31/31 | Sesi gateway, [gateway-v0.1-design.md §12](gateway-v0.1-design.md) Fase 4 |
| Pairing dari HP (QR / kode `pair`) → Home | PASS | Laporan owner; HP terdaftar sebagai perangkat aktif saat uji `device_limit` |
| Settings menampilkan nama perangkat dan tanggal berlaku | PASS | Laporan owner |
| Logout → Pairing; `python -m gateway devices` menunjukkan `dicabut (logout)`; pairing ulang | PASS | Laporan owner |
| Tailscale HP mati → pesan error jaringan aman, tanpa crash | PASS | Laporan owner (juga terlihat sebelum gateway ada: "Tidak dapat terhubung. Periksa koneksi lalu coba lagi.") |
| Revoke dari CLI → app kembali ke Pairing | PASS sebagian | Server: token dicabut langsung `401` (smoke test). Client: `401` → Pairing teruji di widget test `pairing_flow_test`. Tidak diuji terpisah di HP. |

## Fase 5 — Penutupan ✅ (4 Desember 2026)

- Branch `claude/hyera-app-v0-1-3` di-rebase ke `main` lokal `73a2248` (sudah memuat `gateway-v0.1.0` dan tag `v0.3.2`), lalu di-merge fast-forward ke `main`.
- Gate untuk lingkup `app-v0.1.3`: `APP-G01` (HTTPS saja, CA sistem, tanpa cleartext), `APP-G02` (pairing sekali pakai, token opaque di Secure Storage, logout/revoke), `APP-G03` (Bearer hanya ke origin gateway, client tidak mengirim `user_id`/`chat_id`/session key) **PASS untuk lingkup gateway-v0.1** bersama gateway. AuthZ endpoint chat dan transport gateway → n8n diuji di `gateway-v0.2.0` / `app-v0.1.4`.
- README §4 compatibility matrix `app-v0.1.3`; ADR-APP-002 `Accepted`.

### Temuan `app-v0.1.3`

| ID | Temuan | Status |
| :--- | :--- | :--- |
| F-APP-08 | Brief awal menyebut pairing via kode teks, owner memilih QR. Diselesaikan di `a5f5cdd`: QR `hyera-pair:v1:<KODE>` + `mobile_scanner` + `CAMERA`, input manual tetap ada. | resolved |
| F-APP-09 | Client mengirim `pairing_code` 8 karakter kanonik tanpa strip. `gateway-v0.1.0` menormalisasi kode (`auth.normalize_pairing_code`) dan pairing dari HP berhasil. | resolved |
| F-APP-10 | Model HP tidak terbaca tanpa plugin tambahan, jadi nama perangkat default "HP Android" (bisa diubah). | accepted |
| F-APP-11 | APK meminta `ACCESS_NETWORK_STATE` dari dependensi transitif (bukan langsung dari `mobile_scanner`/`flutter_secure_storage`). Tidak berbahaya; ditelusuri sebelum signed build `app-v0.1.5`. | open |
| F-APP-12 | Fase 1–3 sempat dikerjakan ganda di branch `claude/eloquent-nightingale-0b3501`; branch itu dibuang atas arahan owner, satu perbaikan Chat diambil. | resolved |

# `app-v0.1.4` — Chat nyata (dikerjakan 7 Desember 2026, branch `feat/app-v0.1.4`)

> Semua hasil di bawah **diuji dengan mock**, bukan dengan server sungguhan. `gateway-v0.2.0` dan Core `v0.3.6` belum ada; uji server dilakukan di Fase 5.

## Fase 1 — Model, fixture, contract test ✅ (7 Desember 2026)

- Model baru di `core/backend/models.dart`: `Confirmation`, `CancelResult`, `HistoryMessage`, `MessagePage`; `Job` kini memuat `confirmation` dan `outcome_unknown`. Parser ketat per status (§4.7): `result` wajib untuk `succeeded`/`partial`/`awaiting_confirmation`, `confirmation` wajib untuk `awaiting_confirmation`, `error` wajib untuk `failed`/`cancelled`. `error.safe_message` kosong dipetakan ke pesan bawaan kode (Revisi 1).
- 36 fixture `test/fixtures/v1_*.json` (replay 202, tiap status job, `failed` per kode, cancel, riwayat dua halaman + kosong, error 409/413/422/429/503, varian tidak valid).
- `core/api/api_failure.dart`: hanya penambahan konstanta/entri sesuai wewenang tambahan (`idempotency_conflict`, `chat_unavailable`, `core_unavailable`, `job_timeout`, `core_error`). Logika pemetaan tidak berubah.
- Commit: `f4d0c61` (rebased: `0d4933d`), `4f02f6f`.

## Fase 2 — Repository HTTP dan mock ✅

- `HyeraRepository` + `HttpHyeraRepository` + `SessionAwareRepository`: `cancelJob`, `listMessages(limit, before)`.
- `MockHyeraRepository`: replay/409 key, 2 job aktif (`429` + Retry-After), 413/422, `reply_to` tak dikenal 404, `503 chat_unavailable`, job lambat, `awaiting_confirmation` → "ya"/"batal" sebagai job baru, konfirmasi kedaluwarsa (diputuskan "server" mock), cancel `queued`/`running` (+`outcome_unknown`, balasan terlambat masuk riwayat), `job_timeout`, riwayat berhalaman (kursor opak). Skenario baru muncul otomatis di dropdown Settings (mode mock).
- Test: `http_repository_v1_test.dart`, `mock_chat_scenarios_test.dart`. Commit `3003678`.

## Fase 3 — Controller chat ✅

- Satu pesan aktif (`SendResult.busy`), validasi 1–4000, `client_message_id` sekali pakai, kirim ulang hanya sebelum `202` dan `retryable`.
- Polling mengikuti `retry_after_ms` (maks 5 dtk), berhenti di total jeda ±200 dtk → status `unknown`.
- Riwayat: `loadHistory` (30 terakhir; juga saat app kembali ke depan), `loadOlder` (kursor), rekonsiliasi job riwayat yang belum selesai lewat `GET /jobs/{id}` tanpa kirim ulang; merge dengan entri lokal tanpa duplikat.
- Konfirmasi (`answerConfirmation`: pesan biasa, tanpa `confirmation_id`), cancel jujur, `503 chat_unavailable` → "Chat belum tersedia".
- Test: `chat_controller_v1_test.dart` (30 test; VQA-15/16, konfirmasi ya/batal/kedaluwarsa, cancel, riwayat, app dibuka ulang di tengah job, batas 200 dtk dengan waktu virtual). Commit `41613d1`.

## Fase 4 — UI chat ✅

- `chat_widgets.dart`: `UserBubble`, `AssistantMessage`, `JobStatusView` (tanpa persentase), `ProblemCard`, `ConfirmationCard` (ringkasan, "Berlaku sampai", Ya/Batal sekali tap, nonaktif setelah dijawab/kedaluwarsa/ada pesan aktif). Tombol "Hentikan" dengan teks jujur, indikator memuat riwayat lama, banner gagal muat riwayat, composer terkunci dan batas 4000.
- Golden baru (light/dark): `chat_history`, `chat_confirmation`, `chat_confirmation_expired`, `chat_outcome_unknown`. Golden lama tidak berubah.
- Test: `chat_screen_v1_test.dart` (9 widget test). Commit `ee2a3a2`.

### Bukti (mock, 7 Desember 2026)

```text
flutter analyze  → No issues found!
flutter test     → +389: All tests passed!   (baseline 274; +115)
dart format      → 0 changed
```

| VQA | Status (mock) | Bukti |
| :--- | :--- | :--- |
| 13 | PASS | `chat_screen_v1_test` (503 → "Chat belum tersedia"); `chat_screen_test` (capability false) |
| 14 | PASS | `chat_screen_test` jaringan gagal; `chat_controller_v1_test` gagal muat riwayat |
| 15 | PASS | tap ganda, ack hilang, kirim ulang key sama |
| 16 | PASS | queued/running/gagal/timeout/unknown; tanpa kirim ulang setelah `202` |
| 17 | belum diubah | tidak tersentuh versi ini (`session_test`/`pairing_flow_test` tetap lulus) |
| 18 | PASS (mock) | kartu: ringkasan, kedaluwarsa dan terkunci, tanpa `confirmation_id` |
| 19 | PASS | tidak ada lampiran/mikrofon |
| 20 | PASS sebagian | multiline 1–4 baris, kolom bisa menggulir; keyboard fisik belum diuji di HP |
| 23 | PASS | tidak ada `print`/log, tidak ada URL `*.ts.net` |
| 24 | PASS | golden light/dark |
| 25 | PASS | 274 test lama lulus; dua assertion lama diselaraskan (lihat F-APP-13) |

### Temuan `app-v0.1.4`

| ID | Temuan | Status |
| :--- | :--- | :--- |
| F-APP-13 | Dua test lama (`chat_controller_test` "409", `api_v1_contract_test` "409") mengharap `code == 'conflict'` karena `idempotency_conflict` dulu belum dikenali. Setelah kode dikenali (wewenang tambahan, Revisi 1) nilainya menjadi `idempotency_conflict`. Perilaku yang diuji (status 409, tidak ada pesan ganda) tidak berubah. | resolved |
| F-APP-14 | Kontrak §4.4 tidak menyebut nama array riwayat; dijawab supervisor sebagai `items` (Revisi 1). | resolved |
| F-APP-15 | Kirim ulang setelah `ack hilang` sempat tampil ganda di layar: entri lokal (tanpa `message_id`) belum bisa dicocokkan dengan item riwayat server. **Diperbaiki tanpa mengubah kontrak** (`ebbe750`): entri lokal yang gagal sebelum `202` (`error` + `canResend`, tanpa `message_id`/`job_id`) dicocokkan satu-satu dengan item user riwayat yang belum tercocok, berteks sama persis dan dibuat antara 2 menit sebelum dan 10 menit sesudah entri lokal. Entri lalu memakai data server (seperti respons replay), tidak lagi menawarkan kirim ulang, dan job-nya direkonsiliasi lewat `GET /jobs`. Risiko sisa: pesan identik dari perangkat App kedua dalam jendela yang sama bisa salah dicocokkan (hanya tampilan; server tetap benar). Test: 5 kasus di `chat_controller_v1_test` (2 di antaranya gagal tanpa perbaikan). | resolved |
| F-APP-17 | Penyimpangan wewenang yang diterima supervisor (7 Des 2026): `core/session/session_aware_repository.dart` diubah untuk meneruskan `cancelJob`/`listMessages` lewat `_guard` (`401` → sesi berakhir). Wajib karena kelas itu mengimplementasikan `HyeraRepository`; tidak ada logika lain yang berubah. Seharusnya disebut di laporan Fase 2. | accepted |
| F-APP-18 | Masukan UX owner (uji HP Fase 5): batas visual antara pesan owner dan pesan Hyera harus lebih jelas. Dikerjakan di `app-v0.1.5`. | fixed (`app-v0.1.5` Fase 1; menunggu uji HP) |
| F-APP-19 | Masukan UX owner (uji HP Fase 5): tombol Enter di keyboard HP menambah baris baru, bukan mengirim pesan. Dikerjakan di `app-v0.1.5`. | fixed (`app-v0.1.5` Fase 1; menunggu uji HP) |
| F-APP-16 | Rekonsiliasi hanya memoll 2 job riwayat terbaru yang tak berjawaban (sejajar batas aktif server). Job lebih tua tanpa jawaban tampil sebagai "belum diketahui/berjalan" sampai polling selesai. | accepted |

## Rebase sebelum Fase 5 (7 Desember 2026)

- `feat/app-v0.1.4` di-rebase ke `main` lokal `7d6112e` (memuat `gateway-v0.2.0` dan Core `v0.3.6` bagian B). Tanpa konflik.
- Sesudah rebase: `flutter analyze` → `No issues found!`; `flutter test` → `+389: All tests passed!`.
- Sesudah perbaikan F-APP-15 (`ebbe750`): `flutter analyze` → `No issues found!`; `flutter test` → `+394: All tests passed!`. Fixture `v1_*.json` tidak diubah.

## Fase 5 — Uji server sungguhan ✅ (7 Desember 2026)

Konfirmasi supervisor (7 Des 2026): `gateway-v0.2.0` di-merge ke `main` dan di-deploy (`text_chat: true`), Core `v0.3.6` bagian B live, satu giliran end-to-end server lulus (`queued` → `succeeded`), kontrak §4/§4.7 + Revisi 1 tidak berubah.

### Build APK debug (di laptop owner)

```powershell
cd D:\Project\Hyera-app-v0.1.4\apps\hyera_app
flutter build apk --debug --dart-define=HYERA_API_BASE_URL=<DIISI OWNER, alamat https tailnet gateway>
```

Hasil: `build\app\outputs\flutter-apk\app-debug.apk`. Pasang menimpa `app-v0.1.3` (kunci debug laptop sama, token tersimpan biasanya ikut). Bila App meminta pairing ulang, buat kode baru di server (`python -m gateway pair`); batas 2 perangkat aktif, saat ini 1 terpakai. Alamat server tidak dicatat di repo.

### Daftar uji HP (isi kolom Hasil: PASS/FAIL + catatan singkat, tanpa isi chat asli)

| # | Uji | Langkah | Yang diharapkan | Hasil |
| :---: | :--- | :--- | :--- | :--- |
| 1 | Kirim dan terima jawaban | Buka Chat, kirim pesan pendek | Status Antre → Diproses → Selesai; jawaban HYERA tampil sebagai teks biasa yang bisa dipilih/disalin | [ ] |
| 2 | Rekap pengeluaran | Tanya rekap pengeluaran, lalu tanya hal yang sama di Telegram | Angka dan isi sama dengan Telegram; tidak ada label sumber yang dikarang | [ ] |
| 3 | Aksi tulis → Ya | Minta catat satu transaksi kecil → kartu Konfirmasi tampil (ringkasan, "Berlaku sampai") → tap Ya | Muncul pesan "ya" dan jawaban HYERA; transaksi tercatat **sekali** (cek di Keuangan/Telegram); tombol kartu nonaktif | [ ] |
| 4 | Aksi tulis → Batal | Minta catat transaksi lain → tap Batal | Jawaban HYERA menyatakan batal; **tidak** ada transaksi baru | [ ] |
| 5 | Tutup app di tengah job | Kirim pertanyaan yang agak lama, tutup app (swipe) saat Diproses, buka lagi dan masuk Chat | Pertanyaan dan jawabannya muncul dari riwayat; pesan tidak terkirim dua kali | [ ] |
| 6 | Tailscale mati | Matikan Tailscale di HP, buka Chat / kirim pesan | Pesan error aman ("Tidak dapat terhubung…"), tanpa crash dan tanpa detail teknis; setelah Tailscale hidup, Kirim ulang berhasil tanpa pesan ganda | [ ] |
| 7 | App dan Telegram berdekatan | Kirim satu pesan dari App lalu segera satu dari Telegram | Keduanya dijawab; HYERA mengingat konteks keduanya (memori satu) | [ ] |
| 8 | Hentikan (opsional) | Kirim pesan, tap Hentikan saat Diproses | Teks "Hentikan hanya berhenti menunggu…" tampil; status akhir Dibatalkan, bila perlu disertai "Hasil tidak pasti…" | [ ] |

Catat juga versi yang diuji (commit branch) dan tanggal. Temuan kontrak atau server dilaporkan ke supervisor; App tidak disesuaikan diam-diam.

### Hasil uji HP owner (server sungguhan, 7 Desember 2026)

Diuji owner lewat `gateway-v0.2.0` dan Core `v0.3.6` (bagian B) ke server sungguhan, bukan mock. Alamat server dan isi chat tidak dicatat.

| Uji | Hasil |
| :--- | :--- |
| Pairing dan chat (kirim, terima jawaban) | PASS |
| Rekap pengeluaran | PASS |
| Aksi tulis (hapus) → kartu konfirmasi → Ya → terhapus sekali | PASS |
| Aksi tulis → Batal → konfirmasi ditutup, data tetap | PASS |
| Satu kasus "ya" tidak diteruskan model ke tool | Temuan Core **F-ALANA-46** (perilaku model di PA), bukan bug App; tidak ditindak di App |

Masukan UX owner dicatat sebagai F-APP-18 dan F-APP-19 (terbuka, untuk `app-v0.1.5`). Nomor F-APP-16/17 sudah dipakai sebelumnya, jadi tidak dipakai ulang.

## Fase 6 — Penutupan (7 Desember 2026)

- `pubspec.yaml`: `version: 0.1.4+5`.
- `flutter analyze` → `No issues found!`; `flutter test` → `+394: All tests passed!`.
- Push, merge ke `main`, dan tag `app-v0.1.4` menunggu OK owner/supervisor.

---

# `app-v0.1.5` — Gate fondasi & UX chat (dikerjakan 7 Desember 2026, branch `feat/app-v0.1.5`)

Brief: [agent-prompt-app-v0.1.5.md](agent-prompt-app-v0.1.5.md). Basis `main` @ `eb1cda4`.

## Fase 0 — Baseline

- `flutter analyze` → `No issues found!`; `flutter test` → `+394: All tests passed!`.

## Fase 1 — UX chat ✅ (7 Desember 2026)

- **F-APP-18** (`chat_widgets.dart`): gelembung user tetap *tinted* (`primaryContainer`) tetapi kini lebar maks 85% kolom (sebelumnya 480 dp tetap, sehingga di HP nyaris selebar layar), tepi `primary` dengan opasitas `SanctuaryEffects.decorativeBorderOpacity` agar tidak menyatu dengan gradien lavender, dan sudut kanan-bawah `SanctuaryRadius.small` sebagai "ekor". Jawaban HYERA tetap teks bersih rata kiri dengan avatar, ditambah label nama `HYERA` (`primary`, kontras ≥ 4,5 terhadap latar sudah diuji palet). Label semantik `Pesan kamu` / `Balasan HYERA` untuk pembaca layar. Jarak user → jawaban `SanctuarySpacing.sm` (12).
- **F-APP-19** (`chat_screen.dart`): composer `keyboardType: multiline`, `textInputAction: newline`, `onSubmitted` dihapus. Enter menambah baris; kirim hanya lewat tombol Kirim. Composer tumbuh 1→4 baris lalu isinya bergulir (`maxLines` tetap 4).
- Test baru `test/chat_ux_v015_test.dart` (6): aksi Enter = newline tanpa kirim, teks multibaris terkirim utuh lewat tombol, tinggi composer berhenti di batas, tata letak user kanan ≤ 85% / HYERA kiri + label, warna dan tepi gelembung, label semantik, `textContrastGuideline` light dan dark.
- Golden chat diperbarui (disengaja): `chat_light/dark`, `chat_history_*`, `chat_confirmation_*`, `chat_confirmation_expired_*`, `chat_outcome_unknown_*`. Golden Home/Settings/Pairing/error tidak berubah.
- Test lama `menggulir ke atas memuat pesan lebih lama`: entri lebih tinggi sehingga 6× seret tidak lagi cukup. Loop diubah menjadi "seret sampai teks persis `Pertanyaan sintetis ke-1` terlihat, maks 12×"; assertion tidak diubah.
- `flutter analyze` → `No issues found!`; `flutter test` → `+400: All tests passed!`.

## Fase 2 — Checklist gate ✅ (7 Desember 2026)

- [app-v0.1.5-gate-checklist.md](app-v0.1.5-gate-checklist.md): status, bukti, dan langkah yang kurang untuk `APP-G01`–`G08`, daftar uji HP build `0.1.5` (F1–F2, U1–U9), dan tugas supervisor/owner S1–S6.
- Cek ulang G01 dari App: `git diff main` untuk `android/`, `lib/core/config`, `lib/core/api` kosong; pindai source tanpa temuan (hanya komentar "tidak ada `badCertificateCallback`").

## Fase 3 — Uji HP owner dan F-APP-20 (7 Desember 2026)

### F-APP-20 — tautan di balasan HYERA bisa diketuk

Temuan uji HP owner, diteruskan supervisor. Owner menyetujui dependensi baru `url_launcher` (plugin resmi Flutter) hanya untuk membuka tautan `https` di aplikasi eksternal.

- `pubspec.yaml`: `url_launcher: ^6.3.3` (satu-satunya dependensi baru; `pubspec.lock` ikut). `AndroidManifest.xml` tidak diubah: App tidak memakai `canLaunchUrl`, cukup `launchUrl(..., externalApplication)`, dan kegagalan ditangani.
- `lib/features/chat/presentation/chat_links.dart`: `splitLinks` hanya menjadikan tautan `https://` dengan host dan tanpa kredensial (`user@host`); tanda baca penutup dan kurung tutup tak berpasangan dibuang. `http`, `intent`, `file`, `javascript`, `tel`, `mailto`, dll. tetap teks biasa. `LinkifiedText` dipakai hanya di `AssistantMessage` (pesan owner tidak di-linkify); tautan bergaris bawah dengan warna `primary`, label semantik `Tautan <url>`, teks tetap bisa dipilih. Pembuka tautan lewat `linkOpenerProvider` (bisa di-mock); gagal → snackbar "Tautan tidak bisa dibuka.", tanpa crash, tanpa penyimpanan lokal.
- Test baru `test/chat_links_test.dart` (11): deteksi + tanda baca, teks utuh, skema ditolak, tanpa host/kredensial ditolak, gaya + semantik, tap memanggil launcher, gagal → snackbar, skema ditolak tidak punya recognizer, pesan owner tidak di-linkify, kontras AA light/dark.
- Golden tidak berubah (balasan mock tidak memuat tautan).
- `flutter analyze` → `No issues found!`; `flutter test` → `+411: All tests passed!`.

### Hasil uji HP owner (sebagian)

| # | Uji | Hasil |
| :---: | :--- | :--- |
| F1 | F-APP-18 beda pesan sekilas | PASS (owner): perubahan tampilan dinilai belum terlalu besar, owner memutuskan dibiarkan apa adanya. |
| F2 | F-APP-19 Enter = baris baru | PASS |
| F3, F4 | Tautan bisa diketuk / tautan berlabel | PASS |
| U1–U9 | Gate | Lihat [checklist §3](app-v0.1.5-gate-checklist.md#3-uji-hp-owner-fase-3--build-015) (diisi supervisor dari log server/gateway/n8n, 7–8 Des 2026). |

### Temuan `app-v0.1.5`

| ID | Temuan | Status |
| :--- | :--- | :--- |
| F-APP-20 | Uji HP owner: tautan `https` di balasan HYERA tidak bisa diketuk. Dikerjakan dengan `url_launcher` (disetujui owner). | fixed (HP F3 PASS) |
| F-APP-21 | Koreksi supervisor: pola `label (https://…)` di balasan HYERA menampilkan URL mentah. Kini hanya label yang tampil sebagai tautan; tanpa kartu file, ikon jenis file, atau tombol unduh. | fixed (HP F4 PASS) |
| F-APP-22 | Perangkat yang baru di-pairing melapor `app_version` `app-v0.1.3`: konstanta `AppConfig.appVersion` tidak ikut diperbarui sejak `app-v0.1.3`. Owner mengizinkan perubahan satu konstanta itu di `core/config`. | fixed (`app-v0.1.5`) |

### F-APP-21 — tautan berlabel tanpa URL mentah

- `chat_links.dart` `splitLinks`: bila tautan `https` valid ditulis `label (https://…)` (spasi, kurung buka, URL, kurung tutup), yang tampil hanya label sebagai tautan; URL, kurung, dan spasi sebelumnya disembunyikan. Label = teks di baris yang sama sebelum " (", sesudah pemisah kalimat terakhir (`: `, `. `, `; `, `! `, `? `) dan penanda daftar (`- `, `* `, `• `, `1. `, `1) `); kosong atau > 120 karakter → aturan F-APP-20 (URL tampil). Pembaca layar: "Tautan <label>". Aturan keamanan F-APP-20 tetap (hanya `https` dengan host, tanpa kredensial; skema lain tetap teks biasa beserta labelnya).
- Tidak ada kartu file, ikon jenis file, atau tombol unduh; tidak ada pekerjaan lampiran yang dicatat.
- `test/chat_links_test.dart` +4 (label + URL tersembunyi + semantik, daftar berpenanda, fallback tanpa label/label panjang/skema ditolak, widget: label tampil, URL tidak ada di layar, tap membuka URI). Satu input test lama `Atau (https://example.com/a_(b))` kini cocok dengan pola label, jadi tautannya dipindah ke awal baris agar tetap menguji kurung seimbang di dalam URL; assertion tidak diubah.
- Golden tidak berubah. `flutter analyze` → `No issues found!`; `flutter test` → `+415: All tests passed!`.

## Fase 4 — Penutupan (8 Desember 2026)

- Branch di-rebase ke `main` lokal `4f8e2e7` (ADR-APP-003/004/005 `Accepted`, S5). Tanpa konflik.
- **F-APP-22:** `lib/core/config/app_config.dart` `appVersion` `app-v0.1.3` → `app-v0.1.5` (satu-satunya perubahan di `core/config`, izin owner). Test baru di `test/app_config_test.dart`: `appVersion` harus sama dengan `app-v<x.y.z>` dari `version:` di `pubspec.yaml`, sehingga lupa memperbarui konstanta ini di rilis berikutnya langsung gagal test.
- `pubspec.yaml`: `version: 0.1.5+6`.
- Checklist gate §1, §3–§5 diisi: **`APP-G01`–`APP-G08` PASS**. Catatan apa adanya: U5 tidak teramati di server dan U9 tidak dijalankan (G06/G08 PASS atas S2 + pytest + test App dan keputusan owner S3). S4: PASS, 11/11 baseline `v0.2.4` tercakup (koreksi supervisor 8 Des 2026; catatan awal "7/7" keliru): jadwal dari log n8n: Check-in 12:00/17:00/20:00/22:30 (5–7 Des), akhir pekan (5–6 Des), Weekly Review (6 Des 22:00); uji Telegram owner R1 reply check-in (memori), R2 reschedule, R3 reopen, R4 akun "QRIS GoPay", R5 transaksi kemarin, R6 WoW, R7 hapus + "ya" (rute langsung); plain-text fallback: test formatter 49/49.
- `docs/app/README.md`: status `app-v0.1.5`, ADR-APP-001–005 `Accepted`, tabel gate G01–G08 PASS dengan tautan bukti, matrix `app-v0.1.5` ↔ `gateway-v0.2.0` ↔ Core `v0.3.7` (saat itu berjalan; di-tag 8 Des 2026).
- `flutter analyze` → `No issues found!`; `flutter test` → `+416: All tests passed!`.
- Push, merge ke `main`, dan tag `app-v0.1.5` menunggu OK owner lewat supervisor.
