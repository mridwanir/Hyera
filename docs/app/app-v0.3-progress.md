# app-v0.3.0 "Aurora Shell" — Progres

Branch `feat/app-v0.3.0` (lokal, belum di-push). Brief: `agent-prompt-app-v0.3.0.md`.
Status per 2026-12-15: **S1–S7 selesai, berhenti di Fase 4 (uji HP owner).**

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

Verifikasi di laptop: `flutter analyze` bersih, `flutter test` 670 lulus. APK rilis
bertanda tangan sertifikat yang sama dengan `app-v0.2.2`
(SHA-256 `fbcf02fa…22ea`). Belum diuji di perangkat.

Versi masih `0.2.2+9` sampai Fase 5.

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

## Uji HP (Fase 4)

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

## Sisa (Fase 5, setelah uji HP)

Versi `0.3.0+10`, `AppConfig.appVersion`, golden Settings/More, APK ulang. Tanpa
push/merge/tag.
