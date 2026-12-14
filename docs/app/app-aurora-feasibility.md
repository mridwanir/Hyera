# Kajian Kelayakan Aurora Hybrid di App Flutter

Tanggal: 13 Desember 2026 · Agen App · Brief: [agent-prompt-app-aurora-feasibility.md](agent-prompt-app-aurora-feasibility.md) · Spesifikasi: [aurora-design-spec.md](design/aurora-design-spec.md)

Basis: `app-v0.2.2` (`0.2.2+9`), Flutter 3.41.6. Baseline diulang: `flutter analyze` 0 masalah, `flutter test` 602/602. Tidak ada kode produksi yang diubah.

## Ringkasan

- **Bisa dibangun** di atas App sekarang tanpa membongkar router atau chat. Yang tertahan hanya kartu berisi data (agenda, keuangan, aktivitas) dan unggah berkas, karena API-nya belum ada.
- **Chat sebaiknya tetap cabang shell yang navigasinya disembunyikan**, bukan rute baru di atas shell. Rute baru menghapus draf saat Back.
- **Material:** mesh gradient statis murah; **blur di kartu atau baris tidak layak** menurut pengukuran laptop. Belum diukur di HP owner.
- **Navigasi produksi:** tampilkan Home · HYERA · More dulu. Planner dan Activity menyusul bersama API-nya.
- **Paket suara dan izin versi terbaru butuh Flutter 3.44**; di 3.41.6 harus pakai versi lebih lama.

## Q1. Shell dan router

### Dua pola untuk Chat (diuji)

Test widget sementara dengan `AppShell` asli, drawer di Chat, platform Android (sudah dihapus):

| Perilaku | A: rute di atas shell (`push`, sesuai kalimat spesifikasi) | B: cabang tersembunyi (pola R8 sekarang) |
| :--- | :--- | :--- |
| Back dengan drawer terbuka | Menutup drawer | Menutup drawer |
| Back berikutnya | Kembali ke asal | Ke Beranda, bukan asal (perlu tambahan kecil) |
| Draf sesudah keluar lalu masuk lagi | **Hilang** | Bertahan |
| Deep link `/chat` lalu Back | Ke Beranda (bila rute anak `/`) | Ke Beranda |

**Rekomendasi: B.** Tampilannya sama (Chat penuh tanpa nav). Draf, posisi baca, pill pesan baru, dan polling tetap seperti sekarang, dan penangkal `F-APP-24` tetap berlaku. Pola A mengharuskan draf, posisi gulir, dan status D4 dipindah dari `ChatScreen` ke provider, dengan risiko regresi D4. Kelebihan A: ada animasi masuk dan pratinjau predictive back. Ini berbeda dari kalimat spesifikasi §3, jadi perlu dicatat di `app-design-v2.0`.

Untuk "kembali ke asal" di B: `AppShell` mengingat indeks cabang terakhir selain Chat. Untuk detail yang dibuka dari drawer (mis. Pengaturan): `push` di navigator akar, sehingga Back kembali ke Chat.

### Berkas yang berubah

| Berkas | Perubahan | Besar |
| :--- | :--- | :---: |
| `lib/core/widgets/app_shell.dart` | Daftar tujuan, `SanctuaryNavBar` dengan tombol tengah, rail, asal Back, label tombol ← | Sedang–besar |
| `lib/app/router.dart` | Cabang More (memuat Pengaturan); Planner/Activity saat ada | Kecil |
| `lib/features/chat/presentation/chat_screen.dart` | Identitas header, pemicu drawer, `Scaffold.drawer`, `unfocus` | Kecil |
| Drawer + layar More (baru) | Widget baru, hanya menu yang live | Sedang |
| `lib/core/widgets/hyera_icons.dart` | Ikon Planner, Activity, More, HYERA | Kecil |
| `test/helpers/navigation.dart` + test navigasi | `find.text('Chat')` ada di 25 baris pada 15 berkas; label "Beranda"/"Pengaturan" juga dipakai | Sedang |

Dipakai ulang apa adanya: `sessionRedirect`, `StatefulShellRoute.indexedStack`, seluruh `chatControllerProvider` dan domain chat, perilaku sembunyikan nav saat keyboard terbuka, batas lebar 840 dp.

