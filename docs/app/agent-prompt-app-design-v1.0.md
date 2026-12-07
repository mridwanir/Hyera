# Prompt Eksekusi — HYERA App Visual Design `Pure Sanctuary v1.0` (untuk agen Claude Code App)

> Status brief: DIJALANKAN 7 Desember 2026, hasil: tag `app-design-v1.0` (`b757869`)

> Dokumen ini adalah **brief** yang dibaca agen App. Owner cukup membuka sesi Claude Code baru di `D:\Project\Hyera` dan mengetik perintah di bagian *Cara menjalankan*.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 7 Desember 2026:** arah desain *Pure Sanctuary* (paket `docs/app/design/`, dirancang ChatGPT sebagai konseptor, prototype diterima owner 5 Des 2026) **disetujui owner**. Implementasi Flutter belum ada. Preflight awal (Fase 0 ringkas) sudah dijalankan sesi supervisor/workflow; hasilnya di §2 dan wajib kamu verifikasi ulang, bukan disalin.
> Paket desain ditulis **tanpa akses ke repo**. Bila paket bertentangan dengan kode, ADR, atau kontrak di repo, **repo yang benar**; catat konfliknya di laporan.

## Cara menjalankan (diketik owner di sesi Claude Code baru)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca docs/app/agent-prompt-app-design-v1.0.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana VD-01 s.d. VD-04 per fase. Jangan mengubah kode.` | Owner mengecek rencana dan menjawab keputusan D1–D6. |
| **Pesan 2 (inti)** | `Kerjakan Pure Sanctuary sesuai brief docs/app/agent-prompt-app-design-v1.0.md mulai VD-01. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` | Agen bekerja fase demi fase di worktree terpisah. |

**Batas sesi ini:** tampilan saja (VD-01 s.d. VD-04, VD-06 bila D3 disetujui, VD-07). **VD-05 (interaksi chat nyata, konfirmasi, lampiran, suara) tidak dikerjakan**: menunggu `gateway-v0.2.0` + `app-v0.1.4`. Keputusan GW9–GW20 sudah disetujui 7 Des 2026; GW19 menetapkan `app-v0.1.4` baru dimulai **sesudah** branch ini di-merge.

---

Kamu adalah agen pelaksana **HYERA App — Pure Sanctuary v1.0 (redesign visual bertahap)**. Aplikasi tetap hanya antarmuka. Kamu mengganti tampilan, bukan perilaku: sesi, pairing, router, repository, polling, idempotency, dan sanitasi error harus tetap sama persis.

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

Urutan prioritas bila bertentangan (dari tertinggi):

1. Keamanan dan kontrak yang mengikat: `docs/app/gateway-v0.1-design.md` (§5–6, §10), `docs/app/ADR-APP-001`, `ADR-APP-002`, `ADR-APP-005` (state lokal in-memory), `docs/app/api-v1-contract-draft.md`.
2. Roadmap dan aturan: `docs/versioning.md` §15 (App track), `docs/app/README.md`, `docs/app/app-v0.1-progress.md` (bagian `app-v0.1.3` dan temuan `F-APP-xx`), `docs/aturan-pengembangan.md`.
3. Paket desain `docs/app/design/`, urut: `README.md` → `visual-design-blueprint.md` → `design-tokens.json`, `color-typography.md`, `persona-guidelines.md`, `asset-manifest.json` → `component-specifications.md`, `screen-specifications.md`, `navigation-specifications.md`, `motion-guidelines.md` → `flutter-implementation.md`, `visual-qa-checklist.md`, `implementation-brief.md`, `design-backlog.md`, `localization-copy.json`.
4. `docs/app/design/references/prototype.html` (referensi visual interaktif yang disetujui owner; **demo, bukan kontrak API**). Mockup di `references/mockups/` hanya eksplorasi; persona di mockup bukan master.
5. Rancangan yang masih draft: `docs/app/gateway-v0.2-design.md` (dibaca untuk menghindari tabrakan, **tidak diimplementasikan**).

Jika brief ini bertentangan dengan dokumen tingkat 1–2, ikuti dokumen itu dan catat konfliknya.

## 1. Wewenang (sudah disetujui owner)

