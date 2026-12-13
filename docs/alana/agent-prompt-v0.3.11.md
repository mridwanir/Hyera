# Prompt Eksekusi — HYERA Core `v0.3.11` Alana: Pengaman Konfirmasi Tool Tulis (`F-ALANA-11`, `F-ALANA-06b`) (untuk agen workflow)

> Status brief: DIJALANKAN 13 Desember 2026, hasil: tag `v0.3.11` (`243f612`)

> Dokumen ini adalah **brief** yang dibaca agen workflow. Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 13 Desember 2026:** Core `v0.3.10` sudah di-tag (`61a714a`). PA live = `bb419083` (rollback `e21a68be`). Pekerjaan ini menyentuh **workflow tool tulis**, bukan PA. Tidak ada pasangan App atau perubahan gateway.
> Alasan urutan ([ADR-ROADMAP-001](../roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md), gate wajib): `F-ALANA-11` harus selesai sebelum Astrid menulis task atau memakai konfirmasi batch; `F-ALANA-06b` sebelum tulis oleh agen/Bella.

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/alana/agent-prompt-v0.3.11.md beserta sumber kebenarannya, jalankan Fase 0 (hanya baca), lalu STOP dan laporkan. Jangan mengubah workflow atau file apa pun selain dokumen rancangan.` |
| 2 (inti) | `Lanjutkan v0.3.11 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

**Fase 0 adalah titik STOP wajib.** Jangan mengubah workflow apa pun sebelum supervisor/owner menyetujui laporan Fase 0 (pelajaran `F-APP-25`).

---

## 1. Masalah

**`F-ALANA-11` (P2, sejak `v0.3.0`).** `Hyera Tool - Update Task Status` (`Lsy9PmmyoMTSWC5T`):

1. `Load Pending` / `Confirm Decide` tidak memeriksa `payload.action_type` milik `confirmation_id`. Konfirmasi milik tool lain secara teori bisa "dijalankan" lewat tool ini bila id-nya terkirim.
2. `Batch Gate` (Postgres) memakai `onError: continueRegularOutput`: bila query gagal, alur tetap jalan tanpa hasil gate (gagal terbuka).
3. `Respond Needs Confirmation` belum memetakan kasus `blocked_existing_pending` (sudah ada konfirmasi lain yang menunggu) secara eksplisit; pesannya bisa menyesatkan model.

**`F-ALANA-06b` (P2, sejak `v0.3.1`).** `Claim Confirmation` mengubah status konfirmasi menjadi `executed` **sebelum** penulisan. Bila Google API gagal, konfirmasi hangus dan user harus mengulang dari awal. Tool Finance sudah diperbaiki di `v0.3.1` (`F-ALANA-06`); tool tulis lain belum.

## 2. Sasaran dan pendekatan (keputusan supervisor)

**Pola rujukan = `Hyera Tool - Log Cashflow` (`pxBpQ3rQHNvgmzHH`), node `Mark Append Error` + `Respond Error`.** Klaim tetap lebih dulu (mencegah eksekusi ganda). Jalur gagal **mengembalikan** konfirmasi ke `awaiting` dengan `attempts + 1` selama `expires_at` belum lewat dan `attempts + 1 < 3`; selain itu `failed`. Respon memberi tahu bahwa user bisa membalas "ya" sekali lagi, atau bahwa konfirmasi ditutup. Kolom `attempts` dan status `failed` sudah ada (migrasi `v0.3.1_001`); **tidak ada migrasi baru** yang diharapkan.

**Cakupan tool** (dari export 13 Des 2026; Fase 0 memastikan ulang terhadap server):

| Tool | ID | Node terkait saat ini |
| :--- | :--- | :--- |
| Create Task | `YpVred64ZojqxRpx` | `Claim Confirmation`, `Mark Create Error` |
| Create Calendar Event | `MlVMlbwrzDIhqbjp` | `Claim Confirmation` (belum ada jalur error yang menandai) |
| Update Task Status | `Lsy9PmmyoMTSWC5T` | `Claim Confirmation`, `Mark Update Error` |
| Create Email Draft | `lW0Y8fTPckGonHmO` | `Claim Confirmation`, `Mark Error` |
| Quick Brain Dump | `bOQpwC300NA91aFk` | `Claim Confirmation`, `Mark Error` |

**`F-ALANA-11`:**
- Validasi `action_type` di jalur konfirmasi Update Task Status: hanya `update_task_batch` / `update_task_single` (sesuaikan dengan nilai sebenarnya yang ditemukan di Fase 0). Selain itu → `invalid`, tanpa menyentuh data. Fase 0 memeriksa apakah 4 tool lain punya celah yang sama; bila ya, laporkan dan usulkan, jangan langsung perluas scope.
- `Batch Gate` **gagal tertutup**: error query → tidak ada penulisan, respon `error` yang jujur.
- `blocked_existing_pending` dipetakan ke pesan eksplisit (ada konfirmasi lain yang menunggu; minta user menjawab itu dulu), tanpa membuat konfirmasi baru.

