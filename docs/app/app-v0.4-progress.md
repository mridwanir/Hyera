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
