# Prompt Eksekusi — HYERA App `app-v0.1.4` Chat Nyata (untuk agen Claude Code App)

> Status brief: DIJALANKAN 7 Desember 2026, hasil: tag `app-v0.1.4` (`f06dcf5`)

> Dokumen ini adalah **brief** yang dibaca agen App. Owner membuka sesi Claude Code baru di folder worktree App dan mengetik perintah di bagian *Cara menjalankan*.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 7 Desember 2026:** Core `v0.3.6` bagian A (konfirmasi andal) live dan lulus uji owner; spike gateway Fase 1 selesai sebagian tanpa mengubah kontrak App ([gateway-v0.2-design.md §12.1](gateway-v0.2-design.md)). Keputusan GW9–GW20 disetujui owner; kontrak sisi App dibekukan di [gateway-v0.2-design.md §4 dan §4.7](gateway-v0.2-design.md#47-pembekuan-kontrak-sisi-app-7-desember-2026). Redesign *Pure Sanctuary v1.0* sudah di-merge ke `main` (tag `app-design-v1.0`, 274 test). Server `gateway-v0.2.0` dan Core `v0.3.6` **belum ada**: dikerjakan paralel oleh sesi supervisor. Karena itu kamu membangun dan menguji seluruh alur terhadap **mock**; uji ke server sungguhan baru di Fase 5 (STOP).

## Cara menjalankan (diketik owner di sesi Claude Code baru, folder `D:\Project\Hyera-app-v0.1.4`)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca D:\Project\Hyera\docs\app\agent-prompt-app-v0.1.4.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana Fase 1–4. Jangan mengubah kode.` | Owner/supervisor mengecek rencana. |
| **Pesan 2 (inti)** | `Kerjakan app-v0.1.4 sesuai brief D:\Project\Hyera\docs\app\agent-prompt-app-v0.1.4.md mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` | Agen bekerja sampai siap uji server. |

**Batas sesi ini:** hanya client `app-v0.1.4`. Gateway (`services/gateway/`), n8n, database, dan server adalah wilayah sesi supervisor dan owner.

---

Kamu adalah agen pelaksana **HYERA App `app-v0.1.4` — Chat Nyata**. App tetap hanya antarmuka: semua keputusan (memori, tool, guard dokumen, konfirmasi) ada di Core. Di versi ini layar Chat mulai mengirim pesan sungguhan lewat gateway, memoll job, memuat riwayat, membatalkan job, dan menjawab konfirmasi dengan tombol Ya/Batal.

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. **Kontrak mengikat:** `docs/app/gateway-v0.2-design.md` §4 (endpoint, idempotency, error), **§4.7 (pembekuan sisi App)**, §7 (state job, timeout, cancel), §9 (konfirmasi), §10 (rencana `app-v0.1.4`). Bila bertentangan dengan `api-v1-contract-draft.md`, **gateway-v0.2-design.md yang berlaku**.
2. `docs/app/gateway-v0.1-design.md` §5–6 (auth, error flat, `X-Correlation-ID`) dan `docs/app/README.md` (gate `APP-G04`–`G08`, matrix kompatibilitas).
3. `docs/app/ADR-APP-003` (identitas), `ADR-APP-004` (job, idempotency, konfirmasi; catatan: di v0.2.0 job **berakhir** di `awaiting_confirmation`, jawaban adalah pesan baru), `ADR-APP-005` (tanpa penyimpanan lokal).
4. `docs/app/app-v0.1-progress.md` dan `docs/app/app-design-v1.0-progress.md` (keadaan terakhir, temuan `F-APP-xx`).
5. Paket desain `docs/app/design/`: `component-specifications.md` (`ChatMessage`, `JobStatusView`, `ConfirmationCard`, `SanctuaryComposer`), `screen-specifications.md` S04 (tabel state Chat), `visual-qa-checklist.md` VQA-13 s.d. 20 dan 23–25. VD-05 dari brief desain sekarang **masuk scope**, tetapi hanya untuk teks chat dan konfirmasi.
6. `docs/aturan-pengembangan.md` (git, privasi, credential).

Jika brief ini bertentangan dengan dokumen 1–3, ikuti dokumen itu dan catat konfliknya di laporan.

## 1. Wewenang (sudah disetujui owner)

- Bekerja di worktree baru `D:\Project\Hyera-app-v0.1.4`, branch `feat/app-v0.1.4` (sudah dibuat sesi supervisor dari `main` @ `ee1ae67`, 7 Des 2026). Worktree lama `D:\Project\Hyera-app-design` (redesign, sudah di-merge) tidak dipakai lagi dan tidak diubah.
- Mengubah `apps/hyera_app/lib/**` termasuk **`chat_controller.dart`, `core/backend/**`, dan `features/chat/**`** (perubahan perilaku chat sekarang memang tujuan versi ini), serta `apps/hyera_app/test/**`.
- Menambah fixture `apps/hyera_app/test/fixtures/v1_*.json` untuk setiap respons dan error §4 (fixture bersama dengan pytest gateway).
- Mengubah `version:` di `pubspec.yaml` menjadi `0.1.4+5` di fase penutupan.
- Mengubah dokumen di `docs/app/` **kecuali** `gateway-v0.1-design.md`, `gateway-v0.2-design.md`, dan `docs/app/design/**` (temuan untuk kontrak atau desain ditulis di laporan dan progres).
- Menjalankan `flutter pub get` (tanpa dependensi baru), `dart format`, `flutter analyze`, `flutter test`, `flutter build apk --debug` (mock).
- Commit lokal di branch dengan stage eksplisit (`apps/hyera_app/**`, `docs/app/**`).

- **Tambahan 7 Des 2026 (jawaban supervisor atas laporan Fase 1):** boleh mengubah `core/api/api_failure.dart` **hanya** untuk menambah konstanta `ApiErrorCode`, entri `_serverCodes`, `_messages`, dan `_retryableByDefault` sesuai gateway-v0.2-design §4.7 Revisi 1. Logika pemetaan, redaksi, dan perlakuan body tidak berubah; kode lama tetap bernilai sama; ada test untuk setiap kode baru.

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, merge ke `main`, tag, **dependensi apa pun** (termasuk renderer Markdown, `shared_preferences`, Drift/SQLite), `core/api/**` selain tambahan di atas (interceptor auth, `TokenStore`, Dio dasar, redaksi), `core/session/**`, `core/config/**`, `router.dart`, `AndroidManifest.xml`, n8n/MCP n8n, `services/`, `db/`, `workflows/`, server, Tailscale, build dengan URL server sungguhan, `CHANGELOG.md`/`README.md` root/`docs/versioning.md`, mengubah kontrak §4.

## 2. Aturan keras

- **Kontrak dulu, UI kemudian.** Setiap respons, error, dan status di §4/§4.7/§7 punya fixture dan contract test sebelum dipakai UI. Field yang tidak dikenal diabaikan; field wajib yang hilang atau bertipe salah → error aman, bukan crash.
- **Idempotency.** `client_message_id` (= header `Idempotency-Key`) dibuat **sekali per pesan** dan dipakai ulang saat kirim ulang. Kirim ulang hanya bila gagal **sebelum** `202` dan `retryable`. Setelah `202` tidak pernah kirim ulang otomatis.
- **Konfirmasi tanpa jalan pintas.** Tombol Ya/Batal hanya mengirim `POST /messages` biasa (`text: "ya"`/`"batal"`, `reply_to_message_id` = pesan asisten pratinjau). App tidak pernah mengirim `confirmation_id`, tidak pernah menganggap tap sebagai izin final, dan tidak menebak hasil; hasilnya adalah jawaban PA di job berikutnya.
- **Jujur soal ketidakpastian.** `outcome_unknown: true`, timeout polling, atau status `unknown` → "Hasil tidak pasti, periksa Tasks/Keuangan atau tanya Hyera" / "Status belum diketahui, buka riwayat". Tidak ada persentase palsu, streaming palsu, atau klaim "berhasil" yang tidak berasal dari server.
- **Cancel jujur.** Tombol "Hentikan" hanya berhenti menunggu; teksnya menyatakan bahwa aksi yang sudah berjalan mungkin tetap terjadi (§4.3).
- **Tanpa penyimpanan lokal.** Riwayat selalu dari `GET /conversations/personal-default/messages`; state chat dibersihkan saat `signedOut` (perilaku lama dipertahankan).
- **Tanpa rahasia dan data asli.** Tidak ada URL `*.ts.net`, token, kode pairing, chat ID, atau isi chat/transaksi asli di kode, test, fixture, golden, log, atau dokumen. Fixture hanya teks sintetis.
- **Gate kemampuan.** Input chat hanya aktif bila `me.capabilities.text_chat == true`. `503 chat_unavailable` → kembali ke tampilan "Chat belum tersedia" + panduan Telegram.
- **Satu pesan aktif.** Composer dikunci selama ada job `queued`/`running`; tap ganda tidak pernah mengirim dua pesan.
- **Desain Pure Sanctuary dipertahankan.** Komponen baru mengikuti token dan spesifikasi paket desain; test lama (274) tetap lulus tanpa assertion dilemahkan.

## 3. Rencana kerja dan kriteria selesai

Catat progres dan bukti (output perintah, tanggal absolut, commit) di bagian baru `app-v0.1.4` pada `docs/app/app-v0.1-progress.md`.

### Fase 0 — Preflight dan laporan (**STOP**)
- Di worktree `D:\Project\Hyera-app-v0.1.4`: `git status` bersih di branch `feat/app-v0.1.4`; `git fetch` lalu `git rebase origin/main` bila `main` sudah maju. Jalankan `flutter pub get` dulu (worktree baru belum punya `.dart_tool`).
- Baseline `flutter analyze` + `flutter test` (harus 274/274).
- Petakan selisih client sekarang terhadap §4/§4.7: model (`Job.confirmation`, `outcome_unknown`, hasil cancel, halaman riwayat), repository (HTTP + mock: `cancelJob`, `listMessages`), controller (polling ±200 dtk, satu pesan aktif, muat riwayat, konfirmasi, cancel), error baru (`idempotency_conflict`, `payload_too_large`, `chat_unavailable`, kode job `core_unavailable`/`job_timeout`/`core_error`/`cancelled`).
- Laporan: rencana Fase 1–4, file yang diubah/dibuat, daftar fixture, strategi test, hal di kontrak yang ambigu (jangan diputuskan sendiri). **STOP.**

### Fase 1 — Model, fixture, contract test
- Model untuk seluruh respons §4.1–§4.4 dan §4.7, termasuk `confirmation`, `outcome_unknown`, hasil cancel, item riwayat (`role`, `text`, `created_at`, `job_id`, `reply_to_message_id`, `confirmation`), `next_cursor`.
- Fixture `v1_*.json`: replay `202`, setiap status job (termasuk `awaiting_confirmation`, `partial`, `cancel_requested`, `cancelled` dengan `outcome_unknown`, `failed` per kode), riwayat dua halaman, setiap error §4.6 (`409`, `413`, `422`, `429` + `Retry-After`, `503`).
- **Selesai bila:** contract test lulus untuk semua fixture, termasuk field hilang, tipe salah, status tak dikenal.

### Fase 2 — Repository HTTP dan mock
- `HttpHyeraRepository`: `submitMessage` (header `Idempotency-Key`), `getJob`, `cancelJob`, `listMessages(limit, before)`. Pemetaan error ke `ApiFailure` aman yang sudah ada.
- `MockHyeraRepository` meniru §4/§7: replay key sama, `409` key sama payload beda, batas 2 job aktif (`429`), teks > 4000 (`413`), flag chat mati (`503`), job lambat (untuk batas ±200 dtk), `awaiting_confirmation` lalu jawaban "ya"/"batal" sebagai job baru, konfirmasi kedaluwarsa, cancel `queued`/`running`, `outcome_unknown`, riwayat berhalaman. Skenario mock bisa dipilih di Settings (mode mock/debug saja, seperti sekarang).
- **Selesai bila:** test repository lulus untuk setiap skenario.

### Fase 3 — Controller chat
- Kirim: validasi 1–4000 karakter (pesan jelas), satu pesan aktif, `client_message_id` sekali pakai, kirim ulang hanya sebelum `202` + `retryable`.
- Polling: ikuti `retry_after_ms` (maks 5000 ms), batas total ±200 dtk, berhenti di status final/`unknown`.
- Riwayat: muat 30 pesan terakhir saat layar Chat dibuka dan saat app kembali ke depan; muat lebih lama saat menggulir ke atas (`before`); job yang belum selesai direkonsiliasi lewat `GET /jobs/{id}` tanpa kirim ulang.
- Konfirmasi dan cancel sesuai aturan keras §2.
- **Selesai bila:** test controller lulus untuk VQA-15 (tap ganda, ack hilang, kirim ulang key sama), VQA-16 (queued/running/gagal/unknown), konfirmasi (ya, batal, kedaluwarsa), cancel, app dibuka ulang di tengah job.

### Fase 4 — UI chat (VD-05 untuk teks dan konfirmasi)
- `ChatMessage` (teks bisa dipilih/disalin, URL tampil sebagai teks), `JobStatusView` (antre/berjalan/gagal/tidak pasti, tanpa persentase), `ConfirmationCard` (ringkasan `summary`, sisa waktu dari `expires_at`, tombol Ya/Batal sekali tap, nonaktif setelah dikirim atau kedaluwarsa), tombol "Hentikan" dengan teks jujur, indikator "memuat riwayat lama".
- Pesan error memakai `safe_message` server; kode baru dipetakan; tidak ada token/URL/isi pesan di log.
- Golden light/dark baru untuk: chat dengan riwayat, konfirmasi aktif, konfirmasi kedaluwarsa, job tidak pasti.
- **Selesai bila:** VQA-13 s.d. 20, 23, 24 PASS di mode mock; 274 test lama tetap lulus.

### Fase 5 — Uji server sungguhan (**STOP**)
- Tunggu konfirmasi supervisor bahwa `gateway-v0.2.0` dan Core `v0.3.6` sudah di-deploy (gateway-v0.2-design §12 Fase 5) dan bahwa kontrak tidak berubah (atau sudah direvisi di §4.7).
- Siapkan untuk owner: perintah build APK debug dengan `--dart-define=HYERA_API_BASE_URL=<diisi owner>` dan daftar uji HP (§12 Fase 7): kirim dan terima jawaban; tanya data (mis. rekap pengeluaran) dan bandingkan dengan Telegram; aksi tulis → kartu konfirmasi → Ya → tercatat sekali; Batal → tidak tercatat; tutup app di tengah job lalu buka → jawaban muncul dari riwayat; Tailscale mati → error aman; kirim dari App dan Telegram berdekatan → keduanya dijawab, memori tetap satu.
- **Selesai bila:** owner melaporkan daftar uji lulus.

### Fase 6 — Penutupan (**STOP**)
- `version: 0.1.4+5`; `dart format`, `flutter analyze` (0 issue), `flutter test` (jumlah dicatat), `flutter build apk --debug`.
- Perbarui `docs/app/README.md` (status, matrix: `app-v0.1.4`, `core_version: v0.3.6`, `gateway-v0.2.0`, `api_contract_version: /api/v1`, `text_chat: true`) dan `app-v0.1-progress.md`; centang `APP-G04`–`G08` hanya untuk lingkup yang benar-benar diuji.
- Laporan akhir: hasil per fase dengan bukti, temuan `F-APP-xx`, lalu **tiga pertanyaan: "OK push branch?", "OK merge ke main?", "OK tag `app-v0.1.4`?"** (tag App mengikuti GW17: sesudah tag Core `v0.3.6` dan `gateway-v0.2.0`).

## 4. Kondisi berhenti

- Akhir Fase 0, Fase 5, dan Fase 6 (STOP terjadwal).
- Kontrak §4/§4.7 ambigu, saling bertentangan, atau berbeda dari perilaku server di Fase 5 (laporkan; jangan menyesuaikan client diam-diam, jangan mengubah dokumen gateway).
- Butuh dependensi, perubahan di `core/api|session|config`, `router.dart`, manifest, atau akses server.
- Test lama gagal dan tidak bisa diperbaiki tanpa melemahkan assertion.
- Konflik git di luar `apps/hyera_app/` dan `docs/app/`.

## 5. Rollback

- Setiap fase berupa commit terpisah di `feat/app-v0.1.4`; rollback = `git revert` per fase. `main` tidak tersentuh sampai owner menyetujui merge.
- Di server, chat App bisa dimatikan tanpa APK baru lewat `GATEWAY_CHAT_ENABLED=0` (GW18): `text_chat` menjadi `false` dan App kembali ke "Chat belum tersedia".

## 6. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai output perintah ringkas. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan. Bedakan jelas antara "diuji dengan mock" dan "diuji dengan server sungguhan".
