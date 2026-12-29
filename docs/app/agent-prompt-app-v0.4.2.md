# Prompt Eksekusi — HYERA App `app-v0.4.2`: Visualisasi Finance (untuk agen App)

> Status brief: DIRILIS (dirilis sebagai `app-v0.4.2`, 29 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen App. Persetujuan owner untuk langkah di bagian **Wewenang** sudah termuat di sini. Di luar itu, tetap tanyakan dulu.

> **Status per 20 Desember 2026:** `app-v0.4.1` (kartu Keuangan di Home, F-APP-31, F-APP-32) dirilis, dengan tag → `39e4ad0`. Rilis ini **hanya App**: tidak mengubah Gateway, Core, atau workflow, dan aman dikerjakan selama observasi Astrid (21–27 Des).

## Cara menjalankan

Buka sesi Claude Code baru dengan worktree sendiri dari `main` terbaru (minimal commit yang memuat brief ini), branch `feat/app-v0.4.2`.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-v0.4.2.md beserta sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| 2 (inti) | `Kerjakan app-v0.4.2 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

Bila supervisor mengirim ASSIGNMENT lewat protokol CNO ([panduan pilot](../proses/panduan-pilot-supervisor.md)), ikuti ASSIGNMENT itu dan kirim CHECKPOINT di setiap STOP.

---

## 1. Sumber kebenaran

1. **Desain (mengikat):** [design/finance-visualization-extension.md](design/finance-visualization-extension.md), terutama §2 aturan bersama dan §3 V1–V4, V6.
2. **Finance yang sudah ada:** [design/finance-portfolio-extension.md](design/finance-portfolio-extension.md) §12–§14, [design/home-finance-card.md](design/home-finance-card.md) §7, dan kode `lib/features/finance/**` serta `lib/features/home/**` (termasuk `home_finance_card.dart`, `finance_privacy.dart`, `home_finance_privacy.dart`, `decimal_format.dart`, `ProfitLossText`/`PrivateText`).
3. **Kontrak:** [api-v1.md](api-v1.md) (`finance/summary`, `finance/portfolio`) dan fixture `services/gateway/tests/fixtures/v1_finance_*.json`. Fakta penting:
   - `by_category[] = {name, income, expense}`, tanpa field jenis. Urutannya dari server.
   - `stocks[].pnl_pct` dan `crypto[].pnl_pct` berupa string.
   - Coverage hanya ada untuk total.
4. **Token:** `lib/core/theme/app_tokens.dart`.

## 2. Scope

| # | Bagian | Catatan |
| :--- | :--- | :--- |
| FV-01 | Fondasi: helper geometri teraudit (string desimal → rasio 0..1), batang horizontal + track + placeholder tersamar, token `chartSecondary` (terang/gelap) + test kontras. Lalu **V1** (kartu Ringkasan S08) dan **V2** (Per kategori, `expense`, urutan server) | A1, A3, A4 |
| FV-02 | **V3** donat Saham/Kripto di halaman Total S08b. Syarat ketat (A2), fallback teks, nol, cincin netral saat tersamar | `CustomPaint`, tanpa animasi |
| FV-03 | **V4** batang divergen di halaman Saham dan Kripto: skala simetris per halaman, copy satu kali per halaman, null → "Hasil belum tersedia" | A6 |
| FV-04 | **V6** mini-batang Masuk/Keluar di kartu Keuangan Home. Setengah lebar tanpa nominal. Satu kolom / teks besar / Mode contoh dengan nominal bila muat. Ketuk mata tidak menavigasi | A5, tanpa request tambahan |
| FV-05 | QA/regresi: golden terang/gelap, 360/411 dp, teks 200%. Test FIN-QA terkait (lihat desain §5). Regresi S08, S08b (pager 5 halaman, bilah bawah), Home, F-APP-32 | |

**Di luar scope:** V5, V7, persen alokasi tertulis, perubahan urutan kategori (owner memilih A: urutan server diterima apa adanya), endpoint/field baru, dependensi chart, animasi grafik, perubahan navigasi.

## 3. Aturan keras

- **App tidak menghitung angka finansial.** Semua teks nominal dan persen berasal dari string server dan formatter yang ada.
- **Konversi numerik hanya di satu helper geometri** (misalnya `visual_scale.dart`). Keluarannya hanya rasio untuk menggambar. Ada test bahwa hasilnya tidak dipakai widget teks atau label semantik. Perluas pemindaian `no_leak` (Finance + Home) dengan **satu** pengecualian, yaitu berkas helper itu.
- **Nilai tidak valid:**
  - `null`, rusak, atau tidak terbaca → tanpa geometri, tidak pernah 0.
  - Nol aktual → track kosong.
  - Domain nol atau ekstrem tidak boleh menghasilkan NaN, tak hingga, atau overflow.
  - V1/V2/V3/V6: nilai negatif → tanpa batang.
  - V4: persen bertanda valid.
- **Privasi:**
  - Saat tersamar, geometri berbentuk tetap, tanpa warna untung/rugi, tanpa arah, dan tanpa frame transisi dari proporsi asli.
  - TalkBack membaca "<label>, nilai disembunyikan".
  - Mata Home dan mata Finance tetap terpisah.
  - Tidak ada data di disk. Tanpa `FLAG_SECURE`.
- **Tanpa request tambahan dan tanpa dependensi baru.** Tanpa `AnimationController` untuk grafik.
- Semua test lama (1100) tetap lulus tanpa dilemahkan. Golden lama hanya boleh berubah di layar yang memang mendapat visual, dan perubahannya dilaporkan.
- Jangan membuka atau membaca `key.properties`, keystore, atau `.env.device`. APK uji dan rilis dibuat dengan alur yang sudah tercatat: `--release --target-platform android-arm64 --dart-define-from-file=.env.device` (salin sementara tanpa dibaca, lalu hapus). **APK universal ±72 MB = salah build.**

## 4. Uji HP owner (Fase 3)

1. Finance (Bulan ini), mata terbuka: batang Pemasukan/Pengeluaran sesuai angka, warna ungu dan rose, bukan hijau/merah.
2. Per kategori: batang pengeluaran tampil, urutan sama seperti sebelumnya, kategori yang hanya punya pemasukan tanpa batang.
3. Mata ditutup: semua batang menjadi netral dengan panjang sama, tanpa kilasan proporsi.
4. Detail Portofolio → Total: donat Saham/Kripto (atau teks bila ada posisi belum ternilai). Saat tersamar menjadi cincin abu utuh.
5. Halaman Saham dan Kripto: batang ke kanan untuk untung dan ke kiri untuk rugi, copy skala tampil sekali.
6. Home: ketuk mata, mini-batang Masuk/Keluar tampil. Pindah tab lalu kembali: tersamar.
7. Tema gelap dan teks besar (Pengaturan HP): tidak ada yang terpotong.
8. Log gateway (supervisor): tidak ada request baru dibanding `app-v0.4.1` dan tidak ada `busy`.

## 5. Wewenang

- Branch `feat/app-v0.4.2`. Versi `0.4.2+15` (serta `AppConfig.appVersion`) di fase penutupan.
- Boleh mengubah `apps/hyera_app/lib/**`, `apps/hyera_app/test/**`, golden, copy, dan **satu pasang token baru** `chartSecondary` di `app_tokens.dart` (serta `docs/app/design/design-tokens.json` bila token tercatat di sana).
- Boleh menulis progres di `docs/app/app-v0.4-progress.md` (bagian `app-v0.4.2`) dan commit lokal dengan stage eksplisit.
- **Tidak termasuk (wajib tanya):** perubahan kontrak/gateway/n8n, dependensi, push/merge/tag, `FLAG_SECURE`, token lain selain `chartSecondary`.

## 6. Fase

- **Fase 0 (STOP):**
  - baseline (`flutter analyze`, jumlah test);
  - letak helper geometri dan bentuk API-nya;
  - cara memasang pengecualian `no_leak` satu berkas;
  - kandidat nilai `chartSecondary` + hasil hitung kontras;
  - komponen yang dipakai ulang vs baru;
  - dampak ke golden lama;
  - rencana test (desain §5).
- **Fase 1:** FV-01 (fondasi + V1 + V2) → test unit helper (null, rusak, nol, negatif, ekstrem, domain nol) + widget + golden.
- **Fase 2:** FV-02 + FV-03 + FV-04 → test + golden. Screenshot font asli (Roboto dari SDK lewat `FontLoader`, patch tema sementara tidak di-commit) di `build/shots/viz-v042/`: S08 terlihat/tersamar, Total donat/fallback/tersamar, Saham, Home terlihat/tersamar; 360 & 411 dp; terang & gelap.
- **Fase 3 (STOP):** APK uji untuk §4 (+ sha256, apksigner).
- **Fase 4:** versi `0.4.2+15`, CHANGELOG (belum di-tag), progres, APK rilis + sha256. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- Kontras `chartSecondary` tidak bisa ≥ 3:1 sekaligus berbeda dari `error` di kedua tema → laporkan opsi (fallback `info`).
- Visual butuh angka yang tidak dikirim server (misalnya persen alokasi). Laporkan, jangan menghitung.
- Pager S08b, kartu Home, atau perilaku privasi harus diubah di luar yang tertulis.
- Butuh dependensi atau perubahan kontrak.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`flutter analyze`, jumlah test, golden, path screenshot, sha256 APK), keputusan teknis, dan satu pertanyaan bila butuh keputusan.
