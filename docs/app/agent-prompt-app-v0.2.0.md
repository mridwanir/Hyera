# Prompt Eksekusi — HYERA App `app-v0.2.0` Chat yang Andal (untuk agen Claude Code App)

> Status brief: DIJALANKAN 9 Desember 2026, hasil: tag `app-v0.2.0` (`f528362`)

> Dokumen ini adalah **brief** yang dibaca agen App. Owner membuka sesi Claude Code baru di folder project `D:\Project\Hyera`; worktree dibuat otomatis oleh sesi itu di `.claude/worktrees/`.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 8 Desember 2026:**
> - Dirilis dan di-tag: Core `v0.3.8`, desain `app-design-v1.1`, `gateway-v0.2.0`, `app-v0.1.5` (`main` @ `f061856` atau lebih baru).
> - Ruang lingkup App v0.2 disetujui owner (S1–S5, [app-v0.2-scope.md](app-v0.2-scope.md)).
> - Desain v1.1 disetujui owner (R1–R8, [app-design-v1.1-progress.md](app-design-v1.1-progress.md) §3).
> - Tidak ada agen lain yang mengubah `apps/` atau `docs/app/design/` selama brief ini berjalan.

## Cara menjalankan (diketik owner di sesi Claude Code baru, folder `D:\Project\Hyera`)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca docs/app/agent-prompt-app-v0.2.0.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana Fase 1–4. Jangan mengubah kode.` | Owner/supervisor mengecek rencana. |
| **Pesan 2 (inti)** | `Kerjakan app-v0.2.0 sesuai brief docs/app/agent-prompt-app-v0.2.0.md mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` | Agen bekerja sampai siap uji HP. |

**Batas sesi ini:** client `apps/hyera_app/` dan dokumen `docs/app/` yang disebut di Wewenang. Gateway, n8n, database, server, keystore, dan regresi Telegram adalah wilayah supervisor dan owner.

---

Kamu adalah agen pelaksana **HYERA App `app-v0.2.0` — Chat yang andal**. Tujuannya: chat App bisa dipercaya saat jaringan buruk dan nyaman dipakai sehari-hari, sesuai desain `app-design-v1.1`. Juga, untuk pertama kalinya, ada APK rilis bertanda tangan kunci owner.

App tetap hanya antarmuka; semua keputusan ada di Core. **Tidak ada perubahan kontrak API, gateway, atau Core.**

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. [app-v0.2-scope.md](app-v0.2-scope.md) §2 baris `app-v0.2.0`, beserta kriteria selesai.
2. [app-design-v1.1-progress.md](app-design-v1.1-progress.md):
   - §1: survei kode chat sekarang, sudah memetakan file dan perilaku yang harus diubah;
   - §3: keputusan R1–R8;
   - daftar "butuh kontrak" K-1–K-4.
3. Paket desain `docs/app/design/`, bagian **"App v0.2"**:
   - `screen-specifications.md`: S04 Chat dan S05 Settings;
   - `component-specifications.md`;
   - `navigation-specifications.md`: "Chat layar penuh" (R8);
   - `design-tokens.json`: 4 token container baru;
   - `localization-copy.json`: blok `appV02`;
   - `motion-guidelines.md`;
   - `visual-qa-checklist.md`: VQA-27–VQA-41.
   - Prototipe: `docs/app/design/references/prototype-v0.2.html` (perilaku acuan, bukan kode).
4. `docs/app/gateway-v0.2-design.md` §4–§4.7. Ini kontrak job, idempotency, `429` + `Retry-After`, dan `outcome_unknown`, dan **tidak diubah**.
5. `docs/app/app-v0.1-progress.md`: `F-APP-04` (release masih debug key) dan `F-APP-11` (`ACCESS_NETWORK_STATE` transitif).
6. `docs/aturan-pengembangan.md`: §3 git, §4 privasi, §8.3 App, §9 multi-agen.

## 1. Lingkup `app-v0.2.0`