### Lima tujuan dan kemampuan nyata

[navigation-specifications.md](design/navigation-specifications.md) melarang tujuan kosong, dan brief desain v2.0 meminta produksi hanya menampilkan yang live. Planner dan Activity belum punya API. Usulan: **Home · HYERA · More** sampai kontraknya ada. Urutan cabang jangan bergantung pada angka tetap (`chatBranchIndex = 1`) agar penambahan tujuan murah.

## Q2. Drawer kiri di Chat

| Area | Temuan | Penanganan / uji |
| :--- | :--- | :--- |
| Back | Drawer tertutup dulu (test widget, pola B). Gestur predictive back sungguhan **belum diuji** | Uji HP Android 16: drawer terbuka + keyboard + kutipan balasan |
| Drawer di luar Chat | Dari pembacaan SDK: membuka drawer tidak mengirim `NavigationNotification`, jadi di layar akar App bisa keluar saat Back (belum diuji) | Drawer hanya di Chat; bila kelak di Home, wajib `PopScope` + test |
| Gestur tepi kiri | Geser-buka drawer berbenturan dengan Back sistem dan geser-untuk-membalas | `drawerEnableOpenDragGesture: false`; buka lewat tombol saja |
| Keyboard | Drawer tidak otomatis menutup keyboard | `unfocus` sebelum membuka; jangan fokus ulang saat menutup |
| Fokus / TalkBack | `Scaffold.drawer` sudah memindah fokus dan memblokir semantik di belakang; pemulihan fokus ke tombol pemicu tidak dijamin | Uji TalkBack; pulihkan manual bila perlu |
| Draf, posisi baca, sesi | State `ChatScreen` tidak dibuang; polling jalan terus | Test: buka/tutup drawer → draf, offset, pill, kutipan sama |
| Sesi habis saat drawer terbuka | `sessionRedirect` tetap berlaku | Test 401 dengan drawer terbuka |
| Arah | Spesifikasi: pemicu di kanan, drawer dari kiri | Tidak lazim; minta agen desain menimbang pemicu di kiri (di samping ←) atau drawer dari kanan |

## Q3. Material Aurora

### Cara mengukur

Prototipe terpisah `spikes/aurora_spike/` (tidak di-commit): daftar 60 kartu sintetis digulir otomatis, `FrameTiming` 6 detik per varian, 2 putaran, urutan varian tetap. Mode **profile Windows**, Ryzen 7 7735HS (grafis Radeon terpadu), bidang 522×1153 piksel, 60 Hz. "Mesh" ditiru dengan lima gradient radial; blur `sigma` 16.

### Hasil (waktu raster per frame, ms; rentang dua putaran)

| Varian | Rata-rata | p90 | p99 | Frame > 16,7 ms |
| :--- | ---: | ---: | ---: | ---: |
| A. Gradient sekarang, kartu solid | 5,7–6,9 | 8,5–9,7 | 10,7–11,8 | 0% |
| B. Mesh statis, solid | 6,2–6,8 | 9,6–9,8 | 11,7–13,0 | 0–0,2% |
| C. Mesh, kartu tembus pandang tanpa blur | 6,3–7,8 | 9,7–11,0 | 12,2–13,3 | 0% |
| D. Blur di nav saja | 6,8–10,3 | 13,1–15,2 | 17,3–17,8 | 1–4% |
| E. Blur nav + 4 kartu tiap 8 | 16,9–17,4 | 28,0–28,3 | 36,1–37,0 | 47–54% |
| F. Seperti E, `BackdropGroup` | 15,9–16,9 | 26,0–27,3 | 34,3–35,0 | 45–48% |
| G. Blur di tiap baris | 22,7–24,9 | 31,5–36,1 | 45,4–47,7 | 89–95% |
| H. E + mesh beranimasi | 17,8–17,9 | 25,7–27,8 | 33,4–36,7 | 53% |

Waktu build tetap kecil di semua varian (p99 < 5 ms).

### Batas pengukuran

