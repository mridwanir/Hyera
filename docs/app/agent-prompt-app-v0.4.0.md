# Prompt Eksekusi — HYERA App `app-v0.4.0`: Finance Baca-saja + Portofolio (untuk agen App)

> Status brief: DIJALANKAN (dirilis sebagai `app-v0.4.0`, 20 Desember 2026)

> Status brief semula: SIAP (20 Desember 2026, ditulis supervisor)

> Dokumen ini adalah **brief** yang dibaca agen App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 20 Desember 2026:** `gateway-v0.4.0` **live** (tag → `5152e71`), dan Finance sudah dinyalakan di server. Workflow Core **Hyera App Read** sudah aktif. Smoke test owner: semua endpoint `200`, portofolio `partial`/`price_missing`, `freshness` portofolio `unknown` karena sheet belum menyimpan waktu harga. Desain final: `APP-DESIGN-COLLAB-002` + `004`, tanpa blocker. Layar Finance di App saat ini masih **contoh** (`SampleFinance`). Rilis ini menggantinya dengan data nyata.

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru (minimal `def5738`).

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-v0.4.0.md beserta sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| 2 (inti) | `Kerjakan app-v0.4.0 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

Supervisor dapat mengirim ASSIGNMENT lewat protokol CNO ([panduan pilot](../proses/panduan-pilot-supervisor.md); `backups/cno/ACP-v1.0.md` di checkout utama adalah arsip lokal, tidak wajib). Bila ada, ikuti ASSIGNMENT itu dan kirim CHECKPOINT di setiap STOP.

---

## 1. Sumber kebenaran

1. **Desain (mengikat):** [design/finance-portfolio-extension.md](design/finance-portfolio-extension.md) seluruhnya: D1–D3, §2 S08, §3 S08b, §4 penyamaran, §5 untung/rugi, §6 keadaan data, §7 komponen, §8 microcopy, §9 mode contoh, §10 + §12 QA (FIN-QA-01..50), **§12 refinement 004 menang bila bertentangan dengan §1–§10**.
2. **Kontrak:** [gateway-v0.4-design.md](gateway-v0.4-design.md) §3 (amplop), §4 (endpoint, portfolio, error, klarifikasi CNO-016), §6.2 (cache, muat ulang), §8. **Bentuk nyata jawaban** ada di fixture gateway `services/gateway/tests/fixtures/v1_finance_*.json` dan `core_envelopes_synthetic.json` (dihasilkan proyeksi Core asli). Bila desain kontrak dan fixture berbeda, **fixture yang benar**, dan catat perbedaannya di laporan Fase 0.
3. Pola App yang ada: klien `dio` + auth perangkat (`lib/core/api`, `lib/core/session`), Riverpod, token Aurora (`lib/core/theme`), `WidgetsBindingObserver` di `chat_screen.dart`, S08a/handoff Chat, `ModuleScreen(AppModule.finance)` → `SampleFinance` (`lib/features/demo/sample_screens.dart`).

## 2. Scope

| # | Bagian | Catatan |
| :--- | :--- | :--- |
| F1 | **Lapisan data Finance**: klien 4 endpoint, model amplop (`status`, `freshness`, `partial_reasons`, `safe_error`, `revision`, `source_as_of`, `coverage`), Money dan kuantitas sebagai **string desimal** | Tanpa `double` untuk angka uang/kuantitas/persen. Format tampilan (pemisah ribuan `.`, desimal `,`) dibuat dari string, tidak lewat konversi float |
| F2 | **S08 Finance (revisi)**: periode (Bulan ini / Bulan lalu), ringkasan, per kategori, kartu Portofolio → S08b, transaksi berhalaman 30 + `next_cursor`, detail transaksi (S08a) lewat `/transactions/{ref}`, tarik-untuk-muat-ulang | `409 stale_cursor` → perilaku §12 A3 |
| F3 | **S08b Detail Portofolio**: ringkasan + tab Saham / Kripto / Dividen / Terealisasi, label coverage §12 A1, kurs di tab Kripto §12 A4, "Seluruh riwayat" §12, gagal per bagian §12 | Rute anak Finance. Kembali mempertahankan privasi dan bila bisa posisi gulir |
| F4 | **Privasi D1–D3 revisi 004**: tersamar bawaan, tanpa bocor lewat tanda/warna/proporsi/TalkBack, reset **saat App masuk background** (`paused`/`hidden`/`inactive` sesuai hasil uji), sesi baru, logout | Status privasi hanya di memori, **tidak pernah disimpan** |
| F5 | **Keadaan**: loading skeleton, ok, empty, partial, error + Coba lagi, harga belum ada, harga basi, kesegaran tidak diketahui (tanpa klaim realtime), rate limit (`429`), `read_timeout` (504), `read_unavailable` (503), `feature_disabled` (503) | Pesan dari §6, §8, §12. `capabilities.finance_read=false` → keadaan "Finance belum aktif" (bukan data contoh) |
| F6 | **Mode contoh** dipertahankan hanya di jalur demo yang sudah ada, berlabel "Mode contoh", fixture §9. **Bukan** fallback saat produksi gagal | |

**Di luar scope:** tombol beli/jual/ubah/hapus, grafik, kalkulasi atau agregasi di App, konversi mata uang, notifikasi, penyamaran ticker, FCM, cache data Finance di disk.

## 3. Aturan keras

- **App tidak menghitung angka.** Tidak menjumlah, membulatkan, mengonversi, atau menurunkan persen. Semua dari server. `null` ditampilkan sebagai "Belum tersedia"/"Harga belum ada", **tidak pernah** `Rp 0` atau `0%`. `"0"` adalah nol aktual.
- **Tidak ada data Finance di disk.** Tidak di `shared_preferences`, `flutter_secure_storage`, berkas, cache HTTP, atau state restoration. Hanya di memori dan hilang saat App ditutup. Kirim `Cache-Control: no-cache` hanya untuk tarik-untuk-muat-ulang.
- **Log dan diagnostik tanpa angka.** Interceptor `dio`, `lib/core/diagnostics`, dan pesan error tidak memuat body jawaban Finance, `ref`, nominal, atau nama kategori. **Wajib ada test** penanda unik (seperti test log gateway).
- **Penyamaran:** saat tersembunyi, semantik/TalkBack membaca "Nilai disembunyikan", warna netral, tanpa tanda +/−, tanpa label Untung/Rugi sebagai status, batang tanpa proporsi asli, tanpa salin nilai asli. Coverage `n dari m posisi` boleh terlihat.
- **Tangkapan layar diizinkan** (keputusan owner, VD-B34 ditolak). **Jangan** memakai `FLAG_SECURE`, juga tidak sebagai fallback.
- `401` dari gateway → alur logout yang ada. `503`/`504` → keadaan error per bagian, **bukan** logout.
- Kontrak `/api/v1` lama dan semua test `app-v0.3.2` tetap lulus tanpa dilemahkan.
- Jangan buka atau baca `key.properties`, keystore, `.env.device`.

## 4. Uji gabungan (Fase 4, HP owner, data nyata)

Owner menjalankan, dan supervisor mencocokkan log gateway (hanya `op`/`outcome`/`cache`):

1. S08 Bulan ini dan Bulan lalu: angka **sama dengan jawaban Chat** untuk pertanyaan yang sama (paritas dicek owner di HP, tanpa disalin ke chat).
2. Gulir transaksi sampai halaman 2, lalu buka satu detail.
3. Catat transaksi baru lewat Chat → buka Finance (boleh masih lama, maksimal 5 menit) → tarik-untuk-muat-ulang → transaksi baru muncul.
4. S08b: 4 tab, label "Nilai terukur · n dari m posisi", koin tanpa harga tampil "Harga belum ada", kurs hanya di tab Kripto.
5. Privasi: bawaan tersamar, tampilkan → pindah S08b dan tab tetap terlihat → tombol Home lalu buka lagi → tersamar. **Cek layar Recents (FIN-QA-35)**: catat apakah pratinjau sempat memperlihatkan angka.
6. Mode pesawat → keadaan error + Coba lagi, tidak logout. TalkBack saat tersamar tidak membaca angka.

## 5. Wewenang

- Branch `feat/app-v0.4.0`; versi `0.4.0+13` di fase penutupan.
- Mengubah `apps/hyera_app/lib/**`, `apps/hyera_app/test/**`, golden, dan copy.
- **Tanpa dependensi baru.** Paket yang ada cukup (`dio`, `flutter_riverpod`, `go_router`, `intl`). Bila format desimal tanpa float terasa butuh paket, STOP dan tanya.
- Menulis progres `docs/app/app-v0.4-progress.md`; commit lokal dengan stage eksplisit.
- **Tidak termasuk (wajib tanya):** perubahan kontrak/gateway/n8n, dependensi, push/merge/tag, `FLAG_SECURE`.

## 6. Fase

- **Fase 0 (STOP):** baseline (`flutter analyze`, jumlah test); peta komponen pakai ulang (§7 desain); rancangan model desimal dan formatter; letak observer lifecycle; perbedaan fixture vs desain kontrak; rencana golden; rencana uji.
- **Fase 1:** F1 + F4 inti (status privasi + lifecycle) → test unit (formatter, model, null vs nol, log bebas angka).
- **Fase 2:** F2 S08 + F5 → test widget + golden.
- **Fase 3:** F3 S08b + F6 → test widget + golden; daftar FIN-QA yang terpenuhi otomatis.
- **Fase 4 (STOP):** APK uji untuk §4.
- **Fase 5:** versi `0.4.0+13`, CHANGELOG (belum di-tag), progres, ukuran APK, APK rilis. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- Fixture atau jawaban nyata tidak cukup untuk desain, misalnya coverage per kelompok tidak ada → laporkan, jangan mengarang.
- Butuh dependensi atau perubahan kontrak.
- Pratinjau Recents memperlihatkan angka dan tidak bisa dicegah dengan reset lifecycle → laporkan (owner memutuskan, bukan `FLAG_SECURE` otomatis).

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`flutter analyze`, jumlah test, golden, ukuran APK), keputusan teknis, satu pertanyaan bila butuh keputusan.
