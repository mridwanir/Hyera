# Rancangan `gateway-v0.4.0` + Core baca — Finance baca-saja di App

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 20 Des 2026 (tag `gateway-v0.4.0`) · **Dirilis 20 Des 2026** (tag `gateway-v0.4.0` → `5152e71`). Semula: draf supervisor 19 Des 2026 |
| Dasar | [ADR-ROADMAP-002](../roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md) (keputusan owner K1–K4), `HYERA-COLLAB-021` §2 dan F1–F5, desain [finance-portfolio-extension.md](design/finance-portfolio-extension.md) (D1–D3) |
| Komponen | Gateway `gateway-v0.4.0` (endpoint baca), Core: workflow baru **Hyera App Read** (webhook internal, tanpa LLM). PA, Cluster, Astrid, dan semua tool tulis **tidak berubah** |
| App | Rilis App terpisah setelah kontrak ini live (S08 revisi + S08b) |

## 1. Tujuan

Layar Finance di App menampilkan data nyata **baca saja**: ringkasan cashflow per periode, per kategori, transaksi, dan portofolio investasi. Perubahan data tetap lewat Chat.

Ini juga menjadi **fondasi baca umum**. Amplop dan pola panggil di sini akan dipakai ulang oleh Home/Planner/Activity setelah tag Astrid `v0.4.0`.

## 2. Pola baca (satu pola untuk semua layar)

```text
App ──HTTPS+Bearer──▶ Gateway /api/v1/finance/* ──HTTP sinkron (Bearer + HMAC)──▶ n8n "Hyera App Read" (webhook internal)
                                                                                     ├─ Execute Workflow: Cashflow Query (export_mode)
                                                                                     └─ Execute Workflow: Investment Query (summary/positions/dividends/realized)
```

- **Sinkron dengan timeout** (opsi A di 021 F1). Tanpa snapshot Postgres di versi ini. Snapshot (opsi C) baru ditambahkan bila latensi atau ketersediaan terbukti buruk.
- **Tanpa LLM dan tanpa job chat.** Endpoint baca tidak memakai dispatcher `/messages`.
- **Pemilik angka adalah Core.** Core yang membaca sheet, menormalkan, menjumlah, mengonversi, dan membulatkan. Gateway hanya memvalidasi skema dan meneruskan. App hanya memformat tampilan dan menyamarkan.
- **Gateway tidak menyimpan** data finansial: tidak di Postgres dan tidak di log. Cache hanya di memori proses (lihat §6).

## 3. Amplop baca umum (`ReadEnvelope`)

Dibuat Core, divalidasi Gateway, dan diteruskan apa adanya ke App.

| Field | Tipe | Arti |
| :--- | :--- | :--- |
| `schema_version` | string | Contoh `"finance.summary/1"`. App menolak major yang tidak dikenal (keadaan error, bukan crash) |
| `generated_at` | ISO-8601 UTC | Waktu Core menghasilkan jawaban |
| `source_as_of` | objek `{nama_sumber: ISO-8601 \| null}` | Waktu data per sumber, mis. `cashflow`, `prices`, `fx`. `null` = tidak diketahui |
| `freshness` | `fresh` \| `stale` \| `unknown` | Dihitung Core dari §6.2 |
| `status` | `ok` \| `empty` \| `partial` \| `error` | `empty` = server memastikan tidak ada data. `partial` = sebagian sumber/baris tidak terbaca atau tidak ternilai |
| `partial_reasons` | array kode | Mis. `rows_skipped`, `price_missing`, `fx_missing`, `section_failed:<nama>` |
| `safe_error` | `{code, message}` \| null | `message` aman ditampilkan, tanpa angka atau ID |
| `revision` | string | Hash isi payload, dipakai untuk kursor transaksi dan deteksi perubahan |
| `payload` | objek | Isi per endpoint (§4). Pada `error`, payload `null` |

