# Prompt Eksekusi — Kajian Kelayakan Aurora di App Flutter (read-only, untuk agen App)

> Status brief: DIJALANKAN (kajian di-merge 15 Desember 2026: [app-aurora-feasibility.md](app-aurora-feasibility.md))

> Dokumen ini adalah **brief** yang dibaca agen App. Pekerjaan ini **hanya membaca dan mengukur**; tidak ada perubahan kode produksi. Hal di luar **Wewenang** tetap harus ditanyakan.

> **Konteks:** owner menyetujui arah desain **Aurora Hybrid** (paket `HYERA-COLLAB-014`, [aurora-design-spec.md](design/aurora-design-spec.md)). Agen desain mengerjakan `app-design-v2.0` paralel ([brief](agent-prompt-app-design-v2.0.md)). Sebelum ada brief implementasi, supervisor butuh tahu **apa yang bisa dibangun di atas App saat ini, berapa biayanya, dan apa risikonya**. Rilis terakhir `app-v0.2.2` (`0.2.2+9`), 602 test.

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru.

| Pesan | Ketik |
| :--- | :--- |
| 1 | `Baca docs/app/agent-prompt-app-aurora-feasibility.md beserta sumbernya, kerjakan kajian sesuai brief, tulis laporannya, lalu STOP dan laporkan.` |

## 1. Pertanyaan yang harus dijawab

| # | Pertanyaan | Bentuk jawaban |
| :--- | :--- | :--- |
| Q1 | **Shell dan router:** apa yang perlu berubah dari 3 tujuan (Beranda/Chat/Pengaturan, `SanctuaryNavBar`, rail layar lebar) ke Home \| Planner \| HYERA \| Activity \| More dengan Chat sebagai rute di atas shell? Apa yang bisa dipakai ulang (router, `AppShell`, state, R8, back handling `F-APP-24`)? | Daftar berkas dan perkiraan besar perubahan (kecil/sedang/besar) |
| Q2 | **Drawer kiri di Chat:** dampak ke Back/predictive back Android 16, fokus, draf, posisi baca, sesi | Risiko + cara uji |
| Q3 | **Material Aurora (mesh gradient, frosted/blur):** biaya performa di Flutter pada HP kelas HP owner; cara fallback solid; dampak golden test | Ukuran nyata: buat **prototipe terpisah** (lihat Wewenang) dan ukur frame time / jank di mode profile di HP owner bila owner bersedia; bila tidak, perkiraan berdasarkan pengukuran emulator + catat batasnya |
| Q4 | **Home H4 dengan data hari ini:** bagian mana yang bisa tampil jujur tanpa API baru (persona, sapaan, entri Chat, status koneksi) dan mana yang menunggu API konteks | Tabel kartu → sumber data → tersedia/tidak |
| Q5 | **Multimodal:** paket Flutter yang dibutuhkan untuk lampiran (pilih berkas/foto/kamera), voice note (rekam), dan *share target* Android (intent `SEND`/`SEND_MULTIPLE`); izin Android; dampak ukuran APK | Daftar kandidat paket (versi, lisensi, status pemeliharaan) + perubahan manifest; **tanpa memasang** |
| Q6 | **Lokalisasi ID/EN** (VD-B03): pendekatan yang paling ringan dengan kode saat ini | Usulan + dependensi |
| Q7 | **Test dan rollback:** golden yang akan berubah, test yang bisa dipertahankan, strategi feature flag/bertahap agar chat live tidak terganggu | Rencana |
| Q8 | **Usulan pemotongan slice implementasi** (urutan, perkiraan ukuran, ketergantungan ke gateway/Core) | Tabel |

## 2. Wewenang (sudah disetujui owner)

- Membaca seluruh `apps/hyera_app/**`, paket desain, dan prototipe.
- Menjalankan `flutter analyze`, `flutter test`, build profile/release **di worktree sendiri**.
- Membuat **prototipe pengukuran sementara** di folder terpisah di dalam worktree (mis. `apps/hyera_app/tool/aurora_spike/` atau proyek Flutter kecil di luar `apps/`), **tidak** di-merge; hapus atau tandai jelas di laporan.
- Menulis laporan `docs/app/app-aurora-feasibility.md` dan commit lokal di branch sendiri.
- **Tidak termasuk (wajib tanya):** mengubah kode produksi App, menambah dependensi ke `pubspec.yaml` produksi, mengubah kontrak gateway, push/merge/tag, memasang APK ke HP owner tanpa izin owner.

## 3. Aturan keras

- Jangan buka atau baca `key.properties`, keystore, atau `.env.device`. Build profile untuk pengukuran memakai konfigurasi debug/profile tanpa kredensial rilis; bila butuh tanda tangan rilis, tanya.
- Data sintetis saja di prototipe pengukuran.
- Tidak ada secret, URL tailnet, token, atau chat ID di laporan.
- Bahasa Indonesia ringkas.

## 4. Laporan

`docs/app/app-aurora-feasibility.md`: jawaban Q1–Q8, angka pengukuran beserta cara mengukurnya, daftar risiko (tinggi/sedang/rendah), dan usulan slice implementasi. Lalu STOP dan laporkan hash commit dan branch.
