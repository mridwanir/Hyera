# 📍 HYERA — Status Rilis Komponen

> Satu sumber status untuk Core, Gateway, App, dan Desain. Dokumen lain cukup menautkan ke sini.
> Aturan: **hanya versi yang sudah punya Git tag yang berstatus `RELEASED`.** Versi tanpa tag ditulis apa adanya (`VERIFIED`, `ARCHIVED`, `SEDANG BERJALAN`).

| Atribut | Keterangan |
| :--- | :--- |
| Diperbarui | 29 Desember 2026 (tag terakhir: `app-v0.4.2` pada 29 Desember 2026) |
| Cara memperbarui | Pada commit yang sama dengan pembuatan tag: ubah baris versi itu menjadi `RELEASED` (tag, commit, tanggal), lalu perbarui bagian *Sedang berjalan* dan *Matrix kompatibilitas*. Lihat checklist "Sinkron dokumen" di [aturan-pengembangan.md](aturan-pengembangan.md). |
| Cek otomatis | `sh scripts/check_docs_status.sh` mendaftar dokumen yang masih menyebut versi ber-tag sebagai belum rilis. |
| Rincian rilis | [CHANGELOG.md](../CHANGELOG.md) · Temuan: [findings.md](findings.md) · Roadmap: [versioning.md](versioning.md) |

Kolom **commit** adalah commit yang ditunjuk tag (`git rev-list -n1 <tag>`). **Tanggal** adalah tanggal tag dibuat.

---

## Sedang berjalan

| Komponen | Versi | Status | Dokumen |
| :--- | :--- | :--- | :--- |
| Core | `v0.4.0` | Astrid "Executive Morning", diperluas 18 Des 2026 menjadi "Astrid Sekretaris" ([astrid.md §12](astrid/astrid.md)): registry, rencana harian beralasan + Morning Briefing, saran blok waktu, status proyek berbasis bukti. Keputusan owner AS1–AS5 disetujui 15 Des 2026; Fase 1–3 live, hotfix `F-ALANA-76..78` (17 Des 2026), tahap A–E live per 19 Des 2026. **Observasi 21–27 Des 2026**; tag `v0.4.0` sesudahnya | [astrid.md](astrid/astrid.md), [agent-prompt-v0.4.0](astrid/agent-prompt-v0.4.0.md) |
| App | — | Tidak ada rilis App yang sedang dikerjakan; `app-v0.4.2` dirilis 29 Des. Rancangan notifikasi (`gateway-v0.5.0`/`app-v0.5.0`) disetujui | [notification-design.md](app/notification-design.md) |
| Desain App | — | Tidak ada pekerjaan aktif. Kebutuhan kontrak terbuka `app-design-v2.0` di [progres](app/app-design-v2.0-progress.md) | — |

Berikutnya: tag Astrid `v0.4.0` setelah observasi; selama observasi hanya rancangan ([ADR-ROADMAP-002](roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md)): kartu Keuangan di Home (VD-B37, [rancangan](app/design/home-finance-card.md); dirilis di `app-v0.4.1`) dan notifikasi ([draf](app/notification-design.md)). Sesudah tag: perencanaan mingguan lintas proyek ([ADR-ROADMAP-003](roadmap/ADR-ROADMAP-003-perencanaan-mingguan-lintas-proyek.md)). Uji `F-ALANA-58` dari App saat dipakai sehari-hari.

---

## Core (n8n, tag `vX.Y.Z`)