**Uang** selalu `Money = {amount: "decimal string", currency: "IDR" | "USD", scale: int}`. IDR scale 0 (dibulatkan Core, half-up, sama dengan F-ALANA-99). USD scale 2. **Kuantitas** berupa decimal string apa adanya (koin sampai 8 desimal, lot bilangan bulat). **Persen** berupa decimal string dengan 2 desimal, satuan persen (`"-5.00"`). Nilai yang tidak tersedia ditulis `null`, sedangkan nol ditulis `"0"`. Keduanya tidak pernah dipertukarkan.

## 4. Endpoint (tambahan `/api/v1`, Bearer perangkat yang sama, baca saja)

| Endpoint | Query | Payload |
| :--- | :--- | :--- |
| `GET /api/v1/finance/summary` | `period=this_month\|last_month` | `period {from,to}` (tanggal WIB), `income`, `expense`, `net` (Money, `net` bertanda), `by_category[] {name, income, expense}`, `transaction_count` |
| `GET /api/v1/finance/transactions` | `period`, `cursor?`, `limit` (default 30, maks 100) | `items[] {ref, date, type: income\|expense, category, account, description, amount}`, `next_cursor` |
| `GET /api/v1/finance/transactions/{ref}` | — | satu item (S08a). `404 not_found` bila tidak ada |
| `GET /api/v1/finance/portfolio` | — | §4.1 |

`ref` adalah ID internal transaksi (UUID di sheet), bukan nomor baris. Kursor = `revision` + offset. Bila `revision` berubah di antara halaman, server menjawab `409 stale_cursor`, lalu App memuat ulang dari awal.

**Klarifikasi kontrak (CNO-016, 19 Des 2026):**
- Core mengembalikan `payload.items[]` + `payload.next_offset` (int | null) dan selalu menghormati `limit`. Gateway mengganti `next_offset` menjadi `next_cursor`, dan `next_offset` tidak diteruskan ke App.
- `revision` transaksi dihitung atas **seluruh** transaksi periode, bukan per halaman.
- `ref` tidak ditemukan (HTTP 404 atau `status=empty`) → `404 not_found`.
- Log gateway mencatat route dalam bentuk templat (`/transactions/{ref}`), jadi `ref` tidak masuk log.

### 4.1 `portfolio`

```text
overview:   { stocks, crypto, total } × { cost_active, value_now, unrealized, realized, dividends, total_return }  (Money IDR | null)
            coverage: { total_positions, valued_positions }      // agregat hanya mencakup posisi ternilai
fx:         { pair: "USD/IDR", rate: decimal string, as_of }
stocks[]:   { symbol, lots, avg_price, price, value, pnl, pnl_pct, price_as_of }          // IDR
crypto[]:   { symbol, quantity, avg_price_usd, price_usd|null, value_idr|null, pnl_pct|null, price_as_of|null }
dividends:  { total, by_symbol[] {symbol, total}, items[] {date, symbol, lots, per_share, total} }
realized:   { total, items[] {date, symbol, asset_type, quantity, pnl} }
```

Aturan partial: bila satu posisi pun tanpa harga atau kurs, `status = partial`, `partial_reasons` berisi `price_missing`, posisi itu tampil dengan nilai `null`, dan `coverage.valued_positions < total_positions`. Agregat tetap dikirim tetapi ditandai **terukur** (hanya posisi ternilai). App menulis "terukur" dan tidak pernah mengklaimnya sebagai total lengkap.

### 4.2 Error

Mengikuti pola error `/api/v1` yang ada. Kode baru: `read_timeout` (504, Core tidak menjawab dalam batas), `read_unavailable` (503, Core atau sheet gagal), `stale_cursor` (409), `invalid_period` (422). Semua `safe_message` tanpa angka.

## 5. Core: workflow **Hyera App Read**

