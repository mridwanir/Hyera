# Prompt Eksekusi — HYERA App `app-v0.1.3` Auth & Enrollment (untuk agen Claude Code)

> Status brief: DIJALANKAN 4 Desember 2026, hasil: tag `app-v0.1.3` (`fdef108`)

> Dokumen ini adalah **brief** yang dibaca agen. Owner cukup membuka sesi Claude Code baru di `D:\Project\Hyera` dan mengetik perintah di bagian *Cara menjalankan*.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 4 Desember 2026:** `app-v0.1.0`–`app-v0.1.2` sudah di-tag (client + mock, 62/62 test). Gateway server dirancang di [gateway-v0.1-design.md](gateway-v0.1-design.md) dan dikerjakan **paralel** oleh sesi Claude Code utama (bukan sesi ini). **Mulai brief ini hanya setelah owner menyetujui keputusan GW1–GW8 di rancangan gateway §11.**

## Cara menjalankan (diketik owner di sesi Claude Code baru)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (disarankan, mode plan)** | `Baca docs/app/agent-prompt-app-v0.1.3.md beserta semua sumber kebenarannya, lalu susun rencana eksekusi app-v0.1.3 per fase. Jangan mengubah apa pun.` | Rencana bisa dicek dulu. |
| **Pesan 2 (inti)** | `Kerjakan HYERA App app-v0.1.3 sesuai brief docs/app/agent-prompt-app-v0.1.3.md. Berhenti dan menunggu owner hanya di titik STOP, Kondisi Berhenti, dan untuk OK push serta OK tag.` | Agen bekerja sampai `app-v0.1.3` siap tag. |

**Batas sesi ini:** hanya `app-v0.1.3`. Kirim pesan ke Core, job, dan riwayat (`app-v0.1.4`) menunggu `gateway-v0.2.0`.

---

Kamu adalah agen pelaksana **HYERA App `app-v0.1.3` — Auth & Enrollment**. Aplikasi tetap hanya antarmuka. Di versi ini aplikasi untuk pertama kali bicara dengan server sungguhan, tetapi hanya untuk: cek kesehatan, pairing perangkat, membaca profil (`me`), dan logout.

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. `docs/app/gateway-v0.1-design.md` — **kontrak server** (§5 token & pairing, §6 endpoint & error). **Mengikat.**
2. `docs/app/README.md` — blueprint, anti-scope, gate `APP-G01`–`G03`, compatibility matrix.
3. `docs/app/api-v1-contract-draft.md` dan `docs/app/app-v0.1-progress.md` — perilaku client yang sudah ada dan temuan `F-APP-01`–`07`.
4. `docs/app/ADR-APP-001`, `ADR-APP-002`, `ADR-APP-005`.
5. `docs/aturan-pengembangan.md` — SOP git, privasi, larangan credential.

Jika brief ini bertentangan dengan rancangan gateway, ikuti rancangan gateway dan catat konfliknya di laporan.

## 1. Wewenang (sudah disetujui owner)

- Menjalankan `flutter analyze`, `flutter test`, `flutter build apk --debug`, `flutter pub get` di laptop.
- Mengubah kode di `apps/hyera_app/` dan dokumen di `docs/app/` (kecuali `gateway-v0.1-design.md`, milik sesi gateway; temuan untuk kontrak ditulis di laporan dan `app-v0.1-progress.md`).
- Dependensi lima komponen inti (`flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage` + bawaan) **ditambah `mobile_scanner`** untuk pairing QR (disetujui owner 4 Des 2026, GW3) beserta izin `CAMERA`. Dependensi lain tetap wajib ditanyakan.
- Commit lokal dengan stage eksplisit (`apps/hyera_app/**`, `docs/app/**` kecuali file rancangan gateway).

**Tidak termasuk wewenang (wajib tanya owner):** `git push`, tag, n8n/MCP n8n, Postgres, `services/`, `db/`, `workflows/`, `docker-compose.yml`, server, Tailscale, membuat kode pairing, menyimpan URL `*.ts.net` di repo, Kotlin custom, dependensi tambahan, mengubah `CHANGELOG.md`/`README.md` root/`docs/versioning.md`.

## 2. Aturan keras

- **Kerja paralel.** Sesi lain menulis `services/gateway/`, `db/`, dan `docker-compose.yml`. Kamu hanya menyentuh `apps/hyera_app/` dan `docs/app/` (selain file rancangan gateway). `git pull --rebase` (atau fetch + rebase ke `origin/main` bila di worktree) sebelum tiap commit.
- **Tanpa rahasia.** Tidak ada base URL `*.ts.net`, token, kode pairing, atau chat ID di kode, test, fixture, log, atau dokumen. Base URL hanya lewat `--dart-define=HYERA_API_BASE_URL`; build tanpa nilai ini tetap memakai mock.
- **Token hanya di `TokenStore`** (Secure Storage). Tidak dicetak, tidak masuk `ApiFailure`, tidak masuk log, tidak ditampilkan di UI (boleh menampilkan `device_id` dan masa berlaku).
- **TLS tanpa bypass; HTTPS saja** untuk build yang memakai server sungguhan.
- **Client tidak pernah mengirim** `user_id`, `chat_id`, `effective_session_key` (gateway menolaknya dengan `422`).
- **Anti-scope:** kirim pesan ke server sungguhan, polling job server, riwayat, attachment, FCM, Drift, Kotlin custom. Kamera hanya dipakai di layar pairing dan dilepas setelah QR terbaca.