- **Bukan HP owner.** Tidak ada HP tersambung, dan emulator tidak punya system image (mengunduhnya butuh izin). Emulator juga tidak mewakili GPU HP.
- Windows memakai Skia; Android memakai Impeller. Angka blur dan manfaat `BackdropGroup` bisa berbeda.
- HP kira-kira 1080×2400 piksel (sekitar 4 kali bidang uji), GPU kelas ponsel, dan bila layar 120 Hz anggarannya 8,3 ms.
- `rasterDuration` mengukur thread raster, bukan waktu GPU murni. Variasi antarputaran cukup besar (varian D: 6,8 vs 10,3 ms).
- Baterai dan panas tidak diukur.

Yang bisa dipakai: **urutan biaya** (mesh statis ≈ dasar; beberapa blur jauh lebih mahal), bukan angka mutlak.

### Rekomendasi

1. Mesh **statis** dalam `RepaintBoundary`; tanpa animasi.
2. Kartu dan permukaan teks **solid atau tembus pandang tanpa blur** (`glassSurface` yang sudah ada).
3. Blur paling banyak di satu tempat (nav), dan hanya bila lulus di HP owner. Default: tanpa blur.
4. Fallback solid lewat **sakelar di App** (disimpan seperti tema). Flutter tidak menyediakan sinyal "reduce transparency" yang bisa diandalkan di Android.
5. Kontras teks di permukaan tembus pandang diuji terhadap titik mesh paling terang dan paling gelap.

### Mengukur di HP owner (butuh izin)

APK profile tanpa kredensial: `spikes/aurora_spike/build/app/outputs/flutter-apk/app-profile.apk`, ID `id.my.spike.aurora_spike` (tidak menimpa HYERA). Pasang, buka, biarkan ±2,5 menit; hasil tampil di layar. Sebaiknya sekali di 60 Hz dan sekali di 120 Hz.

### Dampak golden

Ada 22 golden. Ganti latar atau token mengubah semuanya; ganti shell saja mengubah 6 (Home, error, Pengaturan × terang/gelap). Blur di `flutter test` dirender perangkat lunak, jadi golden tidak membuktikan tampilan Impeller. Siapkan golden untuk varian solid juga.

## Q4. Home H4 dengan data hari ini

| Elemen | Sumber data | Status |
| :--- | :--- | :---: |
| Header HYERA, persona | Aset `neutral.png` | Tersedia (ekspresi lain belum ada, VD-B09) |
| Sapaan + nama | Jam lokal + `me.user.display_name` | Tersedia |
| Kalimat pendek di bawah sapaan | Copy statis per waktu | Tersedia; jangan menyiratkan tahu agenda atau mood |
| State Morning/Evening/Resting | Jam lokal | Hanya untuk copy; kartunya belum punya data |
| State Working / Current Focus | Tidak ada | Tidak tersedia |
| Entri Chat ("composer") | `capabilities.text_chat` | Tersedia; membawa draf perlu provider draf (kecil) |
| Mikrofon di composer | Belum ada | Sembunyikan |
| Status koneksi | `health` + `me` | Tersedia saat dimuat; "terakhir diperbarui" belum ada |
| Lanjutkan percakapan | `GET /api/v1/messages` | Bisa, tetapi menampilkan isi chat di Home: keputusan privasi |
| Konfirmasi tertunda | `confirmation` di riwayat | **Sebagian:** ada `expires_at`, tanpa status terjawab yang tegas di kontrak; jangan tampilkan sebelum jelas |
| Today's Flow, Planner, agenda | Belum ada API | Menunggu API konteks |
| Finance | Belum ada API | Menunggu |
| Lonceng / badge Activity | Belum ada API | Sembunyikan |

Home produksi hari ini kira-kira sama isinya dengan Home sekarang, dengan tata letak dan material baru.

## Q5. Multimodal

### Kandidat paket (pub.dev, 13 Desember 2026; tidak dipasang)