- Trigger webhook **internal** (`hyera-net`), dengan auth Bearer + `X-Hyera-Signature` HMAC (pola yang sama dengan App Intake). Body `{op, params, request_id}`; `op` termasuk dalam `finance.summary | finance.transactions | finance.transaction | finance.portfolio`.
- Isinya hanya **Execute Workflow** ke `Cashflow Query` (dengan `export_mode=true` untuk angka mentah) dan `Investment Query` (mode summary/positions/dividends/realized), lalu satu node Code **proyeksi** yang membentuk `ReadEnvelope`. Tidak ada LLM, tidak ada tool tulis, tidak ada akses ke PA.
- **Paritas:** angka proyeksi harus sama dengan jawaban Chat untuk pertanyaan yang sama. Uji paritas otomatis memakai fixture sintetis (tests/alana) dan satu uji baca produksi.
- **Privasi eksekusi n8n:** pengaturan workflow `saveDataSuccessExecution = none` dan `saveDataErrorExecution = none` (atau minimal tanpa data node), supaya angka keuangan tidak tersimpan di riwayat eksekusi. Sub-workflow Cashflow/Investment Query yang dipanggil dari sini perlu dicek perilaku penyimpanannya. Kalau tidak bisa dimatikan per panggilan, catat sebagai risiko (§10).
- Batas waktu internal 4 detik per operasi (di bawah timeout Gateway).

## 6. Gateway

### 6.1 Panggilan

- Klien HTTP sinkron, **timeout 5 detik** total, tanpa retry otomatis (App punya "Coba lagi").
- **Konkurensi terbatas:** maks 2 panggilan baca serentak ke n8n per perangkat, 4 total. Selebihnya `503 read_unavailable` (kode retry-after pendek).
- **Single-flight:** permintaan identik yang sedang berjalan ditunggu bersama, tidak dikirim dua kali.
- Rate limit: maks 30 permintaan baca/menit per perangkat (memakai `ratelimit.py` yang ada).

### 6.2 Cache dan kesegaran

- Cache **di memori proses saja**, kunci `(op, params)`. TTL 5 menit untuk summary, transaksi, dan portfolio. Tidak ditulis ke disk, Postgres, atau log.
- Aturan cache (`HYERA-COLLAB-023` §2):
  - TTL **absolut** sejak jawaban berhasil diambil. TTL tidak diperpanjang oleh cache hit.
  - Cache hit meneruskan `generated_at` dan `source_as_of` asli, tidak diubah ke waktu sekarang.
  - Autentikasi perangkat tetap dijalankan pada setiap hit.
  - Kunci cache adalah `(device_id, op, params)`.
  - Ukuran cache dibatasi dan entri kedaluwarsa dibuang.
  - Bila muat ulang gagal atau terkena rate limit, entri lama **tidak** diperpanjang dan tidak ditimpa. App menampilkan "muat ulang gagal" bersama waktu data lama.
  - Jawaban dari permintaan yang dimulai lebih awal tidak boleh menimpa entri dari permintaan yang lebih baru (bandingkan waktu mulai).
- `freshness` dihitung Core: harga kripto `stale` bila `price_as_of` > 60 menit, kurs `stale` bila > 24 jam, saham `stale` bila > 1 hari bursa, dan `unknown` bila waktu tidak ada. Ambang ini milik Core dan bisa diubah tanpa rilis App.
- Setelah tulis keuangan berhasil lewat Chat, cache **tidak** diinvalidasi otomatis di versi ini (jalur tulis tidak melewati Gateway). App punya tarik-untuk-muat-ulang yang melewati cache (`Cache-Control: no-cache` dari App → Gateway memanggil Core lagi, tetap terkena rate limit). Invalidasi otomatis adalah kandidat versi berikutnya. Invalidasi itu akan berbasis event tanpa nominal, idempoten, dan terpisah dari pengiriman FCM (023 §3). App tidak mengklaim Finance sudah diperbarui setelah owner mencatat lewat Chat.

### 6.3 Privasi

- Respons `Cache-Control: no-store`, `Pragma: no-cache`.
- Log akses mencatat hanya: endpoint, status, durasi, `request_id`. Tidak ada body, query `ref`, atau angka. Ada uji otomatis yang memastikan log bebas angka uang.
- Tidak ada data finansial di metrik, tracing, atau pesan error.

## 7. App (untuk brief App, ringkas)

