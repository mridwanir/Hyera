# app-v0.3.0 "Aurora Shell" — Progres

Branch `feat/app-v0.3.0` (lokal, belum di-push). Brief: `agent-prompt-app-v0.3.0.md`.
Status: `DIRILIS` 15–18 Des 2026 (tag `app-v0.3.0`, `app-v0.3.1`, `app-v0.3.2`) · **Dirilis** sebagai `app-v0.3.0` (15 Des 2026), `app-v0.3.1` (16 Des 2026), dan `app-v0.3.2` (18 Des 2026); tag dan commit di [status.md](../status.md). Semula per 2026-12-15: Fase 5 selesai, berhenti sebelum merge/tag.

## Selesai

| Slice | Isi |
| --- | --- |
| S1 | `Key` navigasi stabil di test, flag `HYERA_AURORA` (bawaan hidup), delegasi lokal `id` |
| S2 | Lima tujuan Home · Planner · HYERA · Activity · More; Chat penuh tanpa nav; Back ke asal |
| S3 | Drawer kiri di Chat; Back menutup drawer dulu |
| S4 | Latar Aurora, permukaan frosted (satu `BackdropGroup`), sakelar "Kurangi efek" |
| S5 | Home: persona, sapaan, kotak tulis dengan draf bersama Chat, status layanan |
| S6 | Planner, Activity, More, Finance, Knowledge, Goals & Projects, Action History: "Segera hadir" |
| S7 | Mode contoh (`lib/features/demo/`): mati bawaan, spanduk menetap, label "Contoh", tanpa aksi |

Verifikasi di laptop: `flutter analyze` bersih, `flutter test` 671 lulus. APK rilis
bertanda tangan sertifikat yang sama dengan `app-v0.2.2`
(SHA-256 `fbcf02fa…22ea`). Versi `0.3.0+10`.

## Keputusan

- Material mengikuti desain v2.0: frosted menyala bawaan. Bila uji HP menunjukkan
  frame konsisten di atas 8,3 ms atau gulir patah-patah, bawaan diubah ke solid
  tanpa perlu bertanya lagi (keputusan supervisor).
- Rollback: build baru dengan `HYERA_AURORA=false` dan versionCode lebih tinggi.
- Kartu status layanan di Home berada di bawah kartu dan kotak tulis (susunan
  v2.0), jadi perlu digulir pada layar pendek.
- Profil rendering HWUI Android tidak mencatat frame Flutter (Flutter menggambar
  di permukaannya sendiri). Sebagai gantinya ada penghitung frame di App,
  `--dart-define=HYERA_FRAME_STATS=true`, mati bawaan.

## Hasil uji HP owner (Fase 4)

Semua lulus. Frame (APK frame): UI 0,7–0,9 ms; raster p90 5,6 ms; lewat 8,3 ms
1/240; gulir cepat menaikkan angka tetapi tidak patah-patah. **Frosted tetap
bawaan.** Drawer berfungsi di APK uji (di APK frame tombolnya tertutup kotak
angka; kotak kini di kiri bawah).

## Keputusan owner: header Chat (15 Des 2026)

Menggantikan rancangan sebelumnya: menu di kiri header, tombol Kembali dihapus,
keluar dari Chat lewat Back sistem (drawer dulu, lalu layar asal; tanpa asal →
Home). Geser dari tepi tetap mati, fokus kembali ke tombol "Buka menu". Shell
lama (`HYERA_AURORA=false`) tidak berubah.

Dokumen desain (`design/navigation-specifications.md`,
`screen-specifications.md`, prototipe) masih menggambarkan ← di header Chat dan
perlu direvisi.

Perubahan ini **belum diuji di HP**: Back sistem dari Chat (gestur dan tombol),
urutan drawer → asal, dan fokus TalkBack sesudah drawer ditutup.

## Daftar uji Fase 4

APK di `apps/hyera_app/build/uji/`: `hyera-v0.3.0-uji.apk` (normal) dan
`hyera-v0.3.0-uji-frame.apk` (ada kotak angka frame di kanan atas). Keduanya bisa
dipasang menimpa App yang ada.

1. **Frame** (APK frame): di Home, Planner, More — ketuk kotak untuk reset, gulir
   naik-turun ±10 detik, catat angkanya. Ulangi Home dengan "Kurangi efek"
   menyala sebagai pembanding. Ulangi Planner dengan data contoh menyala (layar
   lebih panjang).