| Item | Isi | Catatan |
| :--- | :--- | :--- |
| **D1** Status per pesan | Mengirim → Terkirim → Diproses. Label hilang saat jawaban datang (R1). State gagal: Gagal terkirim, Gagal diproses, Hasil belum pasti, Dihentikan | Semua diturunkan dari kontrak yang ada. Pesan dari riwayat tanpa label (K-1 opsional, **tidak** dikerjakan). |
| **D2** Kirim ulang aman | "Gagal terkirim": tombol Kirim ulang dengan `client_message_id` **yang sama**, ditambah teks "HYERA tidak akan memprosesnya dua kali". `429` menampilkan hitung mundur dari `Retry-After`. "Gagal diproses": kartu merah dengan "Tulis ulang" yang hanya mengisi kotak tulis (R2). "Hasil belum pasti": kartu kuning, hanya "Muat ulang riwayat", **tanpa** kirim ulang | Logika `ChatController.resend()`/`canResend` sudah ada; yang kurang tampilannya. ID teknis dipindah ke "Detail" → "Kode bantuan". |
| **D3** Salin | Tahan pesan → menu Salin teks / Pilih teks, lalu umpan balik "Disalin". `SelectionArea` di seluruh daftar diganti menu (R3) | Item **Balas** di menu **belum** ditampilkan (D6 = `app-v0.2.1`). |
| **D4** Posisi baca | Tidak melompat ke bawah saat jawaban/status baru datang bila pengguna > 160 dp dari dasar; pill "Pesan baru ↓"; mengirim pesan sendiri selalu ke dasar | Perbaiki `_followTail`. |
| **D5** Tema tersimpan | Pilihan Sistem/Terang/Gelap tersimpan dan tetap ada setelah App ditutup **dan setelah Keluar** (R6), lewat `flutter_secure_storage` yang sudah ada (R7). Gagal simpan → catatan di Settings, tema tetap dipakai sesi ini | Kunci penyimpanan tema terpisah dari token; logout **tidak** menghapusnya. |
| **R8** Chat layar penuh | HP < 840 dp: nav kapsul disembunyikan di Chat; ← di header dan back Android → Beranda (bukan keluar App); state Chat (draf, posisi, job berjalan) tetap. ≥ 840 dp: rail tetap | VQA-41. |
| **F-APP-04** APK rilis bertanda tangan | `release` ditandatangani kunci owner lewat `android/key.properties` (di luar Git). Bila file itu **tidak ada**, build tetap jalan dengan debug key dan menampilkan peringatan | Lihat §5 panduan keystore owner. |
| **F-APP-11** `ACCESS_NETWORK_STATE` | Telusuri dependensi mana yang menambahkannya (merged manifest) dan apakah dipakai. Catat temuannya | **Menghapus** izin lewat `tools:node="remove"` = perubahan manifest, jadi tanya dulu (Kondisi Berhenti). |

**Bukan lingkup** (jangan dikerjakan):
- D6 Balas pesan dan geser kanan: `app-v0.2.1`.
- D7 chip sumber: `app-v0.2.2`. Catatan untuk nanti: Core `v0.3.8` memakai sitasi `[file, bagian N]` dan `[file, hlm. N]`.
- K-1–K-4.
- Lokalisasi EN.
- Font lokal.
- Lampiran.

## 2. Wewenang (sudah disetujui owner)

- Bekerja di worktree otomatis sesi ini, branch baru `feat/app-v0.2.0` dari `main` terbaru (`git fetch`, cek `git log -1 main` memuat tag `v0.3.8`).
- Mengubah:
  - `apps/hyera_app/lib/features/chat/**`;
  - `lib/features/settings/**`;
  - `lib/core/theme/**`;
  - `lib/core/widgets/**` (komponen desain yang dipakai chat/settings);
  - `lib/app/router.dart` dan shell navigasi **hanya untuk R8**;
  - `apps/hyera_app/test/**`, termasuk golden baru atau golden yang berubah karena desain v1.1. Sebutkan setiap golden yang berubah dan alasannya.
- Mengubah `apps/hyera_app/android/app/build.gradle.kts` **hanya** untuk `signingConfigs.release` dari `key.properties` (dengan fallback debug + peringatan bila file tidak ada).
- Menjalankan:
  - `./gradlew :app:processReleaseManifest` atau sejenisnya untuk menelusuri `F-APP-11` (hanya baca);
  - `flutter pub get` (tanpa dependensi baru), `dart format`, `flutter analyze`, `flutter test`;
  - `flutter build apk --debug` dan `flutter build apk --release` dengan `--dart-define-from-file=.env.device` milik owner.
- Mengubah `version:` di `pubspec.yaml` menjadi `0.2.0+7` dan `AppConfig.appVersion` menjadi `app-v0.2.0` di fase penutupan. **Pengecualian:** `lib/core/config/` hanya untuk konstanta versi ini.
- Membuat `docs/app/app-v0.2-progress.md` dan mengubah `docs/app/README.md` (baris status, matrix §4).
- Commit lokal dengan stage eksplisit (`apps/hyera_app/**`, `docs/app/app-v0.2-progress.md`, `docs/app/README.md`).

