# Finance Visualization Extension (V1–V4, V6)

> Status: `DIRILIS` 29 Desember 2026 (tag `app-v0.4.2`; V5 dan V7 tetap backlog) · semula `DISETUJUI` (20 Desember 2026). Owner menyetujui FV-D1–FV-D4 dan urutan kategori (pilihan A). Penyesuaian teknis A1–A6 diterima Desain App.

| Item | Nilai |
| :--- | :--- |
| Sumber | APP-DESIGN-COLLAB-009 (spesifikasi), 010 (validasi teknis supervisor), 011 (penerimaan A1–A6). Arsip lokal di `backups/app-design/` (di luar Git) |
| Arah visual | *Calm Financial Intelligence*, kelanjutan Aurora Hybrid / Pure Sanctuary, bukan arah kreatif baru |
| Rilis target | `app-v0.4.2` (hanya App; tanpa Gateway/Core/workflow) |
| Brief agen | [../agent-prompt-app-v0.4.2.md](../agent-prompt-app-v0.4.2.md) |
| Dokumen dasar | [finance-portfolio-extension.md](finance-portfolio-extension.md) §12–§14 (D1–D3, U1–U4, P1–P5), [home-finance-card.md](home-finance-card.md) §7 (H1'–H3') |

## 1. Keputusan owner

| ID | Keputusan |
| :--- | :--- |
| FV-D1 | Lingkup fase pertama: **V1, V2, V3, V4, V6**. V5 (dividen per emiten) ditunda. V7 (tren historis) fase kedua karena butuh proyeksi server baru |
| FV-D2 | Donat alokasi Saham vs Kripto, minimalis, **tanpa persen tertulis** hasil hitungan App |
| FV-D3 | Statis: tanpa animasi grafik, tanpa dependensi chart; widget Flutter/`CustomPaint` |
| FV-D4 | Dua mini-batang Masuk/Keluar di kartu Keuangan Home; mata Home tetap terpisah, data tetap dimuat saat mata diketuk |
| Urutan kategori | **Pilihan A (20 Des):** urutan kategori server (besar → kecil) diterima apa adanya, termasuk saat tersamar. Risiko peringkat tidak langsung sudah ada sejak `app-v0.4.0` dan dicatat di sini (FIN-QA-99) |

## 2. Aturan bersama

1. **Angka hanya dari server.** App tidak menjumlah, mengurangi, membulatkan, mengonversi, atau menulis persen hasil hitungan sendiri.
2. **Geometri boleh, angka tidak (A4).** String desimal diubah ke rasio 0..1 hanya di **satu helper teraudit** (misalnya `lib/features/finance/presentation/visual_scale.dart`). Keluarannya hanya dipakai untuk panjang batang, sudut donat, dan posisi titik nol. Tidak pernah masuk ke teks maupun label semantik. Pemindaian `no_leak` (`double`, `num.parse`, …) mengecualikan **hanya** berkas itu.
3. **Nilai tidak valid.**
   - `null`, rusak, atau tidak terbaca → tanpa batang (bukan nol).
   - Nol aktual → track kosong.
   - Domain nol atau ekstrem tidak boleh menghasilkan NaN, tak hingga, atau batang melewati track.
   - V1/V2/V3/V6 memakai input non-negatif. Nilai negatif di sana → tanpa batang.
   - V4 menerima persen bertanda: magnitudo menentukan panjang, tanda menentukan arah.
4. **Privasi.**
   - Saat tersamar, semua geometri memakai **bentuk tetap**: panjang placeholder sama, donat menjadi cincin netral utuh, batang divergen netral tanpa arah. Warna untung/rugi tidak dipakai.
   - Tidak ada frame animasi dari proporsi asli ke placeholder.
   - Re-mask saat ke latar belakang atau logout tetap seperti sekarang.
   - Screenshot diizinkan. Tanpa `FLAG_SECURE`.
5. **Aksesibilitas.**
   - Grafik bukan satu-satunya pembawa informasi. Nilai server tetap ada sebagai teks/semantik.
   - Grafik yang hanya menggandakan teks dikeluarkan dari pohon semantik.
   - Saat tersamar, TalkBack membaca "<label>, nilai disembunyikan".
6. **Warna.**
   - Hijau (`success`) dan merah (`error`) hanya untuk untung/rugi saat terlihat (U2).
   - Kategori memakai `primary` dan token baru **`chartSecondary`** (A3). Kandidat Dusty Orchid: terang `#A05C87`, gelap `#E5B4CF`. Nilai final ditentukan App Agent dengan test kontras: ≥ 3:1 terhadap permukaan kartu dan track di kedua tema, dan harus cukup berbeda dari `error`. Bila tidak ada yang lolos, gunakan `info`.
   - Track: `surfaceElevated` atau `border`.
7. **Tanpa request tambahan.** Visual memakai data yang sudah dimuat (summary, portfolio). Batas 2 baca bersamaan dan ulangan saat sibuk (F-APP-32) tidak berubah.
8. **Responsif.**
   - 360/411 dp, teks 200%, terang/gelap, Kurangi efek.
   - Tanpa scroll horizontal untuk grafik.
   - Nominal tidak terpecah di tengah angka (pola `app-v0.4.1`).

## 3. Visual

### V1 — Pemasukan vs pengeluaran (S08, kartu Ringkasan)