| Versi | Codename / isi | Status | Tag → commit | Tanggal | Dokumen bukti |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `v0.3.13` | Alana — jurnal investasi baca dan tulis: `Investment Query`, `Log Investment v2.1` (beli, jual, tukar koin, dividen, hapus, koreksi, cek jurnal), guard investasi di `Log Cashflow`, prompt Cluster Fase 2H; v1/v2 dinonaktifkan. Uji owner lulus 19 Des 2026; jalur tulis pasca-Fase 2H diamati saat tulis berikutnya. Versi live: Investment Query `fc06ff81`, Log Investment v2.1 `016d3ab0`, Cluster `94532140`, Log Cashflow `eb1fa4be`, PA `fd57f183`; rollback di [alana/v0.3.13-design.md §16.13](alana/v0.3.13-design.md) | RELEASED | `v0.3.13` → `2b36d7d` | 2026-12-19 | [alana/v0.3.13-design.md](alana/v0.3.13-design.md) |
| `v0.3.12` | Alana — pintu berkas dan voice note dari App: lampiran App memakai ulang ekstraktor Telegram, arsip ke `Hyera/app` (`F-ALANA-68`), transkrip voice note tersimpan (`F-ALANA-71`) | RELEASED | `v0.3.12` → `fe4b35a` | 2026-12-15 | [alana/v0.3.12-design.md](alana/v0.3.12-design.md) |
| `v0.3.11` | Alana — pengaman konfirmasi 7 tool tulis: konfirmasi tidak hangus saat penulisan pasti gagal (maks 3 percobaan), hasil tidak pasti tidak dibuka ulang, "ya" kedua tidak menulis dobel (`F-ALANA-06b`, `F-ALANA-65`); Update Task Status memvalidasi jenis konfirmasi dan gate gagal tertutup (`F-ALANA-11`) | RELEASED | `v0.3.11` → `243f612` | 2026-12-13 | [alana/v0.3.11-design.md](alana/v0.3.11-design.md) |
| `v0.3.10` | Alana — rujukan "ini/itu" pada balasan: kutipan netral pesan yang dibalas masuk ke input Agent (D1, `F-ALANA-58`); jalur konfirmasi tidak berubah. Efek perbaikan belum terbukti (kegagalan lama tidak tereproduksi), App belum diuji | RELEASED | `v0.3.10` → `61a714a` | 2026-12-13 | [alana/v0.3.10-design.md](alana/v0.3.10-design.md) |
| `v0.3.9` | Alana — konteks pesan yang dibalas (App dan Telegram), "ya" ke pesan non-pratinjau tidak mengikat konfirmasi (`F-ALANA-55`); ikut dirilis: pesan proaktif disusun kode (`F-ALANA-60`). Known issue rujukan "ini/itu" (`F-ALANA-58`) | RELEASED | `v0.3.9` → `77f569f` | 2026-12-12 | [alana/v0.3.9-design.md](alana/v0.3.9-design.md) |
| `v0.3.8` | Alana — Personal Knowledge Retrieval (RAG): pencarian dokumen Drive `Hyera` + Brain Dump bersitasi | RELEASED | `v0.3.8` → `461292b` | 2026-12-08 | [alana/v0.3.8-design.md](alana/v0.3.8-design.md) |
| `v0.3.7` | Alana — konfirmasi deterministik (ya/batal langsung, pratinjau dari sistem) & Export dokumen | RELEASED | `v0.3.7` → `269918f` | 2026-12-08 | [alana/v0.3.7-design.md](alana/v0.3.7-design.md) |
| `v0.3.6` | Alana — konfirmasi andal + pintu App (`Hyera App Intake`) | RELEASED | `v0.3.6` → `f06dcf5` | 2026-12-07 | [alana/v0.3.6-design.md](alana/v0.3.6-design.md) |
| `v0.3.5` | Alana — hotfix kategori cashflow & latensi | RELEASED | `v0.3.5` → `5e2341e` | 2026-12-07 | [alana/v0.3.5-design.md](alana/v0.3.5-design.md) |
| `v0.3.4` | Alana — Google Drive `Hyera` | RELEASED | `v0.3.4` → `3a95050` | 2026-12-05 | [alana/v0.3.4-design.md](alana/v0.3.4-design.md) |
| `v0.3.3` | Alana — OCR & Image Understanding | RELEASED | `v0.3.3` → `543256b` | 2026-12-05 | [alana/v0.3.3-design.md](alana/v0.3.3-design.md) |
| `v0.3.2` | Alana — Spreadsheet Intelligence | RELEASED | `v0.3.2` → `baa2bbd` | 2026-12-04 | [alana/v0.3.2-design.md](alana/v0.3.2-design.md) |
| `v0.3.1` | Alana — Cashflow Correction & Category Governance | RELEASED | `v0.3.1` → `f2aac60` | 2026-12-03 | [alana/v0.3.1-design.md](alana/v0.3.1-design.md) |
| `v0.3.0` | Alana — Document Intake & PDF Intelligence | RELEASED | `v0.3.0` → `93e9f44` | 2026-12-03 | [alana/v0.3.0-implementation-fase2-6.md](alana/v0.3.0-implementation-fase2-6.md) |
| `v0.2.5` | Alya — Production Reliability Gate & Alya Lock | RELEASED | `v0.2.5` → `70a80f0` | 2026-11-30 | [alya/v0.2.5-regression-025-10.md](alya/v0.2.5-regression-025-10.md) |
| `v0.2.4` | Alya — Expanded Financial & Proactive Intelligence | VERIFIED (tanpa tag) | — | 2026-11-27 | [CHANGELOG.md](../CHANGELOG.md), [versioning.md §3.5](versioning.md) |
| `v0.2.3` | Live MCP (eksperimen) | ARCHIVED / RESERVED | — | — | [CHANGELOG.md](../CHANGELOG.md) |
| `v0.2.2` | Alya — Modular Tool Clustering | RELEASED | `v0.2.2` → `126d86e` | 2026-11-25 | [CHANGELOG.md](../CHANGELOG.md) |
| `v0.2.0`–`v0.2.1` | Alya — Persistent Memory & Domain Isolation | VERIFIED / historical (tanpa tag) | — | — | [CHANGELOG.md](../CHANGELOG.md) |
| `v0.1.0` | Agnes — Personal Assistant Foundation | RELEASED | `v0.1.0` → `f7a10bd` | 2026-11-21 | [CHANGELOG.md](../CHANGELOG.md) |

