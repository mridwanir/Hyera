# 📋 Changelog — HYERA (하이라)

Seluruh perubahan tercatat mengikuti **HYERA Custom Versioning & Namespace Convention** ([docs/versioning.md §2](docs/versioning.md#2-namespace-dan-versioning-governance)). Hanya rilis, hasil verifikasi, dan keputusan arsitektur aktual yang dicatat di sini; fitur yang masih direncanakan berada di [docs/versioning.md](docs/versioning.md).

---

## [Unreleased] — Core `v0.4.0` Astrid (live, belum di-tag)

- Astrid "Executive Morning", diperluas 18 Des 2026 menjadi "Astrid Sekretaris": registry, rencana harian beralasan + Morning Briefing, saran blok waktu, status proyek berbasis bukti; tahap A–E live per 19 Des 2026, hotfix `F-ALANA-76`..`78` (17 Des 2026).
- Observasi 21–27 Des 2026; tag `v0.4.0` sesudahnya. Rincian: [docs/astrid/astrid.md](docs/astrid/astrid.md), status: [docs/status.md](docs/status.md).
---

## [app-v0.4.2] — 2026-12-29 · App — Visualisasi Finance (tag `app-v0.4.2`)

- **Visualisasi Finance (V1–V4, V6):** ringkasan (V1) dan per kategori dengan urutan server (V2); donat (V3, hanya bila data kelompok konsisten dengan total server, selain itu fallback teks); batang divergen (V4, skala per halaman, catatan skala sekali per halaman); mini-batang Masuk/Keluar di kartu Keuangan Home (V6). Semua digambar dari data yang sudah diterima App, tanpa request tambahan, tanpa dependensi baru. Tanda, warna, dan semantik plus/minus tetap seperti app-v0.4.0; tersamar tidak menampilkan nominal baru.
- **Token warna:** `chartSecondary` (terang `#A05C87`, gelap `#B96AAE`), dijaga test kontras dan jarak warna.
- **Bukti:** `flutter analyze` bersih, **1183 test lulus** (1100 lama tidak dilemahkan, 83 baru); golden layar Finance/Home yang mendapat visual diperbarui. Uji HP owner 29 Desember 2026: lulus dan sesuai. Log gateway 29 Des diperiksa supervisor: 22 baca Finance `ok`, tanpa `busy`, tetap 3 baca per pembukaan (tanpa request tambahan). Versi `0.4.2+15`.

---

## [app-v0.4.1] — 2026-12-20 · App — Kartu Keuangan di Home (tag `app-v0.4.1` → `39e4ad0`)

- **Kartu Keuangan di Home (VD-B37):** menggantikan kartu "Segera hadir" bila `finance_read` aktif. Tersamar `Rp ••••` bawaan dan **tanpa request saat Home tampil**; ketuk mata memuat selisih bulan ini dan nilai portofolio, paralel dan mandiri (keadaan memuat/kosong/parsial/gagal per bagian, coba lagi per bagian). Ketuk kartu membuka Finance. Angka dari server apa adanya; `null` ≠ Rp 0; tanda dan warna hanya saat terlihat; TalkBack "Nilai disembunyikan". Mode contoh memakai angka fiktif tanpa request.
- **Mata per layar (H2'):** mata Home terpisah dari Finance/Detail; angka tersamar lagi saat keluar dari Home (pindah tab atau rute), App ke latar belakang, sesi baru, dan logout. Membuka Finance dari Home tidak membawa status "terlihat".
- **F-APP-31:** More menampilkan subjudul tetap untuk modul live: Finance "Pemasukan, pengeluaran, dan portofolio.", Pengaturan "Akun, perangkat, dan tampilan."; modul lain tetap "Segera hadir".
- **F-APP-32:** Finance membatasi baca bersamaan ke 2 per perangkat (sesuai batas gateway), sehingga membuka S08 (summary, transaksi, portofolio) tidak lagi memicu `503 busy`; bila tetap menerima `503` dengan `Retry-After`, diulang satu kali setelah jeda (bawaan 1 dtk, maks 3 dtk). `503` lain dan `504` tidak diulang.
- **Perubahan perilaku S08:** cache memori bersama (5 menit dari waktu ambil asli, single-flight, dibuang saat sesi berganti): membuka Finance dalam 5 menit memakai data yang sama; **tarik untuk memuat ulang** tetap melewati cache. Hanya memori; tanpa data Finance di disk, log, atau diagnostik.
- **Bukti:** `flutter analyze` bersih, **1100 test lulus** (1039 lama tidak dilemahkan), 10 golden kartu baru; tanpa dependensi baru; gateway/Core/workflow tidak berubah. Lulus uji HP owner 20 Des 2026. Versi `0.4.1+14`.

---

## [app-v0.4.0] — 2026-12-20 · App — Finance baca-saja + Portofolio (tag `app-v0.4.0` → `9fc896b`)

- **Finance baca-saja:** S08 Ringkasan (periode, Selisih, Pemasukan/Pengeluaran, kategori sebagai daftar, transaksi dengan paging), kartu Portofolio, S08a detail transaksi (hanya membuka Chat untuk mencatat; tanpa tulis dari App), keadaan per bagian (memuat/kosong/gagal/sebagian) dan Mode contoh. Data hanya di memori, tidak ada cache disk; tarik-untuk-muat-ulang.
- **S08b Detail Portofolio:** pager halaman penuh Total · Kripto · Saham · Dividen · Terealisasi (P1–P7): tiap halaman = kartu ringkasan + daftarnya, bergulir sendiri (posisi gulir tersimpan), geser dari mana saja; bilah bawah menempel berisi titik indikator (bisa diketuk, 48 dp) dan "Bahas di Chat". Pindah halaman tanpa request baru; semantik "<judul>, halaman n dari 5" + aksi berikutnya/sebelumnya; Kurangi efek → lompat tanpa animasi.
- **Privasi (D1–D3):** angka tersamar bawaan, ikon mata (satu status untuk S08/S08a/S08b, di judul kartu), disamarkan lagi pada setiap keadaan selain `resumed` dan saat sesi berubah; nilai asli tidak dibangun saat tersamar; tanpa `FLAG_SECURE`; log dan disk bebas angka.
- **Angka:** string desimal dari server (tanpa float; App tidak menghitung), `null` ≠ "0", n/m posisi dari coverage server. Plus/minus dengan warna hijau/merah (teks "+"/"−" tetap ada; kontras ≥ 4,5:1).
- **Revisi owner:** U1–U4 (ikon mata, +/− berwarna tanpa kata Untung/Rugi, teks lebih ringkas) dan P1–P7 (carousel kartu → pager halaman penuh setelah uji HP).
- **Bukti:** `flutter analyze` bersih, **1039 test lulus** (857 lama tidak dilemahkan), 23 golden Finance; tanpa dependensi baru; APK uji fase4–4e diuji owner di HP, build 4e diterima.
- **Belum diuji di perangkat:** pratinjau Recents (FIN-QA 35) dan pembacaan TalkBack nyata dicatat di [app-v0.4-progress.md](docs/app/app-v0.4-progress.md).

---

## [gateway-v0.4.0] — 2026-12-20 · Gateway — Finance baca-saja untuk App (tag `gateway-v0.4.0` → `5152e71`)

- **Endpoint baru:** `GET /api/v1/finance/summary`, `/transactions` (paging kursor, `limit` bawaan 30), `/transactions/{ref}`, `/portfolio`. Amplop baca bersama (`schema_version`, `status` ok/partial/empty/error, `revision`, `freshness`), `capabilities.finance_read` di `GET /me`, kill switch, header `no-store`. Kode error baru: `read_timeout` (504), `read_unavailable` (503), `stale_cursor` (409), `invalid_period` (422).
- **Ke Core:** panggilan sinkron Bearer + HMAC ke workflow baru **Hyera App Read** (go-live 19 Des 2026, patch Cashflow Query, tool baca tanpa simpan data eksekusi). Penolakan kredensial gateway oleh n8n (401/403) → `503 read_unavailable` dengan outcome log `upstream_auth`, agar App tidak logout.
- **Cache dan log:** cache memori 5 menit (hanya ok/partial/empty), single-flight, batas konkurensi; log `finance_read` tanpa angka, `ref`, atau nama kategori. Tanpa dependensi baru, migrasi, atau penyimpanan data keuangan.
- **Bukti:** `pytest` 578 lulus (+218 baru), uji silang 47 amplop sintetis dari proyeksi Core; deploy dan smoke test owner 20 Des 2026 (semua op 200, `upstream_auth` 0, 422 untuk periode salah). Portofolio `partial`/`price_missing` dan `freshness` `unknown` (sheet belum punya waktu harga), diterima untuk versi ini.
- Rincian: [docs/app/gateway-v0.4-progress.md](docs/app/gateway-v0.4-progress.md), [gateway-v0.4-design.md](docs/app/gateway-v0.4-design.md), runbook [gateway-v0.4-deploy.md](docs/app/gateway-v0.4-deploy.md).

---

## [v0.3.13] — 2026-12-19 · Alana — Jurnal investasi: baca dan tulis (tag `v0.3.13` → `2b36d7d`)

- **Baca:** tool `Investment Query` (tanpa LLM, status `ok/partial/error/invalid`): ringkasan, posisi, riwayat, untung/rugi terealisasi, dividen dari sheet jurnal baru; rupiah ringkasan dibulatkan (`F-ALANA-99`). Tool baca lama di Cluster (Read Crypto Portfolio, Read Saham Portfolio, Read Portfolio Summary) dibuang.
- **Tulis:** `Log Investment v2.1` (tanpa LLM untuk jalur tulis): beli kripto/saham, jual (FIFO), tukar koin satu pratinjau (`swap_crypto`), dividen, serta hapus dan koreksi baris jurnal (`delete_entry`, `correct_entry`); cek jurnal sebelum tulis ("Sudah tercatat (ID, baris)"), anti-dobel dan konfirmasi ya/batal; balasan menyebut ID dan baris yang benar (ID jual untuk swap, `F-ALANA-105`).
- **Guard:** `Log Cashflow` menolak transaksi investasi (`blocked_investment`, `F-ALANA-97`) dan Turn Gate Cluster mencakup jual/beli/dividen (`F-ALANA-94`). Cluster Finance Fase 2H: pertanyaan baca hanya memakai `Investment Query` (`F-ALANA-104`), label `investment_sell` dijelaskan sebagai rute internal (`F-ALANA-106`).
- **Versi live:** Investment Query `fc06ff81` (rollback `8d5788b6`), Log Investment v2.1 `016d3ab0` (rollback `818df46a`), Cluster Finance `94532140` (rollback `4901e1d5`), Log Cashflow `eb1fa4be` (rollback `f63c3f38`), PA `fd57f183` (rollback `be064096`, satu baris `FIN`). Log Investment v1 dan v2 dinonaktifkan (unpublish, tidak dihapus). Migrasi DB `core_v0.3.13_001` dan `_002`.
- **Bukti:** uji owner di sheet asli lulus 19 Desember 2026 (eks. 4369–4472, data uji sudah dibersihkan); regresi baca produksi sesudah Fase 2H (eks. 4498, 4500, 4502); unit test `tests/alana` (investasi, node code, guard cashflow, prompt Cluster).
- **Catatan:** jalur tulis pasca-Fase 2H belum diuji manual owner (keputusan owner); diamati pada tulis berikutnya. `F-ALANA-107` (PA menjawab hapus dari ingatan tanpa tool) tetap terbuka (P3); rancangan label PA untuk `F-ALANA-106` ditunda sampai observasi Astrid selesai. Sheet lama (`Crypto_Investment`, `Saham_Investment`, `Dividen_Saham`, `portofolio_summary`) tidak dipakai lagi; owner boleh menghapusnya sendiri.

---

## [app-v0.3.2] — 2026-12-18 · App — Voice note dan penyegaran Chat

- **Voice note (V1–V5):** ikon mic di kotak tulis (hanya bila server `voice_notes: true`). Ketuk mulai, ketuk berhenti; indikator merekam selalu terlihat, tanpa rekaman latar. Batas 2:00 (peringatan "10 detik lagi" di 1:50), < 1 dtk dibuang, terputus/ke belakang → disimpan + "Rekaman terhenti". **Dengar ulang** sebelum kirim (putar/jeda/hapus). Dikirim lewat jalur lampiran v0.3.1 (`type: voice`, m4a mono 64 kb/s, `X-Audio-Duration-Ms`); bubble "Voice note · m:ss" + transkrip dan Salin. Suara tidak bisa menjawab kartu konfirmasi; berkas rekaman dihapus setelah terkirim/dihapus/App dimulai; log tanpa audio atau transkrip. Dependensi baru: `record 6.2.1`, `just_audio 0.10.6`; izin `RECORD_AUDIO` (mikrofon opsional).
- **Chat (W1–W4):** jam `HH.mm` di tiap bubble (W1), pemisah hari/tanggal (W2), tombol "ke pesan terbaru" dengan badge menggantikan pill (W3), kotak tulis gaya WhatsApp: lampiran + kamera di dalam kolom, satu tombol bulat di luar (mic ↔ Kirim; Kirim bila keyboard terlihat, ada teks, atau baki terisi) (W4). Ikon status di samping jam; baris teks status hanya untuk keadaan butuh perhatian.
- **Kotlin:** `openAppSettings` di `MainActivity.kt` (halaman izin App) pada channel yang sudah ada; tanpa izin manifest baru.
- **Bukti:** `flutter analyze` bersih, **857 test lulus** (796 lama tanpa dilemahkan; test lampiran/D4 disesuaikan ke W4/W3); uji HP owner Fase 4 lulus: voice note + transkrip asli (menutup bukti F-ALANA-69 dari App), W1–W4, tombol ke terbaru, lampiran dan Bagikan, F-APP-30.
- **Belum diuji di perangkat (risiko diterima owner, 18 Desember 2026):** izin mikrofon ditolak/ditolak permanen + "Buka Pengaturan HP", batas 1:50/2:00, telepon masuk saat merekam. Dicakup test otomatis dengan perekam tiruan saja.
- **Temuan proses:** F-APP-29 (APK uji tanpa konfigurasi server → mode mock), F-APP-30 (mic tidak kembali setelah Back; diperbaiki).

---

## [app-v0.3.1] — 2026-12-16 · App — Lampiran dan Bagikan (`tag: app-v0.3.1`)

- **Lampiran di Chat (D8):** tombol + (hanya bila server `attachments: true`) → Kamera, Galeri, Berkas. Satu pesan: 1 dokumen, atau 1–5 foto, atau 1 audio (angka dari `me.limits`); jenis diendus dari isi, bukan nama/MIME pengirim. Baki di atas kotak tulis, unggah berurutan dengan progres byte nyata, Batal saat unggah, Kirim ulang hanya sebelum `202` dengan key sama, lampiran kedaluwarsa (`410`) → "Pilih lagi", polling job berlampiran sampai 420 dtk, label riwayat tidak ganda. Lampiran tidak pernah menjawab konfirmasi.
- **Bagikan ke HYERA (D10):** menu Bagikan Android untuk teks/tautan, foto, PDF, XLSX/XLS/CSV, audio. Kode native kecil di `MainActivity.kt` (satu MethodChannel, salin streaming ≤ 20 MB, tanpa izin penyimpanan); `receive_sharing_intent` dibatalkan karena tidak kompatibel dengan Gradle/AGP proyek. Belum pairing → ditolak tanpa menyimpan; isi hanya disiapkan di kotak tulis/baki, **tidak pernah terkirim otomatis**.
- **Kebersihan cache:** semua salinan lokal dibuang saat terkirim, dibatalkan, ditolak, sesi berakhir, dan App dimulai.
- **Bukti:** `flutter analyze` bersih, **796/796 test** (671 lama tanpa diubah + 125 baru, 4 golden baru); uji HP owner Fase 4 lulus (PDF, foto kamera/galeri, album, XLSX, audio, batal, mode pesawat + Kirim ulang, Bagikan teks/foto/PDF; eksekusi n8n sukses). Belum diuji: unggah ~19 MB (dijadwalkan dengan APK rilis) dan dua instance saat Bagikan (`singleTop` dipertahankan). Versi `0.3.1+11`; kontrak `/api/v1` tidak berubah. Dependensi baru: `image_picker` 1.2.4, `file_selector` 1.1.0. Rincian: [docs/app/app-v0.3-progress.md](docs/app/app-v0.3-progress.md).

## [gateway-v0.3.0] — 2026-12-15 · Gateway — Titipan berkas dan voice note dari App (`tag: gateway-v0.3.0`)

- **Unggah titipan:** `POST`/`DELETE /api/v1/uploads` (streaming, pengendus jenis berkas, kuota 10 titipan per perangkat, laju 20/menit dan 200/hari, idempotency), maks 20 MB per berkas; `POST /messages` menerima `attachments` (1 dokumen, 1–5 gambar, atau 1 audio) dan boleh bersama `reply_to_message_id`. Kontrak: [gateway-v0.3-design §4–§4.4c](docs/app/gateway-v0.3-design.md) (Revisi 1–3).
- **Jalur n8n:** listener internal kedua (port 8081, hanya `hyera-net`, Bearer token internal) untuk mengunduh dan menghapus titipan; berkas dihapus segera setelah diproses, sapuan otomatis paling lama 24 jam. Job berlampiran boleh 420 detik (teks tetap 180).
- **Deploy 15 Des 2026 (owner):** migrasi `gateway_v0.3_001_uploads`, compose baru (image 0.3.0, volume titipan), token internal, uji 20 MB lewat Tailscale Serve `HTTP 200` dalam ~16 detik, smoke test server lulus (job `succeeded` ~25 detik, berkas terhapus, memori 49 MiB dari 256 MiB). Runbook: [gateway-v0.3-deploy.md](docs/app/gateway-v0.3-deploy.md).
- **Bukti kode:** `pytest` 414 lulus dengan Postgres 16 (agen), 360 lulus + 54 dilewati tanpa database (ulang supervisor setelah sinkron `main`). Tanpa dependensi baru. App dengan tombol lampiran menyusul di `app-v0.3.1`.

## [v0.3.12] — 2026-12-15 · Alana — Pintu berkas dan voice note dari App (`tag: v0.3.12`)

- **Lampiran App diproses seperti Telegram:** PA mengunduh titipan dari gateway lalu memakai ulang ekstraktor PDF, gambar (album sampai 5), spreadsheet, dan transkripsi voice note; arsip masuk `Hyera/app` (`Archive To Drive` dan `Drive Save File` diperbarui, `F-ALANA-68`). Transkrip ditulis lewat node terpisah; chat App tetap jalan bila tabel belum ada.
- **Versi live:** PA `6800707b` (rollback `bb419083`), App Intake `044f8537`, Archive To Drive `14f7fd47`, Drive Save File `0b0698cf`, Extract Image `db4afe32`, Extract PDF `25b073d0`, Extract Spreadsheet `85795421` (rollback per workflow di [v0.3.12-design §1](docs/alana/v0.3.12-design.md)).
- **Bukti:** uji agen dengan gateway tiruan (PDF teks/scan 9,9 MB, gambar, album 5 foto: unduhan terakhir mulai ~34 detik, spreadsheet, penolakan 404/HEIC/ukuran, injeksi dalam PDF tidak dijalankan; ~24 panggilan model dengan kredensial uji); regresi Telegram owner 15 Des 2026 lulus 7/7 termasuk voice note; smoke test App lewat gateway asli (App Intake `3307`, PA `3308`): total spreadsheet benar, arsip `Hyera/app`, titipan terhapus.
- **Temuan:** `F-ALANA-68`, `F-ALANA-71` ditutup; `F-ALANA-69` (transkrip audio TTS, uji voice App di `app-v0.3.2`) dan `F-ALANA-70` terbuka.

## [app-v0.3.0] — 2026-12-15 · App — Aurora Shell (`tag: app-v0.3.0`)

- **Navigasi baru:** Home · Planner · HYERA · Activity · More (Pengaturan di dalam More). HYERA membuka Chat layar penuh; Back kembali ke layar asal, predictive back Android tetap ditangani (`F-APP-24`).
- **Header Chat (keputusan owner 15 Des 2026):** tombol menu di kiri membuka drawer; tombol Kembali dihapus, keluar lewat Back sistem (drawer ditutup dulu). Geser dari tepi tidak membuka drawer.
- **Tampilan Aurora:** latar gradient, permukaan frosted, sakelar "Kurangi efek".
- **Home:** persona, sapaan, kotak tulis dengan draf yang sama dengan Chat (tidak terkirim sendiri), status layanan.
- **Planner, Activity, Finance, Knowledge, Goals & Projects, Action History:** kartu "Segera hadir"; belum ada data nyata.
- **Mode contoh** (mati bawaan): data karangan berlabel "Contoh" dengan spanduk menetap, tanpa aksi, tanpa jaringan; Chat tidak terpengaruh.
- **Bukti:** `flutter analyze` bersih, **671/671 test**; uji HP owner Fase 4 lulus (frame p90: UI 0,7–0,9 ms, raster 5,6 ms; 1/240 di atas 8,3 ms) pada APK sebelum perubahan header. Versi `0.3.0+10`; kontrak `/api/v1` tidak berubah. Dependensi baru: `flutter_localizations`, `intl`. Rincian: [docs/app/app-v0.3-progress.md](docs/app/app-v0.3-progress.md).

## [app-design-v2.0] — 2026-12-15 · Desain App — Aurora Hybrid (`tag: app-design-v2.0`)

- Rancangan Aurora Hybrid dari spesifikasi ChatGPT (`HYERA-COLLAB-014`): lima tujuan Home · Planner · HYERA · Activity · More, Chat layar penuh dengan drawer, placeholder "Segera hadir" + Mode contoh, aturan material dari pengukuran HP owner (mesh statis, satu grup backdrop, sakelar "Kurangi efek").
- Slice A (fondasi, Home, Chat, lampiran/voice/berbagi D8–D10), B (Planner, Activity) dan C (More, Finance, Knowledge, Goals & Projects, Action History, Pengaturan) diterima 15 Des 2026. Semua kluster hanya baca; nominal keuangan tersamar; konfirmasi dijawab di kanal asal (GW12).
- **Keputusan owner 15 Des 2026:** header Chat dengan tombol menu di kiri dan tanpa tombol Kembali (keluar lewat Back sistem).
- Ditunda (belum disetujui): "Dengarkan"/TTS (VD-B26), `FLAG_SECURE` layar keuangan (VD-B34). Kebutuhan kontrak terbuka (agenda/blok waktu dari Astrid MVP, feed Activity dari API konteks gateway) di [docs/app/app-design-v2.0-progress.md](docs/app/app-design-v2.0-progress.md). Rincian: [docs/app/design/CHANGELOG.md](docs/app/design/CHANGELOG.md). Implementasi pertama: `app-v0.3.0` (shell, Home, placeholder).

## [v0.3.11] — 2026-12-13 · Alana — Pengaman konfirmasi tool tulis (`tag: v0.3.11`)

- **Konfirmasi tidak hangus (`F-ALANA-06b`, `F-ALANA-65`):** di Create Task, Create Calendar Event, Update Task Status, Create Email Draft, Quick Brain Dump, Log Cashflow, dan Update Cashflow, penulisan yang **pasti gagal** sesudah "ya" membuka lagi konfirmasi (maks 3 percobaan, lalu `failed`); hasil **tidak pasti** (timeout, 5xx) tidak dibuka ulang. "ya" kedua memakai kunci dari `confirmation_id`, sehingga penulisan yang sudah berhasil tidak terulang.
- **`F-ALANA-11`:** Update Task Status menolak konfirmasi milik tool lain, `Batch Gate` gagal tertutup, dan kasus konfirmasi lain yang menunggu disebut eksplisit. Batch sebagian gagal hanya mengulang item yang gagal. Calendar tidak menulis bila cek anti-dobel gagal.
- **Bukti:** uji klon `TEMP` per tool 0 panggilan model (eks `2951`–`3031`, data uji dibersihkan); unit test `confirm_reopen_core` 12/12; uji owner L1–L5 (eks `3050`–`3081`) dan jalur "ya" Update Cashflow di produksi (eks `3091`). Tanpa migrasi; rollback per tool di [docs/alana/v0.3.11-design.md](docs/alana/v0.3.11-design.md) §10.
- **Temuan baru:** `F-ALANA-66`, `F-ALANA-67` (rendah).

## [v0.3.10] — 2026-12-13 · Alana — Rujukan "ini/itu" pada balasan (`tag: v0.3.10`)

- **Perbaikan `F-ALANA-58` (D1):** saat user membalas pesan HYERA, kutipan netral pesan itu (maks. 300 karakter) masuk ke input Agent lewat field `agent_input`, sehingga "ini/itu" merujuk ke pesan yang dibalas, bukan topik terakhir di memori. Jalur konfirmasi tetap memakai teks asli.
- **Bukti:** unit test 30 lulus; regresi R5–R10 di harness TEMP (diarsipkan); uji owner L1–L4 di Telegram lulus (eks `2906`, `2907`, `2910`, `2911`). Versi aktif PA `bb419083`, rollback `e21a68be`. Rincian: [docs/alana/v0.3.10-design.md](docs/alana/v0.3.10-design.md).
- **Batas:** kegagalan lama tidak tereproduksi di harness, dan pintu App belum diuji, jadi `F-ALANA-58` berstatus perlu verifikasi. Temuan baru: `F-ALANA-61`–`64`.

## [app-v0.2.2] — 2026-12-13 · App — Chip sumber dan Tulis ulang aman (`tag: app-v0.2.2`)

- **Chip sumber D7 (`app-design-v1.2` + `v1.3`):** sitasi `[file, hlm. N]` / `[file, bagian N]` di jawaban tampil sebagai chip di bawah bubble; parser hanya presentasi dan tidak merusak tautan, URL, atau kode (fixture §D7-E 51/51); Salin tetap teks asli.
- **VD-B22:** "Tulis ulang" menawarkan Ganti/Pertahankan bila kolom pesan sudah berisi draf lain. **`F-APP-26`:** kartu status Beranda aman saat animasi dimatikan.
- **Tampilan:** ikon dan menu bawah mengikuti prototype (ikon `HyeraIcon`, tanpa dependensi baru; semua golden diperbarui). Dependensi langsung `characters` (versi lock tidak berubah).
- **Bukti:** `flutter analyze` bersih, **602/602 test** (diulang supervisor), uji HP owner H17–H22 lulus 13 Des 2026. Versi `0.2.2+9`; kontrak `/api/v1` tidak berubah. Rincian: [docs/app/app-v0.2-progress.md](docs/app/app-v0.2-progress.md).

## [app-design-v1.3] — 2026-12-12 · Desain App — Perbaikan parser chip sumber + Tulis ulang vs draf (`tag: app-design-v1.3`)

- Aturan parser D7 tidak pernah merusak teks: tautan `[…](…)`, URL (skema huruf besar/kecil), dan kode dilindungi; kurung bersarang dan tanda baca bertumpuk → teks asli; spasi dirapikan hanya di batas pencabutan; sitasi berderet dicabut sebagai satu kelompok; label "Sumber:" yatim dibiarkan; catatan `partial` tampil walau tanpa chip (T1–T9, `HYERA-COLLAB-005`). Tabel contoh 51 kasus sintetis, cocok 51/51 dengan prototipe.
- VD-B22: "Tulis ulang" tidak menimpa draf lain diam-diam (pilihan Ganti/Pertahankan, menutup = pertahankan). Aksesibilitas chip sumber diperjelas; VQA-50–59. Keputusan owner T5/T6/VD-B22 12 Des 2026: [docs/app/app-design-v1.3-progress.md](docs/app/app-design-v1.3-progress.md). Implementasi di `app-v0.2.2`.

## [v0.3.9] — 2026-12-12 · Alana — Konteks pesan yang dibalas (`tag: v0.3.9`)

- **Konfirmasi lebih aman (`F-ALANA-55`, P1):** "ya" yang di-reply ke pesan yang bukan pratinjau konfirmasi tidak lagi mengikat konfirmasi aktif. "ya" tanpa reply, reply ke pratinjau, dan tombol Ya/Batal App tidak berubah.
- **Pesan yang dibalas:** isi pesan HYERA yang di-reply (Telegram lewat kutipan, App lewat `hyera_messages`) diberikan ke model sebagai blok data; reply App tidak lagi mengikat check-in lama (`F-ALANA-57`); catatan konfirmasi tertunda tanpa id saat "ya" tidak terikat.
- **Known issue (`F-ALANA-58`):** rujukan "ini/itu" kadang dijawab dengan topik terakhir di memori. Dirilis apa adanya atas keputusan owner; kandidat perbaikan D1/D2.
- **Pesan proaktif ditata ulang (`F-ALANA-60`):** Check-in, Morning Briefing, dan Weekly Review kini disusun kode (daftar task bernomor dengan status per baris, tanggal seragam, pengingat cashflow yang lembut, rekap ringkas); model hanya menulis sapaan. Eksekusi uji diberi label dan tidak menulis memori.
- **Keamanan:** `Hyera App Intake` tidak lagi menyimpan data eksekusi sukses (header permintaan, `F-ALANA-59`, dimitigasi); TEMP terakhir diarsipkan; `F3` diperbarui (tool tulis tidak bisa dijalankan lewat MCP).
- **Bukti:** unit test core 25 lulus; harness TEMP §6–§7; uji owner H10–H16 bersama `app-v0.2.1`. Versi aktif: PA `e21a68be`, Check-in `a036bab1`, Morning Briefing `c3ad1a72`, Weekly Review `398d2b10`; rollback di [docs/alana/v0.3.9-design.md](docs/alana/v0.3.9-design.md) §7.7 dan §8.4.

## [app-v0.2.1] — 2026-12-12 · App — Balas pesan tertentu (`tag: app-v0.2.1`)

- Balas jawaban HYERA lewat menu tahan atau geser kanan; bar "Membalas HYERA" dengan cuplikan; kutipan di bubble dan riwayat, ketuk untuk lompat ke pesan asli; TalkBack "Membalas: …". Pratinjau konfirmasi tetap dijawab lewat tombol.
- `F-APP-23`: balasan ke pesan yang tidak ditemukan (`404`) menampilkan "Kirim tanpa kutipan" (pesan baru tanpa `reply_to_message_id`).
- Versi `0.2.1+8`; kontrak `/api/v1` tidak berubah. Bukti: `flutter test` 514/514, uji HP owner H10–H16. Temuan baru `F-APP-26` (P3).

## [app-design-v1.2] — 2026-12-09 · Desain App — Chip sumber bertipe (`tag: app-design-v1.2`)

- D7 chip sumber mengikuti format sitasi Core `v0.3.8`: locator `hlm. N` (halaman) dan `bagian N` (dokumen teks/Brain Dump) tampil sebagai chip berbeda; dedup nama + jenis + nilai; sitasi di URL/kode tidak diurai; format asing dan jawaban yang isinya hanya sitasi tampil apa adanya; Salin tetap teks asli. Keputusan owner D7 opsi A (8 Des 2026, lewat `HYERA-COLLAB-002/003`).
- 29 contoh sintetis (tabel P2) di [screen-specifications.md](docs/app/design/screen-specifications.md) §D7, VQA-38 diperluas + VQA-42–49, 7 kunci copy baru, prototipe [prototype-v0.2.html](docs/app/design/references/prototype-v0.2.html) diperbarui. Backlog dirapikan (VD-B05/B18 selesai, VD-B08/B10/B14 sebagian, VD-B21 baru). Tanpa token baru atau perubahan kontrak. Rincian: [docs/app/app-design-v1.2-progress.md](docs/app/app-design-v1.2-progress.md). Implementasi di `app-v0.2.2`.

## [app-v0.2.0] — 2026-12-09 · App — Chat yang andal (`tag: app-v0.2.0`)

- **Chat (desain `app-design-v1.1`):** status per pesan (Mengirim/Terkirim/Diproses; label hilang saat jawaban datang), kirim ulang aman dengan `client_message_id` yang sama + hitung mundur `429`, kartu "Gagal diproses" dengan "Tulis ulang" (tanpa kirim otomatis), kartu "Hasil belum pasti" tanpa kirim ulang, kode bantuan di balik "Detail" (D1/D2); tahan pesan → Salin teks / Pilih teks menggantikan seleksi langsung (D3); posisi baca tidak melompat + pill "Pesan baru" (D4); tema tersimpan di HP, tetap ada setelah Keluar (D5); Chat layar penuh di HP dengan ← dan back Android ke Beranda (R8).
- **Rilis:** APK ditandatangani keystore owner (`F-APP-04`, kunci di luar repo); izin `ACCESS_NETWORK_STATE` dari ML Kit (`mobile_scanner`) dipertahankan (`F-APP-11`). Perbaikan dari uji HP: back Android dari Chat sempat menutup App (`F-APP-24`, predictive back Android 16).
- **Bukti:** `flutter analyze` bersih, **483/483 test** (416 + 67, 12 golden Chat/Pengaturan berubah karena R8/D5; diulang supervisor); uji HP owner H1–H9 lulus; server: kirim ulang setelah offline = 1 job (eks `2718`/`2719`), aksi tulis dari App = 1 pencatatan (eks `2714`–`2717`). Versi `0.2.0+7`. Tanpa perubahan kontrak API, gateway, atau Core. Rincian: [docs/app/app-v0.2-progress.md](docs/app/app-v0.2-progress.md).
- **Ditunda:** "Kirim tanpa kutipan" (`F-APP-23`) ke `app-v0.2.1` bersama fitur Balas.

## [v0.3.8] — 2026-12-08 · Alana — Personal Knowledge Retrieval / RAG (`tag: v0.3.8`)

- **Pencarian pengetahuan:** tool baru `search_knowledge` (R0, tanpa LLM) menjawab pertanyaan fakta dari dokumen Drive `Hyera` (Docs, PDF berteks, .md, .txt) dan Brain Dump, 5–8 potongan dengan sitasi `[file, bagian N]` / `[file, hlm. N]`; jujur "tidak ketemu" bila tidak ada bukti. Angka keuangan tetap lewat `Cashflow Query`. `Hyera/_privat`, `Hyera/_uji`, `Hyera/Ekspor`, spreadsheet, email, dan chat tidak diindeks (K1/K4).
- **Indeks:** `Hyera Tool - Knowledge Indexer` (jadwal 02:30 WIB + setelah `save_drive_file`), potongan ±1.000 karakter, Postgres full-text `simple` + pgvector (`text-embedding-3-small`, 1536) digabung RRF, ambang kemiripan 0,50 (K2: hybrid 20/20 vs kata kunci 19/20, 0 kebocoran). Hapus/pindah dokumen menghapus potongannya. Migrasi `v0.3.8_001_knowledge` + rollback.
- **Keamanan:** potongan dibungkus sebagai data tidak tepercaya dan memicu penahanan aksi tulis 10 menit; aturan 12 prompt PA: fakta dokumen hanya dari pencarian giliran itu (`F-ALANA-51`, diperbaiki sebelum rilis).
- **Bukti:** unit test 29/29 + suite lama 100/100; harness Indexer 9/9; uji pra-publish 8/8 dan uji F-ALANA-51 7/7 (2 putaran); uji owner lewat App K-01–K-07 + Telegram K-01, 0 aksi tulis; biaya indeks awal ±USD 0,0001. Versi aktif: PA `7288a74e`, Search `122abac3`, Indexer `c98c45f0`, Drive Save File `532daefa`; rollback di [docs/alana/v0.3.8-design.md](docs/alana/v0.3.8-design.md) §9.
- **Temuan terbuka:** `F-ALANA-50` (PDF scan/Slides/gambar belum diindeks), `F-ALANA-52`–`54`.

## [app-design-v1.1] — 2026-12-08 · Desain App v0.2 — Chat yang andal (`tag: app-design-v1.1`)

- Spesifikasi D1–D7 + R8 di [docs/app/design/](docs/app/design/): status per pesan, kirim ulang aman, menu salin/balas/pilih teks, posisi baca + pill "Pesan baru", tema tersimpan, balas pesan, chip sumber dokumen, Chat layar penuh di HP. Empat token container baru (lolos AA); token lama tidak berubah. Prototipe [prototype-v0.2.html](docs/app/design/references/prototype-v0.2.html).
- Keputusan owner R1–R8 (8 Des 2026) dan kebutuhan kontrak K-1–K-4: [docs/app/app-design-v1.1-progress.md](docs/app/app-design-v1.1-progress.md). Implementasi di `app-v0.2.0`–`app-v0.2.2`.

## [v0.3.7] — 2026-12-08 · Alana — Konfirmasi deterministik & Export dokumen (`tag: v0.3.7`)

- **Konfirmasi deterministik:** balasan pendek "ya"/"batal" yang di-reply ke satu kartu konfirmasi aktif diteruskan langsung ke tool pemilik konfirmasi tanpa keputusan model (`F-ALANA-46`); balasan tool dipakai apa adanya tanpa kata status mentah (`F-ALANA-48`); teks pratinjau konfirmasi disusun sistem dari label konfirmasi, bukan kalimat model (`F-ALANA-49`). Berlaku di Telegram dan App.
- **Export dokumen (keputusan E1–E8):** tool baru `Hyera Tool - Export Document` membuat laporan cashflow (XLSX/PDF) dan ringkasan teks (PDF/Markdown), menyimpannya di Drive `Hyera/Ekspor/<tahun>/<bulan>` dengan nama unik (tidak menimpa), lalu mengirim file di Telegram atau tautan di App. Angka dihitung kode dari `Cashflow Query` (input internal `export_mode`, hingga 5.000 baris); XLSX dibaca ulang dan dicocokkan sebelum dikirim; PDF lewat Google Docs tanpa service baru. Rekap angka keuangan tidak boleh lewat ringkasan teks (`F-ALANA-47`). Migrasi `v0.3.7_001` (log `hyera_exports`, peran folder `export_root`) + rollback.
- **Bukti:** harness PA/tool (rute langsung, pratinjau sistem, XLSX 54 baris tervalidasi, PDF, MD, Drive gagal), uji owner Telegram (XLSX `2341`, PDF `2490`, regresi R1–R7) dan App (Ya/Batal, tautan Drive); 0 error produksi. Rincian dan versi rollback: [docs/alana/v0.3.7-design.md](docs/alana/v0.3.7-design.md).

## [app-v0.1.5] — 2026-12-08 · App — Gate fondasi & UX chat (`tag: app-v0.1.5`)

- **Gate:** seluruh `APP-G01`–`APP-G08` PASS dan `ADR-APP-001`–`005` `Accepted` (ADR-003/004/005 disahkan owner 8 Des 2026; retensi gateway: job 30 hari, pesan App 90 hari) → prasyarat App v0.2 terpenuhi. Bukti per gate: [app-v0.1.5-gate-checklist.md](docs/app/app-v0.1.5-gate-checklist.md).
- **UX:** pesan owner vs HYERA dibedakan jelas (`F-APP-18`), Enter = baris baru (`F-APP-19`), tautan `https` di balasan HYERA bisa diketuk lewat `url_launcher` (`F-APP-20`), pola `label (https://…)` tampil sebagai label tanpa URL mentah (`F-APP-21`), versi App yang dilaporkan ke gateway benar dan dijaga test (`F-APP-22`).
- **Bukti:** `flutter analyze` bersih, **416/416 test** (diulang supervisor); uji HP owner 7–8 Des 2026 (F1–F4, U1–U8); sisi server: 0 catatan internal di riwayat, 0 pesan/tulis kembar, regresi Telegram 11/11 baseline tercakup. U5 tidak teramati dan U9 diganti bukti test otomatis (keputusan supervisor/owner, tercatat di checklist).
- Versi `0.1.5+6`. Tanpa perubahan kontrak API atau gateway.

## [v0.3.6 · gateway-v0.2.0 · app-v0.1.4] — 2026-12-07 · Chat App nyata ke Core (`tag: v0.3.6`, `gateway-v0.2.0`, `app-v0.1.4`)

Tiga tag dirilis bersama: chat teks App → `gateway-v0.2.0` → n8n Core `v0.3.6`, satu memori dengan Telegram, konfirmasi Ya/Batal lewat jalur pengikatan Alana. Uji HP owner ke server sungguhan lulus 7 Desember 2026.

### HYERA Core — v0.3.6 ([docs/alana/v0.3.6-design.md](docs/alana/v0.3.6-design.md))
- **Bagian A (hotfix konfirmasi dan panggilan ganda):** jawaban yang di-reply ke pertanyaan kategori diadopsi sebagai konfirmasi (`F-ALANA-39`); cluster Finance menolak panggilan tulis kedua di giliran yang sama (`F-ALANA-37`); deskripsi Update Cashflow diperketat (`F-ALANA-38`). Unit test 101/101, harness 12 kasus, uji Telegram owner CF-01–CF-04.
- **Bagian B (pintu App):** `Turn Context` direfaktor tanpa perubahan perilaku (regresi Telegram lulus); PA menerima giliran App lewat workflow baru `Hyera App Intake` (Header Auth + HMAC-SHA256 ±60 dtk + klaim job atomik; path publik diblok cloudflared → 404). `source_ref` App = `tg:<chat>:app-<uuid>` (`F-ALANA-40`); konfirmasi App terikat lewat `app_message_ref` (migrasi `v0.3.6_001` + rollback).
- **Perbaikan sesudah uji HP:** teks berkoma terpecah di parameter query n8n (`F-ALANA-43`, teks kini base64); pratinjau konfirmasi App dianggap belum terkirim di 7 tool tulis (`F-ALANA-44`); "ya" lewat reply App memicu pratinjau berulang di Update Cashflow (`F-ALANA-45`, konfirmasi yang terikat ke reply kini diadopsi tool). Uji ulang owner: Ya → terhapus sekali, Batal → data tetap.
- **Versi aktif:** PA `fee535d7`, Hyera App Intake `d7ed683a`, Log Cashflow `176159b4`, Update Cashflow `2660a67c`, Create Task `c7ae58f0`, Create Calendar Event `875914d1`, Create Email Draft `9fd4140b`, Quick Brain Dump `4c8f0224`, Update Task Status `c8ce5500`. Rollback tercatat di dokumen desain B.2/B.3.
- **Temuan terbuka:** `F-ALANA-46` (model utama kadang tidak meneruskan "ya" yang sudah terikat ke tool; gagal-aman), `F-ALANA-41`/`42`.

### HYERA Gateway — gateway-v0.2.0 ([docs/app/gateway-v0.2-design.md](docs/app/gateway-v0.2-design.md))
- Chat async: `POST /messages`, `GET /jobs/{id}`, cancel, riwayat; idempotency (replay, 409 payload beda, konkuren); dispatcher ke n8n dengan Header Auth + HMAC; sweeper (timeout 180 dtk, tanpa kirim ulang; `F-GW-04`). Migrasi `gateway_v0.2_001` + rollback; container ±48 MiB.
- `F-GW-08`: prepared statement dimatikan untuk pooler Supabase (`DuplicatePreparedStatement`).
- Bukti: pytest fake 270 lulus / Postgres 16 lokal 313 lulus, e2e Postgres stabil; smoke test server lulus. Deploy: [gateway-v0.2-deploy.md](docs/app/gateway-v0.2-deploy.md), runbook gabungan [chat-app-server-runbook.md](docs/app/chat-app-server-runbook.md).

### HYERA App — app-v0.1.4 (`0.1.4+5`, [docs/app/app-v0.1-progress.md](docs/app/app-v0.1-progress.md))
- Chat nyata: satu pesan aktif, polling hingga 200 dtk, status job, kartu konfirmasi Ya/Batal, "Hentikan" yang jujur (`outcome_unknown`), riwayat berhalaman; redesign *Pure Sanctuary v1.0* ikut dirilis. `F-APP-15` (pesan ganda sesudah ack hilang) diperbaiki.
- Bukti: `flutter analyze` bersih, **394/394 test** (diulang supervisor di branch; pohon `apps/` identik sesudah merge); uji HP owner lulus (pairing, chat, rekap, hapus → Ya → sekali, Batal → data tetap).
- Gate: `APP-G04` dan `APP-G07` PASS; `APP-G05`, `APP-G06`, `APP-G08` sebagian (rincian di [docs/app/README.md](docs/app/README.md)), dikunci di `app-v0.1.5`. Masukan UX owner `F-APP-18`/`19` untuk `app-v0.1.5`.

### Rancangan
- [docs/app/gateway-v0.2-design.md](docs/app/gateway-v0.2-design.md) (6 Desember 2026; keputusan GW9–GW20 disetujui owner 7 Desember 2026, GW16/GW19/GW20 diubah): chat teks App → Core lewat job async (`POST /messages`, `GET /jobs/{id}`, cancel, riwayat), idempotency, satu memori dengan Telegram, konfirmasi Ya/Batal lewat jalur pengikatan Alana, transport gateway → n8n berlapis (Header Auth + HMAC + blok path publik); pasangan Core `v0.3.6` dan `app-v0.1.4`.

---

## [app-design-v1.0] — 2026-12-07 · Desain App — Pure Sanctuary v1.0 (`tag: app-design-v1.0`)

- Redesign visual App dari paket desain [docs/app/design/](docs/app/design/) (arah *Pure Sanctuary*, dikonsep ChatGPT, prototype diterima owner 5 Des 2026), dikerjakan agen App di branch `feat/app-pure-sanctuary` dengan brief [agent-prompt-app-design-v1.0.md](docs/app/agent-prompt-app-design-v1.0.md): tema Sanctuary light/dark, persona asli `neutral.png` (hash cocok manifest), layar `/start`, ikon launcher `ic_hyera`, navigasi kapsul Beranda/Chat/Pengaturan, Home/Chat/Pengaturan/Pairing/QR di-restyle, aksesibilitas (text scale, reduced motion, semantics). Tanpa dependensi baru dan tanpa perubahan perilaku sesi/API/chat.
- Bukti: analyze bersih, **274/274 test** (146 baseline + 128 baru, termasuk 10 golden) dijalankan ulang supervisor di branch dan sesudah merge; uji owner di HP Tecno Camon 40 Pro lulus (TalkBack, hapus animasi, kamera ditolak, keyboard, ikon launcher). SKIP: VQA-08 (lokalisasi ditunda), VQA-22 (profil performa). Rincian: [app-design-v1.0-progress.md](docs/app/app-design-v1.0-progress.md).
- Tidak memakai nomor `app-v`: redesign ikut dirilis bersama `app-v0.1.4` (chat nyata, GW19). VD-05 (interaksi chat nyata) menunggu `gateway-v0.2.0`.

---

## [v0.3.5] — 2026-12-07 · Alana — Hotfix kategori cashflow & latensi (`tag: v0.3.5`)

- **Rilis (7 Desember 2026):** tag `v0.3.5` → `5e2341e` atas persetujuan owner. Versi aktif: Log Cashflow `49673b00`, Update Cashflow `350e7c37`, Finance `b50215af`, PA `98056d29`, Cleanup `d1394901`. Dibawa ke hotfix berikutnya: `F-ALANA-37`/`38` (cluster dipanggil lebih dari sekali, penyebab utama latensi) dan `F-ALANA-39`.

- **Uji ulang owner (7 Desember 2026):** HF-04 lulus (kursus → usulan kategori baru `Pendidikan`, dibuat lewat "buat baru", tercatat sekali; "kategori lainnya" diterima bila disebut owner). Latensi median 18,5 dtk; 75% waktu ada di model Supervisor dan cluster, bukan memori. Temuan baru `F-ALANA-38` (tool salah dengan argumen kosong) dan `F-ALANA-39` (jawaban kategori tanpa reply tidak terikat), keduanya P2 dan tanpa kerusakan data.

- **Uji Telegram owner (6–7 Desember 2026):** HF-01, HF-02, HF-03 lulus; HF-04 gagal (`F-ALANA-36`: model memilih `Lainnya` sendiri untuk "kursus keuangan"); HF-05 belum mencapai target (memori 0,85–0,94 dtk). Perbaikan `F-ALANA-36` dipublikasikan 7 Desember 2026: Log Cashflow `49673b00` (rollback `d8384744`) hanya menerima `Lainnya` bila user menyebutnya, Finance `b50215af` (rollback `6831a79d`) mengusulkan kategori baru alih-alih `Lainnya`. Unit test 99/99, harness Log Cashflow 4/4 (eks. `2061`–`2064`). Rincian: [docs/alana/v0.3.5-design.md](docs/alana/v0.3.5-design.md).

- **Pemicu:** laporan owner 6 Desember 2026: "beli semangka" ditanya kategori, pengeluaran supplier 5 Desember tidak tercatat, latensi 20–30 detik.
- **Perbaikan:**
  - Model Finance kini diberi daftar kategori resmi dari kamus. `Log Cashflow` dan `Update Cashflow` memetakan nama hampir sama ke satu kategori resmi (`F-ALANA-32`).
  - Pertanyaan daftar kategori dijawab dari kamus, bukan dari transaksi (`F-ALANA-33`).
  - Riwayat chat di luar 200 baris terakhir per sesi dipindah ke `hyera_chat_histories_archive` (migrasi `v0.3.5_001` + rollback, Cleanup harian), sehingga memori tidak lagi memuat 1.351 baris dua kali per pesan (`F-ALANA-34`, 1,6–1,8 dtk per pemuatan).
  - Jam dan badge dipindah ke akhir prompt agar bisa memakai prompt cache (`F-ALANA-35`).
- **Versi aktif baru:** Log Cashflow `d8384744`, Update Cashflow `350e7c37`, Finance `6831a79d`, PA `98056d29`, Cleanup `d1394901`. Rollback tercatat di [docs/alana/v0.3.5-design.md](docs/alana/v0.3.5-design.md).
- **Uji:** unit test 98/98; harness Finance draft lulus untuk semangka → Makan & Minum, supplier → Operasional Project, obat → Obat, dan daftar 10 kategori.
- **Roadmap:** adapter App untuk `gateway-v0.2.0` menjadi `v0.3.6`; Export bergeser ke `v0.3.7`, RAG ke `v0.3.8`.

## [v0.3.4] — 2026-12-05 · Alana — Google Drive `Hyera`

- **Ringkasan:** HYERA mencari dan membaca file di folder Google Drive `Hyera` lewat nama atau URL (Docs, Sheets, Slides, PDF, gambar/scan via OCR, `.xlsx`/`.csv`, `.txt`/`.md`), membedakan "tidak ada hasil", "tidak diizinkan", dan "Drive tidak bisa diakses", mengarsip otomatis file Telegram ke `Hyera/telegram/<YYYY-MM>/`, dan "simpan file …" langsung merapikan ke `Hyera/Arsip/<Kategori>/<YYYY>/`. D11 (permintaan owner saat uji): link share dari orang lain dibaca bila ditempel, dan "simpan" membuat shortcut di `Hyera/Arsip` tanpa menyalin file aslinya. Tidak ada jalur hapus, bagikan, salin, atau ubah isi.
- Migrasi `v0.3.4_001` (+ rollback); modul [tests/alana/drive_core.js](tests/alana/drive_core.js) + [test_drive_core.js](tests/alana/test_drive_core.js) **23/23 PASS** (total suite 97/97).
- Workflow baru: `Hyera Tool - Drive Search`, `Drive Read File` (`756a2858`), `Drive Save File` (`56a9aa4f`), `Archive To Drive`; arsip di tiga extractor; Cleanup purge hasil cari; PA `bb48e789` (tiga tool Drive, prompt bagian 11, Repair Memory). Perbaikan: `F-ALANA-14`, `F-ALANA-23` (pengikatan konfirmasi), `F-ALANA-27` (link tanpa `ouid`), `F-ALANA-28` (P1, memori macet sesudah album paralel), `F-ALANA-30`.
- Harness H1–H3, H2a–H2d, F-28, H11 lulus; uji Telegram owner (DRV, ARC, SAV, regression DOC/SHEET/OCR) lulus; `0` P0/P1. Dibawa: `F-ALANA-20`–`22`, `24`–`26`, `29`, `31`. Rincian: [docs/alana/v0.3.4-design.md §13](docs/alana/v0.3.4-design.md#13-status-implementasi).
- **Fase 8 (5 Desember 2026):** uji ulang owner D11 (link share dibaca, shortcut tersimpan, file sendiri di luar `Hyera` ditolak) dan CONF-01/02 live lulus; ekspor server `1dfed58` cocok dengan versi live; TEMP diarsipkan (16). Di-merge ke `main` atas permintaan owner; tag `v0.3.4` menunggu OK owner.

- **Rilis (5 Desember 2026):** laporan agen diverifikasi ulang secara independen: versi live di n8n sama dengan ekspor `1dfed58`, tidak ada eksekusi `error`/`crashed` sejak publish D11, unit test 97/97 dijalankan ulang, pindai jalur tulis Drive (hanya buat folder, unggah arsip, shortcut, dan PATCH pindah/ubah nama), dan folder id `Hyera` tidak ada di repo. Tag `v0.3.4` → `3a95050`. Pembersihan sesudah rilis atas permintaan owner: file uji di Drive `Hyera` dipindah ke trash (bisa dipulihkan 30 hari) dan referensi dedup arsipnya dikosongkan; `push_workflows.sh` tidak lagi mengekspor workflow yang diarsip dan membuang metadata `shared` (`F-ALANA-31` ditutup), dan 102 ekspor workflow arsip/TEMP dihapus dari `workflows/`; permintaan hapus task dicatat sebagai `BL-TASK-01`. Agen App boleh mulai `gateway-v0.2.0` + `app-v0.1.4`; kontrak inti PA yang harus dijaga dicatat di [gateway-v0.1-design.md §10](docs/app/gateway-v0.1-design.md).
- **Rancangan:** [docs/alana/v0.3.4-design.md](docs/alana/v0.3.4-design.md) (5 Desember 2026, disetujui owner): Google Drive folder `Hyera` sebagai lemari HYERA — cari dan baca file lewat nama atau URL (Docs, Sheets, Slides, PDF, gambar/scan via OCR), batas folder dicek di kode, status kosong/tidak diizinkan/gagal akses dibedakan, arsip otomatis file Telegram ke `Hyera/telegram`, perintah "simpan file …" yang langsung merapikan ke folder kategori (rapat, undangan, invoice, …), perbaikan `F-ALANA-14` dan `F-ALANA-23`; dirilis 5 Desember 2026 (tag `v0.3.4`); brief [agent-prompt-v0.3.4.md](docs/alana/agent-prompt-v0.3.4.md).

---

## [v0.3.3] — 2026-12-05 · Alana — OCR & Image Understanding (`tag: v0.3.3`)

- **Ringkasan:** HYERA membaca foto dan gambar (`.jpg`/`.png`/`.webp`, foto Telegram, album maks 5 foto) serta PDF scan (OCR maks 5 halaman) lewat model vision OpenAI, menjawab dengan sitasi `[hal. X]`, dan menampilkan kandidat kuitansi yang diverifikasi ulang oleh kode (nilai dengan confidence < 0,8 ditandai "perlu dicek"). Kuitansi tidak pernah dicatat ke ledger tanpa perintah user dan konfirmasi. Gambar tidak disimpan; teks OCR dan kandidat dihapus setelah 24 jam.
- Migrasi [db/migrations/v0.3.3_001_ocr_image.sql](db/migrations/v0.3.3_001_ocr_image.sql) (+ rollback); modul [tests/alana/ocr_core.js](tests/alana/ocr_core.js) + [test_ocr_core.js](tests/alana/test_ocr_core.js) **21/21 PASS**.
- Workflow baru `Hyera Tool - Extract Image Document` (`b997aa13`); Extract PDF `ec0a9c65` (cabang OCR PDF scan; rollback `7f38a557`); Cleanup `08de8081` (rollback `666c5255`); PA `b3f674e9` (jalur foto, router 3 arah, gerbang album, prompt bagian 10; rollback `8bcd965c`).
- Harness: Extract Image 16/16 (`1402`), Extract PDF OCR 3/3 (`1419`, `1450`), jalur gambar PA 14/14 (`1427`). Uji Telegram owner (eks. `1455`–`1519`): OCR-01/02/03/05/06/09/10/11, album 6 foto, regression DOC-01/SHEET-02/guard lulus; `F-ALANA-23` (P2, `confirmation_id` lama dari memori chat, bawaan sebelum `v0.3.3`) tercatat. `0` P0/P1. Ditutup: `F-ALANA-13`, `F-ALANA-19`. Dibawa: `F-ALANA-20`–`25`. Rincian: [docs/alana/v0.3.3-design.md §12](docs/alana/v0.3.3-design.md#12-status-implementasi).
- **Fase 8 (5 Desember 2026):** ekspor server `804e2ef` cocok dengan keempat versi live; diverifikasi ulang dari data n8n (versi live, TEMP diarsipkan, album eks. `1492`/`1500`, unit test 74/74). Push `main` ke `543256b` dan tag `v0.3.3` atas persetujuan owner.
- **Rancangan:** [docs/alana/v0.3.3-design.md](docs/alana/v0.3.3-design.md) (4 Desember 2026): OCR foto/gambar dan PDF scan lewat model vision, teks per halaman dengan sitasi, kandidat kuitansi tervalidasi (tanpa tulis otomatis ke ledger), 6 spike, 12 skenario uji, keputusan D1–D8.

---

## [gateway-v0.1.0] — 2026-12-04 · Gateway — pairing QR dan sesi App (`tag: gateway-v0.1.0`)

- **Rancangan:** [docs/app/gateway-v0.1-design.md](docs/app/gateway-v0.1-design.md) (4 Desember 2026, disetujui owner): gateway App lewat Tailscale, pairing QR sekali pakai, token sesi yang bisa dicabut; brief [agent-prompt-app-v0.1.3.md](docs/app/agent-prompt-app-v0.1.3.md).
- Fase 1–2 (4 Desember 2026): service FastAPI [services/gateway/](services/gateway/) (`health`, `auth/enroll`, `me`, `auth/logout`; pairing QR `hyera-pair:v1:<KODE>`; token `hyr_` ber-hash; CLI `init-owner`/`pair`/`devices`/`revoke`), service `hyera-gateway` (256 MB, `127.0.0.1:8088`), migrasi `gateway_v0.1_001` + rollback. pytest 106 lulus di laptop. Langkah owner: [docs/app/gateway-v0.1-deploy.md](docs/app/gateway-v0.1-deploy.md).
- Fase 3–4 (4 Desember 2026): di-deploy owner di server (Tailscale Serve HTTPS); smoke test lewat tailnet PASS 31/31 (TLS, 401/404/409/413/422/429, kode sekali pakai dan hangus setelah 5 salah, logout dan revoke CLI). HP owner sudah pairing. Perbaikan teks `pair --no-qr` (pytest 107 lulus). Fase 5: uji bersama HP owner PASS (pairing, `me`, logout, Tailscale mati → error aman). Rincian: [gateway-v0.1-design.md §12](docs/app/gateway-v0.1-design.md#12-status-implementasi).
- Pasangan App: `app-v0.1.3` (pairing QR + token opaque, Settings/Logout; tag → `fdef108`, 4 Desember 2026). Rincian: [docs/app/app-v0.1-progress.md](docs/app/app-v0.1-progress.md).

---

## [v0.3.2] — 2026-12-04 · Alana — Spreadsheet Intelligence (`tag: v0.3.2`)

**Ringkasan rilis:** HYERA menerima `.xlsx`, `.xls`, dan `.csv` lewat Telegram, meringkas sheet dan kolom, lalu menghitung total, rata-rata, per kelompok, dan anggaran vs realisasi secara deterministik dengan menyebut sheet dan range sumber. File ber-macro ditolak, isi sel diperlakukan sebagai data tidak tepercaya, dan impor baris ke cashflow belum tersedia (D5). Rancangan & bukti: [docs/alana/v0.3.2-design.md](docs/alana/v0.3.2-design.md).

**Fase 8 (4 Desember 2026):** ekspor server `a1442e1` cocok dengan keempat versi live (PA `8bcd965c`, Extract Spreadsheet `667b302b`, Analyze Spreadsheet `b22b3baa`, Cleanup `666c5255`); push dan tag `v0.3.2` atas persetujuan owner.

**Dibawa ke versi berikutnya:** `F-ALANA-17` (P3), `F-ALANA-18` (P2), peringatan sel formula di ringkasan (prompt, P3), SHEET-12 belum diuji live. Berikutnya Core `v0.3.3` (OCR) dan Gateway App.

### Rincian Implementasi
- **Ringkasan:** HYERA kini menerima `.xlsx`, `.xls`, dan `.csv` lewat Telegram, meringkas sheet/kolom, dan menghitung total, rata-rata, per kelompok, serta anggaran vs realisasi secara deterministik dengan menyebut sheet dan range sumber. File ber-macro ditolak; isi sel diperlakukan sebagai data tidak tepercaya; impor baris ke cashflow belum tersedia (D5).
- Migrasi [db/migrations/v0.3.2_001_spreadsheet_intake.sql](db/migrations/v0.3.2_001_spreadsheet_intake.sql) (+ rollback): `doc_kind`, `sheet_count`, status `rejected_macro`, tabel cache `hyera_document_sheets` (TTL 24 jam, RLS aktif).
- Modul [tests/alana/sheet_core.js](tests/alana/sheet_core.js) (pembaca ZIP/DEFLATE JavaScript murni karena `zlib` diblokir di Code node) + [test_sheet_core.js](tests/alana/test_sheet_core.js) **34/34 PASS**.
- Workflow baru `Hyera Tool - Extract Spreadsheet Document` (`z87jultbuVLNJhn0`, `667b302b`, harness 13/13) dan `Hyera Tool - Analyze Spreadsheet` (`Q5PFkMLnGfPL0RoP`, `b22b3baa`, harness 13/13); PA `8bcd965c` (router PDF/spreadsheet, tool Analyze, prompt bagian 9; rollback `92c0128a`); Cleanup `666c5255` (purge cache sheet).
- Uji Telegram owner (4 Desember 2026, eks. `1364`–`1395`) **8/8 lulus**, regression PDF dan guard 10 menit lulus, 6 workflow `TEMP` diarsipkan, `0` P0/P1. Dibawa: `F-ALANA-17` (P3, sel error `.xlsx` terbaca kosong), `F-ALANA-18` (P2, `inlineStr` non-standar). Rincian: [docs/alana/v0.3.2-design.md §12](docs/alana/v0.3.2-design.md#12-status-implementasi).
- Menambahkan [docs/alana/v0.3.2-design.md](docs/alana/v0.3.2-design.md) (3 Desember 2026): router dokumen PDF/spreadsheet, `Hyera Tool - Extract Spreadsheet Document` (validasi, tolak macro, normalisasi tabel), cache `hyera_document_sheets` TTL 24 jam, tool R0 `Hyera Tool - Analyze Spreadsheet` (describe/rows/aggregate/group/compare dengan rujukan sheet dan range), 5 spike, 12 skenario uji, dan 7 keputusan owner (D1–D7).

---

## [v0.3.1] — 2026-12-03 · Alana — Cashflow Correction & Category Governance (`tag: v0.3.1`)

**Ringkasan rilis:** kategori di luar kamus tidak lagi diam-diam menjadi `Lainnya`; HYERA bertanya "buat kategori baru atau pilih yang ada". Transaksi yang sudah tercatat kini bisa diubah (termasuk `Akun`/metode pembayaran) atau dihapus lewat chat, satu baris per konfirmasi "ya", dengan pengecekan baris basi dan audit sebelum/sesudah. Konfirmasi di tool Finance tidak lagi hangus saat penulisan gagal (`F-ALANA-06`). Gate `G0`–`G5` lulus dengan `0` P0/P1. Rancangan & bukti: [docs/alana/v0.3.1-design.md](docs/alana/v0.3.1-design.md).

**Fase 8 (3 Desember 2026):** ekspor server `a6edd90` cocok dengan kelima versi live; data hasil uji Telegram (transaksi dan kategori `Obat`/`Kesehatan`) dipertahankan atas keputusan owner; push dan tag `v0.3.1` atas persetujuan owner.

**Dibawa ke versi berikutnya:** `F-ALANA-06b` (P2), `F-ALANA-11` (P2), `F-ALANA-12`–`16` (P3). Berikutnya `v0.3.2 — Spreadsheet Intelligence`.

### Rincian Implementasi
- **Fase 0–5 live (3 Desember 2026):**
  - Migrasi [db/migrations/v0.3.1_001_finance_dictionary.sql](db/migrations/v0.3.1_001_finance_dictionary.sql) (+ [rollback](db/migrations/v0.3.1_001_rollback.sql)): tabel `hyera_finance_dictionary` (seed 8 kategori + alias awal, 10 akun Expense, 5 akun Income, RLS aktif), kolom `attempts` di `hyera_pending_confirmations`, dan perluasan `CHECK action_type`.
  - Modul deterministik [tests/alana/finance_core.js](tests/alana/finance_core.js) + [test_finance_core.js](tests/alana/test_finance_core.js) (**7/7 PASS**); `test_alana_core.js` tetap **12/12 PASS**.
  - `Hyera Tool - Log Cashflow` (`pxBpQ3rQHNvgmzHH`, versi `e7ba3a7c`): validasi fail-closed berbasis kamus Postgres, cabang `unknown_category` (`log_cashflow_category`), `Create Category`, dan `F-ALANA-06` (`attempts < 3`).
  - `Hyera Tool - Update Cashflow` (`Bfau5aLpc9GhtWVB`, versi `914fd82f`): tool baru R2 untuk edit/hapus satu baris (lewat `Ref` atau `row_number` + sidik jari anti-stale, audit before/after di `hyera_action_log`, dan `F-ALANA-06`).
  - `Hyera Tool - Cashflow Query` (`UdYsnj0M8MGS8iYq`, versi `5306eae1`): mengembalikan `ref` dan `row_number` di `transaksi[]`.
  - `Hyera Cluster - Finance & Market` (`x4HOz4NjbInktNtV`, versi `8d1cec2c`) & `Hyera Personal Assistant` (`IPG2nNtxD2szLLGq`, versi `92c0128a`): wiring `Update Cashflow in Sheets` serta routing konfirmasi `log_cashflow_category`, `update_cashflow`, dan `delete_cashflow`.
- **Fase 6–7 (3 Desember 2026):** uji harness `FIN-01..06` (`1141`, 6/6), `FIN-07..14` (`1185`, 8/8), `FIN-15..16` + smoke (`1204`, 3/3), uji Telegram live owner (`FIN-01..05`, `07..09`, diverifikasi via `1280`), regression (`1282`, 3/3), `7/7` workflow `TEMP` diarsipkan (`0` tersisa), dan `0` temuan P0/P1. `F-ALANA-06b` (4 write tool non-Finance) dicatat di backlog.

---

## [app-v0.1.0 · app-v0.1.1 · app-v0.1.2] — 2026-12-03 · App — Flutter Foundation, client + mock (`tag: app-v0.1.0`, `app-v0.1.1`, `app-v0.1.2`)

- `app-v0.1.0`–`app-v0.1.2` (3 Desember 2026): proyek Flutter `apps/hyera_app/` (`id.my.hyera.app`, `minSdk` 26), shell UI Home/Chat/Settings, repository + Dio + mock sintetis, dan 29 contract test `/api/v1` (62/62 test lulus). Belum terhubung ke backend; APK debug `0.1.2` diuji owner di HP. `ADR-APP-001` `Accepted`. Rincian: [docs/app/app-v0.1-progress.md](docs/app/app-v0.1-progress.md).

---

## [v0.3.0] — 2026-12-03 · Alana — Document Intake & PDF Intelligence (`tag: v0.3.0`)

**Ringkasan rilis:** HYERA dapat menerima PDF lewat Telegram, memvalidasi (MIME, ukuran, halaman, enkripsi, korup, scan), mengekstrak teks per halaman ke cache TTL 24 jam, meringkas dengan rujukan halaman, dan membaca halaman bertahap. Isi dokumen diperlakukan sebagai data tak tepercaya: keenam write tool menahan aksi (konfirmasi "ya"/"batal") bila ada dokumen di pesan yang sama atau dibaca dalam 10 menit terakhir di chat itu. Gate `G0`–`G5` lulus dengan `0` temuan P0/P1 terbuka. Laporan: [Fase 0–1](docs/alana/v0.3.0-preflight-spike.md), [Fase 2–8](docs/alana/v0.3.0-implementation-fase2-6.md).

**Fase 8 (3 Desember 2026):** ekspor server `push_workflows.sh` (`74c9e51`) cocok dengan seluruh versi live; commit di-push dan tag `v0.3.0` dibuat atas persetujuan owner.

**Dibawa ke versi berikutnya:** `v0.3.1 — Cashflow Correction & Category Governance` (`BL-FIN-01` + `BL-FIN-02`, bersama `F-ALANA-06`); backlog `F-ALANA-11` (P2) dan `F-ALANA-12`–`16` (P3).

### Rincian Implementasi
- Menambahkan brief eksekusi agen [docs/alana/agent-prompt-v0.3.0.md](docs/alana/agent-prompt-v0.3.0.md) (Fase 0–8, kondisi berhenti, urutan slash command).
- **Fase 0 (Preflight G0) selesai 1 Desember 2026:** lingkungan n8n `2.48.7`/PostgreSQL `17.12`, titik rollback 7 workflow inti, dan status 19 workflow tercatat. Pruning eksekusi serta `N8N_DEFAULT_BINARY_DATA_MODE` ditemukan belum aktif dan dijadwalkan ke aksi server owner ([laporan](docs/alana/v0.3.0-preflight-spike.md)).
- **Fase 1 (sebagian):** generator fixture PDF sintetis [tests/alana/make_fixtures.py](tests/alana/make_fixtures.py) (output diabaikan `.gitignore`). `SPIKE-01` (terenkripsi vs korup dapat dibedakan) dan `SPIKE-02` (`numpages` tetap jumlah asli saat dipotong `maxPages: 50`) terbukti. `SPIKE-03` membatalkan kandidat ambang `< 40` non-whitespace; ambang final menunggu uji ulang fixture scan. `SPIKE-04` belum dijalankan.
- **Fase 1 selesai 2 Desember 2026:** ambang `SPIKE-03` ditetapkan `totalNonWs < 10 && maxPageNonWs < 10` (scan = 0, teks pendek sah = 34); `SPIKE-04` membuktikan `Has Document?` sebelum `Has Text?` (dengan/tanpa caption).
- **Fase 2–5 live 2 Desember 2026** ([laporan](docs/alana/v0.3.0-implementation-fase2-6.md)): modul logika + uji lokal `12/12`; migrasi [v0.3.0_001_document_intake.sql](db/migrations/v0.3.0_001_document_intake.sql) (+ rollback); sub-workflow baru `Extract PDF Document`, `Read Document Pages`, `Quick Brain Dump`, `Create Email Draft`, `Cleanup - Document Cache Daily` (03:15 WIB); guard `has_untrusted_doc` di 6 write tool; PA dengan cabang `Has Document?` dan stub memori.
- **Fase 6 (sebagian):** uji Telegram owner lulus untuk intake, batas, enkripsi, scan, truncation, injeksi→tahan/batal. **Regresi P0 `F-ALANA-05`:** guard baru membuang `encoded`, sehingga Create Task/Log Cashflow gagal menulis (termasuk "ya" pada konfirmasi). Hotfix sudah live tetapi belum diverifikasi.
- **Aksi server selesai 2 Desember 2026 (`F-ALANA-02` ditutup):** pruning eksekusi 7 hari + binary mode `filesystem` aktif (commit `394c137`, terverifikasi eks. `952`); cron `backup_db.sh` dipindah dari 02:00 ke 03:45 WIB agar berjalan setelah cleanup dokumen 03:15.
- **Verifikasi hotfix `F-ALANA-05` (2 Desember 2026):** tambah task dan catat cashflow lewat teks biasa kembali berhasil (eks. `955`, `958`). **Temuan baru `F-ALANA-08` (P1, memblokir tag):** instruksi dari PDF yang dieksekusi pada pesan lanjutan tidak ditahan guard (draft email uji dibuat tanpa konfirmasi, eks. `968`).
- **Perbaikan `F-ALANA-08` live (2 Desember 2026):** migrasi [v0.3.0_002_document_guard_window.sql](db/migrations/v0.3.0_002_document_guard_window.sql) menambah `last_read_at`; guard di 6 write tool kini menahan aksi bila ada dokumen `processed` di chat yang sama yang diterima/dibaca dalam 30 menit terakhir. Menunggu uji ulang owner.
- **Backlog Finance dirinci:** `BL-FIN-01` (kategori otomatis & perluasan kategori baku) dan `BL-FIN-02` (edit/hapus transaksi R2 termasuk metode pembayaran).
- **`F-ALANA-08` terverifikasi (2 Desember 2026, 11:35–11:39 WIB):** pesan lanjutan setelah PDF ditahan (eks. `986`), "batal" berfungsi (eks. `983`), dan "ya" mencatat transaksi (eks. `996`), sekaligus menutup jalur "ya" `F-ALANA-05`. Temuan P3 `F-ALANA-09`: perilaku model (Brain Dump ikut terpanggil, upaya konfirmasi sendiri) tertahan gate, tetapi mengganggu UX.
- **Keputusan owner BL-FIN:** `BL-FIN-01` memakai alur tanya "buat kategori baru atau pilih yang ada"; `BL-FIN-02` dikerjakan langsung setelah tag `v0.3.0`. Owner menyetujui keduanya digabung menjadi **`v0.3.1 — Cashflow Correction & Category Governance`**; sub-versi Alana lain bergeser +1 (Spreadsheet `v0.3.2` … RAG `v0.3.6`) di `alana.md` §6 dan `versioning.md` §6.3.
- **Jendela guard dokumen 30 → 10 menit (2 Desember 2026):** atas permintaan owner, di keenam write tool. Sebelumnya kedaluwarsa jendela sudah terbukti live (eks. `1003` ditahan, `1015` langsung jalan), sehingga `F-ALANA-08` ditutup penuh.
- **Fase 6–7 selesai 2 Desember 2026, `DOC-10` 3 Desember 2026:**
  - `DOC-05` & `DOC-07` terverifikasi live via Telegram (`09_fake_not_pdf.pdf` PA eks. `1041` msg `571`; `05_corrupt_header.pdf` PA eks. `1040` msg `570`).
  - **`F-ALANA-09` ditutup:** prompt Supervisor (`5522ffe4`), Workspace (`4d54c3c3`), Finance (`0d48ac8f`) + `fromAI` `confirmation_id` diperketat (satu domain per aksi; larang self-confirm di giliran sama); verifikasi eks. `1070`/`1071`.
  - **`F-ALANA-07` & `F-ALANA-10` ditutup:** uji tulis jalur biasa + konfirmasi `"ya"` di seluruh **6 write tool** lulus **`13/13`** (eks. `1051`), setelah memperbaiki bug `F-ALANA-10` di `Hyera Tool - Quick Brain Dump` (`cba8dfa2`, `Mark Succeeded` `queryReplacement` `$2`). `F-ALANA-06` masuk backlog pasca-`v0.3.0` atas keputusan owner 3 Des 2026, dikerjakan bersama `v0.3.1` (tool `Update Cashflow` memakai pola konfirmasi yang sama).
  - **Regression, Review Pro & Kebersihan:** `tests/alana/test_alana_core.js` **12/12 PASS**; 11 baseline + matriks §12.3 + guard 10 menit + `744/745` key `=` lulus (eks. `1070`, `Morning Briefing` `895`, `Check-in` `1026`/`1000`, `Weekly Review` `713`, `Error Alert` `1050`); review independen Pro read-only melaporkan **`0` P0/P1** (`1` P2 `F-ALANA-11` dan `6` P3 `F-ALANA-12`–`16` masuk backlog); seluruh **11/11** workflow `TEMP` (8 `v0.3.0` + 3 sisa `v0.2.5`) diarsipkan (`0` tersisa).
  - **`DOC-10` pasca-cleanup terverifikasi (3 Desember 2026, 04:39 WIB):** `Hyera Cleanup - Document Cache Daily` (`EFhKmU17gQbkANNd`) berjalan otomatis pada `2026-12-03 03:15:00 WIB` (eks. `1102`, `success`, 602 ms, `purged_pages: 0`, `purged_logs: 0`, selesai sebelum backup 03:45 WIB), dan `Extract PDF Document` tetap memiliki `0` eksekusi sukses tersimpan (`count=1`, hanya error `866`).

---

## [Tata kelola] — 2026-11-30 · Dokumentasi pasca-lock `v0.2.5` (tanpa tag)

- Mengesahkan [docs/versioning.md](docs/versioning.md) (revisi 30 November 2026) sebagai master roadmap resmi pasca-lock `v0.2.5`, mencakup arah **Core v0.3 Alana**, **App Track paralel (`app-v0.1`–`app-v0.5`)**, **Athena v0.7** (*conditional*; kini Angela, ADR-ROADMAP-004), serta **Brielle v1.7 / Blair v1.8** (Brielle kini Beverly, ADR-ROADMAP-004) (*conditional*).
- Menyelaraskan [README.md](README.md) dan menambahkan `CHANGELOG.md`.
- Memperketat [.gitignore](.gitignore) untuk mengabaikan `.mcp.json`, `docs/auth/`, dan `docs/Openrouter/` sambil tetap mengizinkan `.env.example` di masa depan.

---

## [v0.2.5] — 2026-11-30 · Alya — Production Reliability Gate & Alya Lock (`tag: v0.2.5`)

**Status:** `RELEASED` · `10/10` micro-goals ditutup (`ALYA-025-01` s.d. `ALYA-025-10`) · `0` blocker P0/P1.  
**Laporan gate:** [docs/alya/v0.2.5-regression-025-10.md](docs/alya/v0.2.5-regression-025-10.md).

### Added
- **Database State & Action Policy (PostgreSQL + RLS):**
  - [db/migrations/v0.2.5_001_state_tables.sql](db/migrations/v0.2.5_001_state_tables.sql): tabel `hyera_inbound_events` (dedup intake Telegram), `hyera_action_log` (idempotent write), dan `hyera_checkin_state` (binding balasan proaktif dengan `effective_session_key` berawalan `=`).
  - [db/migrations/v0.2.5_002_action_policy.sql](db/migrations/v0.2.5_002_action_policy.sql): tabel `hyera_pending_confirmations` (approval batch, single-use, kedaluwarsa 30 menit), perluasan `action_type` `'update_task'`, serta tabel `hyera_policy_vocabulary` untuk pembelajaran kosakata persetujuan/penolakan.
  - [db/migrations/v0.2.5_003_alert_log.sql](db/migrations/v0.2.5_003_alert_log.sql): tabel `hyera_alert_log` untuk pembatas frekuensi alert error (jendela 30 menit, fail-open).
- **Guarded Sub-Workflow Tools:**
  - `Hyera Tool - Log Cashflow` (idempoten, validasi input & akun baku).
  - `Hyera Tool - Create Task` (idempoten).
  - `Hyera Tool - Update Task Status` (guard status/reschedule/reopen + konfirmasi batch untuk 3+ task + pengaman task baru).
  - `Hyera Tool - Create Calendar Event` (validasi parameter, tanpa attendee pihak eksternal otomatis).
  - `Hyera Tool - List Tasks` (menggantikan `Get many tasks` yang terpotong batas default 20; mendukung seluruh halaman dan filter `completed_from`/`completed_to`).
  - `Hyera Tool - Cashflow Query` (kueri & agregasi deterministik oleh kode dengan status sumber).
- **Formatter, Error Handling & Operasional:**
  - HTML Telegram ter-escape dengan pemecahan pesan panjang (≤3.800 karakter) dan fallback ke teks biasa.
  - `Hyera Error Alert` v2: redaksi secret/UUID, correlation ID, pembatas frekuensi 30 menit, alert degraded, serta pemasangan `errorWorkflow` pada cluster Workspace, Finance, dan WoW Analytics.
  - Pembaruan [backup_db.sh](backup_db.sh) mencakup SQLite n8n, `pg_dump` Supabase (`hyera_chat_histories` + tabel state dengan key `=` byte-for-byte), enkripsi OpenSSL atas `.env` & `docker-compose.yml`, serta checksum `SHA256SUMS`.
  - [docs/aturan-pengembangan.md](docs/aturan-pengembangan.md) dan pembaruan [push_workflows.sh](push_workflows.sh) agar hanya men-stage `workflows/` serta melakukan `git pull --rebase` sebelum push.

### Changed
- **F1 (Routing Legacy):** `Domain Router` mengarahkan seluruh pesan ke domain `personal` (`isBapenda = false`); jalur agent legacy `Bapenda` tetap tersimpan tanpa dihapus dan tidak menerima pesan personal.
- **Email Policy:** `Send Email` diganti menjadi `Create Email Draft` (Gmail API diaktifkan dan terverifikasi read-only, F12 ditutup); email tidak pernah dikirim otomatis.
- **Data Failure Semantics:** WoW Analytics, Weekly Review, dan Check-in membedakan status sumber `ok`, `partial`, `empty_source`, dan `error`; aturan kontradiksi data di Supervisor mencegah klaim nol palsu maupun penghapusan otomatis (F11).
- **Model Consistency (F8):** Seluruh node LLM pada Personal Assistant, kedua Cluster, Check-in, Weekly Review, dan Morning Briefing membaca `$env.OPENAI_MODEL` (terverifikasi `gpt-6-luna`).
- **Hardening Infrastruktur (F5, F7):** Image pada [docker-compose.yml](docker-compose.yml) dipin ke `n8nio/n8n:2.48.7`, port editor diikat ke `127.0.0.1:5678:5678`, dan `N8N_SECURE_COOKIE=true` diaktifkan.

### Fixed
- **F15:** Perbaikan filter `List Tasks` untuk pertanyaan tugas selesai menggunakan tanggal penyelesaian (`completed_from`/`completed_to`), bukan tenggat.
- **F16:** `Get Active Tasks` pada `HYERA Morning Briefing` memakai `returnAll: true` dan perbaikan parameter `temperature` node LLM.
- **F17:** Penanganan parsing Markdown legacy Telegram dengan HTML ter-escape + fallback.
- **F18:** `Attach Reply Context` menahan `confirmation_id` dan mencantumkan daftar konfirmasi aktif apabila terdapat lebih dari satu konfirmasi aktif tanpa reply langsung.

### Deferred / Backlog ke v0.3+
- `F9` (kosmetik deskripsi Weekly Review), `F13` (P3 ditunda pemilik: kualitas salam/tanda tangan draft email), `F14` (P3: sisa penyebutan `"Get many tasks"` pada teks non-eksekusi).
- Tool edit/hapus transaksi dengan konfirmasi R2 serta perluasan kategori baku cashflow.

---

## [v0.2.4] — 2026-11-27 · Alya — Expanded Financial & Proactive Intelligence (`VERIFIED`)

**Status:** `VERIFIED` (`11/11` skenario acceptance dinyatakan valid oleh pemilik proyek; catatan implementasi di [docs/alya/alya.md](docs/alya/alya.md)).

### Added
- `Hyera Tool - WoW Analytics`: sub-workflow deterministik (tanpa LLM) untuk perbandingan pengeluaran/pemasukan dan kategori minggu berjalan/lalu dengan kontrak baseline nol berbentuk teks.
- `Hyera Weekly Review (v0.2.4 Alya)`: ringkasan mingguan otomatis Minggu 22:00 WIB (plus trigger manual) dengan kalkulasi mandiri, agenda minggu depan, status task, dan penyimpanan konteks ke Postgres memory.
- `Proactive Check-in`: jadwal 12:00, 17:00, 20:00, dan 22:30 WIB dengan aturan hari kerja/akhir pekan dan konfirmasi transaksi kemarin saat nol catatan.
- Kapabilitas reschedule dan reopen pada Google Tasks; standardisasi kamus kolom `Akun` untuk transaksi Expense dan Income (`Umum` bila tidak disebut).
- Alert error ke Telegram dengan nama workflow, node, ringkasan error, dan tautan eksekusi.

### Changed
- Penanganan input foto, lokasi, dan stiker dibalas sopan sebagai belum didukung (tidak lagi dialihkan salah ke jalur voice).
- `HYERA Evening Wrap-Up` dan `HYERA Task Nudge` dinonaktifkan sebagai arsip rollback setelah Check-in aktif.

---

## [v0.2.3] — Archived / Reserved

**Status:** `ARCHIVED / RESERVED` (keputusan pemilik proyek 25–27 November 2026).

- Eksperimen `Live Interactive MCP Query` untuk konteks kedinasan dihentikan setelah arah produk HYERA ditetapkan sepenuhnya sebagai asisten personal. Nomor `v0.2.3` dicadangkan dan tidak digunakan ulang.

---

## [v0.2.2] — 2026-11-25 · Alya — Modular Tool Clustering (`tag: v0.2.2`)

**Status:** `RELEASED` (`tag: v0.2.2`, commit `126d86e`).

### Changed
- Memecah tools dari agent tunggal menjadi arsitektur **Supervisor–Specialist** dengan dua sub-workflow cluster: `Hyera Cluster - Workspace & Notes` dan `Hyera Cluster - Finance & Market`.
- Menempatkan `Domain Router` deterministik setelah penyatuan input teks/transkripsi voice untuk isolasi konteks session (`v0.2.1`).

---

## [v0.2.0 – v0.2.1] — Alya — Persistent Memory & Domain Isolation (`VERIFIED / historical`)

- **v0.2.0:** Migrasi memori percakapan dari window buffer in-memory ke **PostgreSQL Chat Memory** (`hyera_chat_histories`, window 12 pesan) dengan awalan key efektif `=`.
- **v0.2.1:** Routing deterministik pasca-Whisper dan pemisahan namespace `sessionKey` per domain.

---

## [v0.1.0] — 2026-11-21 · Agnes — Personal Assistant Foundation (`tag: v0.1.0`)

**Status:** `HISTORICAL` (`tag: v0.1.0`, commit `f7a10bd`).

- Rilis produksi awal di `hyera.my.id` menggunakan Docker Compose dan tunnel permanen.
- Entrypoint chat & voice Telegram (transkripsi Whisper), whitelist `TELEGRAM_CHAT_ID`, Morning Briefing 07:30 WIB, serta integrasi awal Google Workspace (Calendar, Tasks, Gmail, Docs) dan Google Sheets Finance.
