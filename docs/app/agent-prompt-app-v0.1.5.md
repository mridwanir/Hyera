# Prompt Eksekusi — HYERA App `app-v0.1.5` Gate Fondasi & UX Chat (untuk agen Claude Code App)

> Status brief: DIJALANKAN 7–8 Desember 2026, hasil: tag `app-v0.1.5`

> Dokumen ini adalah **brief** yang dibaca agen App. Owner membuka sesi Claude Code baru di folder project `D:\Project\Hyera`; worktree dibuat otomatis oleh sesi itu di `.claude/worktrees/`.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 7 Desember 2026:** `app-v0.1.4` (chat nyata), `gateway-v0.2.0`, dan Core `v0.3.6` dirilis dan di-tag (`main` @ `f06dcf5`). Uji HP owner ke server sungguhan lulus. Gate: `APP-G04` dan `APP-G07` PASS; `APP-G05`, `APP-G06`, `APP-G08` **sebagian** ([README §3](README.md)). Core `v0.3.7` bagian A (supervisor) sudah live: balasan "ya"/"batal" yang di-reply ke kartu konfirmasi diteruskan langsung ke tool (`F-ALANA-46`). Perilaku ini tidak mengubah kontrak App.

## Cara menjalankan (diketik owner di sesi Claude Code baru, folder `D:\Project\Hyera`)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca docs/app/agent-prompt-app-v0.1.5.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana Fase 1–3. Jangan mengubah kode.` | Owner/supervisor mengecek rencana. |
| **Pesan 2 (inti)** | `Kerjakan app-v0.1.5 sesuai brief docs/app/agent-prompt-app-v0.1.5.md mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` | Agen bekerja sampai siap uji HP. |

**Batas sesi ini:** client `apps/hyera_app/` dan dokumen `docs/app/` yang disebut di Wewenang. Gateway, n8n, database, server, dan regresi Telegram adalah wilayah supervisor dan owner.

---

Kamu adalah agen pelaksana **HYERA App `app-v0.1.5`**. Tujuannya dua:
1. memperbaiki dua masukan UX owner dari uji HP (`F-APP-18`, `F-APP-19`);
2. menyiapkan bukti agar **seluruh gate `APP-G01`–`APP-G08` PASS**, syarat sebelum `App v0.2` boleh dimulai ([versioning.md](../versioning.md) baris `app-v0.1.5`).

