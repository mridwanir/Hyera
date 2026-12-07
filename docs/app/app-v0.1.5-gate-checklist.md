# HYERA App `app-v0.1.5` — Checklist Gate `APP-G01`–`APP-G08`

> Dibuat 7 Desember 2026 (Fase 2 [brief `app-v0.1.5`](agent-prompt-app-v0.1.5.md)). Branch `feat/app-v0.1.5`, basis `main` @ `eb1cda4`.
> Pasangan server: `gateway-v0.2.0`, Core `v0.3.6` (bagian B) + `v0.3.7` bagian A (`F-ALANA-46`, tidak mengubah kontrak App).
> Aturan: gate hanya **PASS** bila buktinya tertaut (test, log uji HP owner yang diredaksi, atau dokumen supervisor). Yang tidak bisa dibuktikan dari App ditulis sebagai tugas dengan pemiliknya.
> Semua uji memakai data sintetis. Hasil dicatat tanpa isi chat asli, token, kode pairing, chat ID, atau alamat server.

Pemilik: **App** = agen App (sesi ini) · **Owner** = uji di HP / langkah server · **Supervisor** = sesi Claude Code workflow/Core (n8n, gateway, DB).

## 1. Ringkasan status

| Gate | Status sebelum `app-v0.1.5` | Yang masih kurang | Pemilik | Status akhir (8 Des 2026) |
| :--- | :---: | :--- | :--- | :---: |
| `APP-G01` HTTPS tanpa bypass, tanpa credential | PASS (lingkup v0.1) | Ulang cek di build `0.1.5` (A1–A2, U1) | App, Owner | **PASS** |
| `APP-G02` enrollment owner-only, token ditolak, logout/revoke | PASS (lingkup v0.1) | Revoke dari CLI → App ke Pairing belum diuji di HP (U2) | Owner | **PASS** |
| `APP-G03` AuthZ per endpoint, IDOR, transport gateway → n8n | PASS (bukti tersebar) | Tautan bukti transport dikumpulkan di sini; tidak ada uji App baru | Supervisor (konfirmasi) | **PASS** |
| `APP-G04` schema, rate limit, ukuran body, correlation ID | **PASS** | — | — | **PASS** |
| `APP-G05` session key, isolasi, tanpa catatan internal | sebagian | Riwayat App di server tanpa catatan internal (U3, S1); memori App ↔ Telegram (U4) | Owner, Supervisor | **PASS** |
| `APP-G06` idempotency end-to-end | sebagian | Kirim ulang setelah ack hilang di server sungguhan (U5, S2); `outcome_unknown` jujur (U6) | Owner, Supervisor | **PASS** |
| `APP-G07` action policy & reply binding | **PASS** | Ulang singkat Ya/Batal dengan build `0.1.5` (U7) karena UI pesan berubah | Owner | **PASS** |
| `APP-G08` polling/timeout/cancel, regresi Telegram | sebagian | Hentikan dari HP (U8); timeout dari HP (U9, S3); regresi Telegram 11 baseline + gate `v0.2.5`/`v0.3.0` (S4) | Owner, Supervisor | **PASS** |

Prasyarat lain `App v0.2` (di luar gate, [README §1](README.md)): `ADR-APP-003`–`005` disahkan `Accepted` oleh owner 8 Desember 2026 (S5, commit `4f8e2e7`). Status ADR diubah supervisor, bukan agen App.

## 2. Rincian per gate

### `APP-G01` — HTTPS tanpa bypass TLS; tanpa credential di APK/repo/log

