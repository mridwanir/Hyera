# Prompt Eksekusi — HYERA App `app-v0.4.1`: Kartu Keuangan di Home + F-APP-31 (untuk agen App)

> Status brief: DIRILIS (dirilis sebagai `app-v0.4.1`, tag → `39e4ad0`, 20 Desember 2026)

> Status brief semula: `SIAP` (20 Desember 2026, ditulis supervisor)

> Dokumen ini adalah **brief** yang dibaca agen App. Persetujuan owner untuk langkah di bagian **Wewenang** sudah termuat di sini. Di luar itu, tetap tanyakan dulu.

> **Status per 20 Desember 2026:** `app-v0.4.0` (Finance baca-saja) dirilis, dengan tag → `9fc896b`. `gateway-v0.4.0` live. Rilis ini **hanya App**: tidak mengubah Gateway, Core, atau workflow, dan aman dikerjakan selama observasi Astrid (21–27 Des).

## Cara menjalankan

Buka sesi Claude Code baru dengan worktree sendiri dari `main` terbaru (minimal `80af84c`), branch `feat/app-v0.4.1`.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-v0.4.1.md beserta sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| 2 (inti) | `Kerjakan app-v0.4.1 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

Bila supervisor mengirim ASSIGNMENT lewat protokol CNO ([panduan pilot](../proses/panduan-pilot-supervisor.md)), ikuti ASSIGNMENT itu dan kirim CHECKPOINT di setiap STOP.

---

## 1. Sumber kebenaran

1. **Desain (mengikat):** [design/home-finance-card.md](design/home-finance-card.md). **§7 (revisi COLLAB-027, disetujui owner H1'–H3') menang** bila bertentangan dengan §2–§4.
2. **Finance yang sudah ada:** [design/finance-portfolio-extension.md](design/finance-portfolio-extension.md) §12–§14 (D1–D3, U1–U4, P1–P5) dan kode `lib/features/finance/**` (repository, controller, `finance_privacy.dart`, `decimal_format.dart`).
3. **Kontrak:** [api-v1.md](api-v1.md) untuk `GET /api/v1/finance/summary` dan `/portfolio`, beserta fixture gateway `services/gateway/tests/fixtures/v1_finance_*.json`.
4. **Home:** [design/screen-specifications.md](design/screen-specifications.md) S03 (kartu ringkas "Keuangan" yang saat ini `SoonCard` di `lib/features/home/presentation/aurora_home_screen.dart`).
5. **F-APP-31:** [findings.md](../findings.md) dan S07 di screen-specifications. Teks keputusan supervisor: Finance "Pemasukan, pengeluaran, dan portofolio.", Pengaturan "Akun, perangkat, dan tampilan." (`lib/features/overview/presentation/more_screen.dart`).

## 2. Scope

| # | Bagian | Catatan |
| :--- | :--- | :--- |
| K1 | **Kartu Keuangan di Home** menggantikan `SoonCard` Finance. Isinya judul "Keuangan" + ikon mata. "Selisih bulan ini" dan "Portofolio" tampil sebagai `Rp ••••`. Ketuk kartu membuka Finance (Bulan ini) | Tata letak setengah lebar atau satu kolom tetap seperti sekarang (lebar < 360 atau teks besar) |
| K2 | **Muat saat ditampilkan (H1').** Saat Home tampil **tidak ada request**. Ketuk mata baru memuat `summary?period=this_month` dan `portfolio` **secara paralel dan independen**, masing-masing dengan keadaan sendiri (memuat, ok, kosong, parsial, gagal). Bila cache memori masih valid, cache dipakai | Single-flight per query. Repository dan cache memori **dipakai bersama S08** (TTL dihitung dari waktu ambil asli). Membuka Finance setelah itu tidak memicu request ganda |
| K3 | **Mata Home per layar (H2').** Status mata Home terpisah dari Finance/Detail. Angka Home kembali tersamar saat owner keluar dari Home (pindah tab/rute), App ke background, sesi baru, atau logout | Finance ↔ Detail tetap berbagi status seperti `app-v0.4.0`. Membuka Finance dari Home **tidak** membawa status "terlihat" |
| K4 | **Isi saat terlihat (H3').** Selisih bulan ini (dari server) dan nilai portofolio (headline server). Tanda +/− dan hijau/merah **hanya** saat terlihat (U2) | `null` ditampilkan "Belum tersedia", bukan `Rp 0`. Status `partial` ditandai ikon info kecil. Coverage tidak ditampilkan di Home |
| K5 | **Keadaan:** gagal/503/504 → "Belum bisa dimuat" + ketuk untuk mencoba lagi (Home tidak diblokir, tanpa logout). `capabilities.finance_read=false` → kartu tetap `SoonCard`. Mode contoh → angka fiktif seperti S08 Mode contoh. Respons yang datang setelah logout/ganti sesi **diabaikan** | `401` tetap memakai alur logout yang ada |
| K6 | **F-APP-31:** More menampilkan subjudul tetap untuk modul live. Finance "Pemasukan, pengeluaran, dan portofolio." bila `finance_read` aktif. Pengaturan "Akun, perangkat, dan tampilan." Modul lain tetap "Segera hadir" | Mode contoh tetap memakai teks contoh |

**Di luar scope:** endpoint baru (`finance/glance` masuk backlog Gateway/Core), muat otomatis saat Home dibuka, pengaturan "muat otomatis", notifikasi/FCM, kartu Planner (tetap "Segera hadir"), perubahan S08/S08b selain berbagi repository.

## 3. Aturan keras

- **App tidak menghitung angka.** Selisih dan nilai portofolio diambil apa adanya dari server, tanpa penjumlahan, pembulatan, atau konversi. Gunakan formatter desimal yang sudah ada, tanpa `double`.
- **Tidak ada data Finance di disk.** Data hanya ada di memori. Tanpa polling.
- **Log dan diagnostik tanpa angka.** Perluas test `no_leak` agar mencakup Home.
- **Penyamaran:** saat tersamar, tidak ada tanda, warna, skeleton yang mengungkap panjang angka, atau semantik nilai. TalkBack membaca "Nilai disembunyikan".
- **Tangkapan layar tetap diizinkan.** Tanpa `FLAG_SECURE`.
- Semua test lama (1039) tetap lulus tanpa dilemahkan.
- Jangan membuka atau membaca `key.properties`, keystore, atau `.env.device`. APK uji dibuat dengan alur yang sama seperti `app-v0.4.0` (salin sementara tanpa dibaca, lalu hapus).

## 4. Uji HP owner (Fase 3)

1. Buka Home. Kartu Keuangan tampil `Rp ••••` dan **tidak ada request Finance** (supervisor mencocokkan log gateway: tidak ada `op` Finance saat Home dibuka).
2. Ketuk mata. Selisih dan portofolio tampil, tanda/warna sesuai.
3. Pindah ke tab lain lalu kembali ke Home. Angka tersamar lagi.
4. Ketuk mata di Home, lalu ketuk kartu ke Finance. Finance **tersamar** (status tidak terbawa), dan tidak ada request ganda dalam 5 menit.
5. Tombol Home HP lalu buka App lagi. Tersamar.
6. Mode pesawat lalu ketuk mata. Muncul keadaan gagal + coba lagi, tanpa logout.
7. More: subjudul Finance dan Pengaturan sesuai K6.
8. TalkBack: ikon mata Home dan nilai tersamar dibaca dengan benar.

## 5. Wewenang

- Branch `feat/app-v0.4.1`. Versi `0.4.1+14` (serta `AppConfig.appVersion`) di fase penutupan.
- Boleh mengubah `apps/hyera_app/lib/**`, `apps/hyera_app/test/**`, golden, dan copy.
- **Tanpa dependensi baru.**
- Boleh menulis progres di `docs/app/app-v0.4-progress.md` (bagian `app-v0.4.1`) dan commit lokal dengan stage eksplisit.
- **Tidak termasuk (wajib tanya):** perubahan kontrak/gateway/n8n, dependensi, push/merge/tag, `FLAG_SECURE`.

## 6. Fase

- **Fase 0 (STOP):**
  - baseline (`flutter analyze`, jumlah test);
  - cara memisahkan status mata Home dari `finance_privacy.dart` tanpa mengubah perilaku S08/S08b;
  - cara berbagi repository/cache dan single-flight;
  - pemicu "keluar dari Home" pada navigasi shell (go_router/tab);
  - rencana test, golden, dan screenshot.
- **Fase 1:** K2 + K3 (logika: muat saat ditampilkan, mata per layar, abaikan respons basi) → test unit/widget, termasuk "tanpa request saat Home tampil" dan "tidak ada request ganda Home → Finance".
- **Fase 2:** K1 + K4 + K5 + K6 (UI) → golden kartu: tersamar, terlihat, parsial, gagal, kosong, terang/gelap, teks 200%, 360/411 dp. Screenshot font asli di `build/shots/` (di luar Git).
- **Fase 3 (STOP):** APK uji untuk §4.
- **Fase 4:** versi `0.4.1+14`, CHANGELOG (belum di-tag), progres, APK rilis + sha256. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- Status mata Home tidak bisa dipisah tanpa mengubah perilaku S08/S08b yang sudah dirilis. Laporkan opsi, jangan memilih sendiri.
- Jawaban `summary`/`portfolio` tidak memuat nilai yang dibutuhkan kartu (misalnya selisih tidak ada sebagai field server). Laporkan, jangan menghitung.
- Butuh dependensi atau perubahan kontrak.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`flutter analyze`, jumlah test, golden, path screenshot, sha256 APK), keputusan teknis, dan satu pertanyaan bila butuh keputusan.