2. **Back** (APK normal; gestur dan predictive back): dari Planner/Activity/More →
   Home; dari Home → keluar; dari Chat → layar asal; drawer terbuka → tertutup
   dulu; layar detail → More.
3. **Draf Chat:** ketik di Home → "Lanjutkan di Chat"; teks terbawa, tidak
   terkirim sendiri. Pindah tab lalu kembali: draf dan posisi baca tetap.
4. **Chat live:** kirim, balas, chip sumber, konfirmasi, kirim ulang.
5. **Mode contoh:** nyalakan di Pengaturan; spanduk dan label "Contoh" terlihat;
   ketuk kartu tidak mengubah apa pun; Chat tetap asli; "Matikan" berfungsi.
6. "Kurangi efek", TalkBack, teks 200%, terang/gelap.

## APK rilis

`apps/hyera_app/build/uji/hyera-v0.3.0+10.apk`. Tanpa push/merge/tag. Matriks
kompatibilitas di `docs/app/README.md` diisi saat rilis.

---

# app-v0.3.1 — Lampiran dan berbagi dari aplikasi lain

Branch `feat/app-v0.3.1` dari `main` @ `19e33b3`.

## Fase 0 (disetujui supervisor 15 Des 2026)

- Baseline: `flutter analyze` bersih, 671 test lulus. APK rilis arm64 sebelum:
  36.006.428 B (34,3 MB).
- `image_picker` 1.2.4 dan `file_selector` 1.1.0 lolos build rilis (APK +35 KB);
  `file_selector` memfilter MIME di Android lewat `XTypeGroup(mimeTypes:)`.
- `receive_sharing_intent` 1.9.0 (AGP 9.2.1, Kotlin 2.4.0) dan 1.8.1 (JVM target
  tidak konsisten) tidak bisa dibangun di Gradle 8.14/AGP 8.11.1. Keputusan
  supervisor: **L5 lewat kode native sendiri** (`MainActivity.kt` + intent-filter),
  tanpa paket pengganti, tanpa mengubah Gradle.

## Fase 1 — L1 kontrak, repository, mock (selesai)

Bentuk mengikuti `services/gateway` (sumber kebenaran perilaku server):

- `models.dart`: `AttachmentKind`, `Attachment` (metadata riwayat/job: nama, jenis,
  ukuran, mime, `duration_ms`, `transcript`), `UploadedFile`, `UploadSource`
  (aliran dibuka ulang tiap percobaan, tidak dimuat utuh ke memori),
  `UploadCancelToken` (tanpa dio di antarmuka), `UploadLimits` (dari `me.limits`;
  `fallback` 20 MB/5 foto hanya bila server lama tidak mengirimnya),
  `Capabilities.voiceNotes` (opsional). `SubmitMessageRequest.attachmentIds`:
  `type` `attachment`, `attachments` hanya ada bila ada lampiran (R9).
  `Job.attachments` (R13) dan `HistoryMessage.attachments`.
- `HyeraRepository.uploadFile` / `deleteUpload`. HTTP: byte mentah dengan
  `Content-Type`, `Content-Length`, `X-Upload-Name` (URL-encoded),
  `Idempotency-Key`, `X-Audio-Duration-Ms` (audio); progres byte nyata lewat
  `onSendProgress`; timeout kirim 180 dtk (≥ 120), terima 60 dtk. `DELETE` → `204`.
- `ApiFailure`: `upload_expired` (410), `unsupported_media_type` (415),
  `uploads_unavailable` (503, boleh diulang), `upload_attached` (409); pesan dan
  `safe_message` server dipakai.
- `newUploadKey()` (R15: pilih ulang = key baru).
- Mock meniru gateway: kuota, aturan satu jenis per pesan, 413/415, idempotensi
  unggah, `410` lewat `expireUpload`, `409` titipan terikat, label R5 di riwayat,
  lampiran tidak pernah menjawab konfirmasi. `attachments` mati bawaan di mock
  (seperti produksi sebelum gateway-v0.3.0), dinyalakan per test.