| Kebutuhan | Paket | Versi terbaru (rilis) | Cocok Flutter 3.41.6 | Lisensi | Pemeliharaan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Pilih berkas | `file_picker` | 13.6.2 (13 Des 2026) | 13.6.2 | MIT | Aktif |
| Pilih berkas (alternatif) | `file_selector` | 1.1.0 (Nov 2025) | 1.1.0 | BSD-3 | flutter.dev |
| Foto/kamera | `image_picker` | 1.2.4 (Okt 2026) | 1.2.4 | Apache-2.0 / BSD-3 | flutter.dev |
| Rekam suara | `record` | 7.2.0 (Nov 2026), butuh 3.44 | **6.2.1** | BSD-3 | Aktif |
| Terima *share* | `receive_sharing_intent` | 1.9.0 (Jun 2026) | 1.9.0 | Apache-2.0 | Aktif, satu pengelola |
| Terima *share* (alternatif) | `share_handler` 0.0.25 (Jul 2025), `flutter_sharing_intent` 2.0.4 (Nov 2025) | — | — | MIT / Apache-2.0 | Lebih kecil |
| Putar pratinjau suara | `just_audio` | 0.10.6 (Jun 2026) | 0.10.6 | Apache-2.0 / MIT | Aktif |
| Izin | `permission_handler` | 13.1.1 (Des 2026), butuh 3.44 | 13.0.2 | MIT | **Tidak perlu** (lihat bawah) |

"Cocok" hanya dari batas SDK di pubspec. Kompatibilitas Gradle/Kotlin dan dependensi turunannya belum diuji.

### Android

| Hal | Perubahan |
| :--- | :--- |
| Berkas dan foto | Tanpa izin penyimpanan (pemilih sistem) |
| Kamera | `CAMERA` sudah ada (pindai QR); karena sudah dideklarasikan, izin runtime harus diberikan sebelum membuka kamera sistem. Uji kasus ditolak |
| Suara | `RECORD_AUDIO` (ikut dari manifest `record`); diminta saat tombol mikrofon ditekan lewat API `record` |
| Share | `intent-filter` `SEND` dan `SEND_MULTIPLE` di `MainActivity` dengan daftar MIME yang didukung |
| Mode activity | Sekarang `singleTop` + `taskAffinity=""`; share bisa membuat salinan App di tugas aplikasi pengirim. Uji; mungkin perlu `singleTask` |

Hal yang harus dirancang:

- Share datang saat belum pairing: tolak dengan pesan, jangan disimpan.
- Cek ukuran (20 MB) dan jenis sebelum menyalin; jangan percaya nama atau MIME pengirim; hapus berkas cache sesudah dipakai.
- Tidak pernah kirim otomatis.
- Pratinjau HEIC belum tentu bisa dirender Flutter; uji atau tampilkan ikon.
- Format rekaman (AAC/M4A vs Opus) harus disepakati dengan Core yang mentranskripsi; Opus butuh Android 10+, `minSdk` sekarang 26.

### Ukuran APK

APK rilis arm64 saat ini: **35,5 MB** (33,8 MiB; dibangun di worktree dengan debug key, tanpa `HYERA_API_BASE_URL`). Tambahan paket **tidak diukur** (tidak dipasang). Perkiraan kecil, beberapa MB paling banyak, karena sebagian besar membungkus API sistem; ukur saat slice-nya.

**Kontrak belum ada:** gateway masih `attachments: false`. Lampiran dan suara menunggu `gateway-v0.3` dan Core. Berbagi **teks** bisa dibangun tanpa kontrak baru.

## Q6. Lokalisasi ID/EN (VD-B03)

Kondisi sekarang: teks Indonesia ditulis langsung di widget dan di beberapa kelas `*Copy`; sebagian teks lahir di lapisan tanpa `BuildContext` (controller, `ApiFailure`). `localization-copy.json` baru benih. `MaterialApp` tidak memasang `localizationsDelegates`, sehingga teks bawaan Flutter (label semantik tab, menu teks) masih Inggris.

**Usulan:** `gen-l10n` resmi (ARB), dependensi `flutter_localizations` (SDK) dan `intl`. Perlu persetujuan.

1. Pasang delegates, locale `id`. Teks bawaan Flutter ikut Indonesia.
2. Pindahkan teks per layar; lapisan domain mengembalikan kode, UI yang menerjemahkan.
3. Tambah `en` dan pilihan bahasa (disimpan seperti tema).

Nilai yang dikirim ke server (jawaban konfirmasi) dan teks dari HYERA tidak diterjemahkan App. Alternatif tanpa dependensi (peta teks buatan sendiri) lebih kecil di awal, tetapi tidak memperbaiki teks bawaan dan harus dirawat sendiri.

## Q7. Test dan rollback