- Membuat **git worktree** terpisah dan branch `feat/app-pure-sanctuary` dari `main` (lihat Fase 0). Tidak bekerja di checkout `D:\Project\Hyera` yang dipakai sesi workflow.
- Menyalin paket `docs/app/design/` (saat ini *untracked* di checkout utama) ke worktree dan meng-commit-nya sebagai commit pertama di branch.
- Mengubah kode di `apps/hyera_app/lib/`, `apps/hyera_app/test/`, menambah `apps/hyera_app/assets/persona/png/neutral.png` (dari manifest, hash diverifikasi) dan mendaftarkannya di `pubspec.yaml` bagian `flutter: assets:`.
- Mengganti ikon launcher dengan isi `references/android-launcher-res.zip` (`ic_hyera`, adaptive icon) di `android/app/src/main/res/` dan mengarahkan `android:icon` di manifest ke ikon itu, tanpa mengubah permission, `network_security_config`, atau atribut keamanan lain.
- Mengubah dokumen di `docs/app/` **kecuali** `gateway-v0.1-design.md`, `gateway-v0.2-design.md`, dan isi `docs/app/design/` (paket desain milik konseptor; temuan untuk paket ditulis di laporan dan di `design-backlog.md` hanya sebagai baris baru berstatus *proposed*).
- Menjalankan `flutter pub get` (hanya setelah perubahan `pubspec.yaml` yang diizinkan), `dart format`, `flutter analyze`, `flutter test`, `flutter build apk --debug` (mock, tanpa `--dart-define` URL server).
- Commit lokal di branch dengan stage eksplisit (`apps/hyera_app/**`, `docs/app/**`).

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, merge ke `main`, tag, **dependensi apa pun** (termasuk `flutter_svg`, `lottie`, `google_fonts`, `intl`, `flutter_localizations`, `shared_preferences`), font binary, mengubah `chat_controller.dart`, `router.dart` (redirect/route), `core/api/**`, `core/backend/**`, `core/session/**`, `core/config/**`, `AndroidManifest.xml` selain atribut ikon, n8n/MCP n8n, `services/`, `db/`, `workflows/`, server, Tailscale, build dengan URL server sungguhan, mengubah `CHANGELOG.md`/`README.md` root/`docs/versioning.md`, menimpa aset master persona.

## 2. Hasil preflight supervisor (7 Desember 2026) — verifikasi ulang di Fase 0

| Area | Temuan |
| :--- | :--- |
| Git | `main` @ `68cbf1f`, 3 commit belum di-push (dokumen Core). Tidak ada worktree lain. Branch remote lama `feat/v0.2.5-infra-audit` (29 Nov) tidak terkait. |
| Versi App | `pubspec.yaml` `0.1.3+4`, tag terakhir `app-v0.1.3`. Belum ada pekerjaan `app-v0.1.4` di kode. |
| Dependensi | `dio`, `flutter_riverpod`, `flutter_secure_storage`, `go_router`, `mobile_scanner` + `flutter_lints`. Tidak ada aset, font, SVG, Lottie, atau lokalisasi terdaftar. |
| Kode | 31 file Dart di `lib/` (±3.300 baris). Tema: `AppColors.seed` Indigo `#3F51B5`, `ColorScheme.fromSeed`, `AppSpacing xs–xl`, `AppRadius sm–lg`, `AppSizes` (48 dp, breakpoint 840, max 720), `themeModeProvider` in-memory. Pemetaan file di `flutter-implementation.md` cocok dengan repo. |
| Test | 12 file test + fixture + helper. Baseline analyze/test: lihat §2.1. |
| Aset paket | SHA-256 kedelapan file di `asset-manifest.json` **cocok**. `neutral.png` adalah kandidat runtime. Yang belum ada: PNG per ekspresi, SVG, Lottie, file font berlisensi. |
| Launcher | APK sekarang memakai `@mipmap/ic_launcher` bawaan Flutter. `android-launcher-res.zip` berisi `ic_hyera`/`ic_hyera_round` (5 densitas), adaptive XML, foreground `drawable-nodpi`, warna latar `#F8E4EF`. |
| Pekerjaan paralel | `gateway-v0.2.0` + `app-v0.1.4`: keputusan GW9–GW20 **disetujui 7 Des 2026**; spike gateway dimulai sesudah tag Core `v0.3.5` dan dikerjakan sesi supervisor di n8n/`services/gateway/` (tidak menyentuh `apps/`). `app-v0.1.4` baru dimulai sesudah redesign ini di-merge (GW19), dan akan menyentuh `chat_screen.dart`, `chat_controller.dart`, `home_screen.dart`, `settings_screen.dart`, `core/backend/**`. Sesi workflow mengerjakan Core `v0.3.5`/`v0.3.6` di n8n dan `docs/alana/`, tidak menyentuh `apps/`. |

### 2.1 Baseline

Dijalankan supervisor di `main` @ `68cbf1f`, 7 Desember 2026, Flutter 3.41.6 / Dart 3.11.4:

- `flutter analyze` → `No issues found!`
- `flutter test` → `+146: All tests passed!` (cocok dengan 146 yang dilaporkan di `app-v0.1.3`)

Jumlah ini adalah batas bawah: di akhir setiap fase, test lama tetap 146 lulus, ditambah test baru.

## 3. Aturan keras

- **Perilaku tidak berubah.** `sessionRedirect`, `canResend`, ID pesan/korelasi, polling (500 ms awal, maks 5 dtk, maks 30 kali), sanitasi error, alur logout, validator QR `hyera-pair:v1:<KODE>`, dan siklus kamera tetap sama. Test lama boleh diubah **hanya** pada ekspektasi visual (teks/label/finder), tidak pada assertion perilaku. Setiap test yang diubah dicatat beserta alasannya.
- **Karakter asli tidak boleh diubah.** Pakai `neutral.png` apa adanya: `BoxFit.contain`, tanpa recolor, mirror, stretch, atau crop. Halo, awan, dan bayangan adalah layer terpisah. Jangan membuat atau men-trace ulang karakter, dan jangan memotong persona dari mockup.
- **Tanpa fitur palsu.** Tidak ada tombol, kartu insight, badge notifikasi, shortcut, voice, lampiran, atau "chat baru" yang tidak didukung kontrak. Bila `text_chat: false`, Home dan Chat menampilkan status "Chat belum tersedia" dan panduan Telegram, bukan composer aktif. Data contoh hanya di mode mock dan diberi label.
- **Tanpa rahasia dan data asli.** Tidak ada URL `*.ts.net`, token, kode pairing, chat ID, atau isi chat/transaksi asli di kode, test, golden, screenshot, atau dokumen.
- **Tanpa dependensi baru** sebelum owner menjawab D2/D3. Fallback: font sistem, string Indonesia tetap seperti sekarang, gradient/shape/`CustomPainter` bawaan Flutter. Tidak ada `BackdropFilter` layar penuh, tidak ada animasi dekoratif yang berjalan terus.
- **Satu fase, satu commit (atau beberapa commit kecil) yang bisa di-revert sendiri.** Pesan commit: `feat(app-design): VD-0x …`, `test(app-design): …`, `docs(app-design): …`.
- **Kerja paralel.** Sebelum tiap commit: `git fetch` lalu `git rebase origin/main` di worktree. Konflik di luar `apps/hyera_app/` dan `docs/app/` → STOP.

## 4. Keputusan owner yang dibutuhkan (dijawab setelah laporan Fase 0)

| Id | Pertanyaan | Usulan default |
| :--- | :--- | :--- |
| D1 | Nomor rilis App untuk redesign ini | Tidak memakai `app-v0.1.4` (sudah dicadangkan untuk chat/adapter). Branch dibangun dulu; nomor tag diputuskan owner saat merge. Versi desain tetap `Pure Sanctuary v1.0` (independen). |
| D2 | Font Nunito (heading) + Plus Jakarta Sans (body) | Owner menyediakan atau menyetujui file TTF berlisensi OFL dari sumber resmi untuk dibundel lokal (`assets/fonts/`). Tanpa persetujuan: font sistem, dan VQA terkait dicatat SKIP. `google_fonts` (unduh saat runtime) **tidak** dipakai. |
| D3 | Lokalisasi ID/EN (VD-06) | Butuh `flutter_localizations` (SDK) + `intl` + gen-l10n. Usulan: ditunda ke fase terpisah sesudah VD-04; sampai itu string tetap Indonesia. |
| D4 | Ikon launcher dari `android-launcher-res.zip` | Dipasang di VD-02 (sudah masuk wewenang); owner hanya perlu menolak bila tidak mau. |
| D5 | Urutan terhadap `app-v0.1.4` (chat nyata) | Redesign dikerjakan **lebih dulu** selama GW9–GW20 belum disetujui. `chat_controller.dart` tidak disentuh; layar Chat hanya diubah tampilannya. Bila brief `app-v0.1.4` dimulai sebelum branch ini di-merge, owner memilih: merge redesign dulu, atau bekukan VD-04 Chat. |
| D6 | Penyimpanan tema/bahasa permanen | Tetap in-memory (ADR-APP-005). Perubahan butuh ADR terpisah. |

### 4.1 Jawaban owner atas laporan Fase 0 (7 Desember 2026, mengikat)