- Data hanya di RAM, dihapus saat logout atau sesi berakhir. Tidak ada cache disk.
- Penyamaran mengikuti D1–D3. Reset saat resume dilakukan **sebelum** frame pertama (lifecycle `inactive/paused` langsung menyetel tersembunyi). Pratinjau Recents tidak dilindungi `FLAG_SECURE` (VD-B34 ditolak owner), jadi reset harus terjadi saat App ke belakang, bukan saat kembali.
- App tidak menjumlah, tidak mengonversi kurs, dan tidak menghitung persen. Ia hanya memformat Money/decimal string ke `id-ID`.
- Mode contoh memakai fixture §9 desain, terisolasi, dan bukan fallback.

## 8. Jawaban validasi teknis `APP-DESIGN-COLLAB-002` §17A

| # | Pertanyaan | Jawaban kontrak |
| :---: | :--- | :--- |
| 1 | Modal aktif | Sisa modal posisi yang masih terbuka (FIFO, dari formula sheet), per saham/kripto/total |
| 2 | Total hasil | Belum terealisasi + terealisasi + dividen |
| 3 | Cakupan terealisasi | Seluruh riwayat (sejak jurnal dimulai), bukan per periode |
| 4 | Cakupan dividen | Seluruh riwayat |
| 5 | Agregat partial | Hanya posisi ternilai. Dikirim `coverage` + `partial_reasons` |
| 6 | null / nol / tidak tersedia | `null` = tidak tersedia, `"0"` = nol aktual |
| 7 | Kesegaran harga | `price_as_of` per posisi, `freshness` amplop, ambang di Core (§6.2) |
| 8 | Agregat saham/kripto/total | Tersedia |
| 9 | Presisi/pembulatan | IDR bulat (Core), USD 2 desimal, koin apa adanya ≤ 8 desimal, persen 2 desimal |
| 10 | Status per bagian | `partial_reasons` memuat `section_failed:<stocks\|crypto\|dividends\|realized>`; bagian yang gagal bernilai `null` |

**Celah yang diketahui (diperbaiki di proyeksi Core):** sheet menghitung nilai koin tanpa harga sebagai 0 (contoh nyata: satu koin dengan harga kosong). Proyeksi mengubahnya menjadi `null` dan menandai `price_missing`. Sheet tidak diubah.

## 9. Rencana fase (STOP di tiap akhir fase)

| Fase | Pelaksana | Isi | Gate |
| :--- | :--- | :--- | :--- |
| 0 | supervisor | Rancangan ini, ADR-ROADMAP-002, balasan 022/003 | owner setuju |
| 1 | agen workflow (CNO-015) | Workflow **Hyera App Read** di TEMP/UJI: proyeksi + uji paritas fixture + uji baca sheet UJI; pengaturan simpan eksekusi | bukti eksekusi, data tidak tersimpan di riwayat |
| 2 | agen gateway | `gateway-v0.4.0`: endpoint §4, klien §6, uji (kontrak, timeout, single-flight, rate limit, log bebas angka) dengan n8n tiruan | semua uji lulus, tanpa dependensi baru |
| 3 | owner + agen workflow/gateway | Publish App Read (izin owner) + deploy gateway (owner) + uji `curl` baca dari server | angka paritas dengan Chat |
| 4 | agen App | S08 revisi + S08b + transaksi nyata, FIN-QA | uji HP owner |

## 10. Risiko

- **Riwayat eksekusi n8n** bisa menyimpan angka bila sub-workflow mewarisi pengaturan simpan. Mitigasi: §5. Bila tidak bisa dimatikan, pangkas retensi eksekusi n8n untuk workflow itu dan catat di keamanan.
- **Latensi Google Sheets** lebih dari 4 detik saat dingin. Mitigasi: cache memori 5 menit. Bila p90 lebih dari 3 detik, pertimbangkan snapshot (021 opsi C).
- **Kontrak terlalu spesifik Finance.** Mitigasi: amplop umum §3 dan `schema_version` per op.
- **Kursor dan revisi** berubah saat owner mencatat transaksi. Mitigasi: `409 stale_cursor` + muat ulang.