**Tidak termasuk wewenang (wajib tanya):**
- `git push`, merge, tag;
- dependensi baru;
- `lib/core/api/**`, `lib/core/session/**`;
- `lib/core/config/**` selain konstanta versi;
- `AndroidManifest.xml`;
- `services/`, `db/`, `workflows/`, n8n, server;
- mengubah kontrak atau fixture kontrak `test/fixtures/v1_*.json`;
- `docs/app/design/**` (bila desain kurang jelas, tanyakan dan catat sebagai temuan `VD-B` usulan);
- `CHANGELOG.md`, `README.md` root, `docs/status.md`, `docs/findings.md`, `docs/versioning.md`.

## 3. Aturan keras

- **Idempotency:**
  - kirim ulang = `client_message_id` sama;
  - tidak ada kirim ulang otomatis;
  - tidak ada kirim ulang setelah `202` atau saat `outcome_unknown`;
  - "Tulis ulang" (R2) tidak pernah mengirim tanpa tap Kirim.
- **Aturan `app-v0.1.4`/`v0.1.5` tetap berlaku:**
  - konfirmasi Ya/Batal tanpa jalan pintas;
  - satu pesan aktif;
  - tanpa penyimpanan lokal isi chat. Hanya **preferensi tema** yang boleh disimpan;
  - tanpa rahasia atau data asli di repo, test, maupun log.
- **Keystore dan kata sandinya tidak pernah dibaca, dicetak, disalin, atau di-commit.** Agen hanya merujuk `key.properties` dari `build.gradle.kts`. Jangan membuka isinya.
- **Desain dipatuhi:**
  - token dan copy dari paket v1.1;
  - kontras AA;
  - target sentuh 48 dp;
  - reduced motion dihormati;
  - label gagal tidak merah di atas gradient (merah hanya ikon/garis).
- **Test lama tidak dilemahkan.** Test yang memang berubah perilaku (mis. `SelectionArea`, `_followTail`) diganti dengan test baru yang setara atau lebih ketat, dan dicatat.

## 4. Rencana kerja dan kriteria selesai

### Fase 0 — Preflight dan rencana (**STOP**)
- Jalankan `flutter analyze` dan `flutter test` di `main` (baseline 416).
- Laporkan:
  - rencana per item §1 (file dan komponen yang disentuh, test baru, golden yang akan berubah);
  - cara R8 diterapkan di `router.dart` tanpa memutus deep link/pairing;
  - rencana penyimpanan tema.
- Laporkan juga hal yang tidak cocok antara desain dan kode/kontrak.

### Fase 1 — D1 + D2 (status dan kirim ulang)
- Kriteria selesai:
  - test widget/controller untuk setiap state D1 dan setiap cabang D2;
  - kirim ulang memakai kunci yang sama (assert di test kontrak mock);
  - hitung mundur `429`;
  - `outcome_unknown` tanpa tombol kirim ulang.

### Fase 2 — D3 + D4 (salin dan posisi baca)
- Kriteria selesai:
  - menu tahan pesan;
  - Salin menyalin teks asli lengkap;
  - "Pilih teks";
  - pill muncul hanya bila pengguna di atas dan hilang saat sampai dasar;
  - memuat riwayat lama tidak memunculkan pill;
  - test untuk tiap aturan.

### Fase 3 — D5 + R8 (tema dan Chat layar penuh)
- Kriteria selesai:
  - tema tersimpan dan dimuat saat start (tanpa kedip tema salah bila memungkinkan; catat bila tidak);
  - tetap ada setelah logout;
  - catatan gagal simpan;
  - R8 di < 840 dp dan ≥ 840 dp, back Android → Beranda, state Chat tetap;
  - test untuk semuanya.

### Fase 4 — APK rilis (`F-APP-04`) dan `F-APP-11`
- `signingConfigs.release` dari `key.properties`, dengan fallback debug + peringatan.
- Telusuri sumber `ACCESS_NETWORK_STATE`, lalu tulis temuan dan usulan (pertahankan atau hapus) di progres.
- Bila keystore owner sudah siap (§5), minta owner menjalankan `flutter build apk --release …`. Agen boleh menjalankannya bila owner mengizinkan di pesan itu, tanpa membuka `key.properties`.
- Verifikasi tanda tangan dengan `apksigner verify --print-certs` (cetak **hanya** SHA-256 sertifikat, bukan path atau sandi).

### Fase 5 — Uji HP owner (**STOP**)
Bangun APK. Bila keystore siap, pakai APK rilis. Bila belum, pakai debug dan catat bahwa uji tanda tangan tertunda.

> **Penting untuk owner:** APK rilis ditandatangani kunci berbeda dari APK debug yang terpasang sekarang. Android menolak memasangnya sebagai pembaruan, jadi App lama harus **di-uninstall dulu**. Akibatnya sesi App terhapus dan HP perlu **pairing ulang** (owner membuat kode pairing baru lewat CLI gateway di server). Riwayat chat tetap ada di server.