- **D1–D6: default di tabel atas.** Font sistem dulu (VQA font = SKIP sampai owner menyediakan TTF); lokalisasi ditunda sesudah VD-04; ikon launcher dipasang di VD-02; redesign dikerjakan sebelum `app-v0.1.4`; tema tetap in-memory.
- **Token:** token baru di kelas terpisah (`SanctuarySpacing`, `SanctuaryRadius`, dst.); nilai `AppSpacing`/`AppRadius`/`AppSizes` lama tidak berubah.
- **Label:** bahasa Indonesia ("Beranda", "Pengaturan", …); setiap test yang ekspektasi teksnya diubah dicatat di progres.
- **`router.dart`:** boleh diubah **hanya** untuk mengganti widget builder `/start`. Redirect, daftar route, dan `sessionRedirect` tidak disentuh; test redirect di `pairing_flow_test.dart` lulus tanpa diubah.
- **Tombol "Tanya HYERA…" di Home:** disetujui. Hanya pindah ke tab Chat tanpa membawa draft, tampil hanya bila `text_chat: true`, tidak mengirim apa pun.
- **Brief ini** di-commit sesi supervisor di `main`; jangan di-commit ulang di branch. Ambil versi terbaru dengan `git rebase origin/main` setelah owner push, atau baca langsung dari `D:\Project\Hyera\docs\app\`.
- **Worktree sudah ada:** `D:\Project\Hyera-app-design`, branch `feat/app-pure-sanctuary`, commit paket desain `87261ee`. Sesi lanjutan bekerja di sana, mulai VD-01.

## 5. Rencana kerja dan kriteria selesai

Catat progres dan bukti (output perintah, tanggal absolut, commit) di dokumen baru `docs/app/app-design-v1.0-progress.md`. Hasil VQA memakai templat di `visual-qa-checklist.md`.

### Fase 0 — Preflight dan laporan (**STOP**)
- Buat worktree: `git worktree add ../Hyera-app-design -b feat/app-pure-sanctuary main`, lalu salin `docs/app/design/` dari `D:\Project\Hyera` ke worktree. Verifikasi SHA-256 dengan `asset-manifest.json`, commit sebagai `docs(app-design): add Pure Sanctuary v1.0 design package`.
- Verifikasi ulang §2 di worktree: versi, dependensi (`pubspec.lock`), struktur `lib/` dan `test/`, aset, launcher, kontrak `me.capabilities`, status `gateway-v0.2.0`.
- Jalankan baseline `flutter analyze` dan `flutter test`; hasil harus sama dengan §2.1.
- Bandingkan prototype dengan kemampuan nyata App: daftar elemen prototype yang **dibangun**, **disembunyikan** (belum ada kontrak), atau **mock saja**.
- Laporan: rencana VD-01 s.d. VD-04 (dan VD-06/VD-07), daftar file yang akan diubah atau dibuat per fase, dependensi yang dibutuhkan (dengan alasan; jangan ditambahkan), kesenjangan aset, potensi konflik dengan `app-v0.1.4`, strategi test dan rollback, lalu jawaban yang dibutuhkan untuk D1–D6. **STOP.**

### VD-01 — Fondasi tema
- `app_tokens.dart`: tambah palet/peran Sanctuary dari `design-tokens.json`; **alias `AppSpacing/AppRadius/AppSizes` lama dipertahankan dengan nilai sama**.
- `app_theme.dart`: `ColorScheme` light/dark eksplisit (bukan hanya `fromSeed`), `TextTheme`, tema komponen (kartu, input, tombol, navigasi).
- File baru `core/theme/sanctuary_theme.dart`: `ThemeExtension` untuk token dekoratif (gradient, halo, glass) dengan `copyWith`/`lerp`.
- `themeModeProvider` tetap.
- Test: pemetaan light/dark, rasio kontras pasangan token solid (≥ 4,5 teks normal, ≥ 3 teks besar/kontrol), ganti tema tanpa restart. **Selesai bila:** VQA-06 (pasangan solid) dan VQA-07 PASS, seluruh test lama lulus.

### VD-02 — Persona dan brand
- Salin `references/persona/neutral.png` → `apps/hyera_app/assets/persona/png/neutral.png`, cek hash `703d96df…5fb`, daftarkan di `pubspec.yaml`.
- Widget `HyeraPersona` (ukuran hero 160–220 dp, avatar 32–40 dp, fallback ikon bila gambar gagal dimuat, dekorasi dikeluarkan dari semantics), `SanctuaryBackground` (gradient/awan/halo dengan shape bawaan).
- `/start`: wordmark + persona + "Memeriksa sesi…", **tanpa delay buatan**.
- Ikon launcher dari `android-launcher-res.zip` (D4).
- **Selesai bila:** VQA-01, VQA-09, VQA-21, VQA-26 PASS (atau SKIP beralasan).

### VD-03 — Shell dan tampilan status
- `app_shell.dart`: navigasi kapsul mengambang tiga tujuan (Home, Chat, Settings), rail tetap di lebar ≥ 840, `goBranch` dan state cabang dipertahankan, safe area dan tinggi navigasi dicadangkan di konten.
- `state_views.dart`, `not_found_screen.dart`: restyle; API widget tidak berubah.
- **Selesai bila:** VQA-02, 03, 04, 05, 10, 11, 20 PASS; `navigation_test.dart` dan `state_views_test.dart` lulus tanpa melemahkan assertion.

### VD-04 — Layar utama
- **Home:** header, sapaan berdasar jam lokal, hero persona, status koneksi ringkas dari data nyata. `text_chat: false` → "Chat belum tersedia" + panduan Telegram, tanpa composer aktif. Tanpa kartu insight atau shortcut palsu. Info teknis pindah ke Settings.
- **Chat:** tata letak baca yang bersih (bubble user, teks asisten tanpa bubble), status job memakai state yang sudah ada. `chat_controller.dart` **tidak diubah**.
- **Settings:** grup Tampilan (Sistem/Terang/Gelap), Perangkat, Tentang/Sistem, Logout dengan konfirmasi; perilaku logout dan teks pencabutan server tetap.
- **Pairing dan Pindai QR:** restyle saja; validator, normalisasi, dan siklus kamera tetap.
- **Selesai bila:** VQA-12 s.d. VQA-17 dan VQA-24 PASS di mode mock; `pairing_flow_test`, `chat_screen_test`, `chat_controller_test`, `session_test`, `smoke_test` lulus.

### VD-05 — Interaksi chat nyata: **TIDAK DIKERJAKAN**
Dicatat N/A dengan alasan "menunggu `gateway-v0.2.0` + `app-v0.1.4`". Jangan menghubungkan aksi demo ke endpoint mana pun.

### VD-06 — Lokalisasi dan aksesibilitas (bersyarat D3)
- Bila D3 disetujui: gen-l10n `lib/l10n/app_id.arb` + `app_en.arb` dari `localization-copy.json`, pilihan bahasa di Settings (in-memory).
- Tanpa D3: hanya bagian aksesibilitas (TalkBack label, text scale 1,0/1,3/2,0, reduced motion). VQA-08 dicatat SKIP.

### VD-07 — QA dan serah terima (**STOP**)
- `dart format`, `flutter analyze` (0 issue), `flutter test` (semua lulus, jumlah dicatat), `flutter build apk --debug` (mock).
- Golden atau screenshot sintetis light/dark untuk Home, Chat, Settings, Pairing, dan state error (VQA-24).
- Siapkan untuk owner: perintah build APK debug mock dan daftar cek di HP Tecno Camon 40 Pro (kedua tema, text scale, keyboard, izin kamera ditolak, offline). Uji dengan server sungguhan hanya bila owner memintanya dan owner yang mengetik URL-nya.
- Laporan akhir: ringkasan, file yang diubah, before/after, output perintah, jumlah test, dampak regresi dan keamanan, tabel VQA (PASS/FAIL/SKIP/N/A), temuan `F-APP-xx`, rencana rollback, lalu **tiga pertanyaan: "OK push branch?", "OK merge ke main?", "Nomor tag App?"**

## 6. Kondisi berhenti

- Akhir Fase 0 dan akhir VD-07 (STOP terjadwal).
- Butuh dependensi, font binary, Kotlin custom, atau perubahan di luar wewenang §1.
- Implementasi menuntut perubahan perilaku sesi, router, repository, polling, atau keamanan.
- Test perilaku lama gagal dan tidak bisa diperbaiki tanpa mengubah assertion-nya.
- Brief `app-v0.1.4` dimulai sebelum branch ini di-merge, atau konflik git di luar `apps/hyera_app/` dan `docs/app/`.
- Paket desain bertentangan dengan keamanan, kontrak, atau ADR secara material.

## 7. Rollback

- Setiap fase berupa commit terpisah di `feat/app-pure-sanctuary`; rollback = `git revert` commit fase itu. `main` tidak tersentuh sampai owner menyetujui merge.
- Bila redesign ditolak seluruhnya: hapus worktree dan branch; App `app-v0.1.3` tetap utuh.
- Ikon launcher: kembalikan `android:icon="@mipmap/ic_launcher"` (file lama tidak dihapus).

## 8. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai output perintah ringkas. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan. Bedakan jelas antara "sesuai prototype" dan "disederhanakan karena kontrak belum ada".
