# 👑 HYERA (하이라) — Master Product Roadmap & Versioning Specification

> **Hybrid Executive & Routine Assistant**  
> **Product identity:** Personal Intelligent Assistant  
> *Understands your context. Anticipates your needs. Acts with your permission.*

| Atribut | Keterangan |
| :--- | :--- |
| Dokumen | `docs/versioning.md` |
| Revisi roadmap | 27 November 2026 — revisi kontrak Alya dan integrasi Hermes |
| Baseline produk | **v0.2.4 Alya — Verified (11/11)** |
| Milestone berikutnya | **v0.2.5 Alya — Production Reliability Gate** |
| Platform utama | n8n (visual editor), Telegram, PostgreSQL, Docker; Hermes Agent sebagai kandidat runtime tambahan (Athena, belum terintegrasi) |
| Zona waktu operasional | `Asia/Jakarta` (WIB) |
| Status dokumen | Rancangan master roadmap untuk persetujuan pemilik proyek |
| Horizon | Namespace A–D (`v0.x`–`v3.x`), berbasis kesiapan dan hasil evaluasi, bukan tanggal rilis tetap |

> [!IMPORTANT]
> HYERA adalah asisten kecerdasan **personal**, bukan produk pemerintahan, sistem intelijen instansi, atau platform enterprise. Roadmap ini menggantikan arah pengembangan lama yang masih menempatkan kebutuhan kedinasan sebagai tujuan strategis. Riwayat eksperimen tetap dicatat seperlunya, tanpa menjadi dependensi rilis berikutnya.

## Daftar Isi