Checklist uji HP (catat hasil per skenario, tanpa isi chat asli, token, atau URL):

| # | Skenario | Harapan |
| :--- | :--- | :--- |
| H1 | Mode pesawat → tulis pesan → Kirim | "Gagal terkirim" + Kirim ulang; pesan tidak hilang |
| H2 | Matikan mode pesawat → Kirim ulang | Satu jawaban. Supervisor memeriksa **0 duplikat** di server (log aksi dan job) |
| H3 | Kirim pesan yang memicu aksi tulis (mis. catat pengeluaran uji kecil) lalu putus jaringan setelah tap kirim | Tidak ada aksi ganda; status jujur ("Hasil belum pasti" bila tidak bisa dipastikan) |
| H4 | Gulir ke atas saat HYERA sedang menjawab | Posisi tidak melompat; pill "Pesan baru" → ketuk → ke jawaban |
| H5 | Tahan pesan → Salin → tempel di aplikasi lain | Teks lengkap tersalin; "Disalin" tampil |
| H6 | Pilih tema Gelap → tutup App → buka lagi → Keluar → pairing ulang | Tema tetap Gelap |
| H7 | Buka Chat → tombol back Android / ← | Kembali ke Beranda, tidak keluar App; draf masih ada saat kembali ke Chat |
| H8 | TalkBack di Chat (status pesan, kartu gagal, pill) | Terbaca jelas |
| H9 | APK rilis: pasang setelah uninstall, pairing, kirim 1 pesan | Terpasang dan berjalan; sertifikat sesuai keystore owner |

### Fase 6 — Penutupan (**STOP**)
- Versi `0.2.0+7` di pubspec dan `AppConfig.appVersion = 'app-v0.2.0'`.
- `docs/app/app-v0.2-progress.md`: bukti per fase, test count, golden yang berubah, hasil H1–H9, temuan baru `F-APP-23`+.
- Matrix `docs/app/README.md` §4: `app-v0.2.0` ↔ `gateway-v0.2.0` ↔ Core `v0.3.8`.
- `flutter analyze` bersih, `flutter test` lulus seluruhnya.
- Commit, lalu tunggu OK push/merge/tag dari owner lewat supervisor.

## 5. Panduan keystore untuk owner (sekali saja, di luar repo)

Dikerjakan **owner sendiri** di laptop, bukan oleh agen. Simpan semua file **di luar** folder `D:\Project\Hyera`.

1. Buat folder aman, mis. `C:\Users\<nama>\hyera-keys\`.
2. Buat keystore (`keytool` ikut terpasang bersama JDK Android Studio):

   ```powershell
   keytool -genkey -v -keystore C:\Users\<nama>\hyera-keys\hyera-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias hyera
   ```

   Isi kata sandi yang kuat, lalu **catat di password manager**. Kunci yang hilang berarti pembaruan App di masa depan butuh uninstall + pairing ulang lagi.
3. Buat file `D:\Project\Hyera\apps\hyera_app\android\key.properties` (sudah diabaikan Git lewat `android/.gitignore`):

   ```properties
   storePassword=<sandi keystore>
   keyPassword=<sandi kunci>
   keyAlias=hyera
   storeFile=C:/Users/<nama>/hyera-keys/hyera-release.jks
   ```

   Untuk worktree agen, salin `key.properties` ke `android/` di worktree itu juga, atau minta agen menunjukkan path yang dibaca build.
4. Cadangkan `hyera-release.jks` dan sandinya di dua tempat aman (mis. password manager + penyimpanan terenkripsi).
5. Kabari agen/supervisor "keystore siap". **Jangan** menempelkan sandi atau isi `key.properties` ke chat mana pun.

## 6. Kondisi berhenti

- Perubahan butuh kontrak baru, dependensi baru, perubahan manifest, atau file di luar wewenang.
- Uji HP menunjukkan aksi atau pesan ganda, kirim ulang setelah `202`, atau konfirmasi tanpa tap owner: **stop dan laporkan segera**. Jangan diperbaiki di App bila sumbernya Core/gateway.
- Desain bertentangan dengan kontrak, atau tidak bisa diterapkan tanpa melanggar aksesibilitas.
- Test lama gagal dan perbaikannya berarti melemahkan assertion.
- Diminta membuka atau mencetak isi keystore/`key.properties`.

## 7. Gaya laporan

Bahasa Indonesia, ringkas: apa yang dikerjakan, bukti (perintah + hasil, jumlah test), golden yang berubah, temuan `F-APP-xx` baru, dan satu pertanyaan bila butuh keputusan.
