# 👑 HYERA Roadmap — Baseline Aktual v0.2.4 Alya

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 3. Baseline aktual v0.2.4 Alya

**Status: VERIFIED — 11/11 skenario dinyatakan valid oleh pemilik proyek.**

Sumber baseline: dokumentasi dan export workflow v0.2.2 yang sebelumnya tersedia, rekap perkembangan v0.2.4, serta klarifikasi pemilik proyek pada 26 November 2026. Dua export v0.2.4 (`Hyera Weekly Review (v0.2.4 Alya).json` dan `Hyera Tool - WoW Analytics.json`) ditinjau secara statis pada revisi 27 November 2026, bersama klarifikasi pemilik tentang tool Finance dan awalan session key. Export terbaru Check-in, Personal Assistant dan cluster Finance/Workspace serta log pengujian live belum diperiksa ulang; status 11/11 berasal dari konfirmasi pemilik.

### 3.1 Kapabilitas aktual

| Area | Kondisi v0.2.4 |
| :--- | :--- |
| Interaction | Telegram text dan voice note melalui transkripsi; lokasi, foto, stiker yang belum didukung ditangani secara sopan, tidak dialihkan salah ke jalur voice. |
| Memory | PostgreSQL Chat Memory dengan context window 12 pesan; pesan check-in dan Weekly Review masuk ke memori percakapan personal; pertahankan kekhasan awalan literal `=` pada session key (lihat 3.8). |
| Workspace | Calendar, Google Tasks, Gmail, Brain Dump; create/read/update task, termasuk reschedule dan reopen. Task hanya ditutup bila pengguna menyatakan selesai. |
| Finance | Cashflow logging & reading dari Google Sheets, portofolio, market watchlist, standardisasi akun; Cashflow WoW dan Weekly Review lolos verifikasi pemilik. |
| Proactive | Check-in 12:00, 17:00, 20:00, 22:30 WIB; Morning Briefing tetap aktif. |
| Deterministic rules | Penentuan hari kerja, task jatuh tempo, dan ada/tidaknya transaksi dihitung dengan kode; LLM menarasikan pesan. |
| Context selection | Data task dan calendar hanya diberikan kepada model pada sesi yang membutuhkannya. |
| Telegram resilience | Fallback teks biasa apabila format pesan gagal tampil. |
| Observability | Alert error Telegram memuat nama workflow, node, ringkasan error, dan tautan eksekusi; dipasang pada Check-in, Personal Assistant, Morning Briefing; export Weekly Review juga menunjuk error workflow. |
| Runtime | n8n sebagai editor visual dan orchestration engine; model AI sebagai komponen yang dapat diganti setelah evaluasi. |

### 3.2 Jadwal operasional

| Waktu WIB | Workflow / perilaku |
| :--- | :--- |
| Minggu 22:00 | `Hyera Weekly Review (v0.2.4 Alya)` — cron `0 22 * * 0`, timezone `Asia/Jakarta`; rangkum cashflow, task dan agenda minggu berikutnya. Ada manual trigger untuk test. |
| 07:30 setiap hari | Morning Briefing — jadwal existing yang dipertahankan. |
| 12:00 setiap hari | Check-in; jika transaksi kemarin nol, tanyakan konfirmasi pengguna. |
| 17:00 setiap hari | Check-in progres dan arus kas sesuai aturan sesi. |
| 20:00 setiap hari | Check-in progres dan arus kas sesuai aturan sesi. |
| 22:30 setiap hari | Penutup pencatatan; jika besok hari kerja dan belum ada task, ingatkan membuat minimal satu task. |

Progres task hanya ditanyakan pada hari kerja, untuk task yang jatuh tempo hari ini atau sudah terlambat. Arus kas diperiksa setiap hari dengan konteks transaksi yang tercatat. Nol catatan **bukan bukti** bahwa pengguna tidak bertransaksi. Kegagalan membaca sumber data tidak boleh diartikan sebagai nol transaksi atau tidak ada tugas.

### 3.3 Workflow inventory dan konfigurasi agent