Bukti: `flutter analyze` bersih; **705 test lulus** (671 lama tanpa diubah
assertion-nya + 34 baru di `test/attachments_l1_test.dart`). Belum ada perubahan UI
atau golden; dependensi `image_picker`/`file_selector` ditambahkan di Fase 2 saat
dipakai.

## Fase 2 — L2–L4 pemilih, baki, kirim, bubble (selesai)

- Paket (disetujui): `image_picker` 1.2.4, `file_selector` 1.1.0, dipin. Tanpa
  `permission_handler`; izin kamera ditangani `image_picker`. Penolakan izin hanya
  menampilkan SnackBar (tidak ada tombol "Buka Pengaturan HP").
- `lib/features/chat/attachments/`: pengendus jenis dari isi (PDF/JPEG/PNG/WebP/HEIC/
  M4A/OGG/MP3/WebM; XLSX/XLS/CSV hanya bila ekstensi cocok; docx/zip/AVIF ditolak),
  aturan satu pesan (1 dokumen | 1–5 foto | 1 audio; angka dari `me.limits`),
  `AttachmentStore` (ukuran diperiksa sebelum menyimpan; semua salinan di
  `<cache>/hyera_attachments`), baki, widget, sheet (Kamera/Galeri/Berkas;
  Terlalu banyak foto; Satu jenis per pesan).
- `ChatController`: unggah berurutan dengan progres byte nyata, key unggah per
  lampiran (pilih ulang = key baru, R15), Kirim ulang hanya sebelum `202` dengan
  key sama, Batal saat unggah (teks dan lampiran kembali ke kotak tulis, titipan
  `DELETE` best effort), `410`/`409` → "Lampiran sudah tidak ada. Pilih lagi.",
  polling 420 dtk untuk job berlampiran (R6), label R5 disembunyikan di riwayat.
- Tombol + hanya muncul bila `me.capabilities.attachments` true.
- Tes: `attachments_l2_test` (29), `attachments_l3_test` (17), `attachments_ui_test`
  (21), `golden_attachments_test` (4 golden baru: baki dan bubble, terang/gelap).
  Golden lama tidak berubah (mock `attachments:false` menyembunyikan + dan baki).
  HEIC memakai ikon, tidak didekode.

## Fase 3 — L5 berbagi (D10) dan L6 cache (selesai di laptop)

- `MainActivity.kt` (satu-satunya Kotlin; Gradle tidak diubah): `SEND` dan
  `SEND_MULTIPLE` pada peluncuran dan `onNewIntent`, lewat **satu** `MethodChannel`
  `id.my.hyera/share` (`takePending` Dart→Kotlin, `shared` Kotlin→Dart). `content://`
  disalin streaming ke `cache/hyera_share/` dengan batas 20 MB (berhenti dan buang
  bila lewat), maksimum 10 berkas, nama di disk netral (nama pengirim hanya label),
  tanpa izin penyimpanan, `file://` ditolak, peluncuran dari riwayat tidak memutar
  ulang, sisa salinan disapu pada peluncuran biasa. `text/plain` diteruskan sebagai
  teks.
- Manifest: dua `intent-filter` (SEND: teks, JPEG/PNG/WebP/HEIC/HEIF, PDF, XLSX,
  XLS, CSV, audio mp4/m4a/mpeg/ogg/webm; SEND_MULTIPLE: gambar). `launchMode`
  tetap `singleTop`.
- Dart: `ShareIntake` menolak bila belum pairing (berkas dibuang, Pairing menampilkan
  "Hubungkan HP dulu, lalu bagikan lagi."); `attachments:false` → berkas dibuang,
  teks tetap, "Server belum menerima berkas. Gunakan Telegram."; Chat menyiapkan
  teks (aturan draf: Pertahankan draf / Tambahkan di bawah draf) dan berkas (aturan
  baki, pemeriksaan sama dengan pemilih), fokus kotak tulis. **Tidak pernah kirim
  otomatis.**
- L6: salinan dibuang saat terkirim (`202`), dibatalkan, ditolak, dikosongkan, sesi
  berakhir, dan disapu saat App dimulai.
- Tes: `share_l5_test` (20): bentuk payload, channel tiruan, intake, Chat.
  **Sisi Kotlin hanya dibuktikan kompilasi** (debug dan rilis terbangun); belum
  dijalankan (tidak ada `adb`/HP di laptop).
