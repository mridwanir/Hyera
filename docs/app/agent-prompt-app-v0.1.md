# Prompt Eksekusi — HYERA App `app-v0.1.0` s.d. `app-v0.1.2` (untuk agen Claude Code)

> Status brief: DIJALANKAN 3 Desember 2026, hasil: tag `app-v0.1.0`–`app-v0.1.2` (`c5e4981`, `6d5967a`, `4624de9`)

> Dokumen ini adalah **brief** yang dibaca agen. Owner cukup membuka sesi Claude Code baru di `D:\Project\Hyera` dan mengetik perintah di bagian *Cara menjalankan*.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 3 Desember 2026:** Core `v0.3.0` Alana sudah di-tag, sehingga syarat mulai implementasi App (docs/app/README.md) terpenuhi. Belum ada kode Flutter. Flutter SDK terdeteksi di `C:\Flutter\flutter`; `java` belum ada di PATH (cek di Fase 0).

## Cara menjalankan (diketik owner di sesi Claude Code baru)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (disarankan, mode plan)** | `Baca docs/app/agent-prompt-app-v0.1.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi app-v0.1.0 sampai app-v0.1.2 per fase. Jangan mengubah apa pun.` | Rencana bisa dicek sebelum eksekusi. |
| **Pesan 2 (inti)** | `Kerjakan HYERA App app-v0.1.0 sampai app-v0.1.2 sesuai brief docs/app/agent-prompt-app-v0.1.md. Berhenti dan menunggu owner hanya di titik STOP, Kondisi Berhenti, dan untuk OK push serta OK tag.` | Agen bekerja sampai `app-v0.1.2` siap tag. |