- **Bukti ada:** [progres `app-v0.1.3` Fase 1](app-v0.1-progress.md#fase-1--manifest--jaringan--4-desember-2026) (`network_security_config.xml`: cleartext ditolak, hanya CA sistem, tanpa `debug-overrides`; `AppConfig` wajib `https://`), `test/app_config_test.dart`, `test/contract/api_v1_contract_test.dart` (TLS gagal → error aman), [Fase 4](app-v0.1-progress.md#fase-4--uji-di-hp-owner--4-desember-2026) (HP owner, TLS valid).
- **Cek ulang `0.1.5` (App, sudah dijalankan 7 Des 2026):**
  - A1. `git diff main -- apps/hyera_app/android apps/hyera_app/lib/core/config apps/hyera_app/lib/core/api` → kosong (konfigurasi jaringan tidak berubah).
  - A2. Pindai `apps/hyera_app/lib` + `android/app/src` untuk `ts.net`, `hyera.my.id`, `badCertificateCallback`, `cleartextTrafficPermitted="true"`, email, `password =`, `print(`, `hyr_` non-mock → satu-satunya temuan adalah komentar dokumentasi "tidak ada `badCertificateCallback`" di `dio_client.dart`.
- **Uji HP:** U1.

### `APP-G02` — Enrollment owner-only; token invalid/expired/revoked ditolak; logout/revoke server

- **Bukti ada:** [gateway-v0.1-design.md §12 Fase 4–5](gateway-v0.1-design.md) (smoke test 31/31: enroll salah `401`, kode hangus, `409 device_limit`, logout/revoke → `401`, `429`), [progres `app-v0.1.3` Fase 4](app-v0.1-progress.md#fase-4--uji-di-hp-owner--4-desember-2026) (pairing, logout, pairing ulang dari HP), `test/pairing_flow_test.dart` (401 → Pairing).
- **Kurang:** revoke dari CLI → App kembali ke Pairing hanya teruji di widget test, belum di HP → U2.

### `APP-G03` — AuthZ per endpoint; spoof/IDOR ditolak; transport gateway → n8n privat

- **Bukti ada:**
  - App: Bearer hanya ke origin gateway, body tanpa `user_id`/`chat_id`/session key (`test/contract/auth_contract_test.dart`, `api_v1_contract_test.dart`, `http_repository_v1_test.dart`: kunci body persis lima field).
  - Gateway: [gateway-v0.2-progress.md](gateway-v0.2-progress.md) Fase 2 (`conversation_id` lain → `404`, IDOR job/cancel/riwayat/reply → `404`, field identitas → `422`), Fase 3 (Bearer + HMAC `v1` bertimestamp ke n8n).
  - Core/infra: [v0.3.6-design.md B.2](../alana/v0.3.6-design.md#b2-langkah-2--pintu-app-di-pa--hyera-app-intake-dipublikasikan-7-des-2026-1415-wib) — `Hyera App Intake` dengan Header Auth + verifikasi HMAC + timestamp ±60 dtk, dipublikasikan sesudah blok cloudflared terbukti `404` body kosong dari internet ([runbook](chat-app-server-runbook.md) langkah 6).
- **Tugas:** S6 — supervisor mengonfirmasi bahwa kasus "Bearer benar + HMAC salah / timestamp kedaluwarsa → ditolak tanpa eksekusi" sudah dijalankan terhadap n8n sungguhan dan menautkan eksekusinya; bila belum, jalankan sekali dengan data sintetis.

### `APP-G04` — Schema, rate limit, ukuran body, correlation ID, error teredaksi

- **PASS** — bukti di [README §3](README.md) (contract test App + gateway Fase 2). Tidak ada perubahan kontrak di `app-v0.1.5`.

### `APP-G05` — Session key byte-for-byte, isolasi thread, tanpa catatan internal

- **Bukti ada:** Core B.2 smoke (`session_key` App identik byte dengan Telegram); gateway Fase 2 (`conversation_id` lain → `404`, `confirmation_id` tidak ada di riwayat); App tidak mengirim identitas (`api_v1_contract_test`).
- **Kurang:**
  - U3 (Owner): riwayat App di server sungguhan, sesudah skenario konfirmasi nyata, tidak memuat blok `[Konteks …]`, `[Konfirmasi tertunda …]`, atau id konfirmasi.
  - S1 (Supervisor): SQL di server: jumlah baris `hyera_messages` yang memuat `[Konteks` atau `[Konfirmasi tertunda` = 0 (hanya hitungan, tanpa menampilkan isi), plus respons `GET /messages` sintetis tanpa string itu.
  - U4 (Owner): memori App ↔ Telegram saling ingat.

### `APP-G06` — Idempotency end-to-end

- **Bukti ada:** gateway Fase 2 (replay, `409` payload beda, konkuren 5 thread, Postgres); App `chat_controller_v1_test.dart` (tap ganda, ack hilang → kirim ulang key sama, F-APP-15, `outcome_unknown` tanpa kirim ulang); HP owner `app-v0.1.4`: hapus → Ya → terhapus sekali.
- **Kurang:**
  - U5 (Owner): kirim ulang setelah ack hilang di server sungguhan tidak menghasilkan pesan atau tulis ganda.
  - S2 (Supervisor): sesudah U5, hitung di server: baris `hyera_messages` user untuk percobaan itu = 1, job = 1, eksekusi PA = 1, `hyera_action_log` untuk aksi tulis = 1 (hitungan saja).
  - U6 (Owner): `outcome_unknown` tampil jujur ("Hasil tidak pasti…") tanpa tombol Kirim ulang.

### `APP-G07` — Action policy & reply binding tidak bisa dilewati client

- **PASS** — bukti di [README §3](README.md). `F-ALANA-46` ditangani Core `v0.3.7` A (balasan "ya"/"batal" ke kartu diteruskan langsung ke tool); kontrak App tetap.
- U7 (Owner): ulang Ya dan Batal sekali dengan build `0.1.5` (konfirmasi bahwa perubahan tampilan tidak mengubah alur; sekaligus bukti `v0.3.7` A dari App).

### `APP-G08` — Polling/timeout/cancel tanpa tulis ganda; regresi Telegram

- **Bukti ada:** App (`chat_controller_v1_test.dart`, `chat_screen_v1_test.dart`: `retry_after_ms`, batas polling, cancel `queued`/`running`, buka ulang di tengah job); gateway Fase 3 (timeout 180 dtk, cancel `queued` tidak sampai n8n, tanpa kirim ulang sesudah restart); regresi Telegram terarah [v0.3.6 B.1/B.2](../alana/v0.3.6-design.md) (8 giliran).
- **Kurang:**
  - U8 (Owner): Hentikan saat job berjalan dari HP.
  - U9 (Owner + Supervisor): timeout polling dari HP. Supervisor menyiapkan cara memicu job yang melewati batas (S3), karena dari HP saja tidak bisa dipaksa.
  - S3 (Supervisor): siapkan pemicu timeout sintetis (mis. jeda di jalur uji `TEMP`, bukan di PA produksi) **atau** nyatakan bahwa bukti pytest gateway + test App dianggap cukup; keputusan owner.
  - S4 (Supervisor + Owner): regresi Telegram baseline 11 kasus + gate `v0.2.5`/`v0.3.0` dengan Core `v0.3.7`; jadwal dan tautan hasil.

## 3. Uji HP owner (Fase 3) — build `0.1.5`

Versi yang diuji: APK debug dari branch `feat/app-v0.1.5` (build F-APP-21), 7–8 Desember 2026. Hasil diisi supervisor dari log server/gateway/n8n dan laporan owner. Isi kolom **Hasil** dengan PASS/FAIL + catatan singkat, tanpa isi chat asli.

| # | Gate | Uji | Langkah | Yang diharapkan | Hasil |
| :---: | :--- | :--- | :--- | :--- | :--- |
| F1 | F-APP-18 | Beda pesan sekilas | Buka Chat (light, lalu dark di Pengaturan) | Pesan kamu: gelembung bertepi di kanan, tidak selebar layar. Jawaban: kiri, avatar + nama **HYERA**, teks bersih. Teks terbaca jelas di kedua tema | PASS (owner; perubahan dinilai kecil, owner memutuskan dibiarkan) |
| F2 | F-APP-19 | Enter = baris baru | Ketik dua baris dengan tombol Enter keyboard HP, lalu tap Kirim | Enter tidak mengirim; tombol Enter keyboard tampil sebagai "baris baru"; composer tumbuh sampai ±4 baris lalu bergulir; pesan terkirim utuh dua baris lewat tombol Kirim | PASS |
| F3 | F-APP-20 | Tautan bisa diketuk | Minta HYERA memberi tautan dokumen Drive (atau tautan `https` lain), lalu ketuk tautannya | Tautan bergaris bawah; ketuk → terbuka di browser/Drive; teks lain tetap bisa dipilih. Tautan di pesan kamu sendiri tidak bisa diketuk | PASS |
| F4 | F-APP-21 | Tautan berlabel | Minta HYERA menyimpan/mencari dokumen di Drive sampai balasannya menyebut nama file dengan tautan | Yang tampil hanya nama file sebagai tautan bergaris bawah, tanpa URL mentah; ketuk → terbuka di Drive/browser; tidak ada kartu file atau tombol unduh | PASS |
| U1 | G01 | HTTPS normal | Pairing tetap / buka Settings | `me` tampil; tidak ada peringatan sertifikat | PASS: 18 request dari HP diterima, 0 gagal autentikasi (log gateway) |
| U2 | G02 | Revoke dari CLI | Owner menjalankan `python -m gateway revoke` untuk perangkat HP (lihat `devices`), lalu buka/refresh App | App kembali ke Pairing dengan pesan pairing ulang; pairing ulang berhasil | PASS: revoke perangkat uji 05:09 WIB, pair + enroll ulang 05:16, pesan pertama perangkat baru sukses |
| U3 | G05 | Riwayat tanpa catatan internal | Minta satu aksi tulis sintetis kecil → kartu Konfirmasi → Ya; tutup-buka App lalu gulir riwayat | Tidak ada teks `[Konteks …]`, `[Konfirmasi tertunda …]`, atau id konfirmasi/UUID di pesan mana pun | PASS: tanpa catatan internal, id konfirmasi, atau UUID; S1 = 0 di seluruh riwayat |
| U4 | G05 | Memori App ↔ Telegram | App: "Catat di ingatan: kode uji hari ini apel-biru-7" (tanpa aksi tulis) → Telegram: "kode uji hari ini apa?". Lalu kebalikannya dengan kode lain | Kedua arah menjawab kode yang benar | PASS dua arah (App → Telegram, Telegram → App) |
| U5 | G06 | Ack hilang → kirim ulang | Minta satu aksi tulis sintetis kecil; **segera** sesudah tap Kirim nyalakan mode pesawat. Tunggu status error/belum diketahui. Matikan mode pesawat, lalu tap **Kirim ulang** bila ada, atau **Muat ulang riwayat** | Pesan user tampil **sekali** di riwayat; bila sampai konfirmasi, Ya → data tercatat **sekali** (cek Keuangan/Telegram) | Tidak teramati di server (0 pesan/tulis kembar, 0 jejak kirim ulang). G06 diputuskan supervisor atas S2 + pytest gateway + test App ack hilang |
| U6 | G06 | `outcome_unknown` jujur | Dari U5/U9 bila status berakhir tidak pasti | Teks "Hasil tidak pasti, periksa Tasks/Keuangan atau tanya Hyera."; tidak ada tombol Kirim ulang | PASS: job U8 ditandai `outcome_unknown` |
| U7 | G07 | Ya / Batal | Aksi tulis → Ya; aksi lain → Batal | Ya: tercatat sekali, kartu nonaktif. Batal: tidak ada data baru | PASS: Batal → `cancelled` tanpa data; Ya → hapus sekali; Ya → 3 task selesai sekali |
| U8 | G08 | Hentikan | Kirim pertanyaan yang agak lama (mis. ringkasan dokumen Drive), tap **Hentikan** saat Diproses | Teks "Hentikan hanya berhenti menunggu…"; status akhir Dibatalkan (boleh dengan "Hasil tidak pasti…"); tidak ada tulis ganda | PASS: `job_cancel` 7 dtk sesudah kirim; `cancelled` + `outcome_unknown`; 0 tulis data |
| U9 | G08 | Timeout polling | Sesuai cara yang disiapkan supervisor (S3) | Status "belum diketahui"/hasil tidak pasti; tanpa kirim ulang otomatis; jawaban terlambat muncul di riwayat sesudah Muat ulang | Tidak dijalankan. Keputusan owner (S3): bukti pytest gateway 180 dtk + test App batas polling ±200 dtk cukup |

Bila U3, U5, atau U7 menunjukkan kebocoran catatan internal, tulis ganda, atau konfirmasi tanpa tap owner: **berhenti dan laporkan ke supervisor**; App tidak diubah bila sumbernya Core/gateway.

## 4. Tugas supervisor / owner (di luar App)

| # | Tugas | Gate | Pemilik | Hasil |
| :---: | :--- | :--- | :--- | :--- |
| S1 | Hitung baris `hyera_messages` yang memuat `[Konteks` / `[Konfirmasi tertunda` (harus 0), tanpa menampilkan isi | G05 | Supervisor | PASS: 0 baris |
| S2 | Sesudah U5: hitung pesan user, job, eksekusi PA, dan `hyera_action_log` untuk percobaan itu (masing-masing 1) | G06 | Supervisor | PASS |
| S3 | Pemicu timeout sintetis untuk U9, atau keputusan owner bahwa bukti pytest + test App cukup | G08 | Supervisor, Owner | Diputuskan owner: bukti pytest + test App cukup |
| S4 | Regresi Telegram baseline 11 kasus + gate `v0.2.5`/`v0.3.0` pada Core `v0.3.7`; tautkan hasil | G08 | Supervisor, Owner | PASS, 11/11 baseline `v0.2.4` tercakup: jadwal dari log n8n: Check-in 12:00/17:00/20:00/22:30 (5–7 Des), akhir pekan (5–6 Des), Weekly Review (6 Des 22:00); uji Telegram owner R1 reply check-in (memori), R2 reschedule, R3 reopen, R4 akun "QRIS GoPay", R5 transaksi kemarin, R6 WoW, R7 hapus + "ya" (rute langsung); plain-text fallback: test formatter 49/49. 0 error produksi |
| S5 | Tinjau `ADR-APP-003`–`005` menuju `Accepted` (prasyarat `App v0.2`) | — | Supervisor, Owner | SELESAI: `ADR-APP-003`/`004`/`005` `Accepted` (commit `4f8e2e7` di `main`) |
| S6 | Konfirmasi/tautkan uji n8n sungguhan: Bearer benar + HMAC salah / timestamp kedaluwarsa → ditolak tanpa eksekusi | G03 | Supervisor | PASS: timestamp kedaluwarsa ditolak tanpa eksekusi (n8n eks. `2439`); HMAC salah di pytest gateway |

## 5. Hasil

**Seluruh gate `APP-G01`–`APP-G08` PASS** (8 Desember 2026) dan `ADR-APP-001`–`005` `Accepted`. Prasyarat `App v0.2` terpenuhi sesudah `app-v0.1.5` di-merge dan di-tag.

| Gate | Bukti penutup |
| :--- | :--- |
| `APP-G01` | Cek ulang A1–A2 (§2); U1 |
| `APP-G02` | Bukti `app-v0.1.3`/`gateway-v0.1.0` (§2); U2 (revoke CLI → pairing ulang di HP) |
| `APP-G03` | Bukti App + gateway + Core B.2 (§2); S6 (timestamp kedaluwarsa ditolak tanpa eksekusi di n8n sungguhan, HMAC salah di pytest) |
| `APP-G04` | Tidak berubah sejak `app-v0.1.4` ([README §3](README.md)) |
| `APP-G05` | U3 + S1 (0 catatan internal di seluruh riwayat); U4 (memori App ↔ Telegram dua arah) |
| `APP-G06` | S2 + pytest gateway (replay, `409`, konkuren) + `chat_controller_v1_test.dart` (ack hilang); U5 tidak teramati di server (0 kembar); U6 |
| `APP-G07` | U7 (Batal tanpa data, Ya tepat sekali) dengan Core `v0.3.7` A |
| `APP-G08` | U8 (Hentikan dari HP, 0 tulis); U9 diganti keputusan owner S3 (pytest 180 dtk + test App); S4 (PASS, 11/11 baseline `v0.2.4` tercakup: jadwal dari log n8n, uji Telegram owner R1–R7, test formatter 49/49; 0 error produksi) |

Temuan selama Fase 3: `F-APP-20` (tautan bisa diketuk), `F-APP-21` (label tautan tanpa URL mentah), `F-APP-22` (`appVersion` masih `app-v0.1.3`) — semua diperbaiki di `app-v0.1.5` ([progres](app-v0.1-progress.md)). Catatan Core (bukan App): `F-ALANA-49` terbuka di [v0.3.7-design.md](../alana/v0.3.7-design.md).
