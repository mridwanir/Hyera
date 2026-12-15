# app-v0.3.0 "Aurora Shell" — Progres

Branch `feat/app-v0.3.0` (lokal, belum di-push). Brief: `agent-prompt-app-v0.3.0.md`.
Status per 2026-12-15: **Fase 5 selesai, berhenti sebelum merge/tag.**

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
