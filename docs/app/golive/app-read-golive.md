# Paket go-live — Core **Hyera App Read** (CORE-APPREAD-01, CNO-015)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIJALANKAN` 19 Des 2026 · **Dijalankan 19 Des 2026** (go-live produksi, [§7](#7-go-live-produksi-core-appread-02-19-des-2026--selesai)); dipakai `gateway-v0.4.0` sejak 20 Des 2026. Semula: draf, dibangun dan diuji di TEMP 19 Des 2026. §5 tetap sebagai catatan prosedur |
| Dasar | [gateway-v0.4-design.md](../gateway-v0.4-design.md) §3–§5, §8, §10; [agent-prompt-gateway-v0.4.0.md](../agent-prompt-gateway-v0.4.0.md) §3; addendum CNO-015-SUP-02 |
| Isi paket | `hyera_app_read.json` (impor n8n, nonaktif), kode node `hyera_app_read_verify_node.js` dan `hyera_app_read_project_node.js` (dihasilkan, jangan diedit tangan), sumber logika `tests/alana/app_read_core.js`, uji `tests/alana/test_app_read_core.js` (30 tes) |
| Dibangun ulang dengan | `node tests/alana/build_app_read_node_code.js && node tests/alana/build_app_read_workflow.js` |

## 1. Apa yang dibangun

Webhook `POST /webhook/hyera-app-read` (Bearer Header Auth yang sama dengan App Intake, lalu HMAC `X-Hyera-Signature`, toleransi 300 detik), tanpa LLM dan tanpa tool tulis. Isinya hanya Execute Workflow ke Cashflow Query (`export_mode=true`) dan Investment Query (`summary`, `dividends`, `realized`), lalu satu node Code proyeksi yang membentuk `ReadEnvelope` dan satu node Respond (`Cache-Control: no-store`).

| `op` | Sumber | Catatan |
| :--- | :--- | :--- |
| `finance.summary` | Cashflow Query | periode = satu bulan penuh WIB (`this_month` 1–akhir bulan, `last_month` bulan lalu) |
| `finance.transactions` | Cashflow Query | urutan stabil: tanggal turun, lalu `ref` naik. Payload `{period, items, next_offset, total}`. `revision` = hash SELURUH transaksi periode, sama di semua halaman |
| `finance.transaction` | Cashflow Query | tidak ada → HTTP **404** + amplop `error` `not_found` |
| `finance.portfolio` | Investment Query ×3 | `positions` tidak dipanggil (tidak ada data yang dibutuhkan kontrak; menghemat satu pembacaan sheet) |

Permintaan tidak valid (op, params, `request_id`, batas `limit` 1–100) → HTTP 200 amplop `status=error`, `safe_error.code=invalid_request`. Tanda tangan salah/kedaluwarsa/hilang → HTTP 401 tanpa isi.

## 2. Keputusan proyeksi

- Money: `{amount: "string", currency, scale}`. IDR bulat (`Math.round`, sama dengan Query), USD 2 desimal. Kuantitas dibulatkan 8 desimal (sheet membawa noise floating-point, mis. 18 digit), tanpa nol di belakang. Persen = pecahan sheet × 100, 2 desimal.
- Posisi dianggap **ternilai** bila harga berupa angka > 0 (dan kurs ada untuk kripto). Posisi tak ternilai: `price*`, `value*`, `pnl_pct` = `null`, kuantitas tetap tampil, `partial_reasons` memuat `price_missing`, `coverage {total_positions, valued_positions, measured}`.
- Segmen yang lengkap memakai angka sheet apa adanya (paritas dengan Chat). Segmen yang sebagian dihitung dari posisi ternilai saja: nilai = jumlah `nilai_idr` posisi ternilai, modal dan untung/rugi kripto = jumlah USD × kurs. **Nilai 0 dari sheet untuk koin tanpa harga tidak pernah dipakai.**
- Bagian dividen atau realisasi gagal → bagian itu `null` + `section_failed:<nama>`; bagian lain tetap. Ringkasan gagal → `error` tanpa angka.
- `freshness`: aturan §6.2 diimplementasikan (kripto >60 mnt, kurs >24 jam, saham >1 hari bursa). **Sheet tidak menyimpan waktu harga/kurs**, jadi `price_as_of`/`fx.as_of` = `null` dan `freshness` portofolio selalu `unknown` sampai ada sumber waktu (lihat §6). Cashflow dibaca langsung: `source_as_of.cashflow = generated_at`, `fresh`.
- Dividen dan realisasi: `items` hanya 50 terakhir (batas Query); `items_total` dan `items_truncated` menandai pemotongan, total tetap penuh dari sheet. `per_share` dividen berskala IDR 0 sesuai kontrak (pecahan per lembar dibulatkan).