**Batas sesi ini:** hanya `app-v0.1.0`–`app-v0.1.2` (client + mock). `app-v0.1.3` ke atas butuh gateway di server dan keputusan owner no. 2–5 di [README §5](README.md#5-daftar-keputusan-terbuka-owner-untuk-dicicil-sambil-v030-berjalan), jadi **tidak** dikerjakan di sini.

---

Kamu adalah agen pelaksana **HYERA App — Flutter Foundation `app-v0.1.0`–`app-v0.1.2`**. Aplikasi ini hanya **antarmuka**: identitas, state, policy, idempotency, dan data otoritatif tetap di backend HYERA (n8n + PostgreSQL + Google). Di rentang versi ini aplikasi belum terhubung ke backend sungguhan sama sekali; semua data berasal dari mock/fixture sintetis.

> Catatan istilah: "aplikasi native Android" di HYERA berarti **APK Android yang dibangun dengan Flutter** (kode Dart dikompilasi ke ARM native). Kotlin custom dilarang di `App v0.1–v0.2` (ADR-APP-001).

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/app/README.md` — blueprint App `v0.1.x`, anti-scope, gate `APP-G01`–`G08`, template compatibility matrix. **Dokumen ini mengikat.**
2. `docs/app/ADR-APP-001-flutter-foundation.md` — Flutter-first, 5 komponen stack, tag `app-v`, larangan Kotlin.
3. `docs/app/ADR-APP-002` s.d. `ADR-APP-005` — konteks kontrak API, identitas, job, retensi (dibaca untuk mock dan contract test; **belum** diimplementasikan di server).
4. `docs/versioning.md` §15 (terutama §15.2 stack, §15.4 usulan kontrak `/api/v1`, §15.5 roadmap `app-v0.1.x`) dan §2.1 (penamaan/tag).
5. `docs/aturan-pengembangan.md` — SOP git, privasi, dan larangan credential.

Jika ada konflik antara prompt ini dan dokumen di atas, ikuti dokumen `docs/app/` lalu `versioning.md`, dan catat konfliknya di laporan akhir.

## 1. Wewenang (sudah disetujui owner, tidak perlu bertanya lagi)

- Menjalankan `flutter doctor`, `flutter create`, `flutter pub get/add`, `flutter analyze`, `flutter test`, dan `flutter build apk --debug` di laptop ini.
- Membuat proyek di **`apps/hyera_app/`** (monorepo, sesuai ADR-APP-001) dengan package name `id.my.hyera.app` (ganti hanya bila owner memintanya di STOP Fase 0).
- Menambah **hanya** dependensi: `flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, serta `flutter_lints`/`flutter_test` bawaan. Dependensi lain wajib ditanyakan.
- Membuat mock server/fixture **sintetis** di dalam `apps/hyera_app/` (mis. `test/fixtures/` dan adapter Dio palsu). Tidak ada request jaringan sungguhan.
- Menulis dokumen di `docs/app/` (progres, rancangan kontrak, perubahan status ADR menjadi `Accepted` **hanya** untuk keputusan yang dijawab owner di STOP Fase 0).
- Commit lokal dengan stage eksplisit (hanya `apps/hyera_app/**` dan `docs/app/**`, ditambah `.gitignore` bila perlu untuk artefak build Flutter).

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, membuat tag, menyentuh n8n/MCP n8n, Supabase/Postgres, `workflows/`, `db/`, `docker-compose.yml`, server, credential atau token apa pun, endpoint `hyera.my.id`, menambah Kotlin custom, menambah dependensi di luar daftar, mengubah `docs/alana/` atau `docs/versioning.md`.

## 2. Aturan keras

- **Kerja paralel dengan Core `v0.3.1`.** Agen lain (Antigravity) sedang/akan mengerjakan Core `v0.3.1` di repo yang sama. Kamu hanya boleh menyentuh `apps/hyera_app/` dan `docs/app/`. Selalu `git pull --rebase` sebelum commit. Jangan mengubah `CHANGELOG.md`, `README.md` root, atau `docs/versioning.md` kecuali di Fase 4 dengan izin eksplisit owner.
- **Tanpa rahasia.** Tidak ada URL produksi, token, API key, chat ID, atau email asli di kode, fixture, test, maupun log. Base URL hanya dari konfigurasi build (`--dart-define`) dengan default `http://localhost` untuk mock. Fixture 100% sintetis (`msg-demo-001`, "Tampilkan task hari ini").
- **Tanpa logika bisnis di Dart.** Tidak ada perhitungan cashflow, kategori, task, atau policy konfirmasi di client. UI hanya menampilkan status dari backend (mock).
- **Anti-scope App v0.1** (README §1): Drift/SQLite, FCM, Kotlin custom/hotword, Home Assistant, Hermes, upload attachment/OCR, dashboard wealth, akses webhook n8n.
- **TLS tidak boleh di-bypass**, termasuk di mode debug (`badCertificateCallback` dilarang).
- Build dan uji di laptop Windows, bukan di server.
- Commit kecil per sub-rilis dengan pesan jelas. `pubspec.lock` wajib di-commit.

## 3. Rencana kerja dan kriteria selesai per fase

Catat progres dan bukti (output `flutter analyze`/`flutter test`, ukuran APK, tanggal absolut) di **`docs/app/app-v0.1-progress.md`** setiap kali satu fase selesai.

### Fase 0 — Preflight dan keputusan owner (STOP)
- `git pull --rebase`; pastikan working tree bersih (abaikan `docs/skill/`).
- `flutter doctor -v`: catat versi Flutter/Dart, Android SDK, JDK, lisensi Android. Bila JDK/Android SDK/lisensi belum siap, siapkan perintah perbaikan **untuk dijalankan owner** (jangan memasang software sistem sendiri).
- Kirim **satu** pesan ke owner berisi:
  1. Hasil `flutter doctor` dan perintah perbaikan bila perlu.
  2. **Keputusan perangkat target** (README §5 no. 1): model HP, versi Android, dan usulan `minSdk` (usul: Android 8.0/API 26 kecuali HP owner lebih lama).
  3. **Persetujuan monorepo** `apps/hyera_app/` dan package name `id.my.hyera.app`.
  4. Usulan mengubah `ADR-APP-001` menjadi `Accepted` berdasarkan jawaban no. 2–3.
- **Selesai bila:** owner menjawab; jawabannya dicatat di ADR-APP-001 dan `app-v0.1-progress.md`.

### Fase 1 — `app-v0.1.0` Init proyek
- `flutter create --org id.my.hyera --project-name hyera_app apps/hyera_app` (Android saja dulu; platform lain tidak dibuat).
- `minSdk` sesuai keputusan owner; `applicationId`, nama aplikasi "HYERA"; `versionCode` mulai 1.
- Lint `flutter_lints` + `analysis_options.yaml` ketat; satu unit test dan satu widget smoke test.
- `.gitignore` Flutter standar (build, `.dart_tool`, `local.properties`, keystore).
- `flutter build apk --debug` berhasil; owner memasang APK di HP target (bagian STOP Fase 3).
- **Selesai bila:** `flutter analyze` 0 issue, `flutter test` lulus, APK debug terbentuk.

### Fase 2 — `app-v0.1.1` Shell UI
- Design system dasar (warna, tipografi, spacing; light/dark), layout responsif.
- GoRouter: **Home**, **Chat**, **Settings** + halaman error/404. Riverpod untuk state.
- Struktur feature-first (`lib/features/<fitur>/{data,domain,presentation}` seperlunya; jangan berlapis berlebihan).
- Komponen state **loading / empty / error** dipakai ulang; aksesibilitas dasar (semantics label, ukuran sentuh, kontras).
- Widget test untuk navigasi dan tiga state.
- **Selesai bila:** semua tes lulus; navigasi tiga layar berjalan di emulator/APK.

### Fase 3 — `app-v0.1.2` Repository, Dio, mock, contract test
- Model data minimal sesuai usulan kontrak `versioning.md` §15.4 (`health`, `me`, `messages` submit → `job`, `jobs/{id}` poll), dengan `api_contract_version` terdeteksi dari respons.
- `Dio` client + interceptor (correlation ID per request, header `Idempotency-Key` stabil per pesan, timeout, pemetaan error teredaksi). Token **belum** dipakai; siapkan antarmuka penyimpanan dengan `flutter_secure_storage` tanpa isi.
- Repository dengan dua implementasi: **mock** (fixture sintetis, latensi dan error tersimulasi) dan **HTTP** (belum dipakai). UI hanya bergantung pada antarmuka repository; ganti implementasi lewat provider.
- Chat layar memakai mock: kirim pesan → status `queued` → poll → `done`/`error`, termasuk replay `Idempotency-Key` yang sama tidak menggandakan pesan.
- Contract test: respons valid, field hilang, tipe salah, versi kontrak tidak dikenal, body malformed → aplikasi tidak crash dan menampilkan error aman.
- Draft kontrak `docs/app/api-v1-contract-draft.md` (OpenAPI ringkas atau tabel) yang menyebut setiap field yang dipakai client.
- **STOP:** kirim ke owner APK debug terbaru (path lokal) + daftar uji manual singkat di HP (buka aplikasi, navigasi 3 layar, kirim pesan mock, mode pesawat → error aman). Tunggu hasil.
- **Selesai bila:** semua tes lulus dan owner mengonfirmasi uji di HP.

### Fase 4 — Penutupan
- Perbarui `docs/app/README.md` (status, compatibility matrix `app-v0.1.2` dengan `core_version: "v0.3.0"`, `text_chat: false`), `app-v0.1-progress.md`, dan status ADR.
- Minta izin owner untuk menambah satu entri di `CHANGELOG.md` (bagian App) setelah `git pull --rebase`.
- Laporan akhir: hasil per sub-rilis dengan bukti, daftar dependensi beserta versi, keputusan owner yang tercatat, risiko/temuan (`F-APP-xx`), dan **dua pertanyaan: "OK push?" lalu "OK tag `app-v0.1.0`, `app-v0.1.1`, `app-v0.1.2`?"** (tag pada commit masing-masing sub-rilis).

## 4. Kondisi berhenti (hentikan dan lapor ke owner)

- Toolchain (JDK/Android SDK/lisensi) tidak siap dan butuh instalasi sistem.
- Butuh dependensi di luar daftar, Kotlin custom, atau akses jaringan/backend sungguhan.
- Konflik git dengan pekerjaan Core `v0.3.1` di luar `apps/` dan `docs/app/`.
- Ditemukan kebutuhan keputusan README §5 no. 2–5 sebelum waktunya.

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai output perintah (ringkas). Jangan menulis yang direncanakan seolah sudah jadi. Jangan menulis keputusan owner yang tidak pernah diberikan. Status `Accepted` pada ADR hanya untuk keputusan yang dijawab owner.