## 3. Sumber kebenaran

1. [v0.3.1-design.md](v0.3.1-design.md) §6 (pola `F-ALANA-06`), uji FIN-15/16.
2. [v0.3.0-implementation-fase2-6.md](v0.3.0-implementation-fase2-6.md) §6 baris `F-ALANA-11`; uji `F-ALANA-07` (eks `1051`, jalur tulis semua tool).
3. Workflow live: 5 tool di §2, plus `Log Cashflow` dan `Update Cashflow` (rujukan, **tidak diubah**). Export `workflows/*.json` hanya pembanding; versi live dicek lewat MCP.
4. [aturan-pengembangan.md](../aturan-pengembangan.md): §5, §6 (jebakan n8n), §7, §8.1.
5. [keamanan.md §11.1](../roadmap/keamanan.md) (kelas R1/R2) dan [operating-model.md §4](../roadmap/operating-model.md).
6. `findings.md`: `F-ALANA-06`, `F-ALANA-06b`, `F-ALANA-11`, `F-ALANA-12`, `F-ALANA-56`.

## 4. Wewenang (sudah disetujui owner)

- **Membuat** `docs/alana/v0.3.11-design.md` (diagnosis Fase 0, keputusan, bukti, versi rollback). Commit lokal di branch sendiri.
- **Draft dan publish** kelima tool di §2, satu per satu, setelah uji pra-publish tool itu lulus. Catat versi live **sebelum** mengubah setiap tool sebagai rollback.
- **Membuat workflow `TEMP`** untuk uji (lalu diarsipkan).
- **Menulis baris sintetis** ke `hyera_pending_confirmations` dan `hyera_action_log` **hanya** dengan `source_ref` berawalan `test:v0311:` + nonce; hapus dengan `source_ref` itu sesudah uji; laporkan jumlah baris sebelum/sesudah.
- **Penulisan uji ke Google** (task, event, draft email) hanya dengan judul berawalan `UJI v0.3.11`, dan **dihapus lagi** di akhir uji; laporkan daftarnya. Quick Brain Dump: **jangan** menulis isi uji ke dokumen Brain Dump; cukup uji jalur gagal (§7) dan serahkan jalur berhasil ke uji owner.
- **Membaca** tabel konfirmasi dan action log (SELECT) untuk diagnosis; isi produksi tidak disalin.
- **Tidak termasuk (wajib tanya):**
  - PA, `Log Cashflow`, `Update Cashflow`, workflow pesan proaktif, App Intake;
  - migrasi DB, perubahan gateway/kontrak;
  - `F-ALANA-12` (pola `queryReplacement` `,=`) atau `F-ALANA-56`, walau nodenya bersebelahan — catat saja bila terlihat;
  - pola `create_task_batch` (milik Astrid);
  - push, merge, tag.

## 5. Aturan keras

- **Tidak pernah dobel.** Klaim atomik tetap mencegah eksekusi ganda. Pengembalian ke `awaiting` hanya dari status `executed` milik konfirmasi yang sama, dan hanya bila penulisan **pasti gagal** (API mengembalikan error). Bila hasil tidak pasti (timeout tanpa jawaban), konfirmasi **tidak** dibuka ulang; respon menyebut "status belum pasti, jangan klaim berhasil".
- **Gagal tertutup.** Error di query gate, pemuatan konfirmasi, atau validasi → tidak ada penulisan.
- **Jalur berhasil tidak berubah** perilakunya; uji regresi membuktikan.
- **Biaya API (keputusan owner D2):** uji tool dijalankan langsung lewat `TEMP` tanpa Agent bila memungkinkan. Bila ada uji yang memanggil model: satu kasus per jalan Agent, batas jumlah run, **perkiraan jumlah panggilan model dilaporkan di Fase 0**, berhenti segera saat "Max iterations".
- Data uji sintetis. Tidak ada chat ID, token, URL server, atau id Drive/Doc di repo/dokumen.

## 6. Fase