## 3. Bukti uji (TEMP, 19 Des 2026)

| Uji | Hasil |
| :--- | :--- |
| Unit proyeksi (fixture sintetis `DEMO*`) | `node tests/alana/test_app_read_core.js`: 30 tes lulus. Mencakup ok, partial (koin tanpa harga, kurs hilang, bagian gagal), empty, error tanpa angka, nol aktual vs `null`, 8 desimal, `revision` stabil/berubah, halaman 1/2/terakhir, `limit`, HMAC (sah, salah, kedaluwarsa, ±300 detik, badan diubah) |
| Paritas portofolio vs Investment Query (data nyata, hanya hasil cek yang dicatat) | Eksekusi TEMP 4549: **49 pengecekan, 0 selisih** (angka segmen, tiap posisi, dividen, realisasi). Status `partial`, alasan `price_missing`, cakupan 9/10, satu koin tanpa harga bernilai `null`, agregat kripto parsial sama dengan jumlah posisi ternilai |
| Paritas cashflow vs Cashflow Query live (sheet uji sintetis) | Eksekusi 4553 dan 4527/4555: total, jumlah transaksi, total per kategori, dan `ref` sama untuk `this_month` dan `last_month` |
| Webhook: tiap op sukses | `summary` 4527/4555, `transactions` 4529/4612/4614, `transaction` 4545 (ada) dan 4547 (404), `portfolio` 4531/4549 |
| Webhook: penolakan | tanda tangan salah 4539, kedaluwarsa 4538, dari masa depan 4540, header hilang 4542: semua ke `Respond Unauthorized` (401). Op salah 4543 dan `limit` 101 (4616): 200 `invalid_request` |
| Auth Bearer salah (401 dari node webhook) | **Tidak dapat diuji** lewat MCP (eksekusi manual melewati lapis Header Auth). Konfigurasi webhook identik dengan App Intake (kredensial Header Auth sama). Uji `curl` saat Fase 3 |
| Addendum SUP-02 | Eksekusi 4612 (halaman 1: 10 item, `next_offset=10`), 4614 (halaman terakhir: 6 item, `next_offset=null`), `revision` identik; `revision` berubah untuk transaksi baru/dikoreksi/dihapus (unit) |
| Latensi p90 (4 permintaan serentak, batas gateway; ms, durasi eksekusi n8n) | `portfolio` n=8: median ≈ 2160, **p90 ≈ 2550**, maks 2550. `summary` n=8: median ≈ 1130, p90 ≈ 2445 (satu putaran dingin; selain itu ≤ 1275). `transactions` n=7: median ≈ 1200, p90 ≈ 2057 (putaran dingin). Semua di bawah batas internal 4 detik dan timeout gateway 5 detik. Ukuran sampel kecil; ulangi p90 saat uji `curl` Fase 3 |
| Data eksekusi tidak tersimpan | Setelah `saveDataSuccessExecution=none`, `saveDataErrorExecution=none`, `saveManualExecutions=false`, eksekusi 4618 tidak muncul di daftar eksekusi, begitu pula sub-eksekusi salinan Cashflow yang juga diset `none`. Hanya eksekusi helper (pengaturan bawaan) yang tercatat |

## 4. Temuan yang butuh keputusan

