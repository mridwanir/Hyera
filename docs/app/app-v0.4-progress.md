# Progres `app-v0.4.0` — Finance baca-saja + Portofolio

| Atribut | Keterangan |
| :--- | :--- |
| Brief | [agent-prompt-app-v0.4.0.md](agent-prompt-app-v0.4.0.md) (CNO-017, Task `APP-0400-01`) |
| Branch | `feat/app-v0.4.0` (lokal, belum di-push) |
| Basis | `4ce6699` |
| Status | `DIRILIS` 20 Des 2026 (tag `app-v0.4.0`) · **Dirilis 20 Desember 2026** (tag `app-v0.4.0` → `9fc896b`). Fase 0–5 selesai; versi `0.4.0+13`, APK rilis dibuat |

## Hasil akhir (Fase 5)

- Pengerjaan sesudah Fase 3 atas arahan supervisor dan uji HP owner: H1–H7 (hierarki visual), U1–U4 (koreksi owner), carousel kartu (C1–C7, C5') lalu **pager halaman penuh (P1–P7)**; build uji `fase4`…`fase4e` (4e diterima owner).
- `flutter analyze`: bersih. `flutter test`: **1039 lulus**. Golden Finance: 23.
- `pubspec.yaml`: `0.4.0+13`. Tanpa dependensi baru. Entri `app-v0.4.0` ada di `CHANGELOG.md` (tag `app-v0.4.0`).
- Layar S08b kini: pager 5 halaman (Total · Kripto · Saham · Dividen · Terealisasi), tiap halaman bergulir sendiri; titik indikator + "Bahas di Chat" menempel di bawah; tanpa baris tab/carousel kartu. Bagian di bawah yang menyebut tab adalah riwayat Fase 3.

## Bukti (akhir Fase 3)

- `flutter analyze`: bersih.
- `flutter test`: **1018 lulus** = 857 test lama (tidak diubah, tidak dilemahkan) + 161 baru.
- Golden baru: 21 PNG (`test/goldens/finance_*.png`): S08 (tersamar/terlihat × terang/gelap, gagal per bagian, Kurangi efek, teks 200%, kartu Portofolio fixture §9) dan S08b (Saham/Kripto × tersamar/terlihat × terang/gelap, Dividen, Terealisasi, partial gateway, gagal per bagian, Mode contoh, teks 200%).
- Tanpa dependensi baru. `pubspec.yaml` tidak berubah (versi masih `0.3.2+12`).

| Berkas uji | Jumlah | Isi |
| :--- | :---: | :--- |
| `finance/format_test.dart` | 9 | Formatter string desimal (tanpa float), placeholder tersamar |
| `finance/models_test.dart` | 16 | Fixture gateway + 48 amplop Core, null vs `"0"`, penolakan |
| `finance/repository_test.dart` | 18 | 4 endpoint, query, `no-cache`, kode error dari body, 401 vs 503/504/429 |
| `finance/privacy_test.dart` | 9 | Bawaan tersamar, lifecycle, sesi |
| `finance/controllers_test.dart` | 11 | Muat, muat ulang, paging, `409 stale_cursor` |
| `finance/no_leak_test.dart` | 14 | Log/diagnostik bebas angka (penanda unik), tanpa disk, pemindaian sumber |
| `finance/finance_screen_test.dart` | 30 | S08 |
| `finance/portfolio_screen_test.dart` | 33 | S08b + Mode contoh |
| `golden_finance_test.dart` | 21 | Golden |

## Keputusan teknis

1. **Angka = string.** `Money`/kuantitas/persen disimpan sebagai string desimal tervalidasi. `DecimalText` hanya mengelompokkan digit (`.` ribuan, `,` desimal) dan membaca tanda dari teks. Tidak ada `double`/`num`/`NumberFormat` (dijaga test pemindaian sumber). String `amount` ditampilkan apa adanya (USD `"100"` tampil `USD 100`).
2. **Satu jalur render angka:** `PrivateText`/`PrivateMoney`/`ProfitLossText`. Saat tersamar nilai asli tidak pernah dibangun (closure lazy), semantik hanya "Nilai disembunyikan", teks tidak dapat dipilih.
3. **Privasi:** `financeHiddenProvider` hanya di memori, bawaan tersamar. Satu observer lifecycle di akar App (`FinancePrivacyHost`) menyamarkan pada **setiap** keadaan selain `resumed` (`inactive`, `hidden`, `paused`, `detached`) dan tidak pernah menampilkan otomatis. Status sesi berubah (logout/401) juga menyamarkan. Tanpa `FLAG_SECURE`.
4. **Data hanya di memori.** Pengendali `autoDispose` (hilang saat meninggalkan Finance), dikosongkan saat sesi berubah, tidak ada cache disk. Tarik-untuk-muat-ulang mengirim `Cache-Control: no-cache`.
5. **Error dari `code` di body** (`stale_cursor`, `feature_disabled`, `read_unavailable`, `read_timeout`, `invalid_period`); `401` → logout yang ada; `503`/`504`/`429` → keadaan per bagian.
6. **Coverage hanya headline total** (keputusan supervisor, CNO-017): "Nilai terukur · n dari m posisi" di kartu S08 dan ringkasan S08b. Saham/kripto tanpa n/m.
7. **Kategori:** daftar baris tanpa batang (keputusan supervisor).
8. **Mode contoh:** S08 contoh lama dipertahankan (agar 857 test lama tetap lulus); S08b contoh dibuka lewat tombol "Lihat detail portofolio contoh" dan memakai fixture §9 (`SampleFinanceRepository`) lewat widget S08b yang sama. Fixture tidak pernah menjadi cadangan saat produksi gagal (diuji).

## Perbedaan fixture vs desain kontrak (fixture dipakai)

1. Coverage hanya total (tidak ada per kelompok); Core menambah `measured`.
2. `source_as_of`: kunci gateway `cashflow/prices/fx`, Core `journal/prices/fx`. Model: peta bebas dengan nilai nullable.
3. `dividends`/`realized` punya `items_total`/`items_truncated`. `items_truncated` → "Daftar tidak lengkap."
4. Bagian gagal (`section_failed:*`) bernilai `null`; kode `partial_reasons` tak dikenal diabaikan.
5. Money USD sudah desimal (`"50.00"`), bukan satuan minor.
6. Core mengirim `revision: ""` pada `status=error`; transaksi bisa `ref: null` (`ref_missing`).
7. Kode error gateway `invalid_period` vs Core `invalid_request`.

## Daftar FIN-QA

**Terpenuhi otomatis** (test widget/unit/golden): 01–10, 12, 15–26, 28, 29, 31–34 (sisi kode), 36 (tanpa `FLAG_SECURE`), 37–46, 48–50.

**Otomatis sebagian, tetap perlu dicek di HP (Fase 4):**

| QA | Yang sudah otomatis | Yang butuh HP |
| :---: | :--- | :--- |
| 11/34 | Status tersamar pada `inactive`/`hidden`/`paused`; kembali aktif tetap tersamar | Perilaku `inactive` nyata di Android (mis. tarik bayangan notifikasi, dialog sistem) |
| 13 | Pohon semantik tidak memuat angka saat tersamar | Pembacaan TalkBack nyata |
| 14 | Rugi bernada netral, tanpa warna merah/ikon (kode + golden) | Penilaian visual nada |
| 27/28 | Golden terang/gelap, Kurangi efek (S08) | Pemeriksaan visual di layar nyata |
| 30 | "Bahas di Chat"/"Catat lewat Chat" hanya membuka Chat, tanpa draf | Kesesuaian dengan handoff S08a di perangkat |
| 47 | Muat ulang dari awal tanpa campuran halaman | Posisi gulir kembali ke awal bagian Transaksi |

**Hanya bisa di HP:** **35** (snapshot Recents; catat apakah pratinjau sempat memperlihatkan angka), serta §4 brief (paritas dengan Chat, transaksi baru lewat Chat → tarik-untuk-muat-ulang, mode pesawat, S08b dengan data nyata).

## Hal yang sengaja belum dikerjakan

- Teks "Tarik/Lepas untuk memperbarui" per keadaan (A2): memakai `RefreshIndicator` bawaan; hasilnya tampil sebagai pesan singkat ("Data telah diperbarui." dll.).
- Push, merge, dan tag: milik owner + supervisor.

---

# Progres `app-v0.4.1` — Kartu Keuangan di Home + F-APP-31

Status: `DIRILIS` 20 Des 2026 (tag `app-v0.4.1` → `39e4ad0`). Branch `feat/app-v0.4.1`. Brief: [agent-prompt-app-v0.4.1.md](agent-prompt-app-v0.4.1.md); desain: [design/home-finance-card.md](design/home-finance-card.md) (§7 menang).

## Keputusan teknis

1. **Mata Home terpisah:** `homeFinanceHiddenProvider` (memori, tersamar bawaan). Tersamar lagi saat keluar dari Home, App tidak `resumed`, dan status sesi berubah. `financeHiddenProvider` (Finance ↔ Detail) tidak diubah. `PrivateText`/`PrivateMoney`/`ProfitLossText` mendapat parameter opsional `hiddenState` (bawaan = `financeHiddenProvider`).
2. **"Keluar dari Home":** Home adalah cabang 0 `StatefulShellRoute.indexedStack` dan rute detail (`/finance`, dst.) berada di atas shell, jadi widget Home tidak pernah dibuang. Sinyalnya lokasi rute teratas (`GoRouter.state.uri`, termasuk rute `push`) yang diamati `FinancePrivacyHost`; rute tak dikenal (kecocokan kosong) dihitung keluar.
3. **Muat saat ditampilkan (H1'):** `homeFinanceSummaryProvider`/`homeFinancePortfolioProvider` malas; ketuk mata memuat `summary?period=this_month` dan `portfolio` paralel dan mandiri (keadaan masing-masing). Tanpa request saat Home tampil.
4. **Cache bersama:** `CachingFinanceRepository` membungkus repository Finance (hanya `summary(period)` dan `portfolio`): TTL 5 menit dari waktu ambil asli, single-flight per kunci, `noCache` menggantikan entri, dibuang saat sesi berganti (respons basi ditolak). Hanya memori. `financeBackendRepositoryProvider` = lapisan mentah (test menimpanya); `financeRepositoryProvider` = lapisan ber-cache.
5. **Angka:** selisih = `summary.payload.net`, portofolio = `portfolio.overview.total.value_now` (aturan `noneValued` sama dengan S08b), apa adanya dari server. `null` → "Belum tersedia"; `empty` → "Belum ada catatan bulan ini"; `partial` → ikon info. Tanda dan warna (ProfitLossText) hanya saat terlihat.
6. **F-APP-31:** More: Finance "Pemasukan, pengeluaran, dan portofolio." bila `finance_read`; Pengaturan "Akun, perangkat, dan tampilan."; modul lain "Segera hadir"; Mode contoh memakai teks contoh.
7. **Mode contoh:** kartu Keuangan (angka fiktif dari `SampleFinanceRepository`, tanpa request) ditambahkan di bawah kartu contoh Home.

## Perubahan perilaku S08 (dicatat sesuai keputusan supervisor)

Membuka Finance dalam 5 menit setelah data yang sama dimuat (dari Home atau Finance sebelumnya) memakai data yang sama tanpa request baru. Tarik-untuk-memuat-ulang tetap melewati cache dan menggantikan entri. Transaksi dan detail transaksi tidak di-cache.

## Bukti

| Fase | Commit | `flutter analyze` | Test |
| :--- | :--- | :--- | :--- |
| 1 (logika) | `7b40140` | bersih | 1057 lulus (1039 lama + 18 baru) |
| 2 (UI) | `bd83168` | bersih | 1088 lulus |

- Test baru: `test/home/home_finance_logic_test.dart` (cache, single-flight, TTL, respons basi, jalur keluar dari Home dengan router nyata, lifecycle, logout), `test/home/home_finance_card_test.dart` (kartu, K5, K6, Mode contoh), `test/home/home_no_leak_test.dart` (log, pemindaian sumber).
- Golden baru: 10 berkas `test/goldens/home_finance_*.png` (tersamar, terlihat, parsial, gagal sebagian/total, kosong; 360/411 dp; terang/gelap; teks 200%). Golden `more_light/dark.png` diperbarui (subjudul Pengaturan berubah, disengaja).
- **Screenshot font asli:** `build/shots/home-v041/*.png` (di luar Git; 360 dan 411 dp: Home tersamar, terlihat, parsial, gagal; More). Dibuat lewat `flutter test` dengan Roboto + MaterialIcons dari Flutter SDK (`FontLoader`) dan patch tema sementara `fontFamily: 'Roboto'` (dibatalkan, tidak di-commit). Temuan dari screenshot: di 360 dp judul "Keuangan" terpotong jadi "Keuang/an" dan angka selisih terbungkus di tengah angka ("+Rp 7.389.6/96.520"); perlu perbaikan UI.
- **APK uji:** `apps/hyera_app/build/uji/hyera-v0.4.1-uji.apk`, 37.718.191 B, sha256 `373f085e74ff08ef42a7005ab38a8ba05567b898d6fba80ab1beb67be9e87edb`. Dibangun dengan `flutter build apk --release --target-platform android-arm64 --dart-define-from-file=.env.device --build-name=0.4.0 --build-number=13` (berkas sensitif disalin sementara tanpa dibaca, lalu dihapus). apksigner: v2 terverifikasi, sertifikat SHA-256 `fbcf02fa…02ad22ea` (sama dengan app-v0.4.0), `id.my.hyera.app`, versionCode 13, versionName 0.4.0.
- **Temuan proses (APK universal = salah build):** build pertama (72,1 MB, tanpa `--target-platform android-arm64`) adalah APK universal; itu salah build menurut checklist [app-v0.3-progress.md](app-v0.3-progress.md) (F-APP-29) dan dihapus, tidak dipakai.
- **Putaran perbaikan UI 360 dp (`aa369ef`):** judul kartu satu baris (`FittedBox` skala turun), tanpa ikon dokumen di kartu setengah lebar (ikon tetap di satu kolom/Mode contoh); nilai selisih/portofolio satu baris (`FittedBox`), tidak pecah di tengah angka; semantik tidak berubah. Test 1092 lulus; golden `home_finance_*` diperbarui; screenshot font asli ulang di `build/shots/home-v041b/`. APK uji pengganti: `build/uji/hyera-v0.4.1-uji-b.apk`, 37.718.191 B, sha256 `79e693d5deefe693f65239a8e46a5a42632c11a1545ccfa627b7a62e33071876`, apksigner v2 OK, cert `fbcf02fa…02ad22ea`, versi 0.4.0/13. APK uji sebelumnya (`hyera-v0.4.1-uji.apk`) dihapus.

## F-APP-32 (503 busy) dan Fase 4 (rilis lokal)

**Perilaku sebelum perbaikan (dari kode):** membuka S08 mengirim 3 baca paralel (`ReadNotifier.load` summary, transaksi, portofolio, masing-masing lewat `Future.microtask`). Gateway membatasi 2 baca bersamaan per perangkat; yang ketiga dijawab `503` `read_unavailable` + `Retry-After: 1` (alasan `busy` hanya ada di log gateway, bukan di body). `ApiFailure` tidak membedakannya dan tidak ada ulangan, sehingga: **buka awal** → bagian itu berkeadaan gagal ("belum dapat dimuat" + Coba lagi, tanpa data); **tarik-untuk-memuat-ulang** → `refresh()` mempertahankan data lama dan hanya menandai galat (pesan "Data belum dapat diperbarui."). Owner kemungkinan tidak melihatnya karena Home (kartu Keuangan) sudah mengisi cache summary dan portofolio, jadi S08 hanya meminta transaksi; juga pada tarik-muat-ulang data lama tetap tampil.

**Perbaikan:** `HttpFinanceRepository` — antrean `_Gate` (maks 2 bersamaan, FIFO, berlaku untuk semua op Finance) dan satu ulangan untuk busy = `503` + `read_unavailable` + header `Retry-After` (jeda = nilai header, bawaan 1 dtk, maks 3 dtk; slot dilepas selama menunggu). `503` tanpa `Retry-After`, `feature_disabled`, dan `504` tidak diulang. Tarik-muat-ulang yang gagal tetap mempertahankan data (tidak diubah). Test: `test/finance/repository_busy_test.dart` (8).

**Fase 4:** versi `0.4.1+14` (`pubspec.yaml`, `AppConfig.appVersion = 'app-v0.4.1'`), CHANGELOG `[app-v0.4.1]` (di-tag `app-v0.4.1` → `39e4ad0`, 20 Des 2026). Commit `df2c474`; `flutter analyze` bersih; **1100 test lulus**. APK rilis: `apps/hyera_app/build/rilis/hyera-v0.4.1.apk`, 37.718.191 B, sha256 `745272ff4f488ac90389c1111de957192ec8aad96761b12995f57044c4c1f314`, arm64, apksigner v2 OK, cert `fbcf02fa…02ad22ea`, `id.my.hyera.app` versionCode 14 / versionName 0.4.1. Catatan: golden kartu Home sempat bergantung jam (sapaan); sekarang dikunci 09.00 lewat harness.

## app-v0.4.2 — visualisasi Finance

Branch `feat/app-v0.4.2` dari `33b8564`. Brief [agent-prompt-app-v0.4.2.md](agent-prompt-app-v0.4.2.md), desain [design/finance-visualization-extension.md](design/finance-visualization-extension.md).

- **Fase 0 (rencana):** baseline `flutter analyze` bersih, 1100 test. Keputusan SUP (CNO-021-SUP-02): satu berkas `visual_scale.dart` memuat helper + semua painter dan menjadi satu-satunya pengecualian pola `double`; tipe pembungkus `VisualRatio`; donat tanpa syarat `total > 0`; baris Portofolio tetap di kartu Home.
- **Fase 1 (`b0ddc02`):** token `chartSecondary` (terang `#A05C87`, gelap `#B96AAE`; juga di `design-tokens.json`), helper geometri, V1 (Ringkasan) dan V2 (Per kategori, urutan server). Warna gelap `#E5B4CF` ditolak SUP (sama dengan token `pink`, ΔE 15 ke error). Nilai final gelap: hue 331°, kontras 4,13 (surface) dan 3,31 (surfaceElevated), ΔE76 39,2 ke error dan 28,3 ke primary. Terang: 4,80 dan 3,59, ΔE76 33,5 dan 39,1. Track = `surfaceElevated` (border gagal 3:1 di terang). Dijaga test `chart_color_test.dart` (≥3:1, ΔE76 ≥25, bukan token lain).
- **Fase 2 (`37edf00`):** V3 donat (syarat A2; tidak konsisten → fallback teks), V4 batang divergen (skala per halaman, catatan skala sekali per halaman), V6 mini-batang Masuk/Keluar di Home (setengah lebar tanpa nominal; nominal di satu kolom/teks besar/Mode contoh; tersamar tanpa topeng nominal baru; semantik membaca nominal server saat terlihat).
- **Keputusan teknis (untuk dikonfirmasi SUP):** (1) donat tanpa angka di tengah, total tampil sebagai headline di atasnya; (2) V4 tidak menambah kata "Untung/Rugi" (bertentangan dengan keputusan U2 app-v0.4.0; tanda, warna, dan semantik plus/minus tetap); (3) data kelompok melebihi total server → fallback teks, tidak menggambar donat menyesatkan; (4) nilai desimal rusak ditolak model sebelum UI, sehingga widget hanya menghadapi null/negatif/nol.
- **Test:** 1183 lulus (1100 lama tidak dilemahkan, 83 baru). Golden lama berubah di layar yang memang mendapat visual (S08, S08b Total/Saham/Kripto/partial/contoh/teks 200%, Home kartu Keuangan tersamar/terlihat/parsial/gagal sebagian); golden baru: `finance_s08b_donut_*`, `home_finance_visible_360_light_x2_card`, `home_finance_sample_411_light`.
- **Screenshot font asli:** `build/shots/viz-v042/` (di luar Git; 44 berkas: S08, Total donat/fallback, Saham, Kripto, Home; terlihat/tersamar; 360 dan 411 dp; terang dan gelap). Roboto + MaterialIcons dari SDK lewat `FontLoader`, patch tema sementara (dibatalkan, tidak di-commit).
- **Fase 3 (APK uji):** `apps/hyera_app/build/uji/hyera-v0.4.2-uji.apk`, 37.718.191 B, sha256 `4093347729587794b7741842e173629d2a99c1c1afd3816642716dc43b7d378f`, versi 0.4.1/14 (dibiarkan sampai Fase 4). `flutter build apk --release --target-platform android-arm64 --dart-define-from-file=.env.device` (berkas sensitif disalin sementara tanpa dibaca, lalu dihapus). apksigner: v2 terverifikasi, sertifikat SHA-256 `fbcf02fa…02ad22ea` (sama dengan rilis sebelumnya), `id.my.hyera.app`. Build pertama dihentikan sistem karena memori habis; dibangun ulang sekali dan berhasil.

- **Fase 4 (29 Des 2026):** versi `0.4.2+15` (`pubspec.yaml`, `AppConfig.appVersion = 'app-v0.4.2'`, dijaga test F-APP-22), CHANGELOG `[app-v0.4.2]` (di-tag `app-v0.4.2`, 29 Des 2026). Hasil uji HP owner 29 Des 2026: lulus dan sesuai. **Log gateway (butir 8) lulus**, diperiksa SUP 29 Des: 22 baca Finance `ok`, tanpa `busy`, 3 baca per pembukaan seperti `app-v0.4.1`. Commit `9908482`; `flutter analyze` bersih; 1183 test lulus dengan `flutter test -j 2`, diulang SUP (konkurensi bawaan: `F-APP-33`). APK rilis `hyera-app-v0.4.2-build15.apk`, 37.718.191 B, sha256 `03f151d65b8b162866ace66f64267122f71069b47d9ba3a23c78291181cfd789`, arm64, apksigner v2 OK, cert `fbcf02fa…02ad22ea`, versionCode 15 / versionName 0.4.2.
