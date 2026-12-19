# Perluasan Finance: Portofolio (S08 revisi + S08b)

| Atribut | Keterangan |
| :--- | :--- |
| Sumber | `APP-DESIGN-COLLAB-002` (ChatGPT Desain App, 19 Des 2026), menjawab `APP-DESIGN-COLLAB-001` |
| Baseline | `app-design-v2.0` Aurora Hybrid / Pure Sanctuary (arah visual "Calm Financial Intelligence", turunan, bukan tema baru) |
| Status | Desain disetujui owner (D1–D3). Validasi teknis supervisor: [§17](#17-validasi-teknis-supervisor) |
| Menggantikan | Butir "Portofolio" di [screen-specifications.md S08](screen-specifications.md#s08-finance); keputusan VD-B34 (owner 19 Des: tangkapan layar **diizinkan**, tanpa `FLAG_SECURE`) |

Semua contoh di dokumen ini sintetis (ticker `DEMO-*`).

## 1. Keputusan owner

| ID | Keputusan | Isi |
| :--- | :--- | :--- |
| D1 | Penyamaran diperluas | Selain nominal, yang ikut disamarkan: persen untung/rugi, lot, koin, harga rata-rata, harga pasar, kurs di kelompok finansial, nominal dan kuantitas dividen, jumlah penjualan, dan semua nilai finansial lain |
| D2 | Cegah bocor tak langsung | Saat tersamar: tanpa tanda +/−, tanpa label Untung/Rugi sebagai status, warna netral, batang tanpa proporsi asli, label aksesibilitas tanpa angka, tanpa salin nilai asli |
| D3 | Reset otomatis | Kembali tersembunyi saat App kembali dari background, pada sesi baru, dan setelah logout. Pindah S08 ↔ S08b dan ganti tab tidak mereset |
| VD-B34 | Tangkapan layar | **Diizinkan** (owner 19 Des). Tidak memakai `FLAG_SECURE` |

## 2. S08 Finance (revisi)

Urutan tetap: header → kontrol privasi → ringkasan (pemasukan, pengeluaran, selisih) → per kategori → **Portofolio** → transaksi → Catat lewat Chat.

**Kartu Portofolio** (satu grup kartu, satu target navigasi ke S08b, tanpa kontrol bersarang): judul "Portofolio" + "Lihat detail ›"; headline total nilai sekarang; belum terealisasi; dua sub-kartu nilai saham dan nilai kripto; "Harga terakhir diperbarui: …". Modal aktif, dividen, terealisasi, dan total hasil ada di S08b.

**Aturan tampil:** data ada → kartu; kosong yang dikonfirmasi server → empty state; server tidak menyediakan → bagian tidak tampil (tanpa simulasi); `partial` → bagian valid + keterangan; `error` → keadaan gagal di bagian itu; harga tidak ada → tidak pernah nol.

**Material:** token Aurora yang ada, permukaan solid/tonal untuk angka, frosted maks satu grup per layar, dukung "Kurangi efek", tanpa animasi yang mengganggu keterbacaan.

## 3. S08b Detail Portofolio

Layar anak Finance (bukan tujuan nav). Kembali mempertahankan status privasi dan, bila bisa, posisi gulir S08.

- **Header:** Back, judul "Portofolio", kontrol privasi (komponen sama dengan S08), label "Mode contoh" hanya untuk data sintetis.
- **Ringkasan:** nilai sekarang (headline); modal aktif, belum terealisasi, terealisasi, dividen, total hasil (disorot); metadata kurs USD/IDR dan waktu harga. Semua dari server; App tidak menafsirkan definisi.
- **Tab:** Saham | Kripto | Dividen | Terealisasi. Segmented control yang ada; dapat digulir pada layar sempit atau teks 200%; label tidak terpotong. Ganti tab tidak mengubah privasi.
- **Saham:** ringkasan khusus saham bila server memberi (progressive disclosure bila padat). Baris posisi: ticker, sisa lot, nilai sekarang, rata-rata beli, harga sekarang, untung/rugi IDR dan %. Tanpa tombol beli/jual/ubah/hapus.
- **Kripto:** ringkasan bila ada. Baris: ticker, sisa koin (sampai 8 desimal, presisi tidak dikurangi App), rata-rata dan harga sekarang (USD), nilai IDR, untung/rugi %. Harga pasar tidak ada → posisi tetap tampil: "Harga belum ada." + "Nilai dan hasil posisi belum tersedia."; field valid lain tetap tampil; tidak pernah Rp 0 / 0%.
- **Dividen:** total dari server, total per ticker dari server, daftar (tanggal, ticker, lot, per lembar, total). App tidak menjumlah sendiri.
- **Terealisasi:** total dari server + daftar penjualan (tanggal, ticker, jumlah, untung/rugi). Bukan pintu transaksi.
- **CTA tunggal:** "Bahas di Chat" (pola S08a): tidak mengirim instruksi transaksi otomatis, tidak menulis data, tidak melewati konfirmasi.

## 4. Format penyamaran

IDR `Rp ••••` · USD `USD ••••` · persen `••%` · lot `•••• lot` · koin `•••• koin` · kuantitas lain `••••` · kurs `Rp ••••` · untung/rugi: label netral + nilai tersamar. Panjang placeholder tetap. Ticker dan tanggal tetap terlihat (penyamaran ticker: kandidat iterasi berikutnya).

Label generik "Belum terealisasi"/"Terealisasi" boleh tampil saat tersamar. TalkBack saat tersamar: nama metrik + "Nilai disembunyikan".

| Kejadian | Status privasi |
| :--- | :--- |
| Sesi baru | Tersembunyi |
| Tampilkan angka / Sembunyikan angka | Terlihat / Tersembunyi |
| S08 ↔ S08b, ganti tab | Dipertahankan |
| App kembali dari background | Tersembunyi, **sebelum** nilai asli sempat tampil |
| Logout, login kembali | Tersembunyi |

Penyamaran adalah perlindungan tampilan, bukan pengganti autentikasi atau keamanan backend.

## 5. Untung/rugi (saat terlihat)

Positif "Untung +Rp … / +…%"; negatif "Rugi −Rp … / −…%"; nol aktual "Tidak ada untung/rugi"; tidak tersedia "Belum tersedia" (nol ≠ tidak tersedia). Untung boleh nada success lembut dari token yang ada; rugi teks netral/muted. Hindari kartu merah, ikon peringatan per posisi, animasi darurat, penilaian emosional, makna hanya lewat warna. Semua posisi rugi tetap tenang.

## 6. Keadaan data

Loading (skeleton netral) · OK · Empty (dikonfirmasi server) · Partial (data valid tetap tampil + "Sebagian data belum tersedia. Data yang tersedia tetap ditampilkan."; total hanya bila server memberi; App tidak menjumlah dari posisi yang termuat) · Error ("Portofolio belum dapat dimuat" + "Coba lagi"; tidak diganti data contoh, nol, atau empty palsu) · Harga belum ada · Nilai belum tersedia · Harga basi ("Harga belum diperbarui" + waktu; ambang dari backend) · Kesegaran tidak diketahui (tampil waktu tanpa klaim realtime) · Tersamar · Contoh.

## 7. Komponen

Pakai ulang: header, privacy toggle, kartu ringkasan finance, section header, segmented control, baris transaksi baca-saja, skeleton, empty/error, notice partial, CTA Chat, warna semantik dan permukaan yang ada. Tambahan konseptual (bukan nama class wajib): PortfolioSummaryCard, PortfolioOverview, InvestmentPositionRow, ProfitLossValue (sadar privasi), MarketPriceMetadata, MissingPriceNotice, DividendEntryRow, RealizedResultRow. Jangan menduplikasi widget yang sudah ada.

## 8. Microcopy ID

Portofolio · Detail portofolio · Ringkasan portofolio · Modal aktif · Nilai sekarang · Belum terealisasi · Terealisasi · Total hasil · Dividen · Rata-rata beli · Harga sekarang · Sisa lot · Sisa koin · Kurs USD/IDR · Harga terakhir diperbarui · Harga belum ada · Nilai belum tersedia · Sebagian data belum tersedia · Data yang tersedia tetap ditampilkan. · Portofolio belum dapat dimuat · Coba lagi · Belum ada data portofolio · Belum ada posisi saham · Belum ada posisi kripto · Belum ada catatan dividen · Belum ada hasil terealisasi · Harga belum diperbarui · Nilai disembunyikan · Tampilkan angka · Sembunyikan angka · Lihat detail · Bahas di Chat · Untung · Rugi · Tidak ada untung/rugi · Mode contoh · Data fiktif untuk demonstrasi.

## 9. Mode contoh (fixture sintetis, status `partial`)

Ringkasan (saham / kripto / total): modal aktif terukur 9.000.000 / 3.000.000 / 12.000.000; nilai sekarang terukur 8.400.000 / 3.400.000 / 11.800.000; belum terealisasi −600.000 / +400.000 / −200.000; terealisasi +300.000 / 0 / +300.000; dividen 100.000 / 0 / 100.000; total hasil terukur −200.000 / +400.000 / +200.000. Kurs 16.000/USD.

Saham: DEMO-A 40 lot, rata-rata 2.000, harga 1.900, nilai 7.600.000, −400.000 (−5,00%); DEMO-B 10 lot, 1.000, 800, 800.000, −200.000 (−20,00%). Kripto: DEMO-C 0,05000000 koin, USD 3.750 → 4.250, Rp 3.400.000, +13,33%; DEMO-D 0,12500000 koin tanpa harga (fixture missing price, tidak masuk ringkasan terukur). Dividen: 10 Des DEMO-A 40 lot × 25 = 100.000. Terealisasi: 8 Des DEMO-E 5 lot +300.000.

Aturan: fixture disiapkan, tidak dihitung saat runtime, berlabel, terpisah dari produksi, **bukan** fallback saat produksi gagal. Fixture uji tambahan: semua negatif, semua positif, nol, kosong, harga basi, harga tidak ada, partial tanpa agregat, error, nominal besar, 8 desimal.

## 10. Visual QA (FIN-QA-01..33)

01 ringkasan S08 terbaca · 02 navigasi S08b · 03 empat tab · 04 semua nilai tersamar bawaan · 05 persen tersamar · 06 lot/koin tersamar · 07 harga/kurs tersamar · 08 tanpa bocor warna/tanda/proporsi · 09 privasi S08 = S08b · 10 ganti tab mempertahankan · 11 resume dari background tersembunyi sebelum nilai tampil · 12 logout/sesi baru tersembunyi · 13 TalkBack tidak membaca nilai saat tersamar · 14 semua rugi tetap tenang · 15 makna tanpa warna · 16 nol ≠ tidak tersedia · 17 harga kripto hilang tanpa nol palsu · 18 partial mempertahankan data valid · 19 agregat partial tidak diklaim lengkap · 20 error tanpa fixture/empty palsu · 21 kosong sesuai keadaan · 22 harga basi terlihat · 23 tanpa klaim realtime · 24 presisi 8 desimal · 25 nominal besar tanpa overflow · 26 teks 200% · 27 Dark Mode · 28 Kurangi efek · 29 tanpa aksi jual/beli/ubah/hapus · 30 handoff Chat sesuai policy · 31 fixture terisolasi · 32 tanpa kalkulasi di App · 33 regresi S08/S08a.

## 11. Di luar cakupan

Desain ulang Aurora, perubahan arah kreatif, antarmuka trading, tombol beli/jual, ubah/hapus jurnal dari Finance, grafik harga atau portofolio historis, kalkulasi di App, prediksi pasar, rekomendasi beli/jual, ikon atau aset persona baru sebagai dependensi, perubahan skema/Core/Gateway tanpa koordinasi teknis.

## 17. Validasi teknis supervisor

Dijawab di rancangan kontrak [gateway-v0.4-design.md](../gateway-v0.4-design.md) dan dikirim balik sebagai `APP-DESIGN-COLLAB-003`.