## Gateway (`services/gateway/`, tag `gateway-vX.Y.Z`)

| Versi | Isi | Status | Tag → commit | Tanggal | Dokumen bukti |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `gateway-v0.4.0` | Finance baca-saja untuk App: `GET /api/v1/finance/summary\|transactions\|transactions/{ref}\|portfolio`, amplop baca, cache memori 5 menit, log tanpa angka; Core **Hyera App Read** (`4ZCzc4hyooJoArVv`) + patch Cashflow Query `c3ffadce`, tool baca tanpa simpan data eksekusi. Deploy + smoke test owner 20 Des 2026 (semua op 200, `upstream_auth` 0, 422 periode salah); portofolio `partial`/`price_missing`, `freshness` `unknown` (sheet belum punya waktu harga) | RELEASED | `gateway-v0.4.0` → `5152e71` | 2026-12-20 | [app/gateway-v0.4-progress.md](app/gateway-v0.4-progress.md), [app/gateway-v0.4-deploy.md](app/gateway-v0.4-deploy.md), [app/golive/app-read-golive.md](app/golive/app-read-golive.md) |
| `gateway-v0.3.0` | Titipan berkas dan voice note dari App (`/uploads`, lampiran di pesan/job/riwayat, listener internal 8081, sapuan 24 jam, job berlampiran 420 dtk); deploy 15 Des 2026 | RELEASED | `gateway-v0.3.0` → `1ac8211` | 2026-12-15 | [app/gateway-v0.3-progress.md](app/gateway-v0.3-progress.md), [app/gateway-v0.3-deploy.md](app/gateway-v0.3-deploy.md) |
| `gateway-v0.2.0` | Chat async (`POST /messages`, job, cancel, riwayat), idempotency, dispatcher HMAC ke n8n | RELEASED | `gateway-v0.2.0` → `f06dcf5` | 2026-12-07 | [app/gateway-v0.2-progress.md](app/gateway-v0.2-progress.md), [app/gateway-v0.2-design.md](app/gateway-v0.2-design.md) |
| `gateway-v0.1.0` | Health, pairing QR sekali pakai, token sesi, `me`, logout, CLI | RELEASED | `gateway-v0.1.0` → `fbe9c3e` | 2026-12-04 | [app/gateway-v0.1-design.md §12](app/gateway-v0.1-design.md) |