- Total: `flutter analyze` bersih; **796 test lulus** (671 lama tanpa diubah).

## Fase 4 — APK uji (menunggu uji HP owner)

APK: `apps/hyera_app/build/uji/hyera-v0.3.1-uji.apk` (rilis arm64, URL dari
`.env.device`, ditandatangani kunci rilis; menimpa App yang ada). Ukuran 36.304.273 B
(34,6 MB) vs 36.006.428 B sebelum (+297.845 B, +0,8%).

Daftar uji (berkas sintetis; catat jam WIB untuk dicocokkan dengan n8n):

1. PDF kecil → Kirim → jawaban; bubble menampilkan nama/ukuran; tanpa label ganda
   setelah buka ulang riwayat.
2. Foto tunggal (kamera dan Galeri), album 5 foto; 6–7 foto → sheet "Ambil 5 pertama".
3. XLSX dan CSV lewat Berkas; berkas audio (m4a/mp3) lewat Berkas.
4. Berkas > 20 MB → ditolak jujur; docx/zip → "belum bisa mengirim jenis ini".
5. Batal saat unggah (berkas besar): tidak terkirim, teks dan lampiran kembali.
6. Mode pesawat saat unggah → gagal → matikan → **Kirim ulang** (satu unggahan di
   server, bukan dua).
7. Unggah 20 MB sungguhan (tolok ukur ~16 dtk; progres bergerak).
8. Berbagi ke HYERA: teks dan tautan dari Chrome; foto dari Galeri (tunggal dan
   banyak); PDF dari Files; draf sudah terisi → sheet; belum pairing → Pairing +
   pesan, tanpa berkas tertinggal; App sudah terbuka (`singleTop`) dan masih
   tertutup; **perhatikan apakah muncul dua instance App** (bila ya → `singleTask`).
9. Tidak pernah terkirim sendiri setelah Bagikan; HEIC tampil ikon + nama.
10. Konfirmasi tidak bisa dijawab dengan lampiran.

## Hasil uji HP Fase 4 (owner, 16 Des 2026): LULUS

PDF, foto tunggal (kamera/galeri), album, XLSX, audio, Batal saat unggah, mode
pesawat lalu Kirim ulang, dan Bagikan teks/foto/PDF berfungsi; eksekusi n8n sukses.
CSV dan ZIP tidak diuji terpisah (jalur sama dengan XLSX dan penolakan jenis).
**Belum terbukti:** unggah ~19 MB (owner menguji 3 MB; diuji dengan APK rilis) dan
cek dua instance saat Bagikan (`singleTop` dipertahankan).

## Fase 5 — penutupan app-v0.3.1

- Versi `0.3.1+11`; `AppConfig.appVersion` `app-v0.3.1` (dijaga test F-APP-22).
  CHANGELOG diisi, **belum di-tag**, tanpa push/merge. <!-- check-docs-status: abaikan -->
- `flutter analyze` bersih; **796 test lulus**.
- APK rilis arm64: `apps/hyera_app/build/uji/hyera-v0.3.1+11.apk`, **36.304.273 B**
  (34,6 MB); sebelum (app-v0.3.0) 36.006.428 B → +297.845 B (+0,8%).
- Tanda tangan (`apksigner verify`, skema v2): lolos; sertifikat SHA-256
  `fbcf02fa…ad22ea`, **sama persis** dengan `hyera-app-v0.3.0-build10.apk`
  (menimpa instalasi lama tanpa uninstall).
- Uji tersisa untuk owner dengan APK ini: unggah ~19 MB (progres, tidak timeout) dan
  pengamatan dua instance saat Bagikan.

## Perbaikan instance ganda saat Bagikan (16 Des 2026) — rilis ditahan

Uji HP owner dengan `0.3.1+11`: Bagikan foto saat App terbuka membuat lebih dari
satu jendela HYERA (`singleTop` hanya memakai ulang instance bila ada di puncak
task yang sama; share dari app lain meluncur di task pengirim). Hanya
`AndroidManifest.xml` yang diubah.

- **Varian 1 (dikomit):** `launchMode="singleTask"`, `taskAffinity=""` dipertahankan.
  APK: `build/uji/hyera-v0.3.1+11-varian1-singleTask.apk` (36.304.273 B).