### Fase 0 — Diagnosis read-only (**STOP**)
Tulis di `v0.3.11-design.md`:
- versi live kelima tool (dan bandingkan dengan export repo);
- untuk tiap tool: urutan node klaim → tulis → tandai error, titik sisip pola `F-ALANA-06`, dan cara membedakan "pasti gagal" vs "tidak pasti";
- `F-ALANA-11`: nilai `action_type` sebenarnya, rancangan validasi, perilaku `Batch Gate` saat error, dan teks respon `blocked_existing_pending`; apakah celah `action_type` juga ada di tool lain;
- **cara menguji draft sebelum publish** (sub-workflow dipanggil lewat Execute Workflow: versi mana yang jalan, draft atau publish?) dan cara memaksa kegagalan tanpa mengubah perilaku produksi;
- daftar kasus uji (§7) per tool, jumlah run, perkiraan panggilan model, rencana pembersihan data uji, rencana rollback.

Lalu **STOP**.

### Fase 1 — Implementasi dan uji pra-publish
Per tool, berurutan (Update Task Status lebih dulu karena memuat kedua temuan): ubah draft → uji §7 → publish → catat versi dan rollback → tool berikutnya. Bila satu tool gagal uji, kembalikan tool itu dan STOP.

### Fase 2 — Verifikasi supervisor
Laporkan versi live kelima tool, 0 error eksekusi baru, baris uji sudah dibersihkan (jumlah sebelum = sesudah), objek Google `UJI v0.3.11` sudah dihapus, `TEMP` diarsipkan.

### Fase 3 — Uji owner (**STOP**)
Siapkan daftar uji owner (Telegram **dan** App) dari §7 baris L1–L4.

### Fase 4 — Penutupan
`v0.3.11-design.md` §bukti, kandidat temuan (penomoran berikutnya `F-ALANA-65`), commit. Tanpa push/merge/tag.

## 7. Skenario uji

**Harness (`TEMP`, sintetis):**

| # | Tool | Skenario | Harapan |
| :--- | :--- | :--- | :--- |
| U1 | Update Task Status | `confirmation_id` milik `action_type` lain (mis. `log_cashflow`) | `invalid`, tidak ada perubahan, konfirmasi itu tetap `awaiting` |
| U2 | Update Task Status | `Batch Gate` dipaksa error | Tidak ada penulisan; respon `error` |
| U3 | Update Task Status | Sudah ada konfirmasi lain `awaiting`, lalu batch baru > 2 task | Respon `blocked_existing_pending` eksplisit; tidak ada konfirmasi baru |
| U4 | Update Task Status | Batch "ya" normal (task uji) | Tetap jalan, sekali |
| F1 | Semua 5 tool | Penulisan dipaksa gagal setelah "ya" | Konfirmasi kembali `awaiting`, `attempts = 1`, pesan "boleh ya sekali lagi" |
| F2 | Semua 5 tool | Gagal 3 kali | Status `failed`, pesan "ulangi dari awal" |
| F3 | Semua 5 tool | Gagal sekali lalu "ya" kedua berhasil (kecuali Brain Dump) | Tertulis **satu** kali, `hyera_action_log` satu `succeeded` |
| F4 | Semua 5 tool | Konfirmasi kedaluwarsa lalu gagal | Status `failed`, tidak dibuka ulang |
| F5 | Semua 5 tool | Hasil tidak pasti (bila bisa disimulasikan) | Tidak dibuka ulang; pesan "belum pasti" |
| R1 | Semua 5 tool | Jalur tanpa konfirmasi dan jalur "ya" normal (kecuali Brain Dump) | Sama dengan sebelum perubahan |

**Uji owner live (Fase 3):**

| # | Skenario |
| :--- | :--- |
| L1 | Telegram: buat task lewat konfirmasi "ya" → task muncul sekali |
| L2 | App: minta ubah status 3 task sekaligus → satu pratinjau, tombol Ya → ketiganya berubah sekali |
| L3 | Saat ada konfirmasi menunggu, minta perubahan batch baru → HYERA menyebut ada konfirmasi lain yang menunggu |
| L4 | Brain Dump: catat satu ide lewat Telegram → tercatat sekali |

## 8. Kondisi berhenti

- Pengembalian ke `awaiting` bisa menghasilkan penulisan ganda dalam skenario apa pun.
- Draft tool tidak bisa diuji sebelum publish tanpa risiko ke produksi (Fase 0 harus menemukan cara yang aman dulu).
- Butuh migrasi, perubahan PA/gateway/kontrak, atau tool lain di luar §2.
- Data uji tidak bisa dibersihkan sepenuhnya.
- "Max iterations" atau panggilan model melewati perkiraan Fase 0 lebih dari 50%.
- Versi live tool berbeda dari yang dicatat sebelum perubahan.

## 9. Gaya laporan

Bahasa Indonesia, ringkas: apa yang dikerjakan, bukti (ID eksekusi, versi live/rollback per tool, hasil per kasus, jumlah panggilan model, jumlah baris uji sebelum/sesudah), temuan `F-ALANA-65`+, dan satu pertanyaan bila butuh keputusan.