- **Dipertahankan:** test kontrak, model, controller, parser, sesi, pairing, mock (tidak bergantung shell).
- **Diubah:** helper navigasi lebih dulu (beri `Key` pada tujuan nav, jangan cari lewat teks), lalu test navigasi/shell/aksesibilitas.
- **Golden:** perbarui hanya pada slice yang sengaja mengubah tampilan, dalam commit terpisah agar bisa ditinjau.
- **Flag:** `bool.fromEnvironment('HYERA_AURORA')`, default mati, sampai uji HP lulus. Selama masa itu jalankan test untuk kedua nilai; hapus jalur lama sesudah diterima agar tidak dirawat ganda.
- **Chat live:** shell dan material tidak menyentuh controller, repository, atau kontrak.
- **Rollback:** Android menolak memasang `versionCode` lebih rendah. Kembali ke tampilan lama berarti build baru dengan nomor lebih tinggi (flag mati), bukan memasang APK lama; uninstall memaksa pairing ulang.

## Q8. Usulan slice implementasi

Ukuran: K = beberapa berkas; S = satu fitur dengan test; B = lintas lapisan. Nomor versi ditentukan supervisor.

| # | Slice | Ukuran | Tergantung | Gateway/Core |
| :--- | :--- | :---: | :--- | :---: |
| 0 | Ukur material di HP owner (APK spike) | K | Izin owner | – |
| 1 | Persiapan: `Key` navigasi di test, flag, delegates `id` | K | Persetujuan `flutter_localizations`/`intl` | – |
| 2 | Shell Home · HYERA · More, tombol tengah, asal Back | S | `app-design-v2.0` Slice A | – |
| 3 | Drawer di Chat | K–S | 2 | – |
| 4 | Token Aurora, mesh statis, sakelar solid | S | 0, desain A (uji kontras) | – |
| 5 | Home H4 varian produksi | S | 2, 4 | – |
| 6 | Lokalisasi penuh + EN | B | 1; jangan paralel dengan 2–5 | – |
| 7 | Terima *share* teks ke kotak tulis | K–S | Persetujuan paket | – |
| 8 | Lampiran (pilih, foto, share berkas, unggah) | B | 7 | **Ya** (`gateway-v0.3`, Core) |
| 9 | Voice note | S | 8 | **Ya** (format, transkripsi) |
| 10 | Today's Flow, Planner, Activity, kluster More | B | 2 | **Ya** (API konteks) |

Slice 1–5 bisa dirilis tanpa perubahan server.

## Daftar risiko

| Tingkat | Risiko | Mitigasi |
| :---: | :--- | :--- |
| Tinggi | Blur membuat gulir patah-patah di HP | Tanpa blur sebagai default; ukur dulu |
| Tinggi | Chat sebagai rute baru menghapus draf dan merusak D4 | Pola B |
| Tinggi | Back di HP nyata berbeda dari test (pernah terjadi, `F-APP-24`) | Uji gestur Android 16 di tiap slice navigasi |
| Sedang | Lima tujuan dengan layar kosong atau data karangan | Tiga tujuan dulu |
| Sedang | Lampiran dan suara dirancang sebelum kontrak ada | Kontrak `gateway-v0.3` lebih dulu |
| Sedang | Paket terbaru butuh Flutter 3.44 | Pin versi cocok, atau naikkan Flutter sebagai slice sendiri |
| Sedang | Share membuka instance ganda | Uji mode activity |
| Sedang | Kontras turun di permukaan tembus pandang | Uji kontras, fallback solid |
| Rendah | 22 golden berubah sekaligus menutupi regresi | Commit golden terpisah per slice |
| Rendah | Rollback butuh build baru | Siapkan flag |

## Perlu keputusan

1. Chat tetap cabang tersembunyi (pola B), berbeda dari kalimat spesifikasi §3?
2. Produksi mulai dengan Home · HYERA · More?
3. Izin memasang APK spike di HP owner?
4. Dependensi `flutter_localizations` + `intl` untuk VD-B03?

## Sisa prototipe

`spikes/aurora_spike/` ada di worktree ini, tidak di-commit dan tidak untuk di-merge (kode, hasil `result_1.json`, `result_2.json`, APK). Hapus sesudah Slice 0. Test sementara untuk Back sudah dihapus.