| Workflow / komponen | Status baseline |
| :--- | :--- |
| `Hyera Personal Assistant` | Aktif — entrypoint interaksi Telegram. |
| `Hyera Cluster - Workspace & Notes` | Aktif — spesialis produktivitas. |
| `Hyera Cluster - Finance & Market` | Aktif — spesialis keuangan. |
| `HYERA Morning Briefing` | Aktif. |
| Proactive Check-in | Aktif; nama file export terbaru belum dikonfirmasi. |
| `Hyera Tool - WoW Analytics` | Aktif menurut export; 3 node; sub-workflow read-only, dipanggil Finance Cluster. |
| `Hyera Weekly Review (v0.2.4 Alya)` | Aktif menurut export; 11 node; schedule + manual trigger, Calendar, Tasks, Sheets, kalkulasi mandiri, LLM, Telegram, Postgres memory. |
| Error alert handling | Terpasang pada Check-in, Personal Assistant, Morning Briefing menurut rekap; Weekly Review memiliki `errorWorkflow` pada settings. Isi handler belum diperiksa. |
| `HYERA Evening Wrap-Up` dan `HYERA Task Nudge` | Nonaktif, tidak dihapus; arsip rollback/historis. |
| `hyera_basic_chat` | Legacy, tercatat nonaktif dalam README lama. |

| Agent | Max iterations | Catatan |
| :--- | :---: | :--- |
| Personal Supervisor | **10** | Agent utama. |
| Workspace & Notes | **10** | Cluster produktivitas. |
| Finance & Market | **10** | Cluster keuangan. |
| Bapenda (legacy experiment) | **5** | Prompt belum diperbarui; bukan bagian target produk personal. |

Pemeriksaan v0.2.2 menemukan 9 leaf tools Workspace dan 6 Finance (15 total). Pemilik mengonfirmasi Finance kini memiliki **7 tools** (6 existing + 1 WoW). Workspace juga memiliki kapabilitas/tool reschedule dan reopen baru sesuai rekap. Jumlah leaf tools keseluruhan v0.2.4 belum dipastikan tanpa export cluster terbaru; jangan memasukkan workflow scheduler atau dua tool delegasi Supervisor sebagai leaf tools. ALYA-025-01 telah selesai menurut laporan Alya; inventory rinci tidak dilampirkan pada revisi ini. Jumlah tool aktual v0.2.5 tidak disimpulkan dari export lama; List Tasks dan Cashflow Query adalah penambahan/penggantian yang dilaporkan, bukan dasar menghitung total leaf tools baru.

### 3.4 Kontrak data cashflow existing

Sumber: Google Sheets `Hyera Personal Cashflow`, sheet `Transactions`.

| Kolom | Konvensi |
| :--- | :--- |
| `Tanggal` | Tanggal transaksi; normalisasi ke `YYYY-MM-DD`, WIB. |
| `Tipe` | `Expense` atau `Income`. |
| `Kategori` | Seed awal: Makan & Minum, Transportasi, Tagihan & Utilitas, Belanja, Hiburan, Operasional Project, Gaji & Freelance, Lainnya; sumber kebenaran = tabel Postgres `hyera_finance_dictionary` (dapat ditambah kategori baru lewat konfirmasi `v0.3.1`). |
| `Nominal` | Nilai rupiah numerik; arah ditentukan oleh `Tipe`. |
| `Keterangan` | Deskripsi transaksi. |
| `Akun` | Daftar baku per tipe transaksi, atau `Umum` jika tidak disebutkan. |

**Daftar akun sesuai rekap v0.2.4 (pertahankan ejaan existing):**

- Expense: `Cash`, `QRIS BJB`, `QRIS Jago`, `Bank Jago`, `Bank Saqu`, `Qris Bank Saqu`, `Gopay`, `Dana`, `Qris Dana`, `Qris Gopay`.
- Income: `Bank BJB`, `Bank Jago`, `Bibit Reksadana`, `Bibit Saham`, `Crypto`.
- Tidak disebutkan: `Umum`.

Normalisasi alias harus mengikuti kamus akun, bukan membuat nama baru secara bebas. Perubahan daftar akun merupakan perubahan kontrak data, bukan sekadar perubahan prompt.

### 3.5 Verification checklist — 11/11 PASS

- [x] Check-in 17:00 dan 20:00.
- [x] Reschedule Google Tasks.
- [x] Memori terhubung dengan pesan check-in.
- [x] Check-in 12:00 pada hari kerja, termasuk pertanyaan transaksi kemarin.
- [x] Check-in 22:30 dan reminder tugas besok.
- [x] Perilaku check-in pada akhir pekan.
- [x] Plain-text fallback Telegram.
- [x] Standardisasi akun transaksi, termasuk `Qris Gopay`.
- [x] Reopen task tanpa kesalahan status.
- [x] Cashflow WoW Analytics.
- [x] Automated Weekly Review.

Checklist ini **tidak perlu dibuka kembali sebagai pekerjaan yang belum selesai**. v0.2.5 melakukan regression dan hardening terhadap baseline yang sudah valid, bukan mengulang penilaian bahwa v0.2.4 belum lengkap.

### 3.6 Kontrak aktual — `Hyera Tool - WoW Analytics`