- **Varian 2 (cadangan, tidak dikomit):** `singleTask` + atribut `taskAffinity`
  dihapus (afinitas bawaan paket). APK:
  `build/uji/hyera-v0.3.1+11-varian2-singleTask-affinitas-bawaan.apk` (36.304.249 B).
  Pakai hanya bila varian 1 masih menduplikasi. Alasan varian 1 diutamakan:
  `taskAffinity=""` adalah mitigasi StrandHogg dari template Flutter; varian 2
  melepasnya, jadi hanya dipilih bila terbukti perlu.
- Kode pengantar tidak berubah: `onNewIntent` (App terbuka) dan intent awal
  (`onCreate`, App tertutup) sudah satu jalur ke Dart; deep link/pairing tidak
  memakai intent-filter lain (QR dipindai dalam App), jadi tidak terpengaruh.
- Versi tetap `0.3.1+11` (kedua APK versionCode sama, tanda tangan sama, bisa
  saling menimpa). `flutter analyze` bersih, 796 test lulus.
- **Belum terbukti (uji HP):** duplikat hilang, dan Back dari Chat tetap ke asal.
  Back/"asal" sebenarnya dikendalikan go_router di dalam task, tapi `singleTask`
  bisa mengubah tujuan Back keluar App dari Bagikan; owner perlu memeriksanya.

## app-v0.3.2 — Fase 1 selesai (17 Des 2026)

Dilanjutkan dari checkpoint `8814a70` di `feat/app-v0.3.2`. Belum di-push/merge/tag.

**Bukti:** `flutter analyze` bersih; `flutter test` **850 lulus** (baseline
v0.3.1: 796). Build debug `record 6.2.1` + `just_audio 0.10.6` lolos
(AGP 8.11.1, Kotlin 2.2.20). Golden Chat/drawer diperbarui di commit terpisah
(`eeb8ff7`) + golden baru `voice_light/dark.png`.

**Dikerjakan (V1–V5, W1–W4):**
- V1 rekam (ketuk mulai/berhenti, 2:00 otomatis ke Dengar ulang, 1:50, <1 dtk
  dibuang, terputus/ke belakang/tab lain → simpan + "Rekaman terhenti", m4a
  mono 64 kb/s, gelombang hanya dari amplitudo nyata). V2 izin (penjelasan →
  dialog → SnackBar / sheet). V3 Dengar ulang. V4 kirim lewat jalur v0.3.1,
  `type: voice` hanya rekaman mic. V5 bubble + transkrip + Salin.
- W1 jam `HH.mm` (user + jawaban, `replyAt` baru di `ChatEntry`), W2 pemisah
  hari, W3 tombol ke pesan terbaru + badge (menggantikan `NewMessagesPill`),
  W4 kotak tulis gaya WhatsApp (sheet lampiran kini Galeri · Berkas).

**Keputusan teknis:**
- API `record` tidak membedakan "ditolak" dari "ditolak permanen": heuristik
  `hasPermission()` yang kembali `false` < 400 ms = dialog tidak muncul =
  permanen.
- Plugin mikrofon dibuat lazy (membuka Chat tidak menyentuh plugin).
- Voice note tidak membawa kutipan balasan; draf teks, kutipan, dan baki tidak
  disentuh saat Kirim voice.
- Rekaman disimpan di folder lampiran App (`voice-<id>/`): ikut dihapus setelah
  `202`, Hapus, keluar sesi, dan disapu `AttachmentStore.sweepAll()` saat App
  dimulai.
- Pemisah hari juga tampil di atas entri pertama yang punya waktu.
- Jam bubble user berdampingan dengan ikon status kecil; baris status teks
  di bawah bubble tidak diubah (sumber pembaca layar).
- Audio dari riwayat server tampil sebagai "Voice note" (gateway tidak
  membedakan jenis pesan, R14); audio dari Berkas lokal tetap baris berkas
  sampai riwayat dimuat ulang.
- Test lampiran/D4 lama disesuaikan ke W4/W3 (kamera = ikon sendiri; pill →
  tombol W3); tidak ada yang dilemahkan.

