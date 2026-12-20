# Audit Konsistensi Dokumen — 20 Desember 2026 (DOC-STEW-00 Fase 0)

<!-- check-docs-status: abaikan-berkas (laporan ini sengaja mengutip teks status lama) -->

| Atribut | Keterangan |
| :--- | :--- |
| Status | `HISTORIS` (semua temuan ditutup 20 Des 2026, §7–§8; pemeliharaan lanjut lewat [aturan §10](../aturan-pengembangan.md#10-sinkron-dokumen-saat-rilis) dan `scripts/check_docs_status.sh`) · **Laporan audit (read-only).** Tidak ada dokumen lain yang diubah. Perbaikan dikerjakan bertahap di Fase 1 setelah keputusan SUP/owner (§4) |
| Penulis | Documentation Steward (DOC), Cycle CNO-018, Task DOC-STEW-00 |
| Basis | `origin/main` `2087620`, branch `docs/steward-audit-01` |
| Cakupan | `README.md`, `CHANGELOG.md`, `docs/**/*.md` (kecuali `docs/Openrouter/`), dibandingkan dengan git tag, `apps/hyera_app/pubspec.yaml`, `apps/hyera_app/lib/core/config/app_config.dart`, `services/gateway/gateway/{__init__,app,internal}.py` |
| Tidak dicakup | `workflows/*.json` dan keadaan live n8n (tidak dibaca dari server), isi `backups/` |

## 1. Ringkasan

| Prioritas | Arti | Jumlah |
| :--- | :--- | :---: |
| P1 | Salah atau menyesatkan (pembaca akan mengambil kesimpulan keliru) | 9 |
| P2 | Usang atau tidak konsisten | 16 |
| P3 | Kerapian | 3 |
| **Total** | | **28** |

**Pola utama.** Sebagian besar temuan berasal dari tiga rilis terakhir (`v0.3.13` 19 Des, `gateway-v0.4.0` dan `app-v0.4.0` 20 Des). Checklist "Sinkron dokumen saat rilis" ([aturan-pengembangan.md §10](../aturan-pengembangan.md#10-sinkron-dokumen-saat-rilis)) baru dikerjakan untuk `status.md`. Langkah untuk header dokumen, `CHANGELOG.md`, brief, `findings.md`, dan README root terlewat. Skrip `check_docs_status.sh` tidak menangkapnya (DOC-21).

**Yang sudah diperiksa dan cocok (tanpa temuan):**

- `status.md`: **39 dari 39** pasangan tag → commit dan tanggal tag cocok dengan `git rev-list -n1` dan tanggal tag. Semua tag yang ada muncul di status.md.
- Versi App: `pubspec.yaml` `0.4.0+13`, `AppConfig.appVersion` `app-v0.4.0`, dan build 13 di matrix status.md saling cocok. Gateway `__version__` `0.4.0`, `API_CONTRACT_VERSION` `v1`.
- Route Gateway: 14 route publik di `app.py` dan 2 route internal di `internal.py` semuanya terdokumentasi di `gateway-v0.1`–`v0.4-design.md`. Parameter Finance (`period=this_month|last_month`, bawaan `this_month`, `limit` bawaan 30, `invalid_period` 422) sesuai desain.
- Tautan relatif: 144 berkas `.md` diperiksa otomatis. Tidak ada berkas tujuan yang hilang. 3 anchor rusak (DOC-27). 7 hasil lain adalah positif palsu dari contoh kode di dalam teks.
- Dokumen yang memang masih draf dan berlabel benar: `home-finance-card.md`, `notification-design.md`, `astrid/weekly-planning-design.md`.

## 2. Lima temuan teratas

1. **DOC-01: README root menyebut versi lama.** `README.md:15` menulis "RELEASED: Core `v0.3.11` · Gateway `gateway-v0.2.0` · App `app-v0.2.2` · Desain `app-design-v1.3`". Tag terbaru adalah `v0.3.13` (`2b36d7d`), `gateway-v0.4.0` (`5152e71`), `app-v0.4.0` (`9fc896b`), dan `app-design-v2.0` (`7793327`). Baris 16 "Tidak ada versi yang sedang dikerjakan" juga keliru, karena Astrid `v0.4.0` sudah live dan belum di-tag.
2. **DOC-02: CHANGELOG menyebut `v0.3.13` belum bertag.** `CHANGELOG.md:34` menulis "(belum bertag; menunggu merge dan tag owner)", padahal tag `v0.3.13` → `2b36d7d` dibuat 2026-12-19.
3. **DOC-03: `gateway-v0.4.0` tidak punya entri CHANGELOG.** Tag `gateway-v0.4.0` → `5152e71` dibuat 2026-12-20, tetapi tidak ada satu pun kata `gateway-v0.4.0` di `CHANGELOG.md`. Rilis ini hanya tercatat di `status.md:58` dan `gateway-v0.4-progress.md`.
4. **DOC-05: Dokumen kontrak `gateway-v0.4` berlabel "belum dibangun".** `docs/app/gateway-v0.4-design.md:5` masih "**Draf supervisor** (19 Des 2026), belum dibangun", padahal route Finance ada di `app.py:973–999` dan sudah di-tag. Progres (`gateway-v0.4-progress.md:5`, "SIAP REVIEW … belum di-push") dan runbook (`gateway-v0.4-deploy.md:5`, "DRAF … Belum dijalankan") juga belum diperbarui, padahal `status.md:58` mencatat deploy dan smoke test owner 20 Des.
5. **DOC-04: Catatan penomoran temuan bisa memicu ID ganda.** `docs/findings.md:222` menulis "lanjutkan dari `F-ALANA-107`", padahal `F-ALANA-108` sudah dipakai (`findings.md:154`, commit `98cf0ab`). Agen yang membaca baris itu bisa memakai ulang 108. Kata "lanjutkan dari `F-GW-10`, `F-APP-31`" juga ambigu: tidak jelas apakah itu ID terakhir yang terpakai atau ID berikutnya. Di tabel, ID tertinggi adalah `F-GW-09` dan `F-APP-30`.

## 3. Daftar temuan

Kolom **Pemilik** mengikuti [aturan-pengembangan.md §9.2](../aturan-pengembangan.md#92-kepemilikan-file). Di Fase 1, berkas milik SUP hanya diubah DOC bila SUP menugaskannya secara eksplisit.

### 3.1 P1 — salah atau menyesatkan

| ID | Berkas:baris | Masalah | Bukti | Usulan perbaikan | Pemilik |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DOC-01 | `README.md:15–16` | *Versi saat ini* dan *Sedang berjalan* tertinggal 2–3 rilis | lihat §2 butir 1; `git tag` | Ganti dengan nama versi terbaru per komponen dan "Core `v0.4.0` Astrid (live, belum tag)", tetap menaut ke status.md (sesuai §10 butir 5) | DOC (tata kelola) |
| DOC-02 | `CHANGELOG.md:34` | Judul entri `v0.3.13` masih "belum bertag" | tag `v0.3.13` → `2b36d7d`, 2026-12-19 | Ganti dengan "(`tag: v0.3.13`)", seperti entri lain | SUP |
| DOC-03 | `CHANGELOG.md` (tidak ada) | Entri `gateway-v0.4.0` tidak ada | tag → `5152e71`; `status.md:58` | Tambah entri `[gateway-v0.4.0] — 2026-12-20`, diringkas dari `gateway-v0.4-progress.md` (tanpa ID workflow atau angka keuangan) | SUP |
| DOC-04 | `docs/findings.md:222` | Catatan penomoran usang dan ambigu | §2 butir 5 | Tulis tegas: "ID berikutnya: `F-ALANA-109`, `F-GW-10`, `F-APP-31`". `F-ALANA-75` dicadangkan di `astrid/uji-live-owner-17-des.md:46` (belum ada isinya) | DOC |
| DOC-05 | `docs/app/gateway-v0.4-design.md:5` | Kontrak berlabel "Draf, belum dibangun" | `app.py:973–999`; tag `gateway-v0.4.0` | Status menjadi "Dirilis 20 Des 2026 (`gateway-v0.4.0`)" | SUP (dokumen Gateway) |
| DOC-06 | `docs/app/gateway-v0.4-progress.md:5`, `docs/app/gateway-v0.4-deploy.md:5` | Progres "SIAP REVIEW, belum di-push/merge/tag"; runbook "DRAF, belum dijalankan" | `status.md:58` (deploy + smoke test 20 Des) | Progres: "Dirilis 20 Des 2026 (tag …)". Runbook: "Dijalankan owner 20 Des 2026" | SUP |
| DOC-07 | `docs/app/app-v0.4-progress.md:8,14` | "Belum di-push/merge/tag" dan "CHANGELOG (belum bertag)" | tag `app-v0.4.0` → `9fc896b`; commit `b8356cb` | Status: "Dirilis 20 Des 2026 (tag `app-v0.4.0`)" | Agen App / DOC |
| DOC-08 | `docs/app/golive/app-read-golive.md:5` | "Draf, belum dipublish. Dibangun dan diuji di TEMP" | `status.md:58`: workflow Core Hyera App Read aktif; `agent-prompt-app-v0.4.0.md:7` "sudah aktif" | Status: go-live dijalankan 20 Des 2026. **Perlu konfirmasi SUP** apakah §5 (keputusan owner) sudah diputuskan semuanya | SUP |
| DOC-09 | `docs/alana/v0.3.13-design.md:5`; `docs/alana/alana.md:9, 209` | `v0.3.13` "belum bertag; menunggu merge dan tag owner". Status keluarga Alana masih **IN PROGRESS** | tag `v0.3.13` → `2b36d7d` | Design: "Dirilis 19 Des 2026 (tag `v0.3.13`)". `alana.md:209` menjadi `RELEASED`. `alana.md:9`: keluarga selesai sampai `v0.3.13` (**keputusan SUP**: tutup keluarga Alana atau biarkan terbuka untuk backlog seperti `F-ALANA-108`) | SUP |

### 3.2 P2 — usang atau tidak konsisten

| ID | Berkas:baris | Masalah | Bukti | Usulan perbaikan | Pemilik |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DOC-10 | `docs/status.md:8` | "Diperbarui 18 Desember 2026 (tag terakhir: `app-v0.3.2`)" | tag `app-v0.4.0` 20 Des; baris 58/67 sudah diperbarui | "Diperbarui 20 Desember 2026 (tag terakhir: `app-v0.4.0`)" | SUP |
| DOC-11 | `docs/status.md:21, 25` | Baris Core `v0.4.0` berhenti di "Fase 1–3 live + hotfix 17 Des". Perluasan "Astrid Sekretaris" (tahap A–E, 18–19 Des) dan jendela observasi 21–27 Des tidak disebut. Baris 25 "Berikutnya: Astrid MVP" sudah terjadi | `astrid/astrid.md:8`; `roadmap/ADR-ROADMAP-002…:44`; `ADR-ROADMAP-003` (Accepted 20 Des) | Ringkas menjadi tahap A–E live, observasi 21–27 Des, lalu tag. *Berikutnya* menaut ke ADR-ROADMAP-002/003 (VD-B37 Home Finance, perencanaan mingguan setelah tag) | SUP |
| DOC-12 | `CHANGELOG.md:7–31` | Bagian `[Unreleased]` berisi hal yang sudah dirilis (`gateway-v0.1.0`, `app-design-v1.0`, `app-v0.1.0`–`0.1.2`, rancangan `v0.3.3`/`v0.3.4` yang sudah ber-tag). `app-v0.1.1` dan `app-v0.1.3` tidak punya judul sendiri | aturan §10 butir 2 | Pindahkan ke entri rilis masing-masing (atau satu entri gabungan bertanggal). `[Unreleased]` hanya untuk pekerjaan tanpa tag (Astrid `v0.4.0`) | SUP |
| DOC-13 | `docs/findings.md:8–9` | Header *Cakupan* menyebut `F-ALANA-01–71`, `F-GW-01–08`, `F-APP-01–26`; basis `4f8e2e7` | isi tabel: sampai `F-ALANA-108`, `F-GW-09`, `F-APP-30` | Perbarui rentang dan tanggal; ganti "Dibuat … per `4f8e2e7`" dengan baris *Diperbarui* | DOC |
| DOC-14 | `docs/findings.md:213–220` | Tabel *Ringkasan per 18 Desember* tidak cocok dengan isi tabel | baris di tabel vs ringkasan: Alana 107 vs 83; Gateway 9 vs 8 (9 `resolved`, ringkasan 7 + 1 `perlu verifikasi`); App jumlahnya sama (29), tetapi `open` 1 vs 6 dan `resolved` 27 vs 22 | Hitung ulang dengan skrip (lihat DOC-21) dan beri tanggal | DOC |
| DOC-15 | `docs/findings.md` baris `F-ALANA-93`–`106`, `108` | Status di luar kosakata legenda (`live`, `live-uji-owner`, `ditutup`, `wontfix`, `backlog`). *Versi penutup* berisi `fase-1`/`fase-2h`, bukan versi | legenda `findings.md:14–15`; tag `v0.3.13` sudah ada | Petakan ke `resolved` / `resolved (diterima)` / `deferred` / `open`, dengan *Versi penutup* `v0.3.13`. **Keputusan SUP:** apakah `wontfix` dan `backlog` ditambahkan ke legenda | DOC (setelah SUP) |
| DOC-16 | `docs/findings.md` baris `F-ALANA-79`–`92`; `docs/astrid/v0.4.0-design.md:330–331, 464` | Temuan Astrid berstatus `resolved` padahal `v0.4.0` belum di-tag (seharusnya `resolved (menunggu tag v0.4.0)` menurut legenda baris 15). `F-ALANA-73`/`74` belum masuk indeks (sengaja: "menunggu Fase 4") | legenda `findings.md:15`; `astrid/v0.4.0-design.md:464` | Ubah status menjadi `resolved (menunggu tag v0.4.0)`. Tambahkan 73/74 saat tag Astrid, atau sekarang dengan catatan | DOC (setelah SUP) |
| DOC-17 | `docs/alana/agent-prompt-v0.3.13.md:3`, `docs/app/agent-prompt-app-v0.4.0.md:3`, `docs/app/agent-prompt-gateway-v0.4.0.md:3`, `docs/app/agent-prompt-app-v0.3.2.md` (tidak ada baris) | Brief yang sudah selesai dan ber-tag belum diberi baris "Status brief: DIJALANKAN …" | aturan §9.3 butir 4; 27 brief lain sudah mengikutinya | Tambahkan satu baris arsip per brief, tanpa mengubah isinya | DOC |
| DOC-18 | `docs/app/README.md:1, 9`; `§4` (baris 80–205) | Judul "Blueprint Awal `v0.1.x`" dan status "RELEASED sampai `app-v0.2.2`; App v0.2 IN PROGRESS". Matrix YAML §4 berhenti di `app-v0.2.2` (baris 191), padahal `status.md:97` menyebut "matrix rinci tetap di app/README §4" | tag `app-v0.4.0`; status.md:101–104 sudah memuat `app-v0.3.0`–`0.4.0` | Status menjadi "RELEASED sampai `app-v0.4.0`". **Keputusan SUP/owner:** lanjutkan YAML per rilis, atau bekukan §4 (HISTORIS sampai `app-v0.2.2`) dan jadikan status.md satu-satunya matrix (ubah juga status.md:97) | SUP / DOC |
| DOC-19 | `docs/app/gateway-v0.4-design.md` §4 | Kontrak belum mencatat dua perilaku nyata: `capabilities.finance_read` di `GET /me` dan pemetaan 401/403 dari n8n → `503 read_unavailable`. Kontrak `/api/v1` yang berlaku tersebar di empat desain berlapis (v0.1–v0.4) | `app.py:643`; `gateway-v0.4-progress.md:15` | Tambah dua butir itu ke design §4. Jangka panjang: satu dokumen "kontrak `/api/v1` yang berlaku" (§5 G4) | SUP |
| DOC-20 | `docs/app/app-v0.3-progress.md:4, 210, 368` | "Status per 2026-12-15: Fase 5 selesai, berhenti sebelum merge/tag"; "belum di-tag". Hanya baris 368 yang tertangkap skrip | tag `app-v0.3.0`–`0.3.2` | Header: dirilis `app-v0.3.0`/`0.3.1`/`0.3.2` dengan tanggal. Baris riwayat 210/368 cukup diberi `<!-- check-docs-status: abaikan -->` (catatan kronologis, bukan status) | Agen App / DOC |
| DOC-21 | `scripts/check_docs_status.sh:39–56` | Skrip tidak memindai `CHANGELOG.md`, melewati frasa "belum bertag", "SIAP REVIEW", "Draf …belum dibangun", dan melewati brief. Karena itu DOC-02/05/06/07/09 lolos (skrip hanya melaporkan 1 baris) | hasil `sh scripts/check_docs_status.sh` di basis ini: 1 temuan | Tambah `CHANGELOG.md` dan pola "belum bertag", "belum di-push", "Draf"/"DRAF" di baris *Status*. Tambah pemeriksaan tautan/anchor dan hitung ulang ringkasan findings. Perubahan skrip = kode, **perlu OK SUP** | SUP |
| DOC-22 | `README.md:48, 240–251` | Tabel fitur menyebut App "`app-v0.1.5` + `gateway-v0.2.0`". Tabel Dokumentasi: CHANGELOG "`v0.1.0`–`v0.3.6`", desain Alana "terbaru v0.3.7". Tidak ada tautan ke `status.md`, `findings.md`, `docs/astrid/`, `docs/roadmap/ADR-*`, `docs/proses/` | — | Perbarui tabel fitur ke versi terbaru. Ganti tabel Dokumentasi dengan tautan ke indeks `docs/README.md` (§5 G1) ditambah 5–6 dokumen pokok | DOC |
| DOC-23 | `docs/proses/panduan-pilot-supervisor.md:7, 140`; `docs/app/agent-prompt-app-v0.4.0.md:18` | Dasar protokol ACP dirujuk ke `backups/cno/ACP-v1.0.md`, padahal `backups/` di-gitignore dan tidak boleh menjadi bukti wajib. Agen di worktree lain tidak bisa membacanya | `.gitignore`; konteks ASSIGNMENT CNO-018-SUP-01 | Tegaskan panduan pilot sebagai acuan repo yang berlaku dan `backups/` sebagai arsip opsional. **Keputusan owner:** apakah isi pokok ACP v1.0 (yang bukan rahasia) dipindah ke repo | SUP / owner |
| DOC-24 | `docs/aturan-pengembangan.md:118–150` (§9) | §9 belum menyebut CNO/ACP (panduan pilot) dan role DOC. Tabel kepemilikan §9.2 tidak mencakup `docs/astrid/`, `docs/roadmap/`, `docs/proses/`, dan `docs/app/design/` | `panduan-pilot-supervisor.md` §8 juga punya tabel wewenang sendiri | Tambah satu butir di §9 yang menaut ke panduan pilot sebagai sumber protokol, ditambah baris kepemilikan untuk area yang belum ada. Hindari duplikasi tabel wewenang: cukup satu sumber, yang lain menaut | SUP |
| DOC-25 | `docs/astrid/astrid.md:5`; `docs/astrid/v0.4.0-design.md:5` | Header masih "Rancangan supervisor 15 Des" dan "Fase 1 berjalan", padahal tahap A–E sudah live dan observasi dijadwalkan 21–27 Des | `astrid.md:8`; findings `F-ALANA-79`–`92` (tahap A–E) | Header: "Live (tahap A–E, 19 Des 2026), observasi 21–27 Des, tag sesudahnya" | SUP |

### 3.3 P3 — kerapian

| ID | Berkas:baris | Masalah | Bukti | Usulan perbaikan | Pemilik |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DOC-26 | `CHANGELOG.md:34, 45` | Urutan entri: `v0.3.13` (19 Des) berada di atas `app-v0.4.0` (20 Des) | — | Urutkan menurun menurut tanggal tag; `gateway-v0.4.0` (DOC-03) di antara keduanya | SUP |
| DOC-27 | `docs/alana/agent-prompt-v0.3.0.md:8`, `docs/alana/v0.3.1-design.md:8`, `docs/app/ADR-APP-004-…md:7` | 3 anchor rusak karena judul tujuan berubah (`#8-titik-lanjut-urutan`, `#6-peta-progresi-…-v036--backlog`, `#4-…-has_untrusted_doc`) | judul sekarang: `v0.3.0-implementation-fase2-6.md:189`, `alana.md:193`, `alana.md:131` | Perbarui fragmen anchor saja. Untuk brief, ini pengecualian kecil dari aturan "isi brief tidak diubah" (**OK SUP**) | DOC |
| DOC-28 | `docs/versioning.md:12` | *Milestone berikutnya* menunjuk ke §13.3 (revisi 30 Nov). Prioritas sekarang ditetapkan ADR-ROADMAP-001–003, dan ADR-ROADMAP disebut hanya sekali di berkas ini | `grep -c ADR-ROADMAP docs/versioning.md` = 1 | Tambah satu tautan "prioritas terkini: ADR-ROADMAP-001–003" di header. §10 membolehkan, karena ini tautan, bukan status | DOC |

## 4. Usulan rencana Fase 1 (bertahap)

Setiap batch berupa satu commit lokal di branch DOC, diakhiri satu CHECKPOINT ke SUP. Push, merge, dan tag tetap oleh SUP setelah OK owner.

| Batch | Isi | Temuan | Siapa mengubah | Butuh keputusan |
| :--- | :--- | :--- | :--- | :--- |
| **F1-A** Sinkron header rilis | Header status dokumen yang versinya sudah ber-tag, baris arsip brief, anchor rusak | DOC-05, 06, 07, 09 (design + `alana.md:209`), 17, 20, 25, 27 | DOC, bila SUP menugaskan berkas milik SUP itu dalam ASSIGNMENT | SUP: OK kepemilikan; DOC-08 (golive §5); `alana.md:9` (tutup keluarga Alana?); DOC-27 (sentuh brief) |
| **F1-B** CHANGELOG + status.md | Judul `v0.3.13`, entri `gateway-v0.4.0`, bersihkan `[Unreleased]`, urutan, header dan baris Core status.md | DOC-02, 03, 10, 11, 12, 26 | SUP (pemilik), atau DOC dengan izin eksplisit | SUP: isi ringkasan `gateway-v0.4.0`; teks baris Astrid |
| **F1-C** findings.md | Header *Cakupan*, ringkasan dihitung ulang, catatan ID berikutnya, kosakata status `v0.3.13`, status Astrid "menunggu tag" | DOC-04, 13, 14, 15, 16 | DOC | SUP: kosakata `wontfix`/`backlog`; kapan 73/74 diindeks |
| **F1-D** README | README root (versi, tabel fitur, tabel dokumentasi) dan `docs/app/README.md` (status, nasib matrix YAML) | DOC-01, 18, 22, 28 | DOC | SUP/owner: matrix YAML dilanjutkan atau dibekukan |
| **F1-E** Alat | Perluasan `check_docs_status.sh` (CHANGELOG, frasa tambahan) dan pemeriksa tautan/anchor | DOC-21 | DOC menulis, SUP meninjau (kode di `scripts/`) | SUP: OK perubahan skrip |
| **F1-F** Struktur | Indeks `docs/README.md`, konvensi header, kontrak `/api/v1` berlaku, rujukan ACP, §9 aturan | DOC-19, 23, 24 + §5 | DOC menyusun draf, SUP/owner memutuskan | **Owner/SUP**: semua butir §5 |

Urutan yang disarankan: **F1-A dan F1-C dulu** (menghilangkan risiko salah baca dan ID ganda), lalu F1-B, F1-D, F1-E. F1-F terakhir, karena perlu keputusan. DOC-01 (README root) bisa ikut F1-A bila SUP ingin README benar sebelum observasi Astrid.

## 5. Usulan struktur pemeliharaan

| No | Usulan | Alasan |
| :--- | :--- | :--- |
| G1 | **Indeks `docs/README.md`.** Satu baris per area (Core Alya/Alana/Astrid, Gateway, App, Desain, Roadmap/ADR, Proses), berisi dokumen induk, dokumen versi aktif, dan pemiliknya. README root cukup menaut ke indeks ini | Tabel dokumentasi README root sekarang usang (DOC-22), sementara 144 berkas tidak punya peta |
| G2 | **Konvensi header status** dengan kosakata tetap di baris `Status`: `DRAF` → `DISETUJUI` → `BERJALAN` → `DIRILIS <tanggal> (tag …)` / `HISTORIS (digantikan oleh …)`. Ditambah baris `Diperbarui` dan `Pemilik` | Variasi sekarang ("SIAP REVIEW", "Draf supervisor", "Fase 1 berjalan", "Status per …") sulit diperiksa otomatis (DOC-21) |
| G3 | **Arsip di tempat, bukan dipindah.** Brief `DIJALANKAN`, progres dan runbook versi lama tetap di path-nya, diberi status `HISTORIS`. Memindahkan berkas ke `docs/arsip/` akan memutus tautan di CHANGELOG dan status.md | Tautan saat ini sehat (0 berkas hilang) |
| G4 | **Satu dokumen kontrak `/api/v1` yang berlaku** (misalnya `docs/app/api-v1.md`): daftar route, capabilities, kode error, dan tautan ke desain per versi untuk alasannya | Kontrak kini harus dirangkai dari 4 desain (DOC-19) |
| G5 | **Checklist rilis dijalankan sebagai satu langkah DOC.** Setelah SUP membuat tag, SUP mengirim ASSIGNMENT pendek ke DOC untuk menjalankan aturan §10 butir 3–8. DOC melapor hasil `check_docs_status.sh` | Pola temuan §1: hanya status.md yang ikut diperbarui saat tag |
| G6 | **ACP dan protokol agen di repo.** Panduan pilot menjadi acuan berlaku; `backups/` hanya arsip | DOC-23 |

## 6. Catatan metode

- Tag dan tanggal: `git rev-list -n1 <tag>` dan `git for-each-ref --format='%(creatordate:short)' refs/tags/<tag>`, dibandingkan dengan setiap baris "`tag` → `commit` | tanggal" di status.md.
- Tautan: skrip Python lokal di luar repo, membaca semua `.md` yang dilacak git (kecuali `docs/Openrouter/`), mencocokkan path dengan `git ls-files` dan anchor dengan judul berkas tujuan (gaya GitHub). Hasil diperiksa manual; fence empat backtick di `screen-specifications.md` dan contoh parser D7 menghasilkan positif palsu.
- Jumlah dan status findings: `awk` atas kolom status tabel `findings.md`.
- Laporan ini tidak memuat secret, ID workflow, alamat tailnet, atau angka keuangan.

## 7. Status perbaikan (DOC-STEW-01, 20 Desember 2026)

Dikerjakan sesuai ASSIGNMENT `CNO-018-SUP-03` (keputusan SUP K1–K9) dan izin owner untuk batch F1-A sampai F1-D. Satu commit per batch: F1-C `f32c5bc`, F1-A `3de63ad`, F1-B `d6fbcc9`, F1-D (commit yang memuat bagian ini).

| ID | Status | Batch | Catatan |
| :--- | :--- | :--- | :--- |
| DOC-01 | diperbaiki | F1-D | Versi saat ini dan *Sedang berjalan* sesuai K9 |
| DOC-02 | diperbaiki | F1-B | `(tag v0.3.13 → 2b36d7d)` |
| DOC-03 | diperbaiki | F1-B | Entri `gateway-v0.4.0` dari progres dan status.md, tanpa ID workflow atau URL |
| DOC-04 | diperbaiki | F1-C | ID berikutnya: `F-ALANA-109`, `F-GW-10`, `F-APP-31`; `F-ALANA-75` dicatat sebagai cadangan |
| DOC-05 | diperbaiki | F1-A | |
| DOC-06 | diperbaiki | F1-A | |
| DOC-07 | diperbaiki | F1-A | |
| DOC-08 | diperbaiki | F1-A | Header memakai **19 Des 2026**, sesuai §7 dokumen itu ("Go-live produksi (CORE-APPREAD-02, 19 Des 2026) — selesai"), bukan 20 Des seperti di K2. Pemakaian oleh `gateway-v0.4.0` sejak 20 Des disebut terpisah |
| DOC-09 | diperbaiki | F1-A | `alana.md:9` sesuai K3, keluarga tidak dinyatakan ditutup |
| DOC-10 | diperbaiki | F1-B | |
| DOC-11 | diperbaiki | F1-B | *Berikutnya* menaut ke ADR-ROADMAP-002/003 dan dua draf rancangan |
| DOC-12 | diperbaiki | F1-B | Blok lama dipindah apa adanya ke entri bertanggal (diperiksa skrip: tidak ada baris isi yang hilang; yang berubah hanya judul entri) |
| DOC-13 | diperbaiki | F1-C | |
| DOC-14 | diperbaiki | F1-C | Koreksi atas laporan §3.2: tabel Alana berisi 106 baris sebelum perbaikan (bukan 107), 108 sesudah 73/74 diindeks. Alya juga tidak cocok (ringkasan 1/14/1/2, tabel 2/15/1/0) |
| DOC-15 | diperbaiki | F1-C | K4: kosakata dipertahankan dan dijelaskan di legenda; *Versi penutup* `v0.3.13 (fase-…)`. `F-ALANA-96` (`open`) tetap `fase-1` |
| DOC-16 | sebagian | F1-C | `F-ALANA-72`, `79`–`92` → `resolved (menunggu tag v0.4.0; …)`. `73`/`74` diindeks dengan bukti (`v0.4.0-design` §9, §14.2; commit `3d1a08d`). **Ditunda:** `F-ALANA-76`–`78` (hotfix 17 Des) tidak diubah karena *Versi penutup*-nya `hotfix-76-78`, bukan `v0.4.0`. Perlu keputusan SUP apakah hotfix ikut tag `v0.4.0` |
| DOC-17 | diperbaiki | F1-A | Baris "Status brief: DIJALANKAN" ditambahkan; baris lama diberi label "semula", isi brief lain tidak diubah |
| DOC-18 | diperbaiki | F1-D, F1-B | K6: catatan pembekuan di `app/README.md` §4 (judul §4 tidak diubah karena dirujuk anchor dari `design-backlog.md`); status.md menjadi matrix kanonis |
| DOC-19 | ditunda | F1-F | Di luar izin batch ini (kontrak `/api/v1` berlaku, `capabilities.finance_read`, `upstream_auth`) |
| DOC-20 | diperbaiki | F1-A | Baris 210/368 diberi `<!-- check-docs-status: abaikan -->` |
| DOC-21 | ditunda | F1-E | Perubahan skrip menunggu keputusan owner |
| DOC-22 | diperbaiki | F1-D | Tabel fitur App dan Finance, tabel Dokumentasi ditambah status.md, findings.md, Astrid, roadmap, proses, dan kontrak Gateway. Label "*(10 tools)*" di baris Finance dihapus karena jumlahnya berubah sejak `v0.3.13` dan tidak diverifikasi dari server |
| DOC-23 | ditunda | F1-F | K7 meminta label "arsip lokal, tidak wajib" pada rujukan `backups/cno/`, tetapi izin owner batch ini hanya F1-A sampai F1-D, dan DOC-23 ada di F1-F. Perlu izin owner terpisah (dua baris di `panduan-pilot-supervisor.md`, satu di `agent-prompt-app-v0.4.0.md`) |
| DOC-24 | ditunda | F1-F | Keputusan owner/SUP |
| DOC-25 | diperbaiki | F1-A | |
| DOC-26 | diperbaiki | F1-B | |
| DOC-27 | diperbaiki | F1-A | Hanya 2 anchor yang benar-benar rusak. Anchor `ADR-APP-004` ternyata positif palsu (pemeriksa awal salah membuang garis bawah) |
| DOC-28 | diperbaiki | F1-D | Satu tautan ke ADR-ROADMAP-001–003 di header `versioning.md` |

**Temuan baru saat perbaikan:**

| ID | Prioritas | Berkas:baris | Masalah | Status |
| :--- | :--- | :--- | :--- | :--- |
| DOC-29 | P2 | `docs/app/design/README.md:1, 3` | Judul "Pure Sanctuary v1.0" dan "**Sedang dirancang:** `app-design-v2.0` *Aurora Hybrid*", padahal `app-design-v2.0` sudah di-tag (`7793327`, 15 Des 2026) | ditunda (di luar daftar batch) |

**Cek tautan ulang** (pemeriksa diperbaiki: fence empat backtick, kode inline, garis bawah di anchor): 145 berkas `.md`, **0 tautan atau anchor rusak**.

## 8. Status perbaikan (DOC-STEW-02, 20 Desember 2026)

Dikerjakan sesuai ASSIGNMENT `CNO-018-SUP-04` (owner menyetujui G1–G6), branch `docs/steward-02` dari `c491f28`, satu commit per butir: B1 `1aeea93`, B2 `69ac7b6`, B3 `1b2da83`, B4 `d4f4ae0`, B5 `ab7655a`, B6 `53f4657`, B7 (commit yang memuat bagian ini).

| ID | Status | Butir | Catatan |
| :--- | :--- | :--- | :--- |
| DOC-16 | diperbaiki | B7 | `F-ALANA-76`–`78` → `resolved (menunggu tag v0.4.0; hotfix 17 Des 2026)`; ringkasan Alana 28/59/19/0/1 + backlog 1 = 108 |
| DOC-19 | diperbaiki | B3 | [app/api-v1.md](../app/api-v1.md) diturunkan dari kode; selisih kode vs desain S1–S4 dicatat di sana |
| DOC-21 | diperbaiki | B4 | Basis `2087620`: 13 baris tertangkap (skrip lama: 1), termasuk DOC-02/05/06/07/09; HEAD: 0. Laporan ini diberi penanda `abaikan-berkas` |
| DOC-23 | diperbaiki | B6 | Rujukan `backups/cno/` diberi label "arsip lokal, tidak wajib"; panduan pilot = acuan berlaku. Memindahkan ACP penuh ke repo tetap keputusan owner |
| DOC-24 | diperbaiki | B6 | Aturan §9.2 (kepemilikan area baru) dan §9.4 (CNO/ACP, role DOC) |
| DOC-29 | diperbaiki | B7 | Judul dan status `docs/app/design/README.md`: `app-design-v2.0` dirilis 15 Des 2026 |

Usulan struktur §5: G1 indeks [docs/README.md](../README.md) (B1); G2 konvensi header di [aturan §1 butir 6](../aturan-pengembangan.md#1-dokumentasi-dan-pencatatan-progres), diterapkan ke 51 baris Status (B2); G3 arsip di tempat (B2); G4 kontrak berlaku (B3); G5 sinkron rilis sebagai langkah DOC (B5); G6 (B6). **Semua 29 temuan DOC-01..29 sudah ditutup.**