1. **Sub-eksekusi tool live tetap menyimpan data.** Pengaturan `none` di App Read **tidak** diwariskan: setiap panggilan ke Investment Query dan Cashflow Query live membuat eksekusi mode `integrated` lengkap dengan data node (terbukti: 3 eksekusi Investment Query per panggilan portofolio, dengan data tersimpan). Itu berarti angka keuangan masuk riwayat eksekusi n8n pada setiap pembacaan App. **Mitigasi yang sudah terbukti** pada salinan uji: menyetel `saveDataSuccessExecution=none` dan `saveDataErrorExecution=none` pada tool yang dipanggil menghentikan penyimpanan sub-eksekusi. Menerapkannya pada tool live mengubah tool produksi (dipakai juga oleh Cluster Finance di Chat), jadi butuh izin owner. Konsekuensi: eksekusi Chat Query tidak lagi bisa dibuka untuk debugging. Alternatif: pangkas retensi eksekusi.
2. **`export_raw.rows` di Cashflow Query live tidak memuat `ref` dan `row_number`**, sedangkan `transaksi[]` dibatasi 50 baris. Tanpa `ref`, `finance.transactions` dan `finance.transaction` tidak bisa memenuhi kontrak (ID UUID, halaman sampai 100). Uji memakai salinan TEMP dengan satu selisih: `...nominal: r.nominal, ref: r.ref, row_number: r.row_number` pada `export_raw.rows`. Patch ini aditif dan kompatibel dengan Export Document. **Perlu izin owner untuk memutakhirkan Cashflow Query live.**
3. **Waktu harga dan kurs tidak ada di sheet** → `freshness` portofolio `unknown`. Pilihan: tambah sel waktu pembaruan (mis. di Portofolio Total) dan baca lewat Investment Query, atau terima `unknown` dan App menampilkan tanpa label kesegaran.
4. Gangguan Google Sheets pada salah satu tool sudah ditangani (`section_failed`, `read_unavailable`), tetapi tidak ada retry otomatis di App Read (Cashflow Query sudah retry 3×).

## 5. Urutan go-live (semua langkah butuh izin owner)

1. Putuskan butir §4.1 dan §4.2. Jika disetujui, ubah tool live (patch `export_raw`; opsional `none` pada pengaturan tool) dan catat versinya.
2. Pastikan env n8n: `NODE_FUNCTION_ALLOW_BUILTIN=crypto` dan `HYERA_APP_HMAC_SECRET` (sudah dipakai App Intake; tidak ada rahasia baru). Pastikan blok cloudflared `/webhook/hyera-app-*` sudah mengizinkan path baru (lihat catatan di deskripsi App Intake).
3. Impor `hyera_app_read.json` (nonaktif), periksa ID workflow tool dan kredensial Header Auth, periksa pengaturan eksekusi (`none`), simpan.
4. Publish **Hyera App Read** (saat itu satu-satunya perubahan Core). Gateway `GATEWAY_FINANCE_READ_ENABLED` tetap `0` sampai uji `curl` selesai.
5. Uji `curl` dari server dengan token uji, keluaran disalurkan ke `jq '.status, .freshness'` saja. Uji 401 untuk Bearer salah. Bandingkan paritas dengan Chat. Ulangi p90.
6. Aktifkan gateway (`GATEWAY_FINANCE_READ_ENABLED=1`) sesuai runbook gateway.

**Rollback:** unpublish **Hyera App Read** (n8n menjawab 404 pada webhook; gateway memetakan ke `read_unavailable`) dan/atau `GATEWAY_FINANCE_READ_ENABLED=0`. Patch Cashflow Query bersifat aditif; bila ingin dikembalikan, pulihkan versi sebelumnya dari riwayat versi n8n. PA, Cluster, Astrid, dan tool tulis tidak diubah oleh paket ini.

## 6. Yang perlu disiapkan owner

- Keputusan §4.1 (pengaturan simpan eksekusi tool live atau pangkas retensi) dan §4.2 (patch `export_raw`).
- Keputusan §4.3 (sumber waktu harga/kurs) bila `freshness` bermakna diperlukan di App.
- Token uji gateway dan jendela waktu untuk uji `curl` Fase 3.

## 7. Go-live produksi (CORE-APPREAD-02, 19 Des 2026) — selesai

Izin owner: tambal Cashflow Query, setel simpan-eksekusi `none` pada dua tool Query, publish App Read. Freshness `unknown` diterima untuk versi ini.