## 3. Rencana kerja dan kriteria selesai

Catat progres dan bukti (output perintah, tanggal absolut) di `docs/app/app-v0.1-progress.md` pada bagian baru `app-v0.1.3`.

### Fase 0 — Preflight
- Pull, working tree bersih, `flutter analyze` + `flutter test` baseline (harus 62/62).
- Pastikan keputusan GW1–GW8 di rancangan gateway §11 sudah disetujui owner. Bila belum: **STOP**.

### Fase 1 — Manifest & jaringan (`F-APP-05`, `APP-G01`)
- Tambah `android.permission.INTERNET` di `src/main/AndroidManifest.xml`.
- `network_security_config.xml`: `cleartextTrafficPermitted="false"` untuk build release dan debug yang memakai server; tanpa trust anchor tambahan (pakai CA sistem saja). Mock tetap jalan tanpa jaringan.
- Uji: konfigurasi base URL `http://` untuk mode server ditolak oleh `AppConfig` dengan pesan jelas.

### Fase 2 — Auth di repository dan Dio
- Model + parsing untuk respons `auth/enroll`, `me` (bentuk baru §6, termasuk `device`), `auth/logout`, dan error `pairing_invalid`, `device_limit`, `unauthorized`, `rate_limited` (dengan `Retry-After`).
- Interceptor menambah `Authorization: Bearer <token>` hanya untuk endpoint ber-auth dan hanya ke base URL yang dikonfigurasi.
- `401` pada endpoint ber-auth → hapus token lokal, kembali ke layar pairing. Tidak ada retry otomatis.
- Mock repository meniru perilaku §5–§6: kode benar/salah, kode hangus setelah 5 salah, batas 2 perangkat, token dicabut, rate limit.
- Contract test baru untuk semua respons dan error di atas (field hilang, tipe salah, versi tidak dikenal).

### Fase 3 — UI pairing dan sesi
- Layar **Pairing**: tombol **Pindai QR** (`mobile_scanner`) yang hanya menerima teks berformat `hyera-pair:v1:<8 karakter Crockford>`; QR lain ditolak dengan pesan "QR ini bukan kode pairing HYERA" dan tidak pernah dibuka sebagai URL. Cadangan: input manual `XXXX-XXXX` (normalisasi huruf besar, buang spasi/strip). Izin kamera ditolak → tetap bisa ketik manual. Nama perangkat (default model HP, bisa diubah, 1–40 karakter), tombol hubungkan, pesan error aman per `code`.
- Router: tanpa token → Pairing; dengan token → Home (Home memanggil `me`).
- **Settings:** info perangkat (nama, `device_id` pendek, berlaku sampai), tombol **Logout** (panggil server lalu hapus token; bila server tak terjangkau, hapus token lokal dan beri tahu bahwa pencabutan server perlu dilakukan lewat CLI owner).
- Widget test: alur pairing sukses/gagal, logout, sesi dicabut (`401`) kembali ke Pairing.

### Fase 4 — Uji server sungguhan (STOP)
- Tunggu konfirmasi owner bahwa `gateway-v0.1.0` Fase 3 (deploy) selesai.
- Siapkan untuk owner: perintah build APK debug dengan `--dart-define=HYERA_API_BASE_URL=<diisi owner>` (owner yang mengetik URL-nya) dan daftar uji di HP:
  1. Tailscale aktif → Home menampilkan status `ok` dari `health`.
  2. Kode pairing salah (ketik manual) → pesan "kode tidak valid"; QR acak (mis. QR situs web) → ditolak.
  3. Pindai QR dari terminal CLI owner → masuk Home, nama owner tampil dari `me`.
  4. Tutup dan buka app → tetap masuk (token tersimpan).
  5. Logout → kembali ke Pairing; owner cek `python -m gateway devices` menunjukkan perangkat dicabut.
  6. Pairing ulang, lalu owner `revoke` dari CLI → app kembali ke Pairing pada request berikutnya.
  7. Tailscale dimatikan → error jaringan yang aman, tanpa crash.
- **Selesai bila:** owner melaporkan 7/7.

### Fase 5 — Penutupan
- Perbarui `docs/app/README.md` (status, compatibility matrix `app-v0.1.3`: `core_version` sesuai rilis Core terbaru, `api_contract_version: "/api/v1"`, gateway `gateway-v0.1.0`, `text_chat: false`), `app-v0.1-progress.md` (bukti, status `F-APP-01` dan `F-APP-05`), dan centang `APP-G01`–`G03` hanya untuk lingkup yang benar-benar diuji.
- Laporan akhir: hasil per fase dengan bukti, temuan `F-APP-xx`, lalu **dua pertanyaan: "OK push?" dan "OK tag `app-v0.1.3`?"**

## 4. Kondisi berhenti

- Keputusan GW1–GW8 belum disetujui, atau kontrak di rancangan gateway tidak cukup untuk lanjut.
- Butuh dependensi tambahan, Kotlin custom, atau akses server/Tailscale.
- Konflik git di luar `apps/hyera_app/` dan `docs/app/`.
- Perilaku server di Fase 4 berbeda dari §6 rancangan gateway (laporkan, jangan menyesuaikan client diam-diam).

## 5. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai output perintah ringkas. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan.