App tetap hanya antarmuka; semua keputusan ada di Core.

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/app/README.md` §3: definisi gate `APP-G01`–`G08` dan tabel status sesudah `app-v0.1.4` (bukti dan alasan "sebagian").
2. `docs/app/app-v0.1-progress.md`: `F-APP-16` s.d. `F-APP-19`, hasil Fase 5 `app-v0.1.4`.
3. `docs/app/gateway-v0.2-design.md` §4, §4.7, §7, §9 (kontrak; **tidak diubah**).
4. Paket desain `docs/app/design/`: `component-specifications.md` (`ChatMessage`, `SanctuaryComposer`), `screen-specifications.md` S04, `visual-qa-checklist.md`.
5. `docs/app/ADR-APP-003` s.d. `005` (masih `Proposed`).
6. `docs/aturan-pengembangan.md` (git, privasi, credential).

## 1. Wewenang (sudah disetujui owner)

- Bekerja di worktree otomatis sesi ini, branch baru `feat/app-v0.1.5` dari `main` terbaru.
- Mengubah `apps/hyera_app/lib/features/chat/**`, komponen desain yang dipakai chat (`ChatMessage`, `SanctuaryComposer`), dan `apps/hyera_app/test/**` (termasuk golden baru atau golden chat yang memang berubah karena `F-APP-18`).
- Mengubah `version:` di `pubspec.yaml` menjadi `0.1.5+6` di fase penutupan.
- Mengubah dokumen `docs/app/README.md` (tabel gate dan matrix), `docs/app/app-v0.1-progress.md`, dan membuat `docs/app/app-v0.1.5-gate-checklist.md`.
- Menjalankan `flutter pub get` (tanpa dependensi baru), `dart format`, `flutter analyze`, `flutter test`, `flutter build apk --debug` (dengan `--dart-define-from-file=.env.device` milik owner, untuk uji HP).
- Commit lokal dengan stage eksplisit (`apps/hyera_app/**`, `docs/app/**`).

**Tidak termasuk wewenang (wajib tanya):** `git push`, merge, tag, dependensi baru, `core/api/**`, `core/session/**`, `core/config/**`, `router.dart`, `AndroidManifest.xml`, `services/`, `db/`, `workflows/`, n8n, server, mengubah kontrak, mengubah status ADR, `CHANGELOG.md`/`README.md` root/`docs/versioning.md`.

## 2. Aturan keras

- **Aturan `app-v0.1.4` tetap berlaku:** idempotency, konfirmasi tanpa jalan pintas, jujur soal ketidakpastian, tanpa penyimpanan lokal, satu pesan aktif, tanpa rahasia/data asli di repo.
- **Gate hanya PASS dengan bukti tertaut** (test, log uji HP owner yang sudah diredaksi, atau dokumen supervisor). Yang tidak bisa dibuktikan dari sisi App ditulis sebagai tugas untuk owner/supervisor di checklist, bukan ditandai PASS.
- **Desain dipertahankan:** perubahan visual `F-APP-18` memakai token Pure Sanctuary yang ada; test lama tidak dilemahkan.

## 3. Rencana kerja dan kriteria selesai

### Fase 0 — Preflight dan laporan (**STOP**)
`flutter analyze` dan `flutter test` di `main` (baseline 394). Laporkan: rencana `F-APP-18`/`19` (komponen yang disentuh, golden yang berubah) dan daftar bukti yang masih kurang untuk `G01`–`G08`.

### Fase 1 — UX chat
- **`F-APP-18`:** pesan owner dan pesan Hyera mudah dibedakan sekilas (perataan, warna/permukaan gelembung, label atau avatar sesuai spesifikasi `ChatMessage`), di light dan dark, dengan kontras teks AA.
- **`F-APP-19`:** tombol Enter di keyboard HP menambah baris baru. Pesan hanya terkirim lewat tombol kirim. Composer tumbuh sampai batas tinggi lalu scroll.
- Test widget untuk keduanya; golden chat diperbarui hanya untuk perubahan yang disengaja.

### Fase 2 — Checklist gate
Buat `docs/app/app-v0.1.5-gate-checklist.md`: untuk tiap gate `G01`–`G08`, status saat ini, bukti yang ada, dan langkah uji yang masih kurang, dengan pemilik (App/owner/supervisor). Minimal mencakup:
- `G05`: riwayat App di server sungguhan tidak memuat catatan internal (blok `[Konteks …]`/`[Konfirmasi tertunda …]`, id konfirmasi); percakapan App lalu Telegram saling ingat.
- `G06`: kirim ulang setelah ack hilang (mis. mode pesawat sesudah tap kirim) tidak menghasilkan pesan atau tulis ganda; `outcome_unknown` tampil jujur.
- `G08`: "Hentikan" saat job berjalan dan timeout polling diuji dari HP; regresi Telegram baseline 11 kasus dijadwalkan sebagai tugas supervisor+owner.
- `G01`–`G03`: rujuk bukti `app-v0.1.3`/`gateway-v0.1.0`; tandai yang perlu diulang dengan build `0.1.5`.

### Fase 3 — Uji HP owner (**STOP**)
Bangun APK debug, minta owner memasang, lalu jalankan checklist bagian App. Catat hasil (tanpa isi chat asli, tanpa token/URL) di progres. Laporkan gate yang masih kurang beserta tugas supervisor/owner.

### Fase 4 — Penutupan (**STOP**)
Versi `0.1.5+6`, `README.md` (tabel gate, matrix `app-v0.1.5` ↔ `gateway-v0.2.0` ↔ Core `v0.3.7`), progres. `flutter analyze` bersih, `flutter test` lulus. Commit, lalu tunggu OK push/merge/tag dari owner lewat supervisor.

## 4. Kondisi berhenti

- Perubahan butuh kontrak baru, dependensi baru, atau file di luar wewenang.
- Uji HP menunjukkan tulis ganda, kebocoran catatan internal, atau konfirmasi tanpa tap owner: **stop dan laporkan segera** (jangan diperbaiki di App bila sumbernya Core/gateway).
- Test lama gagal dan perbaikannya berarti melemahkan assertion.

## 5. Gaya laporan

Bahasa Indonesia, ringkas: apa yang dikerjakan, bukti (perintah + hasil), temuan `F-APP-xx` baru, dan satu pertanyaan bila butuh keputusan.