Export v0.2.4 adalah acuan kontrak existing, menggantikan rancangan `week_offset` dan `delta_pct` numerik pada blueprint lama. Tool tidak menggunakan LLM.

```mermaid
flowchart LR
    T[When Executed by Another Workflow] --> R[Read Cashflow] --> C[Compute WoW]
```

| Parameter `mode` | Rentang utama | Rentang pembanding |
| :--- | :--- | :--- |
| `minggu_ini` (default) | Senin minggu berjalan sampai tanggal hari ini WIB, inklusif | Senin minggu sebelumnya sampai hari yang sama |
| `minggu_lalu` | Senin–Minggu minggu terakhir yang selesai | Senin–Minggu satu minggu sebelumnya |

Implementasi membaca input `mode`, menurunkannya ke lowercase, dan hanya `minggu_lalu` memiliki cabang tersendiri; nilai lainnya masuk cabang default. Validasi enum eksplisit merupakan kandidat hardening, bukan perilaku existing. Pada mode berjalan, tanggal hari ini mungkin belum lengkap; hasil adalah transaksi yang tercatat sampai waktu query, bukan klaim perbandingan jam yang identik.

**Output existing:** `mode` berisi label periode, `periodeIni` dan `periodePembanding` berupa string tanggal `YYYY-MM-DD s/d YYYY-MM-DD`; `pengeluaran` dan `pemasukan` masing-masing berisi `ini`, `pembanding`, `perubahan`; `jumlahTransaksi` berisi dua count numerik; `perKategoriPengeluaran` berisi `kategori`, `periodeIni`, `periodePembanding`, `selisih`, `perubahan`; `hariTanpaCatatan` berisi daftar hari tanpa transaksi tercatat; `catatan` berisi `ok` atau jumlah baris bertanggal tidak terbaca. Nominal output diformat sebagai string rupiah, bukan angka mentah. Persentase menggunakan `Math.round` ke bilangan bulat dan tanda `+` untuk hasil nonnegatif.

| Kasus | `perubahan` pada tool WoW |
| :--- | :--- |
| Pembanding 0 dan utama 0 | `sama (keduanya 0)` |
| Pembanding 0 dan utama bukan 0 | `baru ada, periode pembanding 0` |
| Pembanding bukan 0 | String persentase bertanda, misal `+25%`, `-20%`, `+0%` |

**Baseline nol dikembalikan sebagai teks, bukan `null`.** Contoh sintetis kontrak (bukan data pengguna; tanggal hanya contoh):

```json
{
  "mode": "minggu lalu penuh (Senin-Minggu) vs minggu sebelumnya (Senin-Minggu)",
  "periodeIni": "2026-11-16 s/d 2026-11-22",
  "periodePembanding": "2026-11-09 s/d 2026-11-15",
  "pengeluaran": {"ini": "Rp100.000", "pembanding": "Rp80.000", "perubahan": "+25%"},
  "pemasukan": {"ini": "Rp0", "pembanding": "Rp0", "perubahan": "sama (keduanya 0)"},
  "jumlahTransaksi": {"ini": 2, "pembanding": 1},
  "perKategoriPengeluaran": [
    {"kategori": "Makan & Minum", "periodeIni": "Rp80.000", "periodePembanding": "Rp80.000", "selisih": "+Rp0", "perubahan": "+0%"},
    {"kategori": "Transportasi", "periodeIni": "Rp20.000", "periodePembanding": "Rp0", "selisih": "+Rp20.000", "perubahan": "baru ada, periode pembanding 0"}
  ],
  "hariTanpaCatatan": ["Selasa 17/11", "Rabu 18/11", "Kamis 19/11", "Sabtu 21/11", "Minggu 22/11"],
  "catatan": "ok"
}
```

Google Sheets dibaca dengan unformatted values dan formatted date strings; kode menerima serial date, ISO dan format tanggal garis miring melalui parser existing. `catatan` khusus tanggal tak terbaca, **bukan** audit penuh validitas semua baris. Parser nominal existing bersifat permisif: string dibersihkan dari karakter selain digit dan minus, nilai kosong menjadi 0. Validasi tipe/nominal/tanggal yang lebih ketat, batas integer, dan quality flags merupakan kandidat hardening/Amara, dengan fixture dan compatibility review. Net cashflow, rata-rata harian, breakdown per akun dan `delta_pct` numerik dari blueprint lama bukan field output tool ini. Jangan meminta LLM mengarang metrik tersebut. Jika kontrak machine-readable dibutuhkan kemudian, buat versi/adapter eksplisit tanpa merusak format existing.