**Terbuka (perlu keputusan supervisor):** tombol "Buka Pengaturan HP" memanggil
`MethodChannel('id.my.hyera/share')` metode `openAppSettings`, yang belum ada
di `MainActivity.kt` (di luar Wewenang). Sementara sheet menampilkan jalur
manual. Butuh ~6 baris Kotlin (`ACTION_APPLICATION_DETAILS_SETTINGS`).
Di perangkat nyata baru terbukti di Fase 4: telepon masuk, perilaku audio
focus, TalkBack, dan transkrip suara asli (`F-ALANA-69`).

### Tindak lanjut review supervisor (17 Des 2026)
- `openAppSettings` ditambahkan di `MainActivity.kt` pada channel
  `id.my.hyera/share` (`ACTION_APPLICATION_DETAILS_SETTINGS`, uri
  `package:<applicationId>`, `FLAG_ACTIVITY_NEW_TASK`; true/false ke Dart,
  gagal → jalur manual tetap tampil). Tanpa izin manifest/dependensi baru.
  Sisi Dart diuji dengan channel tiruan (`app_settings_opener_test.dart`).
- Status ganda: ikon status di samping jam jadi penanda utama. Baris teks di
  bawah bubble hanya untuk keadaan selain `accepted` (mengirim, berjalan,
  berhenti, gagal + Coba lagi, antre/offline); `accepted` (202 diterima)
  disembunyikan. Label semantik bubble kini memuat teks + jam + status.
  Tidak ada golden yang berubah.
- Bukti: `flutter analyze` bersih; `flutter test` 854 lulus.
- Build debug APK lolos (`build/app/outputs/flutter-apk/app-debug.apk`,
  ~208 MB, hanya untuk uji perangkat Fase 4, bukan rilis).

### Fase 4 — STOP: uji di HP owner
Pasang APK debug, lalu uji suara asli: rekam → Dengar ulang → kirim; izin
ditolak/ditolak permanen → "Buka Pengaturan HP"; telepon masuk saat merekam;
1:50 dan 2:00; transkrip benar (`F-ALANA-69`); TalkBack; tema gelap.

### Fase 4 — APK uji bertanda tangan rilis (17 Des 2026)
APK debug tidak bisa menimpa v0.3.1 (kunci beda), jadi dibuat
`flutter build apk --release --build-name=0.3.2 --build-number=12` (versi
`0.3.2+12` lewat flag; `pubspec.yaml` TIDAK diubah, tanpa CHANGELOG; versi
resmi tetap di Fase 5). Kunci rilis dipakai tanpa dibaca isinya (disalin
sementara ke worktree, dihapus setelah build).
- Berkas: `apps/hyera_app/build/uji/hyera-v0.3.2-uji-fase4.apk` (di luar Git).
- Ukuran 74.598.501 B (~71,1 MB); SHA-1 berkas `edb703ba0019bb366a6b097c6e31a30dfa5013f5`.
- apksigner: sertifikat SHA-256 `fbcf02fa…02ad22ea` SAMA dengan
  `hyera-app-v0.3.1-build11.apk` (SHA-1 sertifikat `237db79e…fc19c`).
- Package `id.my.hyera.app`, versionCode 12, versionName 0.3.2: bisa
  menimpa v0.3.1 build 11 tanpa uninstall/pairing ulang.

### Temuan proses F-APP-29 — APK uji tanpa konfigurasi server (17 Des 2026)
`hyera-v0.3.2-uji-fase4.apk` dibangun tanpa `--dart-define-from-file=.env.device`,
jadi `AppConfig` jatuh ke `RepositoryMode.mock`: App meminta pairing ulang dan
kode pairing asli ditolak. Ukuran 71 MB (universal) juga menyimpang dari pola
v0.3.1. Berkas itu dihapus; **jangan dipakai**.

Checklist build APK owner (ditambahkan): **`--dart-define-from-file=.env.device`
wajib untuk APK owner** (tanpa itu = mode mock), rilis, `--target-platform
android-arm64`, kunci rilis; `.env.device` dan `key.properties` disalin
sementara dari checkout utama dan dihapus setelah build, tanpa dibaca/ditampilkan.