## App (`apps/hyera_app/`, tag `app-vX.Y.Z`)

| Versi | Isi | Status | Tag → commit | Tanggal | Dokumen bukti |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `app-v0.4.2` | Visualisasi Finance: batang pemasukan/pengeluaran dan per kategori, donat Saham/Kripto, batang hasil per posisi, mini-batang di kartu Keuangan Home; tanpa request atau dependensi baru | RELEASED | `app-v0.4.2` | 2026-12-29 | [app/app-v0.4-progress.md](app/app-v0.4-progress.md), [design/finance-visualization-extension.md](app/design/finance-visualization-extension.md) |
| `app-v0.4.1` | Kartu Keuangan di Home (VD-B37): tersamar bawaan tanpa request saat Home tampil, ketuk mata memuat selisih bulan ini dan nilai portofolio, mata Home terpisah dari Finance; cache memori bersama 5 menit untuk S08; `F-APP-31` (subjudul More), `F-APP-32` (batas 2 baca Finance + satu ulangan `503` dengan `Retry-After`) | RELEASED | `app-v0.4.1` → `39e4ad0` | 2026-12-20 | [app/app-v0.4-progress.md](app/app-v0.4-progress.md), [design/home-finance-card.md](app/design/home-finance-card.md) |
| `app-v0.4.0` | Finance baca-saja di atas `gateway-v0.4.0`: S08 ringkasan/kategori/transaksi (paging), kartu Portofolio, S08a detail transaksi, S08b pager 5 halaman (Total·Kripto·Saham·Dividen·Terealisasi) dengan bilah bawah; privasi D1–D3 (tersamar bawaan, ikon mata, reset saat latar belakang), +/− hijau/merah; tanpa data Finance di disk/log | RELEASED | `app-v0.4.0` → `9fc896b` | 2026-12-20 | [app/app-v0.4-progress.md](app/app-v0.4-progress.md), [design/finance-portfolio-extension.md](app/design/finance-portfolio-extension.md) §12–§14 |
| `app-v0.3.2` | Voice note (rekam, Dengar ulang, kirim; transkrip di bubble) dan penyegaran Chat: jam di bubble, pemisah hari, tombol ke pesan terbaru dengan badge, kotak tulis gaya WhatsApp (mic ↔ Kirim, `F-APP-30`) | RELEASED | `app-v0.3.2` → `1d0d3a1` | 2026-12-18 | [app/app-v0.3-progress.md](app/app-v0.3-progress.md) |
| `app-v0.3.1` | Lampiran (kamera, galeri, berkas; unggah dengan progres, Batal, Kirim ulang, polling 420 dtk) dan Bagikan dari aplikasi lain lewat kode native (teks, tautan, foto, PDF; `singleTask`, satu jendela) | RELEASED | `app-v0.3.1` → `ac52aaf` | 2026-12-16 | [app/app-v0.3-progress.md](app/app-v0.3-progress.md) |
| `app-v0.3.0` | Aurora Shell: lima tujuan (Home · Planner · HYERA · Activity · More), drawer di Chat (menu kiri, tanpa tombol Kembali — keputusan owner), material Aurora + "Kurangi efek", Home dengan draf bersama Chat, placeholder "Segera hadir" + Mode contoh | RELEASED | `app-v0.3.0` → `c1112d5` | 2026-12-15 | [app/app-v0.3-progress.md](app/app-v0.3-progress.md) |
| `app-v0.2.2` | Chip sumber dokumen D7 (parser 51/51 kasus §D7-E, catatan `partial`), Tulis ulang tidak menimpa draf (VD-B22), `F-APP-26`; ikon dan menu bawah mengikuti prototype | RELEASED | `app-v0.2.2` → `7bf4d85` | 2026-12-13 | [app/app-v0.2-progress.md](app/app-v0.2-progress.md) |
| `app-v0.2.1` | Balas pesan HYERA tertentu (menu, geser, bar kutipan, kutipan di bubble, lompat ke pesan asli) + "Kirim tanpa kutipan" (`F-APP-23`) | RELEASED | `app-v0.2.1` → `07f91b1` | 2026-12-12 | [app/app-v0.2-progress.md](app/app-v0.2-progress.md) |
| `app-v0.2.0` | Chat yang andal: status per pesan, kirim ulang aman, salin/pilih teks, posisi baca + "Pesan baru", tema tersimpan, Chat layar penuh (R8); APK rilis bertanda tangan kunci owner (`F-APP-04`) | RELEASED | `app-v0.2.0` → `f528362` | 2026-12-09 | [app/app-v0.2-progress.md](app/app-v0.2-progress.md) |
| `app-v0.1.5` | Gate fondasi `APP-G01`–`G08` semua PASS, `ADR-APP-001`–`005` `Accepted`; UX chat (F-APP-18/19), tautan bisa diketuk dan berlabel (F-APP-20/21), versi App benar (F-APP-22) | RELEASED | `app-v0.1.5` → `a0e7317` | 2026-12-08 | [app/app-v0.1.5-gate-checklist.md](app/app-v0.1.5-gate-checklist.md), [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |
| `app-v0.1.4` | Chat teks nyata ke Core, konfirmasi Ya/Batal, Hentikan, riwayat; membawa redesign `app-design-v1.0` | RELEASED | `app-v0.1.4` → `f06dcf5` | 2026-12-07 | [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |
| `app-v0.1.3` | Pairing QR + token opaque ke `gateway-v0.1.0`, Settings/Logout | RELEASED | `app-v0.1.3` → `fdef108` | 2026-12-04 | [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |
| `app-v0.1.2` | Repository + Dio + mock sintetis + contract test `/api/v1` | RELEASED | `app-v0.1.2` → `4624de9` | 2026-12-03 | [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |
| `app-v0.1.1` | Shell UI Home/Chat/Settings, navigasi, state | RELEASED | `app-v0.1.1` → `6d5967a` | 2026-12-03 | [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |
| `app-v0.1.0` | Init proyek Flutter, lint, smoke test, debug build | RELEASED | `app-v0.1.0` → `c5e4981` | 2026-12-03 | [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |

**ADR App:** `ADR-APP-001`–`005` `Accepted` (`003`–`005` disahkan owner 8 Desember 2026, commit `4f8e2e7`). **Gate** sesudah `app-v0.1.4`: `APP-G04`, `APP-G07` PASS; `APP-G05`, `APP-G06`, `APP-G08` sebagian; rincian dan `APP-G01`–`G03` di [app/README.md §3](app/README.md).

## Desain App (`docs/app/design/`, tag `app-design-vX.Y`)

| Versi | Isi | Status | Tag → commit | Tanggal | Dokumen bukti |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `app-design-v2.0` | Aurora Hybrid (Slice A–C): lima tujuan, Chat + drawer, placeholder + Mode contoh, material dari pengukuran HP, Planner/Activity/kluster More hanya baca, header Chat keputusan owner | RELEASED (desain; implementasi awal `app-v0.3.0`) | `app-design-v2.0` → `7793327` | 2026-12-15 | [app/app-design-v2.0-progress.md](app/app-design-v2.0-progress.md), [app/design/CHANGELOG.md](app/design/CHANGELOG.md) |
| `app-design-v1.3` | Perbaikan parser chip sumber D7 (T1–T9 dari `HYERA-COLLAB-005`: tautan/URL/kode dilindungi, kurung bersarang, spasi, kelompok sitasi, label yatim, `partial`), 51 contoh sintetis, aksesibilitas chip, VD-B22 Tulis ulang vs draf, VQA-50–59 | RELEASED (desain; implementasi `app-v0.2.2`) | `app-design-v1.3` → `f3fb643` | 2026-12-12 | [app/app-design-v1.3-progress.md](app/app-design-v1.3-progress.md), [app/design/CHANGELOG.md](app/design/CHANGELOG.md) |
| `app-design-v1.2` | Chip sumber bertipe `hlm.`/`bagian` (D7, keputusan owner 8 Des 2026) dengan aturan parser, 29 contoh sintetis, VQA-42–49; backlog desain dirapikan | RELEASED (desain; implementasi `app-v0.2.2`) | `app-design-v1.2` → `c354c2f` | 2026-12-09 | [app/app-design-v1.2-progress.md](app/app-design-v1.2-progress.md), [app/design/CHANGELOG.md](app/design/CHANGELOG.md) |
| `app-design-v1.1` | App v0.2 — chat andal: status per pesan, kirim ulang aman, salin, posisi baca, tema tersimpan, balas, chip sumber, Chat layar penuh (D1–D7, R8) | RELEASED (desain; implementasi `app-v0.2.x`) | `app-design-v1.1` → `f400c33` | 2026-12-08 | [app/app-design-v1.1-progress.md](app/app-design-v1.1-progress.md), [app/design/CHANGELOG.md](app/design/CHANGELOG.md) |
| `app-design-v1.0` | *Pure Sanctuary* — tema light/dark, persona, ikon launcher, navigasi kapsul; dirilis ke pengguna lewat `app-v0.1.4` | RELEASED | `app-design-v1.0` → `b757869` | 2026-12-07 | [app/app-design-v1.0-progress.md](app/app-design-v1.0-progress.md), [app/design/README.md](app/design/README.md) |

---

## Matrix kompatibilitas

Kombinasi yang teruji. **Matrix ini kanonis** untuk semua rilis App. Matrix YAML di [app/README.md §4](app/README.md) dibekukan di `app-v0.2.2` dan hanya menjadi catatan historis.

| App | Build Android | Gateway | Core | Kontrak API | `text_chat` | Bukti |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- |
| `app-v0.4.2` | 15 | `gateway-v0.4.0` | `v0.3.13` + Hyera App Read (Astrid `v0.4.0` live, belum tag) | `/api/v1` + `finance/*`; tanpa perubahan kontrak | ✅ | uji HP owner dan log gateway 29 Des 2026 lulus; 1183 test lulus, `flutter analyze` bersih; gateway/Core/workflow tidak berubah ([CHANGELOG](../CHANGELOG.md)) |
| `app-v0.4.1` | 14 | `gateway-v0.4.0` | `v0.3.13` + Hyera App Read (Astrid `v0.4.0` live, belum tag) | `/api/v1` + `finance/*` (amplop baca, `gateway-v0.4` §4); tanpa perubahan kontrak | ✅ | uji HP owner 20 Des 2026 lulus; 1100 test lulus, `flutter analyze` bersih; gateway/Core/workflow tidak berubah ([CHANGELOG](../CHANGELOG.md)) |
| `app-v0.4.0` | 13 | `gateway-v0.4.0` | `v0.3.13` + Hyera App Read (Astrid `v0.4.0` live, belum tag) | `/api/v1` + `finance/*` (amplop baca, `gateway-v0.4` §4) | ✅ | uji HP owner 20 Des 2026: 12 butir fungsi lulus, UI fase4e diterima; 1039/1039 test, analyze bersih (diverifikasi supervisor) |
| `app-v0.3.2` | 12 | `gateway-v0.3.0` | `v0.3.13` (+ Astrid `v0.4.0` live, belum tag) | `/api/v1` + unggah + `type: voice` (`gateway-v0.3` §4.4b–§4.4c) | ✅ | uji HP owner 17–18 Des 2026: voice note suara asli + transkrip benar, W1–W4, `F-APP-30`; belum diuji di perangkat (diterima owner): izin mic ditolak/permanen, batas 2:00, telepon masuk; 857/857 test; Core `v0.3.13` diuji owner lewat App 19 Des 2026 (jurnal investasi) |
| `app-v0.3.1` | 11 | `gateway-v0.3.0` | `v0.3.12` (+ Astrid `v0.4.0` live, belum tag) | `/api/v1` + unggah (`gateway-v0.3` §4–§4.4c) | ✅ | uji HP owner 16 Des 2026: lampiran semua jenis, unggah 19 MB, mode pesawat + Kirim ulang, Bagikan termasuk dari WhatsApp (satu jendela, varian `singleTask`); 796/796 test |
| `app-v0.3.0` | 10 | `gateway-v0.2.0` | `v0.3.12` | `/api/v1` (tidak berubah) | ✅ | uji HP owner Fase 4 dan header Chat 15 Des 2026 (frame p90 raster 5,6 ms); 671/671 test |
| `app-v0.2.2` | 9 | `gateway-v0.2.0` | `v0.3.10` | `/api/v1` (tidak berubah) | ✅ | uji HP owner H17–H22 13 Des 2026 (App Intake eks `2917`, `2920`, `2923`, `2939`); 602/602 test |
| `app-v0.2.1` | 8 | `gateway-v0.2.0` | `v0.3.9` | `/api/v1` (`reply_to_message_id`, tidak berubah) | ✅ | uji HP owner H10–H16 9–12 Des 2026 (App Intake eks `2728`–`2777`; H12/H16 diterima owner); 514/514 test |
| `app-v0.2.0` | 7 | `gateway-v0.2.0` | `v0.3.8` | `/api/v1` (gateway-v0.2-design §4 + §4.7, tidak berubah) | ✅ | uji HP owner H1–H9 9 Des 2026 (APK rilis bertanda tangan); server: H2 eks `2718`/`2719`, H3 eks `2714`–`2717` (1 job, 1 tulis); 483/483 test |
| `app-v0.1.5` | 6 | `gateway-v0.2.0` | `v0.3.7`, `v0.3.8` | `/api/v1` (gateway-v0.2-design §4 + §4.7) | ✅ | uji HP owner 7–8 Des 2026 (F1–F4, U1–U8), 416/416 test; Core `v0.3.8`: uji owner lewat App 8 Des 2026 (K-01–K-07, [v0.3.8-design §9.7](alana/v0.3.8-design.md)) |
| `app-v0.1.4` | 5 | `gateway-v0.2.0` | `v0.3.6` | `/api/v1` (gateway-v0.2-design §4 + §4.7) | ✅ | uji HP owner ke server 7 Des 2026; 394/394 test |
| `app-v0.1.3` | 4 | `gateway-v0.1.0` | — (App belum memanggil Core; tag Core saat itu `v0.3.2`) | `/api/v1` (health, enroll, me, logout) | ❌ | smoke test gateway 31/31; 146/146 test |
| `app-v0.1.2` | 3 | — (mock) | — (mock) | `/api/v1` draft client | ❌ | 62/62 test, uji HP owner 3 Des 2026 |
| `app-v0.1.0`–`app-v0.1.1` | tidak dicatat | — | — | — | ❌ | [app/app-v0.1-progress.md](app/app-v0.1-progress.md) |

Telegram tetap menjadi channel utama dan fallback untuk semua kombinasi; App dan Telegram berbagi satu memori sejak `v0.3.6` + `gateway-v0.2.0`.