### 3.7 Kontrak aktual — `Hyera Weekly Review (v0.2.4 Alya)`

Weekly Review **tidak memanggil** sub-workflow WoW pada export ini. Kalkulasi dilakukan langsung oleh `Build Weekly Review`. Jadwal Minggu 22:00 WIB membandingkan Senin–Minggu minggu berjalan dengan Senin–Minggu sebelumnya, berdasarkan catatan sampai waktu eksekusi. Jika dijalankan manual pada hari lain, perbandingan memakai rentang hari setara, seperti mode `minggu_ini`.

```mermaid
flowchart LR
    S[Weekly Review Schedule] --> E[Get Next Week Events]
    M[Run Manually - Test] --> E
    E --> T[Get Tasks] --> F[Read Cashflow] --> B[Build Weekly Review]
    B --> L[Compose Weekly Review] --> D[Send Telegram Weekly Review] --> P[Save Weekly Review to Chat Memory]
    O[OpenAI Weekly Model] -. model .-> L
    PG[(Postgres Chat Memory - Weekly)] -. memory .-> P
```

- Calendar: agenda minggu depan; Tasks: getAll dengan `showCompleted=true` dan limit 100; cashflow: sheet `Transactions`. Ketiga node sumber memiliki retry (3 percobaan, jeda 5 detik) dan `alwaysOutputData`. Audit limit/pagination untuk memastikan ringkasan tidak mengklaim cakupan penuh apabila data terpotong.
- `Build Weekly Review` menghasilkan `systemPrompt`, `userPrompt`, `memoryContext`, dan `debug` (periode, count, total, ringkasan). Ringkasan keuangan mencakup pemasukan/pengeluaran, count transaksi, top 3 kategori pengeluaran, hingga 2 kenaikan dan 2 penurunan, serta hari tanpa catatan. Ringkasan task mencakup selesai minggu berjalan, overdue, jatuh tempo minggu depan, tanpa tenggat; agenda minggu depan juga dirangkum.
- Persentase Weekly Review memakai label `sama (keduanya 0)` atau **`baru ada, minggu lalu 0`** saat pembanding nol. Perbedaan label dengan tool on-demand adalah kontrak existing; jangan disamakan diam-diam.
- Basic LLM chain menulis pesan plain text maksimal sekitar 16 baris, memakai angka yang sudah dihitung, tanpa aritmetika ulang. Telegram mengirim pesan; baru setelah pengiriman berhasil, memory manager memasukkan pesan dan konteks internal berisi referensi ID overdue task serta instruksi penanganan balasan.
- Weekly Review bukan perhitungan return investasi. Minggu berjalan pada Minggu pukul 22:00 masih bisa menerima transaksi sampai tengah malam. Data kosong berbeda dari kegagalan akses.

**Catatan technical debt (bukan kegagalan acceptance v0.2.4):** parser dan logika WoW diduplikasi antara dua workflow. ALYA-025-05/10 telah melakukan regression parity (5/5 dilaporkan pada 30 November 2026); tetap uji parity untuk tanggal/range, total, baseline nol, invalid rows, dan hari tanpa catatan; shared core dapat dipertimbangkan jika tetap kompatibel. Jangan refactor hanya demi menyamakan nama field. Audit pula `availableInMCP: true` pada kedua export sebelum membuka gateway Hermes; flag tersebut bukan bukti bahwa akses eksternal sudah aman atau harus diberikan.

### 3.8 Session key compatibility — awalan `=`

Klarifikasi pemilik: session key aktual memiliki awalan literal `=`. Export Weekly Review menyimpan expression berikut:

```text
==session:personal:{{ $env.TELEGRAM_CHAT_ID }}
```

Export Personal Assistant v0.2.2 menyimpan `=={{ $('Domain Router').first().json.session_key }}`. `=` pertama merupakan marker expression n8n; awalan tambahan harus dipertahankan sebagai bagian nilai efektif sesuai konfirmasi pemilik. Contoh bentuk key personal efektif: `=session:personal:<chatId>`. Format logis historis `session:{domain}:{chatId}[:{threadId}]` **bukan** alasan menormalisasi key produksi. Cabang thread dan expression Check-in terbaru perlu dicocokkan dengan export/database; jangan menganggap semua namespace sudah diverifikasi dari kedua export ini.