- Susunan: selisih sebagai headline, lalu baris Pemasukan + batang, lalu baris Pengeluaran + batang.
- Batang 10–12 dp, skala bersama (domain = nilai terbesar dari dua nilai yang valid).
- Pemasukan memakai `primary`, pengeluaran memakai `chartSecondary`.
- Bila salah satu nilai tidak valid, **jangan** gambar perbandingan. Tampilkan teks saja.

### V2 — Per kategori (S08)

- **A1:** data `by_category[] = { name, income, expense }`. Tidak ada field jenis. Urutan server: (income + expense) terbesar lebih dulu, lalu nama. **App tidak menyortir ulang.**
- Batang 6–8 dp memakai `expense`. Domain = `expense` valid terbesar. Karena urutan server tidak murni berdasarkan pengeluaran, panjang batang **tidak selalu menurun**, dan ini disengaja.
- Kategori yang hanya punya pemasukan (`expense` = 0) tanpa batang pengeluaran. Nilai pemasukan tetap tampil seperti sekarang.

### V3 — Donat alokasi (S08b, halaman Total)

- **A2, syarat donat:**
  - status amplop `ok`;
  - `coverage.valued == coverage.total`;
  - `overview.stocks.value_now` dan `overview.crypto.value_now` keduanya valid.
- Kondisi lain (partial, coverage belum lengkap, salah satu null) → **fallback teks**: legenda Saham/Kripto dengan nilai server, tanpa donat.
- Konsistensi total: dalam kondisi syarat terpenuhi, Core mengambil nilai kelompok dan total dari baris ringkasan sheet yang sama, sehingga cakupannya konsisten (klarifikasi 011 §3). App tetap **tidak** menjumlah kelompok dan tidak membuat segmen penyeimbang.
- Di tengah atau di dekat donat tampil `total.value_now` dari server.
- Ukuran: diameter 160–192 dp, cincin 16–22 dp. Bila nominal tidak muat, letakkan di atas atau bawah donat.
- Nilai nol:
  - kedua kelompok nol → cincin kosong;
  - satu kelompok nol → satu segmen.
- Tersamar → cincin netral utuh, legenda `Rp ••••`.

### V4 — Batang hasil (S08b, halaman Saham dan Kripto)

- Batang divergen 8–12 dp dengan titik nol di tengah: positif ke kanan, negatif ke kiri.
- Domain simetris = |persen| valid terbesar **dalam halaman itu**. Saham dan Kripto punya skala masing-masing (A6).
- Tanpa label batas angka. Copy sekali per halaman: **"Panjang batang memakai skala yang sama dalam halaman ini."**
- `pnlPct` null → "Hasil belum tersedia", tanpa batang. Harga tidak ada → tetap "Harga belum ada" seperti sekarang.
- Tanda +/−, label Untung/Rugi, dan warna hanya saat terlihat. Saat tersamar: "Belum terealisasi", persen `••%`, batang netral tetap.

### V6 — Mini-batang di kartu Keuangan Home

- **A5, kartu setengah lebar (≥ 360 dp):**
  - Header + mata, selisih, lalu label **"Masuk"** dan **"Keluar"** masing-masing dengan mini-batang 5–7 dp, **tanpa nominal**.
  - TalkBack tetap membacakan nominal server saat terlihat.
- Tata letak satu kolom, teks besar, dan Mode contoh: nominal boleh ditampilkan bila muat, tanpa overflow.
- Tanpa baris "Lihat keuangan". Seluruh kartu tetap bisa diketuk ke Finance, dan ketuk mata **tidak** memicu navigasi.
- Data dari `summary` yang sudah dimuat saat mata diketuk (H1'). Tanpa request tambahan. Respons terlambat setelah re-mask tidak membuka angka.

## 4. Keadaan

| Keadaan | Tampilan |
| :--- | :--- |
| Memuat | Skeleton netral ukuran tetap |
| OK | Geometri dari nilai server |
| Tersamar | Geometri netral tetap |
| Kosong | Empty state yang ada |
| Nol aktual | Track kosong / cincin kosong |
| Null / tidak valid | "Belum tersedia" / "Hasil belum tersedia", tanpa batang |
| Partial | Data valid dipertahankan + catatan. Donat → fallback teks |
| Gagal / muat ulang | Pola yang ada (pertahankan data, galat per bagian) |

## 5. QA

FIN-QA-51 – FIN-QA-100 sesuai COLLAB-009 §19 dan COLLAB-011 §9, dengan FIN-QA-57 dibaca "partial → fallback teks". Yang paling penting dibuktikan dengan test:

- 52/93: angka hanya dari server, rasio tidak masuk teks atau semantik.
- 54: urutan kategori mengikuti server.
- 58/63/95: null tidak digambar sebagai nol.
- 64–67/86: tersamar tanpa proporsi, arah, atau frame bocor.
- 69/83: tanpa request tambahan, respons terlambat diabaikan.
- 84: semua nol tanpa NaN.
- 91/92: kontras `chartSecondary`.
- 94: persen negatif ke kiri.
- 97: skala per halaman.
- 100: ketuk mata tidak menavigasi.

## 6. Di luar lingkup

- V5 (dividen) dan V7 (tren historis).
- Persen alokasi tertulis dan coverage per kelompok (VD-B36).
- Antarmuka trading, grafik harga, prediksi, rekomendasi.
- Ubah/hapus dari Finance, dependensi chart, perubahan navigasi atau persona, dan perubahan Core/Gateway.
