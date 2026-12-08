# ADR-APP-001 — Flutter-First, Stack Minimal & Strategi Rilis App

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Accepted`** (3 Desember 2026, keputusan owner di STOP Fase 0 brief [agent-prompt-app-v0.1.md](agent-prompt-app-v0.1.md)) |
| **Tanggal** | 1 Desember 2026 |
| **Acuan** | [versioning.md §2.1](../versioning.md#21-aturan-penamaan), [§4.1](../versioning.md#41-engineering-principles), [§15.2](../roadmap/app-track.md#152-minimal-stack-progressive-adoption) |

---

## Konteks
HYERA menargetkan pengalaman *One Intelligence, Multiple Interfaces* dengan Android sebagai client native utama (*Android-first, cross-platform by design*) dan rencana jangka panjang mencakup web/desktop pada Windows ([versioning.md §7.5](../roadmap/era-1.md#75--v14-brenda--multi-platform-personal-hub)). Pengembangan dikerjakan oleh pengembang tunggal bersamaan dengan pemeliharaan Core n8n di server Ubuntu 8 GB RAM.

## Keputusan yang Diusulkan
1. **Flutter/Dart sebagai fondasi tunggal App (`90–95%` Dart-first):**
   * Satu codebase di `apps/hyera_app/` (target awal Android APK; kesiapan web/desktop Windows disiapkan pada fase Brenda `v1.4` tanpa rewrite inti).
   * Build, emulator, dan uji perangkat dijalankan di **laptop Windows**, bukan di server Ubuntu 8 GB RAM.
2. **Stack client minimal wajib pada `App v0.1–v0.2` (maksimal 5 komponen inti):**
   * `Flutter SDK / Dart`
   * `Riverpod` (state management)
   * `GoRouter` (routing & deep link)
   * `Dio` (HTTP client & interceptor)
   * `Flutter Secure Storage` (penyimpanan token/credential client)
   * Pengujian menggunakan test framework bawaan Flutter; **`pubspec.lock` wajib di-commit** setelah inisialisasi.
3. **Penomoran versi & tag terpisah dari Core:**
   * Core mempertahankan `vX.Y.Z` (mis. `v0.3.0` Alana).
   * App menggunakan tag `app-vX.Y.Z` (mis. `app-v0.1.0-alpha.1`) dan `android_build_number` monotonik terpisah, serta wajib melampirkan Compatibility Matrix pada setiap rilis.
4. **Kriteria ketat Native Bridge (Kotlin):**
   * Tidak menulis Kotlin custom di `App v0.1–v0.2`.
   * Kotlin (`Pigeon` atau `MethodChannel`) hanya dipertimbangkan pada PoC terisolasi (`NATIVE-01`–`05`) apabila plugin Flutter resmi terbukti tidak mencukupi.

## Konsekuensi & Hal yang Dilarang di `v0.1–v0.2`
* **Dilarang menambah:** ORM/DB lokal (`Drift`/SQLite), code generation berat, `FCM`, custom Kotlin service/hotword, maupun logic bisnis Finance/Workspace di sisi Dart.
* ~~**Keputusan terbuka untuk owner:** konfirmasi model HP/versi Android target serta persetujuan struktur monorepo (`apps/hyera_app/`).~~ Dijawab owner, lihat bagian di bawah.

## Keputusan Owner (3 Desember 2026)
1. **Perangkat target uji:** Tecno Camon 40 Pro (owner menulis "Techno Camon 40 Pro (TechonCM7)"), Android 16 (API 36).
2. **`minSdk`:** 26 (Android 8.0), sesuai usulan di STOP Fase 0. Owner tidak meminta nilai lain, dan HP target jauh di atasnya.
3. **Lokasi source:** monorepo di `apps/hyera_app/` disetujui.
4. **Package name / applicationId:** `id.my.hyera.app` disetujui.
5. **Status ADR ini** diubah menjadi `Accepted` atas persetujuan owner. ADR-APP-002 s.d. 005 tetap `Proposed`.