Pengganti: `apps/hyera_app/build/uji/hyera-v0.3.2-uji-fase4b.apk`
(`flutter build apk --release --target-platform android-arm64
--dart-define-from-file=.env.device --build-name=0.3.2 --build-number=12`;
`pubspec.yaml` tidak diubah, tanpa CHANGELOG).
- Ukuran 37.390.155 B (~35,7 MB), arm64 (v0.3.1: 36.304.273 B).
- SHA-1 berkas `de75eb6daf343e59f9083394161ad4c9a7bb3b64`.
- apksigner: sertifikat SHA-256 sama dengan `hyera-app-v0.3.1-build11.apk`
  (`fbcf02fa…02ad22ea`).
- Bukan mock: `libapp.so` memuat base URL non-localhost (enam string `https://`
  selain localhost/contoh, termasuk domain tailnet); bukan hanya `mockBaseUrl`.
  URL tidak ditulis di sini.

### Temuan F-APP-30 (P2) — mic tidak kembali setelah Back (18 Des 2026)
Uji owner: keyboard muncul → Back → keyboard turun, kolom tetap fokus, tombol
kanan tetap Kirim. Penyebab: Back Android hanya menyembunyikan IME dan aturan
W4 memakai fokus.
- Perbaikan: tombol kanan = Kirim bila keyboard terlihat **atau** teks tidak
  kosong **atau** baki berisi; selain itu mic. Keyboard terlihat dibaca dari
  `View.viewInsets.bottom > 0` lewat `didChangeMetrics` (bukan `MediaQuery`,
  karena Scaffold menghabiskan inset untuk body). Saat inset kembali 0 fokus
  kolom dilepas (Back, gestur, ketuk di luar). Ikon kamera tetap mengikuti
  teks kosong.
- Test baru (`voice_ui_test`): inset naik lalu turun dengan fokus → mic dan
  fokus lepas; dengan teks → tetap Kirim; dengan baki berisi → tetap Kirim.
  Test W4 lama disesuaikan: "fokus" kini disimulasikan dengan inset keyboard.
- `flutter analyze` bersih; `flutter test` 857 lulus. Tidak ada golden berubah.
- APK uji: `apps/hyera_app/build/uji/hyera-v0.3.2-uji-fase4c.apk`
  (pola fase4b: rilis arm64, `.env.device` + kunci rilis disalin sementara dan
  dihapus, tanpa dibaca; `0.3.2+12`). 37.390.155 B; SHA-1
  `9f0c68d50a6087d3f5c99cf1c2834852ecd1f6a5`; sertifikat SHA-256 sama dengan
  v0.3.1 build 11 (`fbcf02fa…02ad22ea`); `libapp.so` memuat base URL
  non-localhost (bukan mode mock); URL tidak ditulis.

## app-v0.3.2 — Fase 5 selesai (18 Des 2026)
- Versi `0.3.2+12` (`pubspec.yaml`), `AppConfig.appVersion` `app-v0.3.2` (dijaga
  test F-APP-22), CHANGELOG `[app-v0.3.2]` (belum di-tag), status brief diperbarui. <!-- check-docs-status: abaikan -->
- `flutter analyze` bersih; `flutter test` **857 lulus** (796 lama tidak dilemahkan).
- APK rilis: `apps/hyera_app/build/uji/hyera-app-v0.3.2-build12.apk` (rilis
  arm64, `.env.device` + kunci rilis disalin sementara dan dihapus, tanpa dibaca).
  **37.390.155 B (35,7 MB)** vs v0.3.1 36.304.273 B: **+1.085.882 B (+3,0%)**
  (`record` + `just_audio` + kode voice). SHA-1 berkas
  `a88790851747d52e5c64177452bccaa5d57789ca`. versionCode 12, versionName 0.3.2.
- Sertifikat SHA-256 sama dengan `hyera-app-v0.3.1-build11.apk`
  (`fbcf02fa…02ad22ea`); `libapp.so` memuat base URL non-localhost (bukan mock;
  URL tidak ditulis).
- **Belum diuji di perangkat (risiko diterima owner, 18 Des 2026):** izin
  mikrofon ditolak/ditolak permanen + "Buka Pengaturan HP", batas 1:50/2:00,
  telepon masuk saat merekam. Hanya tercakup test otomatis (perekam tiruan);
  bukan lulus.
- Lulus di HP owner (Fase 4): voice note + transkrip asli (F-ALANA-69 dari App),
  W1–W4, tombol ke terbaru, lampiran dan Bagikan, F-APP-30.
- Tidak di-push/merge/tag. Menunggu rilis supervisor.