- [1. Visi, identitas, dan batasan produk](#1-visi-identitas-dan-batasan-produk)
- [2. Namespace dan versioning governance](#2-namespace-dan-versioning-governance)
- [3. Baseline aktual v0.2.4 Alya](#3-baseline-aktual-v024-alya)
- [4. Prinsip arsitektur dan tingkat autonomi](#4-prinsip-arsitektur-dan-tingkat-autonomi)
- [5. Master roadmap](#5-master-roadmap)
- [6. Era 0 — Namespace A](#6-era-0--namespace-a)
- [7. Era 1 — Namespace B](#7-era-1--namespace-b)
- [8. Era 2 — Namespace C](#8-era-2--namespace-c)
- [9. Era 3 — Namespace D](#9-era-3--namespace-d)
- [10. Arsitektur evolusioner dan strategi teknologi](#10-arsitektur-evolusioner-dan-strategi-teknologi)
- [11. Security, privacy, dan action policy](#11-security-privacy-dan-action-policy)
- [12. Quality assurance dan release management](#12-quality-assurance-dan-release-management)
- [13. Backlog, dependensi, dan prioritas](#13-backlog-dependensi-dan-prioritas)
- [14. Migrasi roadmap dan tata kelola dokumentasi](#14-migrasi-roadmap-dan-tata-kelola-dokumentasi)

---

## 1. Visi, identitas, dan batasan produk

HYERA dibangun sebagai lapisan kecerdasan yang membantu satu pengguna mengelola kehidupan sehari-hari, pengetahuan, pekerjaan, proyek personal, keuangan, dan keputusan jangka panjang melalui interaksi yang alami dan proaktif.

Nama **HYERA — Hybrid Executive & Routine Assistant** tetap dipertahankan. Istilah *Executive* mengacu pada kemampuan mengelola prioritas dan keputusan pengguna secara personal, bukan jabatan atau organisasi tertentu. Filosofi Hye (혜) dan Ra (라) dari identitas awal tetap menjadi inspirasi persona: bijaksana, jeli, hangat, elegan, dan mudah diajak berinteraksi. Persona menggunakan bahasa Indonesia yang natural, dengan campuran bahasa Inggris bila relevan, bukan sebagai kewajiban di setiap respons.

### 1.1 Product pillars

| Pilar | Nilai bagi pengguna |
| :--- | :--- |
| Personal Productivity | Mengelola jadwal, komitmen, tugas, proyek, dan tujuan tanpa menambah beban administratif. |
| Personal Finance & Wealth | Mencatat transaksi, memahami arus kas, aset, kewajiban, anggaran, dan risiko secara transparan. |
| Knowledge & Memory | Mengingat hal penting, menemukan dokumen, memahami keputusan sebelumnya, dan menjaga kesinambungan konteks. |
| Proactive & Contextual Intelligence | Menyapa ketika relevan, mengenali kondisi yang membutuhkan perhatian, dan mengurangi notifikasi berulang. |
| Personal Developer Intelligence | Membantu pengembangan proyek, repository, testing, dokumentasi, dan DevOps dengan batas akses yang aman. |
| Multimodal Interaction | Menyediakan pengalaman teks, suara, dokumen, gambar, serta antarmuka interaktif yang konsisten. |
| Supervised Autonomy | Menyusun rencana dan menyelesaikan pekerjaan yang diizinkan, dengan bukti hasil dan kontrol pengguna. |
| Trust & Reliability | Melindungi privasi, mengendalikan biaya, menjaga ketersediaan, serta memastikan tindakan dapat diaudit dan dipulihkan. |

### 1.2 Batasan strategis

- **Single-user first.** Multi-device dan multi-platform tidak berarti berubah menjadi produk multi-tenant atau enterprise.
- Mendukung pekerjaan dan proyek pribadi pengguna, tetapi tidak bergantung pada akses sistem tempat pengguna bekerja.
- Bukan pengganti penasihat keuangan berizin. Tidak mengeksekusi transaksi investasi, pembayaran, transfer dana, atau perdagangan aset secara otonom dalam roadmap ini.
- Tidak melakukan pengawasan lokasi terus-menerus secara default, mengakses akun orang lain, atau mengambil data tanpa izin yang sesuai.
- Tidak menjalankan perintah sistem arbitrer, melakukan self-deployment, atau mengubah kebijakan keamanan sendiri tanpa persetujuan manusia.
- Tidak ada klaim bahwa integrasi, model, API, atau akses tertentu pasti tersedia sebelum dilakukan feasibility test.

---

## 2. Namespace dan versioning governance

### 2.1 Aturan penamaan

HYERA mempertahankan tata kelola namespace abjad dan codename yang elegan sesuai identitas awal.

| Major | Namespace | Era | Maturity objective |
| :---: | :---: | :--- | :--- |
| `0` | **A** | Reliable Personal Intelligence | Fondasi, rutinitas, pengetahuan, produktivitas, dan keuangan yang andal. |
| `1` | **B** | Context-Aware Personal Co-Pilot | Personalisasi, multimodal, approval, coding, dan konteks kehidupan. |
| `2` | **C** | Supervised Autonomous Chief of Staff | Perencanaan, delegasi agent, pekerjaan berkelanjutan, evaluasi, privasi. |
| `3` | **D** | Adaptive Personal Intelligence Ecosystem | Optimasi terkontrol, interoperabilitas personal, dan decision support. |

Format resmi:

```text
HYERA v<MAJOR>.<MINOR>.<PATCH> <Codename> — <Release Goal>
Contoh: HYERA v0.2.5 Alya — Production Reliability Gate
Git tag: v0.2.5
```

Skema ini adalah **HYERA Custom Versioning & Namespace Convention**, bukan kepatuhan ketat terhadap Semantic Versioning (SemVer). Angka patch dapat berisi micro-feature, hardening, atau perbaikan; pada SemVer standar, patch umumnya dikhususkan untuk perbaikan kompatibel.

- **Major:** perubahan era dan tingkat kematangan sistem; wajib lulus era gate.
- **Minor:** satu keluarga kemampuan utama dengan satu codename tetap.
- **Patch:** satu paket micro-goals yang dapat diuji, didokumentasikan, dan dirilis secara terpisah.
- **Pre-release:** opsional, misalnya `v0.2.5-rc.1`, untuk kandidat pengujian sebelum tag final.
- Rilis yang sudah terbit tidak diberi nomor ulang atau ditimpa; nomor yang dicadangkan tidak dipakai untuk fitur lain.
- Milestone masa depan boleh disusun ulang melalui keputusan arsitektur (ADR) sebelum dirilis. Tidak perlu menaikkan versi aplikasi hanya karena dokumen roadmap direvisi.
- Hotfix memperoleh nomor patch kosong berikutnya dalam seri yang sesuai; hindari mengubah tag lama. Backport harus didokumentasikan.

### 2.2 Status lifecycle

| Status | Makna |
| :--- | :--- |
| `HISTORICAL` | Rilis atau milestone lampau; detail dapat bergantung pada arsip. |
| `VERIFIED` | Implementasi dan acceptance test dinyatakan valid oleh pemilik proyek. |
| `RELEASED` | Tag/release final telah dikonfirmasi; dapat digabung dengan `VERIFIED`. |
| `NEXT` | Rilis berikutnya yang direkomendasikan, belum dinyatakan selesai. |
| `PLANNED` | Scope masa depan yang masih dapat disesuaikan. |
| `CONDITIONAL` | Membutuhkan pembuktian kelayakan, akses, atau hasil evaluasi. |
| `ARCHIVED / RESERVED` | Eksperimen tidak dilanjutkan sebagai bagian roadmap inti; nomor historis tetap disimpan. |

Status `VERIFIED` tidak otomatis membuktikan tag GitHub sudah diterbitkan. Status tag hanya dicatat berdasarkan bukti release, bukan dugaan.

### 2.3 Disiplin scope

Setiap patch memiliki satu sasaran dominan, daftar perubahan, dependensi, acceptance criteria, anti-scope, dan rencana rollback. Beberapa micro-goals yang saling berkaitan boleh digabung (seperti Expanded v0.2.4) selama kontrak, risiko, serta QA-nya jelas. Backlog tidak otomatis menjadi kewajiban rilis.

---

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

Pemeriksaan v0.2.2 menemukan 9 leaf tools Workspace dan 6 Finance (15 total). Pemilik mengonfirmasi Finance kini memiliki **7 tools** (6 existing + 1 WoW). Workspace juga memiliki kapabilitas/tool reschedule dan reopen baru sesuai rekap. Jumlah leaf tools keseluruhan v0.2.4 belum dipastikan tanpa export cluster terbaru; jangan memasukkan workflow scheduler atau dua tool delegasi Supervisor sebagai leaf tools. ALYA-025-01 akan mengunci inventory final.

### 3.4 Kontrak data cashflow existing

Sumber: Google Sheets `Hyera Personal Cashflow`, sheet `Transactions`.

| Kolom | Konvensi |
| :--- | :--- |
| `Tanggal` | Tanggal transaksi; normalisasi ke `YYYY-MM-DD`, WIB. |
| `Tipe` | `Expense` atau `Income`. |
| `Kategori` | Makan & Minum, Transportasi, Tagihan & Utilitas, Belanja, Hiburan, Operasional Project, Gaji & Freelance, Lainnya (daftar blueprint awal; audit jika berubah). |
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

**Catatan technical debt (bukan kegagalan acceptance v0.2.4):** parser dan logika WoW diduplikasi antara dua workflow. ALYA-025-05/10 perlu regression parity untuk tanggal/range, total, baseline nol, invalid rows, dan hari tanpa catatan; shared core dapat dipertimbangkan jika tetap kompatibel. Jangan refactor hanya demi menyamakan nama field. Audit pula `availableInMCP: true` pada kedua export sebelum membuka gateway Hermes; flag tersebut bukan bukti bahwa akses eksternal sudah aman atau harus diberikan.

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

## 4. Prinsip arsitektur dan tingkat autonomi

### 4.1 Engineering principles

1. **n8n First, Not n8n Only.** Utamakan visual editor, node native, dan sub-workflow. Adopsi Hermes Agent atau service tambahan hanya jika ada alasan terukur.

   **Build What Is Unique; Adopt What Is Proven.** HYERA adalah produk dan pemilik business rules; Hermes adalah kandidat agent runtime untuk reasoning, skills, memory dan pekerjaan kompleks. Jangan membangun ulang kemampuan upstream yang memenuhi acceptance criteria, dan jangan memindahkan logic yang sudah andal hanya demi mengikuti framework.
2. **Deterministic First, AI Second.** Aritmetika, kalender, validasi, otorisasi, dan aturan bisnis dijalankan oleh kode. Model memahami intent, merangkum, dan menarasikan.
3. **Memory Before Autonomy.** Riwayat chat bukan pengganti task state, knowledge base, atau referensi tindakan.
4. **Governance Before Execution.** Akses tulis dan tindakan eksternal tunduk pada policy, izin terbatas, dan verifikasi hasil.
5. **Selective Context Injection.** Ambil data yang dibutuhkan, minimalkan data yang dikirim ke model, dan hormati batas akses sumber.
6. **Single Source of Truth.** Tasks untuk status task, Calendar untuk agenda, Sheets untuk transaksi yang tercatat, dan sumber portofolio untuk valuasi investasi. State internal tidak boleh diam-diam menimpa sumber resmi.
7. **Proactive, Not Intrusive.** Prioritaskan notifikasi relevan, pilihan mute/snooze, dan penghentian follow-up yang sudah ditangani.
8. **Observable by Design.** Setiap tindakan punya status dan korelasi eksekusi; jangan mengklaim sukses sebelum sumber mengonfirmasi.
9. **Portability & Reversibility.** Data, konfigurasi, dan workflow dapat diekspor dan dipulihkan; hindari ketergantungan vendor yang tidak perlu.
10. **Value Before Features.** Ukur nilai bagi pengguna; jangan menambah cluster, tool, atau provider hanya demi kompleksitas arsitektur.

### 4.2 Autonomy maturity model (internal)

| Level | Kematangan | Target |
| :--- | :--- | :--- |
| L0 | Conversational — menjawab tanpa tools. | Terlampaui. |
| L1 | Tool-enabled — membaca dan bertindak sesuai instruksi eksplisit. | Terlampaui. |
| L2 | Scheduled proactive — memulai check-in berdasarkan aturan dan menindaklanjuti balasan. | **Baseline v0.2.4.** |
| L3 | Context-aware — menggunakan preferensi, tujuan, pengetahuan, dan sinyal aktivitas dengan izin. | Akhir Era 1. |
| L4 | Supervised autonomous — merencanakan, menjalankan, memeriksa, dan memulihkan pekerjaan multi-step. | Akhir Era 2. |
| L5 | Governed adaptive ecosystem — mengoordinasikan rutinitas personal dan mengusulkan optimasi sistem secara terkontrol. | Visi Era 3. |

HYERA sudah memiliki arsitektur supervisor–specialist sejak v0.2.2 dan elemen awal L3 sejak v0.2.4. Model kematangan ini tidak mengukur kesadaran AI dan bukan standar sertifikasi eksternal. Autonomi tidak sama dengan kewenangan tanpa batas.

---

## 5. Master roadmap

```mermaid
flowchart TD
    subgraph A[Namespace A - Reliable Personal Intelligence]
        A1[0.1 Agnes] --> A2[0.2 Alya - current] --> A3[0.3 Alana] --> A4[0.4 Astrid] --> A5[0.5 Aurel] --> A6[0.6 Amara] --> A7[0.7 Athena - conditional]
    end
    subgraph B[Namespace B - Context-Aware Personal Co-Pilot]
        B0[1.0 Beatrice] --> B1[1.1 Bianca] --> B2[1.2 Bella] --> B3[1.3 Brianna] --> B4[1.4 Brenda] --> B5[1.5 Belvina] --> B6[1.6 Bridget]
    end
    subgraph C[Namespace C - Supervised Autonomous Chief of Staff]
        C0[2.0 Catrine] --> C1[2.1 Celine] --> C2[2.2 Clara] --> C3[2.3 Chloe] --> C4[2.4 Charlotte] --> C5[2.5 Cassandra]
    end
    subgraph D[Namespace D - Adaptive Personal Intelligence Ecosystem]
        D0[3.0 Danielle] --> D1[3.1 Diana] --> D2[3.2 Daphne]
    end
    A7 --> B0
    B6 --> C0
    C5 --> D0
```

Diagram menunjukkan urutan milestone yang direkomendasikan, bukan ketergantungan wajib semua fitur opsional. Eksperimen yang gagal feasibility dapat diarsipkan tanpa menghambat era gate selama tujuan inti tercapai.

| Versi | Codename | Sasaran utama | Status |
| :--- | :--- | :--- | :--- |
| v0.1 | Agnes | Personal assistant foundation | HISTORICAL |
| v0.2 | Alya | Memory, modularity, financial analytics, proactive intelligence | v0.2.4 VERIFIED; v0.2.5 NEXT |
| v0.3 | Alana | Knowledge & document intelligence | PLANNED |
| v0.4 | Astrid | Goals, projects & productivity | PLANNED |
| v0.5 | Aurel | Reliability, reporting & operational resilience | PLANNED |
| v0.6 | Amara | Personal finance & wealth planning | PLANNED |
| v0.7 | Athena | Hybrid agent runtime integration — n8n + Hermes | CONDITIONAL (PoC dan gate keamanan) |
| v1.0 | Beatrice | Multimodal interaction | PLANNED |
| v1.1 | Bianca | Personalization & long-term memory | PLANNED |
| v1.2 | Bella | Interactive actions & approval gateway | PLANNED |
| v1.3 | Brianna | Personal developer & DevOps assistant | PLANNED |
| v1.4 | Brenda | Multi-platform personal hub | PLANNED |
| v1.5 | Belvina | Life telemetry & context awareness | CONDITIONAL (sumber data) |
| v1.6 | Bridget | Predictive intelligence & early warning | CONDITIONAL (kualitas data) |
| v2.0 | Catrine | Advanced multi-agent orchestration | PLANNED |
| v2.1 | Celine | Personal wealth research & financial specialist | PLANNED |
| v2.2 | Clara | Research & information intelligence | PLANNED |
| v2.3 | Chloe | Personal secretary & task delegation | PLANNED |
| v2.4 | Charlotte | Agent evaluation & governance | PLANNED |
| v2.5 | Cassandra | Private AI & optional local inference | CONDITIONAL |
| v3.0 | Danielle | Governed self-optimization | PLANNED |
| v3.1 | Diana | Personal data interoperability | PLANNED |
| v3.2 | Daphne | Personal strategic decision intelligence | PLANNED |

**Codename tambahan:** Amara, Athena, Brianna, Belvina, Charlotte. Brenda dan Bridget bergeser karena belum merupakan rilis aktual pada baseline. Semua sub-versi masa depan di bawah ini adalah usulan rancangan, bukan fitur yang telah diimplementasikan.

---

## 6. Era 0 — Namespace A

**Reliable Personal Intelligence** — target: asisten personal yang stabil, memahami sumber data, membantu mencapai tujuan, dan menyediakan insight keuangan yang dapat diverifikasi. n8n tetap menjadi platform utama. Setiap keluarga versi ditutup dengan acceptance test dan regression terhadap rutinitas sebelumnya.

### 6.1 🌸 v0.1 Agnes — Personal Assistant Foundation

**Status:** HISTORICAL. Baseline pendahulu Alya: v0.1.5.

| Sub-versi | Fokus historis |
| :--- | :--- |
| v0.1.0 | Telegram conversational chat, whitelist, Morning Briefing 07:30 WIB, persona HYERA, deployment Docker/n8n portable; pernah mencakup eksperimen MCP. |
| v0.1.1 | Webhook/tunnel discovery dan monitoring `GET /healthz` (tercatat di roadmap awal; status detail implementasi tidak diaudit). |
| v0.1.2 | Perluasan mekanisme whitelist (tercatat di roadmap awal). |
| v0.1.3 | Perbaikan format pesan Telegram (tercatat di roadmap awal). |
| v0.1.4 | Milestone historis release workflow; catatan teknis diarsipkan, bukan backlog fitur. Rincian perubahan belum tersedia. |
| v0.1.5 | Baseline personal workspace dan finance tools, voice transcription, sebelum migrasi memori dan klasterisasi Alya. |

**Outcome historis:** fondasi integrasi aplikasi personal tersedia. Riwayat Git tetap menjadi rujukan persis perubahan per tag; tabel ini tidak merekonstruksi detail yang belum terdokumentasi.

### 6.2 💎 v0.2 Alya — Architectural Maturity & Proactive Intelligence

**Status:** v0.2.4 VERIFIED. Target berikutnya v0.2.5.

#### v0.2.0 — Persistent Memory Engine [VERIFIED / historical]

- Migrasi dari memory buffer in-memory ke PostgreSQL; tabel `hyera_chat_histories`, context window 12 pesan.
- Standardisasi namespace logis `session:{domain}:{chatId}[:{threadId}]` untuk pemisahan riwayat; implementasi aktual memiliki awalan `=` sesuai bagian 3.8.
- **Outcome:** percakapan bertahan melewati restart; tidak mengklaim seluruh riwayat selalu tersedia sebagai konteks model.

#### v0.2.1 — Domain Routing & Context Isolation [VERIFIED / historical]

- Router setelah transkripsi voice dan penyatuan input teks.
- Routing deterministik berdasarkan keyword/regex pada export v0.2.2; fallback LLM di blueprint lama tidak terkonfirmasi.
- **Outcome:** jalur personal terpisah dari eksperimen lain. Isolasi session tetap relevan meski eksperimen dipensiunkan.

#### v0.2.2 — Modular Tool Clustering [RELEASED / historical]

- Pemisahan Workspace & Notes dan Finance & Market sebagai specialist sub-workflow.
- Personal Supervisor mendelegasikan instruksi yang lengkap, termasuk parameter periode dan konteks permintaan.
- **Outcome:** supervisor–specialist architecture tersedia, tag v0.2.2 tercatat pada blueprint. Target lama penurunan token/latensi adalah sasaran desain, bukan hasil benchmark yang sudah dipastikan.

#### v0.2.3 — Legacy Live MCP Experiment [ARCHIVED / RESERVED]

- Sebelumnya direncanakan untuk menguji integrasi MCP dengan sistem kedinasan; ditunda 25 November 2026.
- Berdasarkan keputusan product scope terbaru, tidak lagi menjadi milestone inti. Nomor v0.2.3 tidak digunakan kembali.
- Tidak ada dependensi ke rilis Alya atau era berikutnya. MCP dapat dievaluasi kembali untuk kebutuhan personal dengan nomor baru dan scope terpisah.

#### v0.2.4 — Expanded Financial & Proactive Intelligence [VERIFIED]

Scope final mencakup empat deliverables yang telah lulus checklist: Cashflow WoW Analytics, Weekly Review, Proactive Task Progress, Financial Check-in.

Peningkatan terkait: reschedule/reopen task, penyatuan konteks pesan terjadwal dengan memori, validasi input unsupported, normalisasi akun, fallback Telegram, error alert, dan konsolidasi rutinitas. Max iterations personal 10, legacy agent 5.

**DoD:** 11/11 acceptance test PASS (lihat bagian 3.5). Jangan mengubah status menjadi pending hanya karena dokumentasi lama belum diperbarui.

#### v0.2.5 — Production Reliability Gate & Alya Lock [RELEASED · tag `v0.2.5`]

**Tujuan:** hardening tanpa mengubah ruang lingkup bisnis v0.2.4. Gunakan n8n UI editor, Code/IF/Postgres nodes, konfigurasi credential, dan fixture QA; tidak perlu migrasi ke agent framework baru.

| ID | Micro-goal | Prioritas | Acceptance criteria |
| :--- | :--- | :---: | :--- |
| ALYA-025-01 | Baseline freeze & inventory | P0 | Export workflow terbaru, status active/inactive, node/tool inventory, prompt, model, max iterations, dan timezone didokumentasikan. Export disanitasi; snapshot disimpan sebelum perubahan. |
| ALYA-025-02 | Idempotent writes | P0 | Replay update Telegram atau retry setelah write tidak membuat transaksi/task/email kedua. Status write yang ambigu direkonsiliasi sebelum retry. |
| ALYA-025-03 | Check-in reply binding | P0 | Referensi task menggunakan task ID + Telegram message ID + chat/thread + session key efektif (termasuk awalan `=`). Uji balasan ke Check-in dan Weekly Review setelah window terlewati, ambigu, atau beda sesi; tidak ada salah update. |
| ALYA-025-04 | Basic action policy | P0 | Read/write tervalidasi; pengiriman eksternal atau perubahan berisiko memerlukan konfirmasi yang tepat; tidak ada auto-complete tanpa instruksi. |
| ALYA-025-05 | Data failure semantics | P0 | API error, data tidak lengkap, dan nol data dibedakan. Uji kedua jalur WoW dengan dua mode/periode, label baseline nol masing-masing, parser tanggal/nominal dan cakupan Tasks; tidak ada laporan nol akibat error sumber. |
| ALYA-025-06 | Telegram safe formatter | P1 | Evaluasi migrasi ke HTML ter-escape/allowlisted; pertahankan plain-text fallback, split pesan panjang, dan jangan ulang write karena kegagalan rendering. |
| ALYA-025-07 | Error handling & recovery | P1 | Audit alert existing, perluas sesuai workflow kritis; alert tidak berisi secret, dibatasi frekuensinya, menyediakan correlation ID dan status. |
| ALYA-025-08 | Token, latency & agent-loop audit | P1 | Ukur p50/p95 latency, model/tool calls, biaya token, loop termination; max iterations 10 bukan target penggunaan. |
| ALYA-025-09 | Backup & restore drill | P0 | Backup konfigurasi, workflow, database n8n sesuai backend aktual, PostgreSQL memory (session key persis termasuk `=`), dan encryption key secara aman; restore di nonproduction membuktikan lookup reactive, Check-in dan Weekly Review tetap nyambung. |
| ALYA-025-10 | Regression, documentation & tag | P0 | Jalankan 11 baseline test + minimal 30 skenario regression terdefinisi; tidak ada P0/P1 blocker; perbarui dokumentasi dan tag final setelah acceptance. |

**Rancangan state minimal (proposal, bukan skema existing):**

```text
hyera_checkin_state
  checkin_id, chat_id, thread_id, telegram_message_id,
  effective_session_key, session_type, task_references,
  created_at, expires_at, status

hyera_action_log
  action_id, idempotency_key, source_message_id, action_type,
  target_reference, payload_hash, status, result_reference,
  created_at, updated_at
```

Idempotency key dibentuk dari identitas event/action yang stabil, bukan hanya nominal dan deskripsi transaksi. Gunakan unique constraint dan state transisi. Untuk write lintas PostgreSQL dan Google Sheets, jangan mengklaim exactly-once hanya karena memiliki unique key lokal; gunakan external transaction reference atau mekanisme rekonsiliasi ketika hasil write tidak diketahui. Dua transaksi identik yang memang diminta terpisah harus tetap dapat dicatat.

**Legacy handling:** inventarisasi jalur eksperimen kedinasan dan isolasi dari default personal; opsional nonaktifkan setelah memastikan tidak merusak routing/memory. Jangan menghapus data historis tanpa persetujuan. Tidak perlu memperbaiki prompt legacy atau membuka kembali MCP untuk menutup Alya.

**DoD:** semua P0 lulus, P1 diselesaikan atau dicatat sebagai non-blocking dengan alasan, backup-restore terbukti, regression lulus, dokumentasi dan tag selaras. Plain-text fallback yang sudah berjalan adalah baseline; HTML bukan alasan untuk menunda release jika desain alternatif terbukti lebih aman dan keputusan dicatat.

**Anti-scope:** Drive, OCR, long-term semantic memory, CLI, life telemetry, predictive ML, migrasi runtime penuh atau integrasi Hermes ke production. Discovery Hermes boleh dimulai setelah Alya lock; tidak menjadi blocker v0.2.5.

---

### 6.3 📚 v0.3 Alana — Knowledge & Document Intelligence

**Status:** PLANNED. **Dependensi:** Alya lock; file intake dan storage policy.

Alana memperluas HYERA dari pengelola data terstruktur menjadi asisten yang memahami dokumen dan pengetahuan personal. Brain Dump tidak diganti; ia menjadi salah satu sumber knowledge yang dapat dicari.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.3.0 — Document Intake & PDF Intelligence | Terima PDF via Telegram; validasi MIME, ukuran, timeout; ekstraksi teks halaman; ringkas isi, action item, kutip halaman/sumber. Simpan metadata, bukan seluruh lampiran secara default. | PDF valid terbaca; dokumen rusak, kosong, berpassword, terlalu besar ditolak dengan jelas; ringkasan dapat dilacak ke halaman. |
| v0.3.1 — Spreadsheet Intelligence | Terima XLSX/CSV, baca header dan tipe data, analisis tabel, hitung total/variance dengan kode, tandai formula kosong/error; jangan menjalankan macro. | Hasil cocok dengan fixture, sheet/range disebutkan, formula atau format ambigu dilaporkan. |
| v0.3.2 — OCR & Image Understanding | Deteksi PDF scan, foto dokumen, kuitansi; fallback OCR/vision; ekstrak kandidat tanggal/nominal dengan confidence dan sumber. | Dokumen scan dapat diproses; nilai tidak jelas meminta klarifikasi; hasil kuitansi tidak otomatis ditulis ke ledger. |
| v0.3.3 — Google Drive Read-Only | List/search folder/file, baca Docs/PDF/Sheets yang diizinkan, folder allowlist, metadata perubahan, deep link; permission-aware. | Hanya folder yang diizinkan dapat dibaca; hasil kosong dibedakan dari gagal akses; file yang tidak diizinkan tidak terbaca. |
| v0.3.4 — Document Generation & Export | Hasil ringkasan menjadi PDF, Markdown, XLSX atau format dokumen sesuai kebutuhan; template personal, validasi file sebelum dikirim. | File dapat dibuka, angka identik dengan sumber, nama file dan format benar, tidak menimpa file asal. |
| v0.3.5 — Personal Knowledge Retrieval | Index dokumen yang diizinkan, chunk + metadata, lexical/semantic retrieval, provenance, reindex dan penghapusan; evaluasi RAG sebelum memilih vector store. | Pertanyaan dijawab dengan sumber relevan; versi lama tidak tertukar; dokumen yang dihapus/izin dicabut tidak lagi ditemukan; jawaban tanpa bukti diberi batasan. |

**Arsitektur target:** Telegram/file trigger → validate → extract → deterministic parsing → optional index → Knowledge tool/cluster → Supervisor. Buat specialist cluster hanya jika jumlah tool dan konteks membenarkan.

**DoD keluarga Alana:** dapat menerima, mencari, membaca, menganalisis, mengekspor, dan menemukan kembali pengetahuan personal; provenance, akses, dan lifecycle file teruji.

**Anti-scope:** mengeksekusi instruksi dalam dokumen, akses seluruh Drive tanpa batas, mengubah dokumen sumber tanpa izin, atau menjadikan OCR sebagai otoritas angka tanpa validasi.

---

### 6.4 🎯 v0.4 Astrid — Goal, Project & Productivity Intelligence

**Status:** PLANNED. **Dependensi:** task/calendar existing, action state Alya, knowledge Alana jika diperlukan.

Astrid tidak membangun ulang Google Tasks atau calendar integration. Fokusnya menghubungkan aktivitas harian dengan prioritas, milestone dan tujuan personal.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.4.0 — Pre-Meeting & Daily Planning | Dossier H-30 sebelum agenda terpilih, konteks agenda/notes yang diizinkan, personal daily plan; opt-out per agenda. | Pesan tiba sesuai jadwal; sumber agenda jelas; event batal tidak mengirim reminder lama; tidak mengarang profil peserta. |
| v0.4.1 — Calendar Conflict & Time Blocking | Deteksi overlap dan buffer, saran jadwal, time-block task dengan durasi estimasi; integrasi kalender tambahan opsional. | Konflik dideteksi berdasarkan interval/zone benar; perubahan agenda membutuhkan instruksi atau approval; recurrent event aman. |
| v0.4.2 — Goal & Project Registry | Definisikan `goal_id`, `project_id`, milestone, deadline, status, next action; mapping ke task ID existing; progress dengan aturan eksplisit. | Task dapat ditautkan ke proyek tanpa duplikasi; progres dihitung dari data dan tidak ditebak model; task selesai tidak otomatis menutup project. |
| v0.4.3 — Prioritization & Commitment Tracking | Ranking berdasarkan deadline, prioritas pengguna, estimasi effort, dependensi; ekstrak kandidat komitmen dari chat dan Brain Dump; konfirmasi sebelum membuat task. | Prioritas memiliki alasan; pengguna dapat override; komitmen tidak menjadi task otomatis tanpa kebijakan yang mengizinkan. |
| v0.4.4 — Weekly & Monthly Productivity Review | Ringkasan task done/open/overdue, progres goal, carry-over, agenda berikutnya; bedakan dari Weekly Financial Review. | Metrik sesuai sumber; task tak bertanggal diperlakukan sesuai aturan; review menghasilkan actionable next steps. |
| v0.4.5 — Adaptive Check-in & Quick Actions | Tambah quiet hours, snooze/mute, daily confirmation state, dedup reminder; action cepat risiko rendah jika aman (approval UI lengkap di Bella). | Check-in tidak berulang setelah konfirmasi; jadwal dasar dapat dipulihkan; tidak menekan pengguna dengan pesan berlebih. |

**Contoh penggunaan:** "Hyera, bantu atur minggu depan agar project personal A mencapai milestone, tanpa mengganggu agenda yang sudah ada." HYERA membaca agenda, task dan deadline, mengusulkan rencana, lalu melakukan perubahan hanya sesuai izin.

**DoD keluarga Astrid:** task tetap akurat, proyek memiliki referensi yang dapat ditelusuri, review mengukur progres nyata, notifikasi dapat dikendalikan, perubahan jadwal aman.

**Anti-scope:** pengawasan produktivitas orang lain, scoring perilaku yang tidak transparan, auto-complete berdasarkan dugaan, dan scheduling agresif tanpa izin.

---

### 6.5 🛡️ v0.5 Aurel — Operational Excellence & Personal Reporting

**Status:** PLANNED. **Dependensi:** hardening Alya; export Alana; data produktivitas Astrid. Reliability dasar tidak boleh menunggu Aurel.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.5.0 — Personal Report Engine | Komposisi laporan keuangan, produktivitas, atau project update dari sumber deterministik; template personal; delivery Telegram atau email yang diizinkan. | Laporan dapat dibuka dan cocok dengan sumber; penerima benar; tidak ada dispatch ganda. |
| v0.5.1 — Infrastructure Health Monitoring | Monitor health n8n, database, queue, provider quota, schedule heartbeat, credential expiry; alert redacted dan rate-limited. | Simulasi outage dan missed schedule terdeteksi; alert tidak flooding; status recovery dikirim. |
| v0.5.2 — Automated Backup & Disaster Recovery | Backup terjadwal terenkripsi, retensi, verifikasi integritas, salinan off-host yang diizinkan, restore drill dan recovery runbook. | Restore dari snapshot bersih berhasil; RPO/RTO aktual tercatat; backup gagal memicu alert. |
| v0.5.3 — Centralized Observability | Correlation ID lintas supervisor/cluster, event log, tool latency, error category, token/cost telemetry, dashboard operasional minimum. | Execution dapat ditelusuri end-to-end; tidak ada secret/isi chat mentah di log tanpa kebutuhan; metrik biaya dapat direkonsiliasi. |
| v0.5.4 — Production Security & Portability | Pin dependency/container version, review credential scope, TLS/reverse proxy, akses editor, patching, staging, rollback dan audit export. | Deployment ulang dan rollback lulus; credential tidak bocor; workflow tetap berjalan setelah restart. |

**DoD keluarga Aurel:** operasi rutin dapat dipantau dan dipulihkan; report tidak mengubah sumber data; reliability memiliki indikator yang diukur dan runbook yang diuji.

**Anti-scope:** auto-remediation yang mengubah production secara bebas, pemindahan infrastruktur tanpa backup, dan platform observability yang berlebihan untuk single-user.

---

### 6.6 💰 v0.6 Amara — Personal Finance & Wealth Planning [NEW]

**Status:** PLANNED. **Dependensi:** cashflow Alya, kualitas data dan reliability Aurel. **Alasan codename baru:** financial intelligence merupakan pilar utama HYERA; analisis mingguan tidak cukup untuk budgeting, rekonsiliasi, dan perencanaan aset. Ini bukan pengulangan kemampuan membaca portofolio yang sudah tersedia.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.6.0 — Cashflow Data Integrity & Monthly Close | Data dictionary, stable transaction ID, validasi tanggal/nominal/akun, klasifikasi transfer internal dan koreksi, rekonsiliasi bulan; migrasi skema kompatibel. | Transfer antar akun tidak dihitung sebagai pendapatan/pengeluaran ganda; data lama tidak hilang; saldo awal dan transaksi koreksi memiliki jejak. |
| v0.6.1 — Budget & Spending Intelligence | Anggaran bulanan per kategori, actual vs budget, recurring expense, threshold alert; gunakan kode untuk agregasi dan sisa budget. | Nilai aktual dan sisa budget cocok; pengingat terkontrol; data belum lengkap disebutkan. |
| v0.6.2 — Asset, Liability & Net Worth | Perluas summary existing dengan kas, investasi, kewajiban, sumber valuasi, tanggal harga; bedakan saldo bank, kanal pembayaran, dan posisi aset. | Net worth = aset - kewajiban tanpa double count; harga/saldo stale ditandai; data tidak diketahui tidak diasumsikan nol. |
| v0.6.3 — Portfolio & Wealth Snapshots | Snapshot periodik, basis biaya dan cash contribution jika tersedia, alokasi, return dan perubahan nilai; pisahkan realized/unrealized jika datanya cukup. | Snapshot repeat-safe; pertumbuhan nilai tidak disamakan dengan return jika ada setoran; metrik dengan data kurang tidak ditampilkan sebagai fakta. |
| v0.6.4 — Savings Goals & Financial Review | Target tabungan, sinking funds, proyeksi sederhana berbasis asumsi, monthly review, skenario alokasi anggaran. | Target dapat diubah; kalkulasi deterministik; asumsi dan tanggal sumber terlihat; tidak ada transaksi finansial otomatis. |
| v0.6.5 — Financial Reconciliation Assist | Import statement yang diberikan pengguna atau API read-only yang resmi dan diizinkan (opsional); matching transaksi, kandidat missing entry, dedup; approval sebelum impor. | Rekonsiliasi dapat diaudit; false match dapat diperbaiki; import berulang tidak menggandakan ledger; credential bank tidak dibagikan ke LLM. |

**Data model target:** ledger, account master, balance snapshot, valuation snapshot, budget, savings goal, reconciliation event. Google Sheets boleh tetap menjadi sumber utama selama cocok; migrasi database hanya melalui ADR dan uji rekonsiliasi. `QRIS`/wallet adalah kanal atau akun menurut skema existing; pemetaan ke rekening sumber harus eksplisit saat membuat net worth.

**DoD keluarga Amara:** laporan cashflow, budget, posisi aset/kewajiban, dan progres tujuan dapat diverifikasi; histori dapat dipertahankan tanpa mencampur return dengan arus setoran.

**Anti-scope:** auto-trading, auto-transfer, scraping kredensial bank, prediksi market yang diperlakukan sebagai kepastian, atau rekomendasi keuangan tanpa menyatakan asumsi dan risiko.

---

### 6.7 🦉 v0.7 Athena — Hybrid Agent Runtime Integration [NEW / CONDITIONAL]

**Tujuan:** menguji dan, hanya jika terbukti bermanfaat, mengadopsi Hermes Agent (Nous Research) sebagai advanced agent runtime di dalam HYERA. HYERA tetap Personal Intelligent Assistant; n8n tetap automation backbone dan UI editor utama. Athena bukan migrasi total, fork Hermes, atau penggantian model OpenAI dengan model bernama Hermes. Hermes Agent adalah runtime yang memerlukan provider/model dan tool backend tersendiri.

**Dependensi:** Alya reliability lock, scoped personal tools, secret/network isolation, backup dan regression baseline. Aurel/Amara menyediakan kontrak dan operasional yang lebih matang. **Accelerated discovery:** PoC terisolasi boleh dimulai segera setelah v0.2.5 (branch/staging, data sintetis), paralel dengan Alana; production adoption tetap menunggu gate Athena. Jika pilot gagal, arsipkan hasil dan lanjutkan roadmap n8n-only tanpa memaksa adopsi. Jangan menunggu Athena untuk fitur personal yang dapat selesai di n8n.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v0.7.0 — Runtime discovery & isolated PoC | Pin versi Hermes, cek license/release, provider, resource Ubuntu/Docker, persona, memory/skills, research, local profile terisolasi. Bandingkan dengan n8n-only pada fixture yang sama; tanpa credential production. | Catat versi, kemampuan aktual, biaya/latensi, RAM/CPU, batas iterasi dan risiko; keputusan go/no-go terdokumentasi. Tidak ada akses host atau personal data nyata pada discovery. |
| v0.7.1 — HYERA–Hermes HTTP bridge | Buat sub-workflow `Hyera Tool - Hermes Agent` (nama usulan), HTTP Request privat terautentikasi, payload/schema adapter, timeout, correlation ID; capability discovery dan status handling. Mulai read-only research, tanpa terminal/file write. | Auth invalid ditolak; request/response valid; timeout, 429/5xx, incomplete/failed/cancelled dibedakan; tidak ada action ulang saat retry; n8n tetap melayani rutinitas ketika Hermes mati. |
| v0.7.2 — Personal MCP Tools Gateway | `Hyera MCP - Personal Tools Gateway` (usulan), MCP Server Trigger atau wrapper API sesuai versi n8n, expose hanya tool read-only berkontrak (WoW, portfolio summary, pending tasks, calendar, Brain Dump yang diizinkan). Audit `availableInMCP` existing, autentikasi dan tool allowlist. | Hermes memanggil hanya tool eksplisit; list tools tidak menampilkan akses write, workflow editor, legacy MCP atau raw credentials; hasil sama dengan n8n; invalid input dan scope ditolak di server, bukan hanya prompt. |
| v0.7.3 — Hybrid intent routing | n8n default untuk CRUD, scheduling, analytics dan check-in; Hermes opt-in untuk riset/planning kompleks. Route policy, bounded loop, stop/cancel, fallback aman, token budget. Satu Telegram gateway dan satu scheduler per rutinitas. | Intent rutin tidak memanggil Hermes; permintaan kompleks yang diizinkan dapat didelegasikan; tidak ada recursive call n8n–Hermes, duplicate bot response atau cron. Fallback tidak mengulang side effect. |
| v0.7.4 — Memory & session interoperability | Map `effective_session_key` HYERA (pertahankan `=`) ke session/profile Hermes. Postgres tetap sumber percakapan dan application state HYERA; Hermes menyimpan state job/skills di ruang terpisah. Selective context transfer, user consent, memory/skill write review, retention dan export. | Reply lama tetap terikat dengan task/check-in benar; session berbeda tidak tercampur; memory tidak disinkronkan dua arah secara buta; deletion/export diuji; restart mempertahankan mapping. |
| v0.7.5 — Security, evaluation & production gate | Canary read-only, test prompt injection, secret leakage, timeout, duplicate event, offline mode, cost cap, backup/restore dan rollback. Bandingkan kualitas, completion rate dan biaya terhadap baseline; pilih n8n-only, hybrid, atau evaluasi lebih lanjut lewat ADR. | Semua regression 11/11 dan P0 Alya tetap lulus; tidak ada akses/write tanpa izin; kill switch dan rollback ke n8n-only teruji; pemilik menyetujui scope. Tidak ada terminal atau write production pada Athena. |

**Candidate capabilities — bukan klaim sudah terpasang:** dokumentasi Hermes menyediakan API server OpenAI-compatible, MCP client, session/memory, skills dan mekanisme approval. Kemampuan tepat bergantung versi dan konfigurasi yang dipin. Referensi upstream: [API Server](https://hermes-agent.nousresearch.com/docs/user-guide/features/api-server), [MCP](https://hermes-agent.nousresearch.com/docs/user-guide/features/mcp), [Configuration](https://hermes-agent.nousresearch.com/docs/user-guide/configuration), [Security](https://hermes-agent.nousresearch.com/docs/user-guide/security), [Repository](https://github.com/NousResearch/hermes-agent) (ditinjau 27 November 2026; cek ulang saat implementasi). Untuk gateway n8n, verifikasi dukungan MCP Server Trigger dan auth pada versi terpasang.

**Kontrak bridge usulan:** `request_id`, `effective_session_key` internal (jangan diteruskan mentah bila tidak perlu), `hermes_session_id`, `intent`, `allowed_tool_scope`, `sanitized_context`, `deadline`, `budget`; hasil `status`, `run_id`, `answer`, `evidence_refs`, `usage`, `error`. Gunakan `POST /v1/chat/completions` untuk pilot sinkron; evaluasi `/v1/runs` atau `/v1/responses` bila tersedia di versi dipin untuk pekerjaan panjang, status, pembatalan dan polling. HTTP auth melalui credential terpisah; periksa terminal status dan dukungan idempotency aktual. Jangan menjadikan endpoint agent sebagai pengganti Chat Model Node secara langsung karena ia dapat menjalankan tool loop sendiri.

**Pembagian ownership:** n8n menguasai Telegram production, schedule, OAuth Workspace, ledger, deterministic rules, action state dan audit. Hermes menerima scope sempit untuk reasoning/research; upstream memory/skills bukan otoritas atas transaksi, tugas, kebijakan atau preferensi yang sudah disetujui. Hanya satu executor berwenang untuk setiap write. Jangan expose editor n8n, Docker socket, filesystem host, token global atau database langsung kepada Hermes. Isolasi profil, credential, egress dan toolset; API server dapat menjalankan tools sehingga prompt 'read-only' saja tidak cukup. Nonaktifkan terminal/file write, scheduler dan gateway Telegram Hermes pada pilot production; enforce read-only di kedua sisi.

**DoD Athena:** jalur delegasi read-only terbukti aman, bermanfaat, observable dan reversible; n8n-only tetap berfungsi. Adopsi Hermes dinyatakan `CONDITIONAL` sampai benchmark dan persetujuan selesai. Jika go/no-go menyatakan tidak layak, simpan ADR dan nonaktifkan bridge; tidak menghambat Era 1.

**Anti-scope:** migrasi Supervisor penuh, menulis database memory langsung antar-runtime, auto-sync memory tanpa review, self-modifying production, akses CLI/SSH bebas, duplicate scheduler, transaksi finansial otomatis. Write dan coding execution menunggu Bella/Brianna.

### 6.8 Era 0 exit gate — Foundation locked

- [ ] v0.2.4 tetap 11/11 valid setelah regression dan seluruh P0 reliabilitas lulus.
- [ ] Routine, knowledge, productivity, reporting, dan personal finance core berfungsi end-to-end.
- [ ] Data lineage, action state, permission, backup, recovery dan audit telah diuji.
- [ ] Athena memiliki keputusan go/no-go dan rollback; jika diadopsi, read-only gateway dan session isolation lulus. Jika ditolak, n8n-only tetap memenuhi gate.
- [ ] Scope opsional yang ditunda mempunyai alasan dan tidak menjadi ketergantungan tersembunyi.
- [ ] Tidak ada P0/P1 blocker terbuka; pemilik proyek menyetujui milestone `v1.0.0`.

---

## 7. Era 1 — Namespace B

**Context-Aware Personal Co-Pilot** — target: HYERA mengenal preferensi, memahami konteks yang diizinkan, mendukung berbagai media, dan dapat membantu pekerjaan kompleks dengan konfirmasi. Agent runtime eksternal hanya diadopsi setelah pilot membuktikan manfaat.

### 7.1 🎙️ v1.0 Beatrice — Multimodal Interaction

**Dependensi:** file ingestion Alana, message reliability Aurel, personal data contract Amara. Bila Athena go, evaluasi reuse voice/media capability Hermes; n8n tetap memiliki Telegram ingress dan fallback sampai cutover tervalidasi.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.0.0 — Bidirectional Voice | Pertahankan STT existing; tambahkan TTS, mode text/voice/auto berdasarkan preferensi, transkrip sebagai alternatif, timeout. | Voice response dapat diputar; intent dan action tidak berubah dibanding teks; kegagalan TTS fallback ke teks. |
| v1.0.1 — Multimodal Conversation | Foto, screenshot, dokumen dan caption dalam satu percakapan; vision/OCR routing, korelasi attachment, validasi supported types. | Input berbeda masuk jalur yang tepat; stiker/format unsupported ditangani aman; isi gambar bukan instruksi terpercaya. |
| v1.0.2 — Telegram Mini App MVP | Dashboard personal read-only untuk task, agenda, cashflow, goal; validasi identitas sesi server-side; akses mobile. | Pengguna sah melihat data konsisten, token tidak muncul di client, user lain tidak dapat mengakses. |
| v1.0.3 — Interaction Quality | Benchmark latency audio, antrean, progress/typing, accessibility, preferensi bahasa dan kontrol voice; tetapkan SLO dari hasil nyata. | Latensi p50/p95 dan error rate tercatat; replay tidak memicu action dua kali; pengguna dapat memilih text-only. |

**DoD:** media dapat dipertukarkan tanpa kehilangan konteks atau menurunkan kontrol pengguna. Tidak ada target latensi absolut sebelum benchmark.

### 7.2 🧠 v1.1 Bianca — Personalization & Long-Term Memory

**Dependensi:** knowledge retrieval, durable state dan data lifecycle. Semantic memory berbeda dari RAG dokumen serta chat history. Bila Athena go, evaluasi memory/session search/skills Hermes sebagai provider di balik kontrak HYERA. Jangan membangun ulang fitur yang memenuhi acceptance; batas kapasitas, provenance, review, deletion dan export tetap diuji. Postgres conversation/action state tidak diganti otomatis.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.1.0 — User Profile & Preferences | Bahasa, tone, waktu tenang, format jawaban, prioritas, aturan personal; preference registry terstruktur. | Preferensi dapat dilihat, diubah, dihapus; aturan baru mengalahkan preferensi lama; tidak menyimpulkan atribut sensitif tanpa izin. |
| v1.1.1 — Semantic & Episodic Memory | Ekstraksi kandidat fakta/keputusan, timestamp, provenance, confidence, konfirmasi untuk informasi penting; retrieval terarah. | Fakta relevan tersedia setelah window chat terlewati; fakta kadaluarsa/bertentangan diberi penanda; tidak menyimpan semua chat sebagai fakta. |
| v1.1.2 — Procedural Memory | Simpan rutinitas dan SOP personal sebagai aturan eksplisit, versioned dan reversible; gunakan policy precedence. | Instruksi yang diubah tidak menghasilkan dua aturan bertentangan; pengguna dapat menonaktifkan prosedur. |
| v1.1.3 — Voice & Persona Personalization | Pengaturan kecepatan/tone TTS, gaya bilingual opsional, mode fokus vs kasual, consistency tests. | Persona konsisten lintas channel tanpa mengorbankan fakta dan keamanan; pengguna dapat mengembalikan default. |
| v1.1.4 — Memory Governance | Review/correct/delete, TTL, export, consent, selective retrieval, propagation ke index/cache; audit source. | Memory yang dihapus tidak diambil kembali dari index/cache aktif; backup lifecycle dijelaskan; preferensi tidak menimpa otorisasi. |

**DoD:** pengguna dapat mengetahui dan mengendalikan apa yang HYERA ingat; memori tetap akurat dan tidak menjadi sumber kebenaran palsu.

### 7.3 🎛️ v1.2 Bella — Interactive UI & Human Approval

**Dependensi:** basic action policy Alya, action log Aurel, identity Beatrice. Mekanisme konfirmasi sederhana sudah wajib sebelum era ini; Bella memperluas UI dan policy. Jika Hermes digunakan, mapping approval runtime ke action ID/payload hash HYERA wajib diuji; deny-by-default jika approval tidak dapat diteruskan dengan aman.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.2.0 — Telegram Interactive Actions | Inline keyboard, callback handler, approve/reject/snooze, validasi chat/user, expiry, single-use action token. | Callback expired, replay, user berbeda ditolak; klik action valid menghasilkan hasil terverifikasi. |
| v1.2.1 — Approval Gateway | Pending action store dengan target, payload, scope, risiko, expiry; approval terikat hash payload; review sebelum side effect. | Mengubah payload setelah approval memerlukan approval baru; reject/cancel tidak mengeksekusi action. |
| v1.2.2 — Permission Policy & Audit | Action classes, allowlist, read/write scopes, policy enforcement sebelum tool, audit log dan revocation. | Policy deny tidak dapat dilewati prompt/model; tindakan terkait punya jejak approval dan result. |
| v1.2.3 — Interactive Planning & Undo | Preview multi-step plan, konfirmasi per langkah berisiko, status/undo untuk action reversible. | Pengguna dapat menolak sebagian rencana; rollback tidak menyatakan berhasil bila aksi sebenarnya tidak dapat dibalik. |

**DoD:** setiap action berisiko dapat ditinjau, dibatasi, disetujui, ditolak, dan diaudit secara eksplisit. Bella merupakan dependensi wajib untuk execution berisiko di Brianna.

### 7.4 💻 v1.3 Brianna — Personal Developer & DevOps Assistant [NEW]

**Dependensi:** Bella, Aurel, repository allowlist. **Strategi:** read-only → proposal → sandboxed write → controlled deployment. Jika Athena go, prioritaskan evaluasi terminal/sandbox/skills Hermes sebelum membangun executor baru; akses CLI eksternal tetap membutuhkan instalasi, scope, approval dan bukti kelayakan. Jangan memberikan raw shell host kepada LLM.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.3.0 — GitHub Read-Only Intelligence | Akses repository personal yang diizinkan, commits, issues, PR, release, CI status; webhook opsional dengan signature verification. | Data hanya dari repo allowlist; source link dan timestamp benar; tidak ada write. |
| v1.3.1 — Coding Agent Feasibility Pilot | Evaluasi Hermes (jika Athena go), Claude CLI, Antigravity CLI jika tersedia resmi, OpenAI Agents SDK/API atau alternatif; benchmark task nyata, biaya, latensi, reliability. | Minimal satu opsi dibuktikan pada repo dummy; tidak mengasumsikan CLI tersedia atau akses host otomatis; ADR pilih/menolak runtime. |
| v1.3.2 — Controlled Execution Bridge | Isolated worker/container atau job runner, least privilege, command/tool allowlist, directory policy, network restriction, timeout, resource cap, log redaction; approval terikat action. | Percobaan akses di luar repo, secret, command terlarang, dan timeout diblokir; job dapat dihentikan; host production tidak terekspos. |
| v1.3.3 — Code Review & Testing | Agent membaca repo, mengusulkan diff, menjalankan test dalam sandbox, menghasilkan laporan hasil dan failure. | Test log dan diff tersedia; perubahan hanya di branch/worktree sementara; kegagalan test tidak diklaim sukses. |
| v1.3.4 — Approved Change & PR Workflow | Buat branch/commit/PR sesuai persetujuan, CI verification, reviewer gate; larang merge/deploy otomatis secara default. | Approval sesuai diff/target; PR dapat ditelusuri; branch protection dan secret scanning berlaku. |
| v1.3.5 — Durable Developer Jobs | Job state, progress, checkpoint, cancel, retry yang aman, bounded iteration/cost, laporan akhir; opsional controlled deploy terpisah. | Job bisa berhenti dan dilanjutkan tanpa duplikasi side effect; deploy bila diizinkan tetap memakai approval baru dan rollback plan. |

**DoD:** HYERA mampu membantu proyek development personal secara aman, dari pembacaan repo hingga proposal perubahan yang diuji. Integrasi provider tertentu tidak menjadi syarat jika opsi lain memenuhi tujuan.

**Anti-scope:** SSH bebas ke host, penggunaan token administrator, auto-merge ke main, akses repo tempat kerja tanpa izin, menyebarkan secret, atau self-modification production.

### 7.5 🖥️ v1.4 Brenda — Multi-Platform Personal Hub

**Dependensi:** Mini App Beatrice, profile Bianca, approval Bella. Nomor v1.3 lama dipindahkan karena belum dirilis. Jika Athena go, evaluasi channel adapter Hermes tanpa mengaktifkan dua pemilik bot atau jadwal; satu identity dan action gateway tetap wajib.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.4.0 — Personal Web Dashboard | Timeline, goals, tasks, financial overview, knowledge search, job status; responsive web, read-only terlebih dahulu. | Angka/status identik dengan sumber; sesi terautentikasi; logout dan revoke session berfungsi. |
| v1.4.1 — Cross-Channel State | Shared user ID, thread mapping, preference sync, pagination, idempotency lintas Telegram/Web; channel adapter. | Berpindah channel mempertahankan konteks yang diizinkan; pesan dan action tidak dieksekusi ganda. |
| v1.4.2 — Scoped Access & Notification Preferences | Pengelolaan sesi/perangkat, pemilihan channel, quiet hours, optional limited roles bila memang diperlukan; bukan platform multi-user. | Akses perangkat dicabut segera; notifikasi tidak diduplikasi; default single-owner tetap aman. |
| v1.4.3 — Personal Control Center | Pengaturan memory, privacy, approval, workflow toggles, biaya dan export dari dashboard; audit konfigurasi. | Pengguna dapat mengelola pengaturan tanpa mengedit prompt; perubahan policy sensitif memerlukan autentikasi ulang/konfirmasi. |

**DoD:** channel baru tidak membuat sumber data atau memory terfragmentasi; pengaturan dan status konsisten.

### 7.6 🧭 v1.5 Belvina — Life Telemetry & Context Awareness [NEW]

Jika Athena go, Hermes dapat menalar sinyal terkurasi; pengumpulan data, consent, retention dan korelasi ID tetap dikelola HYERA. Tidak ada akses lokasi/aktivitas mentah tanpa scope.

**Status:** CONDITIONAL untuk sumber telemetry. **Dependensi:** consent, profile, goals, GitHub read-only, permission UI, data lifecycle.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.5.0 — Context Event Registry | Normalisasi sinyal Calendar, Tasks, Finance, GitHub dan project activity; event timestamp, source, consent scope, confidence. | Event dapat ditelusuri dan didedup; commit tidak otomatis berarti task selesai. |
| v1.5.1 — Cross-Source Context | Kaitkan event dengan goal/project yang diizinkan; contextual suggestions, provenance, freshness; jangan mengasumsikan korelasi adalah sebab-akibat. | Saran mencantumkan alasan dan sumber; konflik data tidak diselesaikan dengan dugaan. |
| v1.5.2 — Opt-In Mobility Context | Telegram location pin yang dibagikan pengguna, lokasi agenda, estimasi perjalanan melalui API resmi bila tersedia; uji kelayakan Maps/Timeline tanpa asumsi akses otomatis. | Lokasi hanya digunakan dalam scope izin, waktu dan retensi terbatas, delete/revoke berfungsi; tidak ada continuous tracking default. |
| v1.5.3 — Context-Aware Proactivity | Event-triggered suggestions, notification budget, quiet hours, acknowledgement, snooze, stale-context rejection. | Tidak mengirim notifikasi jika kebutuhan sudah ditangani; pengguna dapat menolak kategori sinyal; tidak mengganggu rutinitas. |
| v1.5.4 — Personal Activity Review | Ringkasan aktivitas mingguan yang dapat dipilih: project, agenda, pengeluaran, pencapaian; bukan surveillance score. | Ringkasan mencerminkan event yang tersedia, memperlihatkan gap data, dan dapat dimatikan. |

**DoD:** HYERA memahami konteks yang sengaja diberikan atau diizinkan, bukan memonitor seluruh aktivitas secara diam-diam. Integrasi lokasi dapat dihilangkan tanpa menggagalkan seluruh keluarga versi.

### 7.7 📈 v1.6 Bridget — Predictive Personal Intelligence & Early Warning

**Status:** CONDITIONAL pada histori dan kualitas data. **Dependensi:** Amara, Astrid, Belvina (hanya sinyal relevan). Nomor v1.5 lama digeser dan fokus diubah menjadi personal.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.6.0 — Forecasting Baseline | Proyeksi cashflow, budget burn, kebutuhan tabungan atau beban jadwal dengan metode sederhana; train/test chronological split, benchmark naïve. | Model dibanding baseline dan hanya dipakai jika berguna; hasil menyatakan horizon, asumsi, dan error historis. |
| v1.6.1 — Personal Anomaly Detection | Deteksi pengeluaran tidak lazim, jadwal overload, atau deviasi target berdasarkan threshold dan data historis; user feedback. | Alert menunjukkan data dan alasan; perubahan kebiasaan tidak dilabeli masalah secara otomatis; false positive diukur. |
| v1.6.2 — Early Warning & Scenario Preview | Peringatan potensi shortfall budget/goal, workload conflict, cash buffer; scenario sederhana dengan rentang. | Forecast tidak dianggap kepastian; data kurang menampilkan no forecast; tidak ada keputusan finansial otomatis. |
| v1.6.3 — Calibration & Drift Monitoring | Backtest, calibration, drift, perbandingan error dan feedback; fallback rule-based jika model memburuk. | Model dapat dinonaktifkan atau diganti; versi data/model tercatat; kualitas lebih buruk tidak dipromosikan. |

**DoD:** prediksi memberi nilai tambah yang terukur dibanding metode sederhana, tetap transparan, dan tidak memicu tindakan berisiko tanpa pengguna.

### 7.8 Era 1 exit gate — Context-aware co-pilot

- [ ] Preferensi dan memori dapat ditinjau, dikoreksi, dan dihapus.
- [ ] Approval gateway dan action policies diuji terhadap replay, stale action, dan akses tidak sah.
- [ ] Channel, voice, dan knowledge memakai state yang konsisten.
- [ ] Developer execution dibatasi sandbox atau tetap read-only jika belum layak; tidak ada bypass approval.
- [ ] Sinyal telemetry bersifat opt-in; data freshness dan ketidakpastian forecast ditampilkan.
- [ ] Pemilik proyek menyetujui kesiapan menuju autonomous multi-agent; tidak ada P0/P1 blocker.

---

## 8. Era 2 — Namespace C

**Supervised Autonomous Chief of Staff** — target: HYERA mengelola tujuan kompleks melalui specialist agents, mempertahankan job state, memeriksa hasil, dan meminta persetujuan hanya ketika diperlukan. Istilah *Chief of Staff* menggambarkan pengelolaan kehidupan dan proyek pengguna, bukan pengelolaan suatu instansi.

Arsitektur supervisor–specialist sudah ada sejak Alya; Catrine tidak memperkenalkannya kembali. Era ini meningkatkan kualitas orkestrasi, lifecycle pekerjaan, dan tingkat autonomi yang dapat dipertanggungjawabkan. Specialty agents dapat tetap berupa n8n sub-workflow jika memenuhi kebutuhan. Bila Athena go, gunakan kemampuan delegasi dan job runtime Hermes setelah memenuhi contract, evidence, cost dan recovery gate Catrine. Jangan membangun parallel executor hanya untuk menduplikasi kemampuan yang sudah terbukti.

### 8.1 🧩 v2.0 Catrine — Advanced Autonomous Orchestration

**Dependensi:** durable developer jobs, approval gateway, observability, memory governance.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.0.0 — Planner / Executor / Reviewer | Supervisor menyusun plan terstruktur (goal, steps, dependencies, tools, risk, expected output); executor dan reviewer memiliki batas peran. | Plan dapat diperiksa; action di luar scope tidak dijalankan; hasil reviewer mengacu pada bukti, bukan penilaian kosong. |
| v2.0.1 — Shared Agent State | Job ID, step ID, dependency graph, checkpoints, artifact refs, scoped memory; data contract antar-agent. | Beberapa agent dapat bekerja pada satu job tanpa salah konteks; state yang sudah selesai tidak dikerjakan ulang. |
| v2.0.2 — Parallel & Durable Execution | Queue, concurrency cap, per-step timeout, bounded retry, cancel, resume, resource budget, dead-letter handling. | Simulasi restart/timeout/retry tidak menggandakan tindakan eksternal; job gagal dapat dihentikan atau dipulihkan. |
| v2.0.3 — Result Validation & Synthesis | Schema validation, deterministic verification, source provenance, conflict handling, independent review untuk high-impact output. | Hasil tidak valid ditolak/ditandai; final answer membedakan completed, partial, blocked dan failed. |
| v2.0.4 — Runtime Integration & Evaluation | Evaluasi n8n-only vs Hermes (hasil Athena) vs custom runtime/Agents SDK untuk job tertentu; MCP adapter dengan izin terbatas; tracing lintas runtime. | Pilihan teknologi didasarkan pada benchmark, maintainability dan biaya; tidak perlu migrasi jika n8n memenuhi SLO. |

**Job lifecycle usulan:**

```mermaid
stateDiagram-v2
    [*] --> Planned
    Planned --> Running: authorized
    Running --> WaitingApproval: risky action
    WaitingApproval --> Running: approved
    WaitingApproval --> Cancelled: rejected or expired
    Running --> Reviewing: steps completed
    Reviewing --> Completed: evidence validated
    Reviewing --> Running: bounded correction
    Reviewing --> Failed: validation exhausted
    Running --> Blocked: missing dependency
    Blocked --> Running: dependency resolved
    Running --> Failed: retry budget exhausted
    Running --> Cancelled: user cancels
    Blocked --> Cancelled: user cancels
    Completed --> [*]
    Failed --> [*]
    Cancelled --> [*]
```

**DoD:** pekerjaan kompleks memiliki state yang dapat dilanjutkan, batas biaya dan iterasi, audit, approval dan verifikasi. Pengguna dapat mengetahui apa yang sedang dikerjakan serta menghentikannya. Completed berarti hasil terverifikasi, bukan sekadar model berhenti.

### 8.2 💼 v2.1 Celine — Personal Wealth & Financial Specialist

**Dependensi:** Amara, Bridget (jika predictive data cukup), Catrine. Amara membangun data dan perhitungan; Celine menggunakan fondasi tersebut untuk investigasi dan analisis multi-step. Tidak ada autonomous money movement.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.1.0 — Financial Specialist Agent | Delegasi analisis cashflow, budget, net worth, return dan goal kepada specialist; baca tool deterministik yang sama dengan Amara. | Agent tidak menghitung ulang angka dengan LLM; fakta dan asumsi dapat ditelusuri; hasil konsisten dengan laporan rutin. |
| v2.1.1 — Financial Investigation | Menelusuri anomali pengeluaran, biaya berulang, perbedaan saldo dan gap transaksi; candidate explanations, bukan tuduhan. | Setiap temuan memiliki sumber; pengguna dapat menolak atau memperbaiki matching; tidak ada perubahan ledger tanpa izin. |
| v2.1.2 — Personalized Wealth Research | Ringkasan aset, biaya produk, risiko, diversifikasi dan informasi pasar dari sumber yang diizinkan; bedakan edukasi dengan rekomendasi personal. | Harga/berita mencantumkan timestamp; risiko, ketidakpastian, keterbatasan data dinyatakan; tidak ada buy/sell otomatis. |
| v2.1.3 — Financial Plan Review | Analisis beberapa horizon, kebutuhan dana, skenario cash buffer, target tabungan, trade-off; hasil dapat diteruskan ke Daphne. | Skenario dapat direproduksi dengan asumsi yang sama; pengguna menentukan prioritas dan keputusan akhir. |

**DoD:** HYERA dapat membantu memahami penyebab perubahan keuangan dan opsi perencanaan tanpa mengarang data, memberi kepastian return, atau mengambil alih keputusan finansial.

### 8.3 🔎 v2.2 Clara — Research & Information Intelligence

**Dependensi:** Alana, knowledge memory Bianca, controlled tools Catrine. Web research adalah perluasan yang dapat diujicoba lebih awal bila memang dibutuhkan; keluarga Clara mematangkan research workflow. Bila Athena go, reuse web/browser research Hermes dengan provenance dan untrusted-content policy; Clara berfokus pada kualitas bukti, bukan membuat browser engine baru.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.2.0 — Source-Aware Research Agent | Search/browse sumber publik yang diizinkan, query planning, cross-check, timestamp, sitasi; filter konten tidak terpercaya. | Klaim faktual memiliki rujukan; sumber yang tidak tersedia dilaporkan; prompt injection dari halaman tidak dijalankan. |
| v2.2.1 — Personal Information Briefing | Topik yang dipilih pengguna, market/macro watch, project technology updates, kurasi berdasarkan relevansi; subscription opt-in. | Informasi lama tidak disebut terbaru; sumber berita dibedakan dari interpretasi; frequency dan unsubscribe tersedia. |
| v2.2.2 — Comparative Research | Membandingkan pilihan tools, kursus, produk, atau pendekatan project; kriteria eksplisit, tabel bukti dan ketidakpastian. | Kesimpulan sesuai kriteria pengguna dan rujukan; konflik sumber ditandai; tidak mengklaim telah menguji produk jika belum. |
| v2.2.3 — Durable Research Projects | Multi-step research, evidence store, incremental synthesis, artifact generation, review dan handoff ke personal projects. | Pekerjaan dapat di-resume; referensi tetap tersedia; hasil akhir menunjukkan coverage dan gap penelitian. |

**DoD:** HYERA menghasilkan riset personal yang dapat diperiksa, bukan sekadar ringkasan hasil model tanpa sumber. Pengguna dapat mengendalikan topik dan frekuensi pemantauan.

### 8.4 📋 v2.3 Chloe — Personal Secretary & Task Delegation

**Dependensi:** Astrid, Bianca, Bella, Catrine. Fokus pada koordinasi komitmen pengguna dan pekerjaan yang dapat didelegasikan secara aman kepada agent, bukan pengawasan staf.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.3.0 — Meeting & Conversation Intelligence | Dari rekaman/dokumen yang diperoleh dengan izin: transkripsi, ringkasan, keputusan, kandidat action item, due date dan source refs. | Action item dapat ditelusuri ke sumber; pembicara/tanggal yang tidak jelas tidak ditebak; consent dan retensi berlaku. |
| v2.3.1 — Commitment Follow-Up | Hubungkan komitmen ke project/task/calendar, deteksi overdue, reminder berbasis status, draft follow-up. | Tidak mengirim ulang bila komitmen selesai/dibatalkan; follow-up eksternal memerlukan izin. |
| v2.3.2 — Delegated Personal Jobs | Pengguna memberi tujuan; Chloe membuat job spec, memilih agent/tool, mengatur dependensi dan batas waktu; review sebelum action berisiko. | Delegasi sesuai scope; job status dapat diperiksa; agent tidak memperluas kewenangan sendiri. |
| v2.3.3 — Personal Administration | Draft email, pengelolaan dokumen rutin, checklist persiapan acara, appointment planning dan koordinasi proyek personal. | Pengiriman/pemesanan/pengubahan eksternal mengikuti approval; tidak ada asumsi bahwa draft telah dikirim. |

**DoD:** HYERA dapat mengikuti komitmen dari percakapan hingga eksekusi dan bukti hasil, tanpa mengubah status atau berkomunikasi dengan pihak lain di luar kewenangan pengguna.

### 8.5 🛡️ v2.4 Charlotte — Advanced Agent Evaluation & Governance [NEW]

Jika hybrid aktif, cakup tracing lintas n8n–Hermes, policy enforcement di gateway, provenance skills, budget per job dan evaluasi kegagalan antar-runtime. Governance minimum tetap wajib sejak Alya/Athena.

**Dependensi:** observability Aurel, approval Bella, job lifecycle Catrine, specialist agents. Governance dasar sudah berlaku sejak Alya, bukan baru dimulai di Charlotte.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.4.0 — Evaluation Harness | Dataset intent, tool routing, numeric fidelity, citation, memory retrieval, job completion, refusal/approval; fixture versioned dan repeatable. | Evaluasi dapat dijalankan terhadap kandidat model/prompt/runtime dengan hasil terbandingkan; tidak menggunakan data sensitif tanpa izin. |
| v2.4.1 — Policy Engine Maturity | Central policy evaluation, per-agent tool scope, job budget, deny precedence, policy version; cross-agent identity. | Delegasi tidak memperbesar privilege; deny tetap berlaku saat tool dipanggil dari sub-agent. |
| v2.4.2 — Adversarial & Failure Testing | Uji prompt injection dokumen/web, malicious tool output, replay, privilege escalation, resource exhaustion, stale approval dan database failure. | Tidak ada critical bypass pada skenario wajib; hasil, remediasi, dan residual risk terdokumentasi. |
| v2.4.3 — Agent Release Management | Canary/parallel evaluation untuk perubahan prompt/model; champion-challenger, model rollback, drift monitor dan release gate per specialist. | Kandidat yang regresi tidak dipromosikan; versi sebelumnya dapat dipulihkan; penggunaan data terkontrol. |

**DoD:** peningkatan kemampuan agent dapat dinilai secara konsisten, bukan semata berdasarkan demo. Policy, evaluasi, dan audit diterapkan lintas agent.

### 8.6 🔒 v2.5 Cassandra — Private AI & Local Inference

Jika Athena go, evaluasi provider lokal yang kompatibel dengan Hermes dan n8n, serta uji egress semua tool/backends. Agent runtime self-hosted bukan bukti inferensi atau tool processing sepenuhnya lokal.

**Status:** CONDITIONAL. **Dependensi:** workload dan privacy assessment, hardware feasibility, evaluation Charlotte. Privasi dasar tidak menunggu versi ini. Cassandra tidak menjanjikan 100% offline untuk workflow yang bergantung pada layanan cloud.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.5.0 — Local Inference Pilot | Benchmark local model untuk summarization, classification, private document tasks, tool use; ukur RAM/VRAM, latensi, kualitas dan biaya. | Pilihan model berbasis hasil workload nyata; model yang tidak memenuhi kualitas tetap opsional/nonproduction. |
| v2.5.1 — Data Classification & Inference Routing | Public/private/restricted data labels, redaction, local-only routing bila dipilih, fail-closed bila local tidak tersedia. | Restricted payload tidak keluar ke cloud ketika policy local-only; fallback tidak mengirim data secara diam-diam. |
| v2.5.2 — Private Knowledge Processing | Local embeddings/index, restricted file store, retention, encryption dan access controls; batasi egress. | Dokumen restricted diproses sesuai policy; akses/index dapat dicabut; audit network membuktikan pembatasan yang dinyatakan. |
| v2.5.3 — Hybrid Runtime Optimization | Model routing sesuai sensitivity, task, latency, budget; optional acceleration; quality and resilience tests. | Penggantian model tidak merusak kontrak action; kebijakan privasi lebih utama dari biaya atau latensi. |

**DoD:** tersedia mode pemrosesan yang sesuai kebutuhan privasi dan kapasitas pengguna, atau keputusan ADR yang menjelaskan mengapa local inference belum layak. Istilah *air-gapped* hanya digunakan untuk deployment yang benar-benar terisolasi dari jaringan; bukan sinonim self-hosted.

### 8.7 Era 2 exit gate — Supervised autonomy

- [ ] Multi-step jobs punya plan, checkpoint, budget, cancellation, dan recovery.
- [ ] Specialist outputs dapat diverifikasi; tidak ada angka atau status action fiktif.
- [ ] Policy enforcement berlaku terhadap semua jalur eksekusi dan delegasi.
- [ ] Agent evaluation dan adversarial testing repeatable; tidak ada P0/P1 blocker.
- [ ] Pengguna dapat memeriksa dan menghentikan pekerjaan, serta menarik izin.
- [ ] Data handling untuk setiap provider/runtime sesuai kebijakan; local mode tidak dipaksakan bila tidak layak.

---

## 9. Era 3 — Namespace D

**Adaptive Personal Intelligence Ecosystem** — target jangka panjang: HYERA menjadi lapisan kecerdasan personal yang dapat mengoordinasikan aplikasi dan rutinitas, menilai pilihan hidup, dan mengusulkan perbaikan sistem secara bertanggung jawab. Era ini bukan ekspansi ke multi-instansi atau enterprise.

### 9.1 ⚙️ v3.0 Danielle — Governed Self-Optimization

**Dependensi:** Catrine, Charlotte, Brianna (controlled changes), Aurel. Self-optimization berarti rekomendasi dan perbaikan teruji, bukan agent yang bebas menulis ulang dirinya sendiri. Bila Athena go, mekanisme learned skills Hermes dapat menjadi sumber kandidat perbaikan; perubahan memory/skill yang berdampak pada perilaku wajib review, diff, test dan rollback. Tool file/terminal tidak boleh menjadi jalan memintas approval.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v3.0.0 — Workflow Performance Advisor | Analisis failure, latency, token cost, notification fatigue, tool selection; rekomendasi perbaikan dari telemetry. | Setiap rekomendasi memiliki bukti dan estimasi dampak; tidak mengubah production. |
| v3.0.1 — Sandboxed Improvement Proposals | Siapkan diff prompt/workflow/config pada branch atau staging; jalankan regression dan evaluation suite; review perubahan. | Perubahan dapat dibandingkan dengan baseline; rollback tersedia; tidak ada akses produksi otomatis. |
| v3.0.2 — Approved Optimization & Recovery | Apply perubahan terpilih dengan persetujuan, canary, monitor, rollback; auto-recovery hanya untuk tindakan rendah risiko yang telah diizinkan. | Perubahan production dapat ditelusuri ke approval dan test; anomali memicu stop/rollback sesuai policy. |
| v3.0.3 — Feedback-Driven Routine Tuning | Evaluasi utility notifikasi, prioritas, dan workflow yang sering dipakai; eksperimen terbatas dan reversible. | Pengguna dapat menolak perubahan rutinitas; tujuan dan metrik dinyatakan; optimasi tidak mengejar engagement semata. |

**DoD:** HYERA dapat membantu meningkatkan dirinya melalui siklus evidence → proposal → test → approval → deployment → monitor. Policy dan permission tidak boleh diubah sendiri oleh agent.

### 9.2 🔗 v3.1 Diana — Personal Interoperability & Data Portability

**Dependensi:** Brenda, Belvina, memory governance Bianca, Charlotte. Fokus mengintegrasikan ekosistem personal secara fleksibel tanpa mengunci pengguna pada satu provider.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v3.1.0 — Connector Contract & Registry | Standardisasi konektor Calendar, Tasks, Drive, notes, finance, developer tools; adapter capabilities, scopes, versioning, health, rate limits. | Konektor baru dapat ditambahkan tanpa mengubah inti Supervisor; kontrak diuji; error standard. |
| v3.1.1 — Personal Data Graph | Relasi project, goal, task, note, document, transaction dan event melalui ID yang terverifikasi; provenance dan conflict resolution. | Hubungan dapat dikoreksi; tidak menyatukan identitas dari asumsi; pencabutan izin menghapus relasi/index yang tidak sah. |
| v3.1.2 — Provider Portability | Export/import personal state dalam format terbuka; mapping antar-provider; migration preview dan reconciliation. | Migrasi dapat diuji tanpa menimpa sumber; jumlah record dan referensi cocok; pengguna dapat kembali ke provider sebelumnya. |
| v3.1.3 — Personal Automation Marketplace (Optional) | Katalog template internal milik pengguna, permission manifest, test fixture dan enable/disable; bukan marketplace publik wajib. | Template tidak membawa secret; izin dan side effect terlihat; default nonaktif sampai disetujui. |

**DoD:** HYERA dapat mengganti atau menambah sumber data tanpa kehilangan kendali atas data pribadi atau memerlukan rewrite arsitektur inti.

### 9.3 🔮 v3.2 Daphne — Personal Strategic Decision Intelligence

**Dependensi:** Amara, Astrid, Celine, Clara, Bridget bila tersedia, Catrine. Fokus membantu pengguna menimbang pilihan, bukan menentukan keputusan yang harus diambil.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v3.2.0 — Personal Scenario Engine | What-if untuk tabungan, pengeluaran, pembelian, alokasi waktu, target project dan perubahan prioritas; formula deterministic. | Input, asumsi dan output dapat diperiksa; skenario yang sama menghasilkan angka yang sama. |
| v3.2.1 — Multi-Objective Decision Support | Bandingkan opsi berdasarkan kriteria pengguna (biaya, waktu, risiko, manfaat, preferensi), sensitivity analysis dan trade-off. | Bobot dapat diedit; opsi tidak diperingkat seolah objektif tanpa kriteria; keterbatasan data dinyatakan. |
| v3.2.2 — Long-Horizon Personal Planning | Rencana lintas bulan/tahun untuk tujuan personal, keuangan, pembelajaran, karier dan project; milestone, dependency, review cadence. | Rencana dapat direvisi; tidak ada prediksi pasti; perubahan komitmen memerlukan konfirmasi. |
| v3.2.3 — Decision Journal & Review | Catat opsi, asumsi, alasan, keputusan pengguna, hasil aktual dan refleksi; gunakan sebagai referensi untuk keputusan berikutnya. | Pengguna dapat mengoreksi/menghapus catatan; hasil evaluasi membedakan keputusan dan outcome; tidak menghakimi pengguna. |

**DoD:** HYERA membantu pengambilan keputusan dengan informasi yang relevan, kalkulasi transparan, sumber, dan asumsi; keputusan akhir tetap berada pada pengguna.

### 9.4 Era 3 exit gate — Adaptive personal intelligence

- [ ] Optimasi sistem dikendalikan manusia, diuji dan reversible.
- [ ] Integrasi personal dapat ditambah, diputus dan dimigrasikan dengan aman.
- [ ] Semua keputusan berdampak besar tetap dalam kendali pengguna.
- [ ] Data ownership, privacy, policy, audit dan portability tetap terjaga.
- [ ] Pemilik proyek menilai manfaat nyata, biaya, beban pemeliharaan dan kesesuaian visi sebelum merencanakan era berikutnya.

---

## 10. Arsitektur evolusioner dan strategi teknologi

### 10.1 Baseline logical architecture (v0.2.4)

```mermaid
flowchart TD
    U[Telegram user] --> I[Input validation / STT]
    I --> R[Routing + session context]
    R --> S[Personal Supervisor]
    S --> W[Workspace and Notes Cluster]
    S --> F[Finance and Market Cluster]
    W --> G[Calendar / Tasks / Gmail / Brain Dump]
    F --> H[Cashflow / portfolio / market data]
    F --> V[Deterministic weekly analytics]
    C[Proactive Check-in] --> G
    C --> H
    B[Morning Briefing] --> G
    Q[Weekly Review] --> QR[Build Weekly Review - separate WoW logic]
    Q --> G
    Q --> H
    QR --> T
    Q --> P
    S <--> P[(PostgreSQL Chat Memory)]
    C --> P
    S --> T[Telegram delivery + fallback]
    C --> T
    B --> T
    T --> U
```

Diagram merupakan abstraksi kapabilitas; `QR` dan `V` sengaja terpisah sesuai export v0.2.4. Alur aktual Weekly Review lengkap ada di bagian 3.7. Jalur eksperimen legacy sengaja tidak ditampilkan karena di luar core roadmap.

### 10.2 Target architecture (Era 2–3)

```mermaid
flowchart TD
    U[User: Telegram / Web / Voice] --> G[Identity / Intake / Routing / n8n]
    E[Schedule and consented events] --> G
    G --> O[Supervisor and Job Planner]
    O --> P[Policy and Approval Gateway]
    P --> H[Hermes runtime - conditional Athena]
    H --> X
    H --> V
    P --> W[Workspace and Goal Specialist]
    P --> F[Finance and Wealth Specialist]
    P --> K[Knowledge and Research Specialist]
    P --> D[Developer and DevOps Specialist]
    P --> C[Context and Planning Specialist]
    W --> X[Scoped integrations / deterministic services]
    F --> X
    K --> X
    D --> Y[Isolated job runner / sandbox]
    C --> X
    X --> V[Result Validation and Evidence]
    Y --> V
    V --> O
    V --> R[User-facing synthesis and status]
    O <--> S[(Memory / Job State / Preferences)]
    P --> A[(Action audit / approvals)]
    X --> A
    Y --> A
    V --> A
```

### 10.3 Technology adoption strategy

| Komponen | Baseline | Arah pengembangan | Keputusan |
| :--- | :--- | :--- | :--- |
| Orchestration | n8n visual editor | Sub-workflow, queue/worker jika perlu, reusable workflows | Tetap backbone utama. |
| LLM | Provider/model dikonfigurasi di workflow | Provider adapter, evaluation, routing | Model dapat diganti; nama model bukan identitas permanen HYERA. |
| Calculation | n8n Code node | Shared deterministic library/service bila kompleks | Kode untuk angka, tanggal, validasi. |
| Memory | PostgreSQL Chat Memory (key efektif berawalan `=`) | Preference, semantic/episodic, procedural memory; Hermes memory/skills opsional | Postgres untuk chat/action state; mapping dan lifecycle terpisah, evaluasi provider. |
| State | Workflow + chat context | Check-in/action/job state tables | Pisahkan lifecycle dari riwayat percakapan. |
| Knowledge | Brain Dump, dokumen/Sheets existing | Drive, extraction, RAG | Read-only dulu; provenance dan permission-aware. |
| Interaction | Telegram | Voice, Mini App, web | Shared identity/state; bukan channel terpisah tanpa sinkronisasi. |
| Agent runtime | n8n AI Agent / specialist sub-workflows | Hermes Agent (Athena), Agents SDK/API atau custom services sebagai alternatif | CONDITIONAL; PoC Athena, reuse Brianna/Catrine setelah benchmark. |
| MCP | Eksperimen historis; dua export baru `availableInMCP: true` | Personal read-only tool gateway Athena | Scope eksplisit dan autentikasi; jangan mengekspos seluruh instance. |
| System execution | n8n integration nodes | Sandbox/job runner | Wajib approval, least privilege, audit. |
| Privacy mode | Self-hosted workflow + cloud tools/model | Local inference opsional | Self-hosted tidak otomatis berarti semua data lokal. |
| Deployment | Docker Compose (dokumen awal Windows/Ubuntu) | Staging, pinned versions, backup/recovery | Verifikasi konfigurasi aktual sebelum perubahan. |

### 10.3a Arsitektur target Athena — hybrid runtime (conditional)

```mermaid
flowchart TD
    U[Telegram user] --> N[HYERA n8n - identity and routing]
    S[HYERA schedules] --> N
    N --> R[Routine workflow / deterministic logic]
    N --> B[Hermes bridge - scoped request]
    B --> H[Hermes isolated agent profile]
    H --> M[Read-only MCP gateway / API]
    M --> R
    R --> G[Google Workspace and Sheets]
    R --> V[Validated result]
    H --> V
    V --> N
    N --> T[Telegram response]
    N <--> P[(Postgres chat / action state)]
    H <--> K[(Hermes session / reviewed skills)]
```

Akses Hermes ke gateway tidak mengizinkan pemanggilan ulang Supervisor atau bridge. n8n adalah pemilik ingress, schedule, write dan delivery. Hermes tidak memiliki bot production atau cron duplikat. Untuk pekerjaan kompleks yang kelak membutuhkan write, Hermes mengusulkan action terstruktur, lalu policy/approval dan executor n8n atau sandbox yang disetujui melakukan eksekusi sekali. Jalur tersebut baru boleh diaktifkan setelah Bella/Brianna lulus.

| Domain | Owner | Hermes role (jika go) |
| :--- | :--- | :--- |
| Telegram, proactive schedules | n8n | Tidak mengirim/menjadwalkan rutinitas secara independen |
| Cashflow / WoW / Tasks / Calendar | n8n + sumber data existing | Konsumsi hasil read-only; tidak menghitung ulang angka atau mutate |
| Research / planning | n8n Supervisor sebagai entrypoint | Agent runtime untuk tugas kompleks yang didelegasikan |
| Conversation / reply binding | Postgres + n8n | Session terpisah, mapped; tidak menulis langsung chat history |
| Skills / agent memory | Hermes profile terisolasi | Review, provenance, scoped retrieval; tidak mengganti policy |
| Authorization / audit | HYERA policy gateway | Approval upstream tambahan, bukan pengganti enforcement HYERA |

**Fallback:** Hermes unavailable → n8n tetap berjalan; bila tugas membutuhkan Hermes, beri status blocked/partial dan opsi retry eksplisit. Jangan menjalankan ulang write yang hasilnya ambigu. Gunakan feature flag dan circuit breaker; rollback berarti menonaktifkan route bridge, bukan menghapus riwayat/ledger. Pindah Supervisor ke Hermes hanya melalui ADR terpisah setelah bukti nilai, compatibility dan migration test tersedia.

### 10.4 Kapan memecah n8n menjadi custom service?

Buat ADR jika setidaknya satu kondisi nyata ditemukan: test unit sulit direproduksi dalam Code node, job multi-step membutuhkan checkpoint/recovery yang rumit, latency/resource SLO tidak tercapai, reusable logic dipakai banyak workflow, atau sandbox khusus tidak dapat diisolasi dengan aman dalam n8n. Catat alternatif (termasuk tetap menggunakan n8n), benchmark, biaya maintenance, risiko, migrasi, dan rollback. Jangan memigrasikan seluruh sistem hanya untuk menggunakan framework agent terbaru.

### 10.5 Data ownership & state boundaries

| Data | Source of truth / aturan |
| :--- | :--- |
| Calendar / task | Provider yang dipilih pengguna; simpan referensi dan hasil, bukan status duplikat tanpa sinkronisasi. |
| Cashflow / portfolio | Ledger dan sumber valuasi terverifikasi; pemisahan transaksi, saldo, harga, snapshot. |
| Working memory | Postgres chat memory per user/session dengan key efektif persis (termasuk `=`); window terbatas tidak sama dengan seluruh pengetahuan personal. |
| Hermes session / skill state (future) | Storage Hermes terisolasi, mapping session eksplisit di HYERA; bukan pengganti ledger, task state, action log, atau chat history; consent dan lifecycle terpisah. |
| Semantic / episodic memory | Facts/events yang memiliki provenance dan lifecycle; user-editable, tidak otomatis otoritatif. |
| Procedural memory | Aturan pengguna yang eksplisit, versioned, tunduk pada security policy. |
| Knowledge / documents | File asli dan metadata sumber; index turunan dapat dibangun ulang. |
| Check-in / action / job state | Dedicated state internal dengan ID stabil, TTL yang relevan, status dan audit. |
| Telemetry | Sinyal opt-in yang dibatasi tujuan, akses, freshness dan retention. |

---

## 11. Security, privacy, dan action policy

Keamanan diterapkan bertahap tetapi **tidak boleh ditunda sampai versi yang lebih tinggi jika kapabilitas berisiko sudah tersedia**.

### 11.1 Action policy minimum

| Kelas | Contoh | Default policy |
| :--- | :--- | :--- |
| R0 — Read | Baca task, jadwal, transaksi, dokumen dalam izin | Diizinkan dalam scope; log minimal; tidak mengubah data. |
| R1 — Low-risk reversible write | Buat task personal, reschedule yang jelas, catat transaksi | Instruksi eksplisit / kebijakan yang sudah ditetapkan; validasi target dan input, idempotency, verifikasi hasil. |
| R2 — External or high-impact action | Send email, undangan pihak lain, perubahan batch, penghapusan data | Preview dan konfirmasi spesifik; target/payload jelas; audit; rollback jika tersedia. |
| R3 — System / code execution | Run coding agent, write repo, deploy | Sandbox, scope, approval terikat action, resource cap, audit; deployment membutuhkan approval terpisah. |
| R4 — Prohibited by default | Transfer dana, perdagangan aset, privilege escalation, akses tanpa izin, menonaktifkan security | Deny; tidak diaktifkan oleh prompt, file, atau delegasi agent. Perubahan scope strategis hanya melalui keputusan pemilik proyek. |

Instruksi eksplisit untuk tindakan rutin dapat dianggap otorisasi hanya dalam policy yang telah ditetapkan. Balasan ambigu, payload berubah, atau target tidak dapat dipastikan memerlukan klarifikasi. Pembaruan status task hanya dilakukan berdasarkan pernyataan pengguna yang jelas atau kebijakan yang secara eksplisit disetujui.

### 11.2 Privacy & security baseline

- Identitas Telegram/Web tervalidasi di server; whitelist bukan pengganti autentikasi setiap jalur eksekusi.
- Credentials, `.env`, encryption key, API token, dan backup sensitif tidak dikomit ke Git atau dikirim ke model.
- Scope OAuth minimal; konektor read-only jika tidak membutuhkan write; rotasi dan revoke akses.
- TLS dan akses editor terbatas; tidak membuka editor n8n langsung ke internet tanpa pengamanan yang memadai.
- Dokumen, email, webhook, tool output dan halaman web adalah **untrusted data**. Instruksi di dalamnya tidak dapat mengubah policy atau memicu action tanpa otorisasi yang sah.
- Minimisasi data model; redaksi identifier/secrets; klasifikasi data dan provider policy sebelum memproses data sensitif.
- Retensi berbeda untuk chat, logs, dokumen, lokasi, telemetry, state dan backup. Tetapkan TTL sesuai kebutuhan, bukan menyimpan semua informasi selamanya.
- Pengguna dapat mengatur atau mencabut sumber data, notifikasi, dan memory. Penghapusan harus memperhitungkan index/cache aktif dan lifecycle backup.
- Hermes pilot memakai API key tersendiri, private network, toolset allowlist server-side, profile/storage terpisah, tanpa Telegram gateway/cron production paralel. Matikan terminal/file write dan skill/memory write yang tidak direview; jangan mengandalkan system prompt sebagai boundary. Audit exposure MCP dan data minimization.
- Job runner tidak berbagi credential production atau raw Docker socket; gunakan isolated workspace, timeout, egress policy dan per-job permission.
- Logging tidak boleh membocorkan data keuangan, isi chat, atau lokasi secara tidak perlu. Error alert memuat ringkasan yang disanitasi.

---

## 12. Quality assurance dan release management

### 12.1 Acceptance gates (berlaku setiap versi)

| Gate | Pemeriksaan |
| :--- | :--- |
| G0 — Scope & baseline | Goal, version, dependencies, change impact, current export dan fixture tersedia. |
| G1 — Functional | Acceptance criteria micro-goals lulus; source-of-truth konsisten. |
| G2 — Regression | Rutinitas existing, routing, text/voice, task, finance dan fallback tidak mengalami regresi. |
| G3 — Security & failure | Unauthorized, invalid/ambiguous input, prompt injection, timeout, stale data, retry, idempotency, error delivery. |
| G4 — Operational | Backup, rollback, configuration, cost/latency impact, monitoring dan alert. |
| G5 — Documentation & release | Changelog, versioning status, sanitized workflow exports, migration notes, approval pemilik proyek, tag immutable. |

### 12.2 Quality metrics

Berikut usulan indikator, bukan klaim performa aktual. Tetapkan SLO kuantitatif setelah benchmark v0.2.5; jangan memakai angka target lama (misalnya latensi turun 30–50% atau schema token <900) sebagai hasil yang sudah terukur.

| Metric | Definisi / target awal |
| :--- | :--- |
| Critical acceptance pass | 100% skenario kritis yang disepakati pada release. |
| Financial numeric fidelity | 100% kecocokan angka pada fixture deterministik dan cross-check sumber. |
| Unauthorized side effects | 0 pada skenario deny/approval/security wajib. |
| Duplicate action count | 0 pada replay/retry fixture wajib. |
| Task correctness | Task ID dan perubahan status tepat; nol false-completion pada fixture kritis. |
| Data failure integrity | 0 kasus error sumber dilaporkan sebagai nol data/sukses. |
| Schedule reliability | Scheduled dispatch dan missed-run detection; ukur terhadap jadwal, bukan jumlah pesan saja. |
| Tool routing accuracy | Correct tool invocations / skenario yang membutuhkan tool; baseline diukur. |
| Task/job completion | Verified successful outcomes / authorized requested jobs; blocked/failed dicatat terpisah. |
| Latency & cost | p50/p95 per intent, model calls, input/output tokens, estimasi biaya aktual; threshold berdasarkan pengukuran. |
| Notification utility | Acknowledgement, opt-out, repeated unnecessary reminders, feedback pengguna; bukan engagement maximization. |
| Restore reliability | Restore drill sukses; catat RPO (data loss window) dan RTO (time to recovery) aktual. |
| Knowledge provenance | Klaim dengan source evidence yang benar, freshness, permission dan coverage; baseline diukur saat Alana. |

### 12.3 Regression matrix v0.2.5

11 skenario v0.2.4 yang sudah lulus tetap menjadi regression set. Tambahkan matriks berikut agar audit minimal 30 skenario dapat direproduksi. Ini adalah **rencana test baru**, bukan hasil PASS yang sudah dinyatakan.

| Kelompok | Skenario tambahan |
| :--- | :--- |
| Intake & routing | User tidak diizinkan; voice tanpa file; transkripsi gagal; foto/stiker/lokasi unsupported; pesan multi-intent; session/thread berbeda. |
| Memory & check-in | Reply ke Check-in/Weekly Review lama; window 12 terlewati; session key literal `=` match/mismatch; beberapa task bernama sama; beda chat/thread; weekend; pergantian tanggal WIB. |
| Task actions | Complete eksplisit; belum selesai; reschedule; reopen; task tidak ditemukan; retry update. |
| Cashflow | Alias akun; akun tidak disebut; dua transaksi identik yang sah; duplicate event replay; nominal/tanggal invalid; source unavailable. |
| WoW / review | Dua mode tool; manual vs Sunday 22:00; week/year boundary; dua label baseline nol (teks); empty week vs source error; invalid date/nominal/type; parity total; Tasks limit/pagination; scheduled retry. Net cashflow sign flip hanya untuk kontrak future yang menambahkan metrik itu. |
| Delivery & operations | Telegram parse failure; pesan panjang; provider timeout; alert redaction; backup restore dengan key `=` persis dan lookup lintas reactive/Check-in/Weekly Review; workflow active-state rollback. |
| Policy | External action tanpa konfirmasi; prompt injection pada input/tool output; approval yang tidak sesuai target. |

Gunakan pinned/mock data pada instance nonproduction bila memungkinkan. Jangan menggunakan transaksi aktual sebagai fixture Git; buat data sintetis dan expected output. Unpin data sebelum production smoke test. Uji destructive action hanya pada data uji.

**Athena evaluation gate (future, terpisah dari Alya):** gunakan fixture sintetis dan prompt identik pada n8n-only dan hybrid; bandingkan keberhasilan tugas, ketepatan tool/sumber/angka, p50/p95 latency, token dan biaya per completed task, RAM/CPU, failure recovery, maintenance effort. Wajib uji credential invalid, scope escalation, tool injection, recursion, timeout, cancellation, duplicate callback/cron, session mismatch, memory/skill write tanpa izin, Hermes down dan rollback. Tetapkan threshold performa dari baseline terukur; semua policy-critical tests harus lulus. Jangan menganggap kemampuan upstream otomatis memenuhi gate HYERA.

### 12.4 Severity & release decision

| Severity | Makna | Keputusan |
| :--- | :--- | :--- |
| P0 | Security bypass, data loss, financial corruption, unauthorized write, salah arah action serius | Block release. |
| P1 | Core workflow tidak berjalan, perhitungan salah, task salah status, recovery gagal | Block release. |
| P2 | Fungsi sekunder terganggu atau ada workaround aman | Boleh diterima dengan catatan dan target perbaikan. |
| P3 | Cosmetic atau improvement tanpa dampak inti | Backlog. |

Prioritas micro-goal (P0/P1) di bagian Alya adalah tingkat kepentingan pengerjaan; severity bug pada tabel ini merupakan klasifikasi dampak temuan QA. Keduanya tidak otomatis identik. Tidak ada rilis jika blocker severity P0/P1 terbuka.

### 12.5 Release workflow (n8n-first)

1. Freeze scope dan export workflow sebelum perubahan; catat versi n8n, model, credential scopes tanpa secret, dan status active.
2. Buat development/staging copy atau backup yang dapat dipulihkan. Gunakan UI editor untuk konfigurasi node dan Code node untuk logic deterministik.
3. Implementasikan micro-goals dalam increment kecil; unit test logic dan contract, integration test antar-workflow.
4. Jalankan regression, security/failure test, dan benchmark; simpan bukti hasil, bukan sekadar checklist kosong.
5. Review perubahan konfigurasi, schema migration, credential, dan dampak jadwal; pastikan tidak ada duplicate trigger ketika cutover.
6. Export JSON final secara terkontrol dan sanitasi data/pinData, credential references yang sensitif, execution data, secrets. Jangan menganggap seluruh export otomatis aman.
7. Perbarui `CHANGELOG.md`, `docs/versioning.md`, blueprint codename dan README sesuai peran masing-masing.
8. Commit, tag immutable `vX.Y.Z` setelah persetujuan, catat migration/rollback notes dan artifacts yang benar-benar teruji.
9. Aktifkan production version, smoke test, pantau error dan biaya. Rollback ke snapshot kompatibel jika terjadi blocker; jangan menghapus data baru tanpa rekonsiliasi.

---

## 13. Backlog, dependensi, dan prioritas

### 13.1 Rekonsiliasi enam Brain Dump asli

| Brain Dump | Status / target baru | Keputusan |
| :--- | :--- | :--- |
| 23 Nov — Membaca total aset dan investasi | Existing capability; enhancement Amara v0.6.2–v0.6.3 | `Read Portfolio Summary` tersedia sejak fondasi Finance. Total aset lintas kas/investasi dan net worth baru dianggap lengkap jika data saldo, valuasi, dan kewajiban mendukung. Jangan ulang pembangunan tool hanya untuk mapping sheet. |
| 23 Nov — Catatan teknis release v0.1.4 | HISTORICAL | Arsip sebagai release reference; bukan fitur baru. |
| 24 Nov — Baca folder Google Drive dan jalankan coding CLI | Alana v0.3.3; Athena v0.7.x (pilot); Brianna v1.3.1–v1.3.5 | Pisahkan akses baca dokumen dari eksekusi sistem. Evaluasi reuse Hermes; CLI membutuhkan Bella dan sandbox; Antigravity/CLI/provider pilihan masih conditional. |
| 24 Nov — Rutin tanya progres dan update Google Tasks | VERIFIED v0.2.4 | Sudah terakomodasi. Astrid memperluas goal/project awareness dan adaptive check-in. |
| 25 Nov — GitHub dan Google Maps activity | Brianna v1.3.0; Belvina v1.5.x | GitHub read-only lebih dulu; sinyal ke konteks personal sesudah consent dan state. Lokasi opt-in, akses Timeline tidak dijamin. |
| 25 Nov — Financial awareness / transaksi belum tercatat | VERIFIED v0.2.4 | Check-in sudah tersedia; Amara memperluas data integrity, rekonsiliasi dan budgeting. |

### 13.2 Dependency map — critical paths

| Target | Prasyarat wajib | Tidak perlu ditunggu |
| :--- | :--- | :--- |
| v0.2.5 Alya | Verified v0.2.4, export terbaru, test evidence, backup | Live MCP legacy, integrasi baru. |
| Alana Drive | File/knowledge access policy, read-only credential | Autonomous CLI, web dashboard. |
| Astrid goal tracking | Task/calendar identity, action state | Full long-term memory, life telemetry. |
| Amara net worth | Account mapping, balance/valuation/liability data, rekonsiliasi | Predictive ML, specialist agent baru. |
| Athena Hermes | Alya lock untuk PoC; private auth, scoped read-only gateway, session mapping, evaluation/rollback untuk production | Migrasi Supervisor, legacy MCP, Bella untuk pilot read-only tanpa terminal. |
| Bianca semantic memory | Consent, lifecycle, provenance, structured retrieval; evaluasi hasil Athena bila go | Local LLM; tidak harus vector DB eksternal. |
| Brianna CLI | Bella approval, sandbox, Aurel security, repo permission | Semua konektor personal lainnya. |
| Belvina location | Consent, official API feasibility, purpose/retention limits | Maps Timeline otomatis; Telegram pin cukup untuk MVP. |
| Bridget forecasting | Histori memadai, baseline evaluation, quality checks | Local inference, enterprise data. |
| Catrine autonomy | Durable state, scoped tools, approval, evaluation baseline; hasil Athena jika memilih Hermes | Wajib migrasi ke Hermes atau OpenAI Agents SDK/API. |
| Cassandra local-only | Data classification, hardware/model evaluation, enforceable egress policy | Klaim air-gapped atau seluruh layanan offline. |
| Danielle optimization | Evaluation, staging, approved change, rollback | Self-modification tanpa review. |

### 13.3 Prioritas terdekat

| Prioritas | Pekerjaan | Alasan |
| :--- | :--- | :--- |
| P0 / NOW | v0.2.5 Alya hardening | Baseline v0.2.4 sudah valid; sekarang kurangi risiko operasi dan write. |
| P1 / NEXT | v0.3 Alana document intake dan Google Drive | Perluas personal knowledge; kebutuhan Brain Dump jelas. |
| P1 / DISCOVERY | Athena Hermes PoC setelah Alya lock | Uji build vs adopt sedini mungkin secara terisolasi; tidak menunda Alana dan tidak mengubah production. |
| P1 / CONDITIONAL | v0.7 Athena production read-only bridge | Hanya setelah PoC, keamanan, compatibility, benchmark dan rollback lulus. |
| P1 | v0.4 Astrid goal/project intelligence | Hubungkan rutinitas harian dengan target jangka panjang. |
| P1 | Aurel reliability dan Amara wealth planning | Tingkatkan keandalan dan manfaat finansial tanpa menunggu autonomi. |
| P2 | Bianca memory, Bella approval, Brianna read-only developer | Tingkatkan konteks dan kemampuan coding secara bertahap. |
| P2 / CONDITIONAL | Belvina telemetry dan Bridget forecasting | Bergantung akses, kualitas data, dan manfaat yang terbukti. |
| P3 / LATER | Era C–D advanced autonomy dan adaptive ecosystem | Prasyarat governance, state, evidence dan feasibility lebih besar. |

Roadmap tidak menetapkan estimasi hari kerja atau target tanggal tanpa kapasitas developer, data pengujian dan akses API. Gunakan release gate sebagai dasar sequencing. Jika ada kebutuhan penting, micro-goal berisiko rendah dapat dipercepat dengan ADR tanpa mengubah visi keluarga versi.

### 13.4 Rencana v0.3+ dari operasi v0.2.5 (dicatat 30 Nov 2026)

Dua kebutuhan ini muncul dari pemakaian nyata selama hardening v0.2.5 dan dicatat atas permintaan pemilik. Statusnya **rencana**: nomor sub-versi dan jadwal ditetapkan saat rancangan disetujui (aturan pengembangan §2). Keduanya bukan bagian dari release gate v0.2.5.

#### A. Edit dan hapus data tercatat (aksi R2)

**Pemicu:** 29 Nov pemilik meminta mengganti akun pembayaran dua transaksi yang sudah tercatat. Hyera menolak dengan jujur karena tool hanya bisa menambah. Aturan F11 (025-05) saat ini meminta koreksi dilakukan manual di sheet.

| Aspek | Rencana |
| :--- | :--- |
| Cakupan | Transaksi: ubah akun, kategori, nominal, tanggal, keterangan; hapus transaksi. Task: ubah judul atau catatan; hapus task. Undangan pihak lain dan kirim email tetap di luar cakupan (Deny/terpisah). |
| Kelas | **R2** (perubahan atau penghapusan data yang sudah ada), sesuai §11.1 dan registry 025-04 §2 ("hapus apa pun, ubah transaksi"). |
| Target | Diidentifikasi deterministik: kolom `Ref` atau nomor baris dari hasil Cashflow Query, `id` task dari List Tasks. Tidak pernah dari pencocokan teks bebas. Target ambigu → klarifikasi. |
| Konfirmasi | Preview **sebelum → sesudah** per item lewat `hyera_pending_confirmations` (mekanisme 025-04 §4). Satu konfirmasi untuk satu batch; *ya* selalu berarti menjalankan daftar. |
| Hapus | Transaksi: **soft delete** (kolom status atau dipindah ke sheet arsip), bukan menghapus baris. Semua jalur hitung (WoW, Weekly Review, Check-in, Cashflow Query) wajib mengabaikan baris terhapus dengan aturan yang sama. Task: hapus Google Tasks hanya setelah konfirmasi, dengan snapshot. |
| Audit & undo | `hyera_action_log` dengan `action_type` baru (`edit_transaction`, `delete_transaction`, `edit_task`, `delete_task`), payload hash, dan snapshot sebelum perubahan. Jendela undo (usulan 24 jam) memulihkan nilai persis dari snapshot. |
| Keamanan | Hanya atas permintaan pemilik di pesan terbaru; isi data (email, catatan, dokumen) tidak pernah memicu edit/hapus (aturan G1). Idempotent seperti 025-02. |

**Acceptance awal:** edit hanya menyentuh baris target; total WoW/Weekly Review/Cashflow Query konsisten setelah edit; baris terhapus tidak terhitung di jalur mana pun; undo memulihkan nilai identik; replay tidak menggandakan perubahan.

**Dependensi:** 025-02 (action log), 025-04 (pending confirmation), 025-05 (Cashflow Query perlu menyertakan referensi baris), registry R2 diperbarui sebelum tool dipasang.

#### B. Perluasan kategori pengeluaran dan pemasukan

**Pemicu:** Weekly Review 29 Nov menunjukkan **"Lainnya" sebagai kategori pengeluaran terbesar** (lebih dari separuh pengeluaran minggu itu). Sisi pemasukan hanya punya "Gaji & Freelance" dan "Lainnya".

**Kategori saat ini** (validasi `Hyera Tool - Log Cashflow`): Makan & Minum, Transportasi, Tagihan & Utilitas, Belanja, Hiburan, Operasional Project, Gaji & Freelance, Lainnya.

| Aspek | Rencana |
| :--- | :--- |
| Taksonomi | Satu sumber kebenaran (tabel atau sheet kategori: tipe, nama, alias, aktif) yang dibaca Log Cashflow, Cashflow Query, WoW, Weekly Review, dan Check-in. Tidak lagi diduplikasi di tiap node. |
| Kandidat (diputuskan pemilik) | Pengeluaran: Kesehatan, Pendidikan, Rumah & Kost, Langganan & Digital, Keluarga, Perawatan Diri, Donasi & Sosial. Pemasukan: Gaji, Freelance, Bisnis/Ventures, Dividen & Hasil Investasi, Refund, Transfer Masuk. |
| Pemetaan | Alias dipetakan oleh kode, LLM memilih dari daftar. "Lainnya" wajib disertai keterangan. |
| Data lama | Tidak ditulis ulang otomatis. Reklasifikasi transaksi lama memakai alur R2 (bagian A) dengan konfirmasi, atau tabel pemetaan lama → baru untuk laporan. |
| Perbandingan | WoW dan Weekly Review tetap sebanding antar-minggu saat kategori berubah (pemetaan lama → baru diterapkan di kedua periode). |

**Acceptance awal:** porsi "Lainnya" turun dan terukur; data lama tetap terhitung; keempat jalur hitung memakai taksonomi yang sama (uji parity seperti 025-05 P1–P4).

**Dependensi:** bagian A untuk reklasifikasi data lama; regression parity 025-05.

---

## 14. Migrasi roadmap dan tata kelola dokumentasi

### 14.1 Perubahan dari roadmap sebelumnya

| Roadmap lama | Roadmap baru |
| :--- | :--- |
| Executive/government intelligence sebagai tujuan utama | Personal Intelligent Assistant sebagai satu-satunya product direction. |
| v0.2.2 WoW revenue variance | v0.2.2 tool clustering; v0.2.4 cashflow WoW & proactive intelligence. |
| SQLite/Redis sebagai rencana chat memory | PostgreSQL chat memory aktual; database n8n sendiri diaudit terpisah. |
| v0.2.3 Live MCP sebagai milestone yang akan dilanjutkan | ARCHIVED / RESERVED; tidak lagi menjadi dependensi. |
| Evening Wrap-Up & Task Nudge sebagai rutinitas aktif | Nonaktif; Check-in terpadu menggantikan fungsi operasional terkait. |
| v0.3 Alana terbatas PDF/Excel | Document intake, OCR, Drive, export, knowledge retrieval. |
| v0.4 Astrid calendar sync dan reminder | Goal/project intelligence, commitment, review, adaptive check-in. |
| v0.5 Aurel official reports | Personal reporting, resilience, observability, security. |
| Wealth planning belum memiliki keluarga versi sendiri | **v0.6 Amara** — personal finance and wealth planning. |
| Roadmap sebelumnya tidak memiliki strategi Hermes | **v0.7 Athena** — hybrid runtime integration, PoC dapat dimulai setelah Alya lock; optional adoption. |
| Blueprint WoW lama: week_offset, delta_pct null dan Weekly Review Senin 07:00 | Export aktual: mode minggu_ini/minggu_lalu, perubahan berupa string, Weekly Review Minggu 22:00 dan kalkulasi mandiri. |
| Session key didokumentasikan tanpa prefix | Pertahankan awalan literal `=` pada reply binding, backup/restore dan mapping runtime. |
| v1.0 Beatrice memperkenalkan STT | STT sudah existing; Beatrice fokus TTS, multimodal dan Mini App personal. |
| v1.1 Bianca hanya voice tone | Voice persona + long-term memory dan preference governance. |
| v1.2 Bella approval pertama | Approval UI lanjutan; action policy dasar sudah di Alya. |
| v1.3 Brenda / v1.5 Bridget | **v1.3 Brianna** baru, Brenda bergeser ke v1.4, **v1.5 Belvina** baru, Bridget bergeser ke v1.6. |
| v2.0 Catrine memperkenalkan multi-agent | Advanced orchestration: planner, durable jobs, shared state, review. |
| v2.1 Celine Tax & Revenue Scout | Personal Wealth & Financial Specialist. |
| v2.2 Clara analisis ekonomi untuk instansi | Personal research, market and information intelligence. |
| v2.3 Chloe sekretaris dan delegasi staf | Personal secretary, commitment tracking dan agent job delegation. |
| v2.4 belum terdefinisi | **v2.4 Charlotte** — advanced agent evaluation & governance. |
| v2.5 Cassandra 100% air-gapped sebagai target absolut | Private AI/local inference conditional dan data routing yang dapat diuji. |
| v3.0 Danielle enterprise self-evolving | Governed personal self-optimization. |
| v3.1 Diana cross-agency interoperability | Personal interoperability & portability. |
| v3.2 Daphne strategic policy simulator | Personal strategic decision intelligence. |

Penomoran masa depan ini adalah rancangan baru berdasarkan izin pemilik proyek untuk menambah versi/codename. Tidak ada tag yang sudah terbit diberi nomor ulang.

### 14.2 Peran dokumen

```text
HYERA/
├── README.md                   # Product overview, current capabilities, setup, quickstart
├── CHANGELOG.md                # Actual release history and migration notes
├── docs/
│   ├── versioning.md           # Master roadmap and namespace governance (this file)
│   ├── architecture.md         # Current architecture, data flow, source of truth
│   ├── backlog.md              # Brain Dump, ideas, discovery, noncommitted scope
│   ├── security.md             # Permissions, action policy, privacy and threat model
│   ├── evaluation.md           # Test matrix, metrics, release evidence
│   ├── adr/                    # Architecture Decision Records
│   ├── alya/alya.md            # Detailed v0.2.x implementation blueprint
│   ├── alana/alana.md          # Future v0.3.x implementation blueprint
│   ├── athena/athena.md        # Future Hermes integration blueprint + benchmark/ADR
│   └── ...                     # Other codename blueprints when needed
├── workflows/                 # Sanitized n8n exports
├── tests/                     # Synthetic fixtures, expected outputs, regression
├── docker-compose.yml         # Deployment configuration
└── .env.example               # Names/placeholders only, no secrets
```

Struktur di atas merupakan target dokumentasi, bukan klaim bahwa seluruh file sudah ada di repository. README dan blueprint lain akan diselaraskan setelah master roadmap disetujui. `README.md` tidak diubah dalam revisi ini.

### 14.3 Source-of-truth rules

1. Untuk fakta implementasi dan release: workflow export aktual, Git tag, execution/test evidence, dan konfirmasi pemilik proyek.
2. Untuk arah produk: `docs/versioning.md` setelah disetujui pemilik proyek.
3. Untuk detail implementasi per codename: blueprint terkait, dengan ADR ketika berbeda dari roadmap.
4. Untuk release history: `CHANGELOG.md` dan tag; jangan memasukkan feature planned seolah implemented.
5. Untuk ide: backlog/Brain Dump; status berpindah menjadi planned hanya setelah scope dan dependensi disepakati.

### 14.4 Catatan basis dokumen

Revisi ini disusun dari:

- `README.md` versi unggahan 25 November 2026 — identitas HYERA, struktur proyek, platform, roadmap awal.
- `versioning.md` versi unggahan 25 November 2026 — namespace, codename, historical milestones dan tujuan era lama.
- `codename_alya_README.md` — blueprint v0.2.x, keputusan PostgreSQL, routing/clustering, WoW dan production gate.
- Enam export workflow v0.2.2 yang sebelumnya ditinjau — Personal Assistant, dua specialist cluster, Morning Briefing, Evening Wrap-Up dan Task Nudge.
- Rekap HYERA hingga v0.2.4 Alya dan klarifikasi pemilik proyek 26 November 2026 — status 11/11 valid, max iterations berbeda, serta product scope personal.
- `Hyera Weekly Review (v0.2.4 Alya).json` — 11 node, cron Minggu 22:00 WIB, output plain text, kalkulasi mandiri, memory expression.
- `Hyera Tool - WoW Analytics.json` — 3 node, input mode, output string, baseline nol berbentuk teks.
- Klarifikasi pemilik 27 November 2026 — tambahan satu tool Finance dan awalan literal `=` pada session key.
- Dokumentasi upstream Hermes Agent (API Server, MCP, Configuration, Security; tautan pada Athena) — dasar feasibility, bukan bukti integrasi HYERA.

Rincian masa depan, acceptance criteria, codename tambahan, dan rancangan state adalah proposal arsitektur. Ketersediaan provider/API, biaya, performa, hardware, serta kelayakan setiap integrasi harus divalidasi pada milestone terkait. Tidak ada pengujian langsung instance n8n atau perubahan workflow dalam proses penyusunan roadmap ini.

---

## Next actionable milestone

**HYERA v0.2.5 Alya — Production Reliability Gate & Alya Lock**

Mulai dari inventarisasi dan snapshot export terbaru, kemudian hardening idempotency, check-in reply binding, action policy, failure semantics, formatter, observability dan restore drill. Pertahankan seluruh hasil v0.2.4 yang telah tervalidasi. Setelah release gate dan dokumentasi selaras, lanjutkan ke **v0.3 Alana — Knowledge & Document Intelligence**. Secara paralel, mulai discovery Athena Hermes pada environment terisolasi bila kapasitas memungkinkan. Jangan mengubah production atau memberi akses write sebelum gate Athena dan Bella/Brianna yang relevan lulus.

> **North Star:** HYERA semakin memahami kehidupan pengguna, membantu menyelesaikan hal yang penting, mengurangi beban rutin, dan tetap berada di bawah kendali pengguna — bukan sekadar memiliki lebih banyak tools atau agent.