- **ALYA-025-03:** bind reply menggunakan `telegram_message_id`, chat/thread, task ID dan key efektif yang sama antara reactive, Check-in, dan Weekly Review; jangan hanya bergantung pada window 12. Jangan menghapus atau menambah awalan `=` secara otomatis.
- **ALYA-025-09:** backup tabel `hyera_chat_histories` beserta session ID persis byte-for-byte dan restore ke staging. Cocokkan count, sampel riwayat dan lookup dari ketiga jalur. Jangan trim/replace prefix ketika export/import. Migrasi nama key (jika diinginkan) harus melalui ADR, mapping collision-safe, verifikasi dan rollback terpisah.
- Hermes menggunakan namespace/session miliknya sendiri. Athena akan membuat mapping eksplisit antara session HYERA dan Hermes; key legacy tidak diubah demi format header Hermes. Chat memory Postgres tetap otoritatif untuk percakapan Telegram HYERA pada pilot.

---

### 3.9 Baseline rilis v0.2.5 — Alya Lock (30 November 2026)

**RELEASED, tag `v0.2.5`, 10/10 micro-goals ditutup, 0 blocker P0/P1**, berdasarkan laporan `docs/alya/alya.md` yang diberikan pemilik. Header, tabel hasil, dan checklist akhir lebih mutakhir daripada label `NEXT` yang tertinggal di §6 file tersebut. Ini adalah hasil yang dilaporkan, bukan audit ulang live atau pemeriksaan tag Git langsung.

| ID | Hasil implementasi / evidence ringkas | Implikasi untuk App |
| :--- | :--- | :--- |
| ALYA-025-01 | Inventory dan baseline freeze selesai. | Snapshot sebelum refactor channel. |
| ALYA-025-02 | Idempotent writes Log Cashflow, Create Task dan intake dedup diuji live. | Perlu perluasan identity/event key lintas channel, bukan duplikasi logic. |
| ALYA-025-03 | Reply binding Check-in ke task ID benar, live 27 Nov; key efektif ber-`=`. | Global reply reference dengan mapping Telegram dan App. |
| ALYA-025-04 | Guard Update Task Status, konfirmasi 3+ task, Create Calendar Event tervalidasi, konten tidak tepercaya, Gmail API aktif, regression lulus. | App tidak boleh bypass policy backend. |
| ALYA-025-05 | `ok/partial/empty_source/error`; WoW parity 5/5; List Tasks menggantikan Get many tasks; Cashflow Query deterministik; 127 uji lokal, Weekly Review 29 Nov 22.00 terkirim, 19 task selesai; F15 diperbaiki, F14 P3 backlog. | Data error tidak boleh ditampilkan sebagai nol; UI menampilkan status sumber, gunakan tool existing. |
| ALYA-025-06 | HTML ter-escape, fallback; PA dan Morning Briefing 49/49; Check-in/Weekly Review live 30 Nov. | Telegram formatter tetap adapter; App menggunakan teks/structured parts, tidak merender HTML Telegram sebagai markup bebas. |
| ALYA-025-07 | Error Alert v2, redaksi 42/42, 4 workflow error handler, rate limiter 30 menit fail-open, degraded alerts. | Correlation ID dan error aman pada App. |
| ALYA-025-08 | PA p50 19,1 s / p95 36,4 s; Workspace p50 7,0 s; Finance p50 8,9 s; 4+ LLM calls dan ~10k–13k token per single-cluster turn. Semua LLM membaca `OPENAI_MODEL` (gpt-6-luna); maxIterations 10 pada agent personal, pengurangan masih usulan. | Async job, progress, timeout/reconnect; optimasi berdasarkan benchmark, bukan sekadar streaming. |
| ALYA-025-09 | Backup SQLite + Supabase `pg_dump`, konfigurasi terenkripsi, checksum; restore drill 58 workflow, 418 baris Postgres (417 ber-`=`), RTO n8n 89 s/Postgres 39 s, RPO 24 jam; n8n dipin 2.48.7, bind editor localhost dan secure cookie. | Jangan expose editor; perlu backup gateway/identity/job mapping baru. |
| ALYA-025-10 | Regression 11 baseline + ≥30 skenario, tag final 30 Nov, 0 blocker P0/P1. | Jadikan release gate lintas channel, tidak membuka ulang Alya sebagai milestone NEXT. |

Jalur eksperimen kedinasan tetap legacy (batas terakhir terdokumentasi 5 iterasi); bukan prasyarat atau fitur App. Jadwal Weekly Review Minggu 22.00 dan kontrak WoW teks pada §3.6–3.7 dipertahankan sebagai baseline v0.2.4; hardening v0.2.5 menambahkan semantics sumber, bukan alasan mengganti kontrak tanpa audit. Jangan menganggap contoh JSON lama mencakup semua field baru. Export workflow v0.2.5, inventory rinci dan laporan gate terpisah belum diperiksa; `alya.md` merupakan sumber laporan terbaru.