| Objek | ID | Sebelum | Sesudah |
| :--- | :--- | :--- | :--- |
| Hyera Tool - Cashflow Query | `UdYsnj0M8MGS8iYq` | versi aktif `6be8e997-c408-4627-a4d4-6e72fad50c05`, simpan eksekusi bawaan | versi aktif `c3ffadce-6db4-4302-850e-d3aaffa718d8`; `export_raw.rows` + `ref`, `row_number` (aditif); `none`/`none` |
| Hyera Tool - Investment Query | `mE3UzSjcvT1LGRdm` | `fc06ff81-d15d-4d30-bcd2-b9040f1a04cc`, bawaan | versi sama `fc06ff81...` (hanya pengaturan); `none`/`none` |
| Hyera App Read (baru) | `4ZCzc4hyooJoArVv` | - | aktif, versi `25a007e8-0a44-4caf-be68-c99dac6a5937`; path `hyera-app-read`; kredensial Header Auth sama dengan App Intake; `none`/`none`, `saveManualExecutions=false` |

**Regresi Chat (Cashflow Query non-export, input sama, sheet uji sintetis):** eksekusi harness 4620 setelah patch: kunci keluaran sama seperti sebelum patch (`status, filter, statusData, jumlah_transaksi, total_*, selisih, per_kategori, per_akun, ditampilkan, transaksi, pesan`), 16 transaksi, total/kategori/akun identik dengan hasil pra-patch (4553: Rp41.813; Makan & Minum 27.000, Lainnya 12.813, Uji Kesehatan 1.000, Belanja 1.000). Satu-satunya perbedaan: tiap item `transaksi[]` kini juga memuat `ref` dan `row_number` (kunci tambahan; `transaksi[]` sudah memuatnya sejak v0.3.1), dan `export_raw` tidak muncul pada mode non-export.

**Uji produksi per op** (webhook produksi lewat `http://localhost:5678/webhook/hyera-app-read` dengan Bearer asli dan HMAC asli; probe sub-workflow tanpa simpan data, hanya status/hitungan; eksekusi pemanggil 4645):

| Kasus | Hasil | Latensi (ms) |
| :--- | :--- | :--- |
| summary | 200 `finance.summary/1` ok, fresh, ada `revision` | 2507 (dingin), 1687 |
| transactions hal. 1 (limit 10) | 200 ok, 10 item semua ber-`ref`, `next_offset=10`, total 38 | 1313, 1241 |
| transaction tidak ada | **404** `not_found` | 1204 |
| portfolio | 200 `partial`, `price_missing`, cakupan 9/10, `freshness=unknown` | 2167, 1888 |
| op salah | 200 `invalid_request` | 89 |
| tanda tangan salah | **401** | 101 |
| tanpa Bearer | **403** (Header Auth n8n menolak sebelum workflow) | 31 |

Setelah penyetelan `none`, tidak ada eksekusi baru untuk App Read, Cashflow Query, maupun Investment Query (pencarian eksekusi sejak 16:37Z kosong; hanya eksekusi probe/harness yang tercatat).

**Catatan:**
- URL publik `https://hyera.my.id/webhook/hyera-app-read` dan `.../hyera-app-intake` dari dalam server n8n sama-sama menjawab 404 (kemungkinan aturan cloudflared untuk klien dari server); uji dilakukan lewat `localhost:5678`. Verifikasi dari luar (gateway) tetap perlu pada uji `curl` Fase 3.
- Bearer salah menghasilkan **403**, bukan 401 (perilaku Header Auth n8n); gateway sebaiknya memperlakukan 401/403 sebagai `unauthorized`.
- Penghapusan eksekusi uji 4507-4555: **belum dilakukan**, MCP n8n tidak menyediakan penghapusan eksekusi (butuh UI n8n atau API/DB oleh owner). Eksekusi 4507-4555 milik TEMP/salinan dan sub-eksekusinya (mode `integrated`) masih menyimpan data uji (portofolio nyata dan cashflow uji). Rentang eksekusi sub-tool live sampai 4609 juga ikut tersimpan sebelum penyetelan `none`. Hapus manual lewat UI: Executions, filter workflow TEMP/Investment Query/Cashflow Query, rentang 16:20-16:32Z (19 Des), lalu pangkas retensi.

**Rollback produksi:** (1) unpublish `4ZCzc4hyooJoArVv`; (2) bila perlu, pulihkan Cashflow Query ke versi `6be8e997-c408-4627-a4d4-6e72fad50c05` lewat riwayat versi n8n; (3) kembalikan simpan-eksekusi tool ke bawaan hanya bila owner mau. TEMP uji sudah diarsipkan.
