# 📱 HYERA App — Blueprint Awal `v0.1.x` (Flutter Foundation)

> **Parallel Development Track (`docs/app/README.md`)**  
> *Android-first, cross-platform by design, native capabilities when needed.*  
> *Acuan utama: [versioning.md §15](../roadmap/app-track.md#15-hyera-app--parallel-development-track) & [§13.3](../versioning.md#133-prioritas-terdekat)*

| Atribut | Keterangan |
| :--- | :--- |
| Status | **RELEASED** sampai `app-v0.4.0`; tidak ada rilis App yang sedang dikerjakan (prasyarat gate `APP-G01`–`G08` PASS dan `ADR-APP-001`–`005` `Accepted` terpenuhi sejak `app-v0.1.5`). Status, tag, dan matrix kompatibilitas: [status.md](../status.md); isi rilis: [CHANGELOG.md](../../CHANGELOG.md). Checklist gate: [app-v0.1.5-gate-checklist.md](app-v0.1.5-gate-checklist.md). Progres: [app-v0.1-progress.md](app-v0.1-progress.md). Brief: [agent-prompt-app-v0.1.5.md](agent-prompt-app-v0.1.5.md). Desain: [app-design-v1.0-progress.md](app-design-v1.0-progress.md), [app-design-v1.1-progress.md](app-design-v1.1-progress.md), [app-design-v1.2-progress.md](app-design-v1.2-progress.md), [app-design-v1.3-progress.md](app-design-v1.3-progress.md), [paket desain](design/README.md). Ruang lingkup App v0.2: [app-v0.2-scope.md](app-v0.2-scope.md). Proyek Flutter ada di [`apps/hyera_app/`](../../apps/hyera_app/). |
| Urutan eksekusi (*single developer*) | Penyusunan dokumen awal dicicil paralel saat ini. **Implementasi teknis (`app-v0.1.0` dst.) baru dimulai setelah Core `v0.3.0 Alana` di-tag**, agar lapisan policy, konfirmasi R1, dan bentuk intake dokumen stabil sebelum kontrak API dikunci. |
| Tag independen | `app-v0.1.0` s.d. `app-v0.1.5` (tanpa codename; build number Android monotonik terpisah) |
| Prasyarat sebelum `App v0.2` (chat real) | Seluruh gate **`APP-G01`–`APP-G08`** PASS dan `ADR-APP-001`–`005` berstatus `Accepted`. |

---

## 1. Tujuan & Batasan `App v0.1`

`App v0.1` membangun fondasi aplikasi client Android (Flutter) dan kontrak gateway staging terautentikasi secara bersih sebelum membuka fitur chat real (`App v0.2`). Aplikasi berperan semata sebagai **antarmuka** — identitas, state, policy, idempotency, dan data otoritatif tetap berada di backend HYERA (`n8n` + `PostgreSQL` + Google Workspace/Sheets).

* **Telegram tetap aktif** selama dan sesudah pengembangan sebagai channel utama maupun fallback.
* **Stack client minimal (`App v0.1–v0.2`):** hanya **Flutter SDK/Dart + Riverpod + GoRouter + Dio + Flutter Secure Storage** (`pubspec.lock` wajib di-commit).
* **Anti-scope `App v0.1`:** Drift/SQLite lokal, FCM push, custom Kotlin (`VoiceInteractionService`/hotword), Home Assistant, Hermes production, upload attachment/OCR (`app-v0.3.2`), dashboard wealth baru, serta mengekspos webhook production atau n8n editor ke client.

---

## 2. Daftar ADR Awal

ADR di bawah awalnya berstatus **`Proposed`** agar pemilik proyek memiliki waktu meninjau keputusan arsitektur secara bertahap tanpa menunda fokus teknis `v0.3.0`. `ADR-APP-001` disahkan owner pada 3 Desember 2026, `ADR-APP-002` pada 4 Desember 2026, dan `ADR-APP-003`–`005` pada 8 Desember 2026 (tinjauan supervisor S5, `app-v0.1.5`). Pengesahan ADR yang menyentuh kontrak intake, idempotency, dan konfirmasi (**khususnya `ADR-APP-004`**) sengaja **ditunda hingga `v0.3.0 Alana` selesai**.

| ADR | Topik | Status | Ketergantungan |
| :--- | :--- | :---: | :--- |
| [ADR-APP-001](ADR-APP-001-flutter-foundation.md) | Flutter-first, stack minimal 5 komponen, strategi tag `app-v`, kriteria native bridge | **`Accepted`** (3 Des 2026) | Terjawab: Tecno Camon 40 Pro / Android 16, `minSdk` 26, monorepo, `id.my.hyera.app` |
| [ADR-APP-002](ADR-APP-002-api-gateway-security.md) | Batas API `/api/v1`, kandidat gateway, HTTPS/LAN/VPN, enrollment & auth, threat model | **`Accepted`** (4 Des 2026) | Terjawab [gateway-v0.1-design.md §11](gateway-v0.1-design.md#11-keputusan-owner): Tailscale, FastAPI 256 MB, pairing QR sekali pakai + token opaque |
| [ADR-APP-003](ADR-APP-003-identity-session-mapping.md) | Unified `hyera_user_id`, mapping channel/device, canonical thread & session key `=` | **`Accepted`** (8 Des 2026) | Mode riwayat satu memori dengan Telegram (GW4); pemetaan diuji `gateway-v0.2.0` + `app-v0.1.5` (G05). |
| [ADR-APP-004](ADR-APP-004-async-jobs-idempotency-confirmation.md) | Kontrak async message/job, idempotency, action log, dan alur konfirmasi R1/R2 | **`Accepted`** (8 Des 2026) | Kontrak §4/§4.7 `gateway-v0.2.0`; diuji G06–G08. |
| [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md) | Retensi data, redaksi log, kebijakan cache client, backup state baru & rollback | **`Accepted`** (8 Des 2026) | Retensi GW15, rollback `gateway-v0.2-deploy.md`. |

---

## 3. Peta Sub-Rilis `App v0.1` & Gerbang Keamanan `APP-G01–G08`

Rincian target `app-v0.1.0` s.d. `app-v0.1.5` mengikuti [versioning.md §15.5](../roadmap/app-track.md#155-detailed-app-roadmap-v01v05):

| Sub-rilis | Fokus | Catatan Sequencing |
| :--- | :--- | :--- |
| `app-v0.1.0` | Init proyek Flutter (`apps/hyera_app/`) di Windows, lint, unit/widget smoke test, Android debug build | Build/test di laptop Windows (bukan server 8 GB). |
| `app-v0.1.1` | Design system dasar, layout responsif, navigasi GoRouter (Home/Chat/Settings shell), Riverpod, state loading/empty/error | Memakai data shell/mock lokal. |
| `app-v0.1.2` | Repository layer + Dio client + mock server/fixture sintetis + contract tests `/api/v1` | Bisa dikerjakan paralel dengan finalisasi kontrak setelah `v0.3.0`. |
| `app-v0.1.3` | Prototipe auth/enrollment HTTPS, Secure Storage, token refresh/revoke/logout | Menguji gate `APP-G01`–`APP-G03` di staging. |
| `app-v0.1.4` | Adapter unified intake staging (`services/gateway/`), identity resolver, reply mapping, job state, rate limit | **Memakai bentuk intake & policy layer final dari `v0.3.0`**, menguji `APP-G04`–`APP-G07`. |
| `app-v0.1.5` | Security & foundation gate, backup/rollback staging, compatibility matrix | Mengunci `APP-G01`–`APP-G08` PASS sebelum `App v0.2` diizinkan. |

### Ringkasan Gerbang Wajib (`APP-G01–G08`)
1. `APP-G01`: Validasi sertifikat HTTPS tanpa bypass TLS; tanpa credential di APK/repo/log.
2. `APP-G02`: Enrollment *owner-only*; token invalid/expired/revoked ditolak; logout/revoke sisi server terbukti.
3. `APP-G03`: AuthZ per endpoint; spoofed user/chat/session key & IDOR ditolak; transport gateway → n8n terautentikasi privat.
4. `APP-G04`: Schema validation, rate limit, batas ukuran body, correlation ID, dan error teredaksi lulus contract test.
5. `APP-G05`: Lookup `=session:personal:<chatId>` byte-for-byte, isolasi thread, tanpa bocornya catatan internal memory.
6. `APP-G06`: Idempotency end-to-end (replay/timeout/concurrent/payload mismatch/unknown write reconciliation).
7. `APP-G07`: Action policy & reply binding Alya/Alana tidak dapat dilewati dari client.
8. `APP-G08`: Async job polling/timeout/cancellation tanpa write ganda; regression Telegram `11` baseline + gate `v0.2.5`/`v0.3.0` tetap lulus.

### Status gate `APP-G01`–`APP-G08` (sesudah `app-v0.1.5` + `gateway-v0.2.0` + Core `v0.3.7`, 8 Desember 2026)

**Semua PASS.** PASS hanya bila buktinya tertaut. Rincian per gate, uji HP owner (F1–F4, U1–U9), dan tugas supervisor (S1–S6): [app-v0.1.5-gate-checklist.md](app-v0.1.5-gate-checklist.md). Bukti App: test di [`apps/hyera_app/test/`](../../apps/hyera_app/test/) (mock, 416 lulus). Bukti gateway: [gateway-v0.2-progress.md](gateway-v0.2-progress.md). Bukti Core: [v0.3.6-design.md bagian B](../alana/v0.3.6-design.md#bagian-b--adapter-app-gateway-v020), [v0.3.7-design.md](../alana/v0.3.7-design.md).

| Gate | Status | Bukti |
| :--- | :---: | :--- |
| `APP-G01` HTTPS tanpa bypass TLS, tanpa credential | **PASS** | [Progres `app-v0.1.3` Fase 1/4](app-v0.1-progress.md#fase-1--manifest--jaringan--4-desember-2026) (cleartext ditolak, CA sistem saja); cek ulang `0.1.5` A1–A2 (konfigurasi jaringan tidak berubah, pindai source bersih); HP U1 (18 request, 0 gagal autentikasi). |
| `APP-G02` enrollment owner-only, token ditolak, logout/revoke | **PASS** | [gateway-v0.1-design.md §12](gateway-v0.1-design.md) (smoke 31/31); `test/pairing_flow_test.dart`; HP U2 (revoke CLI → pairing ulang → pesan pertama sukses). |
| `APP-G03` AuthZ, IDOR, transport gateway → n8n | **PASS** | Contract test App (body tanpa identitas, Bearer hanya ke origin gateway); gateway Fase 2 (IDOR → `404`, field identitas → `422`); Core B.2 (Header Auth + HMAC + timestamp, blok cloudflared `404` dari internet); S6 (timestamp kedaluwarsa ditolak tanpa eksekusi di n8n sungguhan, HMAC salah di pytest). |
| `APP-G04` schema, rate limit, ukuran body, correlation ID, error teredaksi | **PASS** | `test/contract/v1_models_contract_test.dart`, `test/http_repository_v1_test.dart`, `test/contract/api_v1_contract_test.dart`; gateway Fase 2 (§4.1, `413`, `429`, log tanpa teks/token). |
| `APP-G05` session key byte-for-byte, isolasi, tanpa catatan internal | **PASS** | Core B.2 (`session_key` identik byte); gateway Fase 2 (`conversation_id` lain → `404`); HP U3 + S1 (0 catatan internal di seluruh riwayat); HP U4 (memori App ↔ Telegram dua arah). |
| `APP-G06` idempotency end-to-end | **PASS** | Gateway pytest (replay, `409`, konkuren 5 thread, Postgres); `chat_controller_v1_test.dart` (ack hilang → key sama, `outcome_unknown` tanpa kirim ulang); S2 (0 pesan/tulis kembar di server); HP U6. U5 tidak teramati di server; PASS atas keputusan supervisor. |
| `APP-G07` action policy & reply binding | **PASS** | `http_repository_v1_test` (body persis lima field), `chat_controller_v1_test`; gateway (field tambahan → `422`, reply bukan milik user → `404`); Core B.3 + `v0.3.7` A (`F-ALANA-46`); HP U7 (Batal tanpa data, Ya tepat sekali). |
| `APP-G08` polling/timeout/cancel, regresi Telegram | **PASS** | `chat_controller_v1_test.dart`, `chat_screen_v1_test.dart`; gateway Fase 3 (timeout 180 dtk, cancel `queued` tidak sampai n8n, restart tanpa kirim ulang); HP U8 (Hentikan, 0 tulis); U9 diganti keputusan owner S3; S4 PASS, 11/11 baseline `v0.2.4` tercakup (jadwal dari log n8n: Check-in 12:00/17:00/20:00/22:30 (5–7 Des), akhir pekan (5–6 Des), Weekly Review (6 Des 22:00); uji Telegram owner R1 reply check-in (memori), R2 reschedule, R3 reopen, R4 akun "QRIS GoPay", R5 transaksi kemarin, R6 WoW, R7 hapus + "ya" (rute langsung); plain-text fallback: test formatter 49/49); 0 error produksi. |

---

## 4. Compatibility Matrix (Diisi Setiap Rilis App)

> **Dibekukan di `app-v0.2.2` (20 Desember 2026).** Matrix yang berlaku untuk semua rilis App ada di [status.md § Matrix kompatibilitas](../status.md#matrix-kompatibilitas). Isi di bawah dipertahankan sebagai catatan historis.

Template:

```yaml
app_version: "app-v0.1.0-alpha.1"
android_build_number: 1
core_version: "v0.3.0" # atau baseline teruji aktual
api_contract_version: "/api/v1"
capabilities:
  text_chat: false
  attachments: false
  push_notifications: false
test_evidence: "<link-laporan-uji>"
```

`app-v0.1.2` (3 Desember 2026, tag `app-v0.1.2`):

```yaml
app_version: "app-v0.1.2"
android_build_number: 3
core_version: "v0.3.0" # belum terhubung; client + mock saja
api_contract_version: "/api/v1" # draft client: docs/app/api-v1-contract-draft.md (belum ada di server)
capabilities:
  text_chat: false # chat di App hanya demo mock sintetis
  attachments: false
  push_notifications: false
test_evidence: "docs/app/app-v0.1-progress.md (flutter analyze 0 issue, flutter test 62/62, uji HP owner 3 Des 2026)"
```

`app-v0.1.3` (4 Desember 2026, tag `app-v0.1.3`):

```yaml
app_version: "app-v0.1.3"
android_build_number: 4
core_version: "v0.3.2" # tag Core terbaru; App belum memanggil Core
gateway_version: "gateway-v0.1.0"
api_contract_version: "/api/v1" # health, auth/enroll, me, auth/logout (gateway-v0.1-design.md §6)
capabilities:
  text_chat: false # dikirim gateway-v0.1.0; layar Chat menampilkan "Chat belum tersedia"
  attachments: false
  push_notifications: false
test_evidence: "docs/app/app-v0.1-progress.md (flutter analyze 0 issue, flutter test 146/146, smoke test gateway 31/31, uji HP owner 4 Des 2026)"
```

`app-v0.1.4` (7 Desember 2026, tag `app-v0.1.4`):

```yaml
app_version: "app-v0.1.4"
android_build_number: 5
core_version: "v0.3.6" # bagian B (pintu App di PA + Hyera App Intake) live
gateway_version: "gateway-v0.2.0"
api_contract_version: "/api/v1" # gateway-v0.2-design.md §4 + §4.7 (termasuk Revisi 1)
capabilities:
  text_chat: true # dari gateway-v0.2.0 (GATEWAY_CHAT_ENABLED=1)
  attachments: false
  push_notifications: false
test_evidence: "docs/app/app-v0.1-progress.md (flutter analyze 0 issue, flutter test 394/394 mock, uji HP owner ke server sungguhan 7 Des 2026); docs/app/gateway-v0.2-progress.md"
```

`app-v0.1.5` (8 Desember 2026, tag `app-v0.1.5`):

```yaml
app_version: "app-v0.1.5"
android_build_number: 6
core_version: "v0.3.7" # tag v0.3.7, 8 Des 2026
gateway_version: "gateway-v0.2.0"
api_contract_version: "/api/v1" # gateway-v0.2-design.md §4 + §4.7, tidak berubah
capabilities:
  text_chat: true
  attachments: false
  push_notifications: false
gates: "APP-G01..G08 PASS; ADR-APP-001..005 Accepted"
test_evidence: "docs/app/app-v0.1.5-gate-checklist.md; docs/app/app-v0.1-progress.md (flutter analyze 0 issue, flutter test 416/416 mock, uji HP owner 7-8 Des 2026)"
```

`app-v0.2.0` (9 Desember 2026, tag `app-v0.2.0`):

```yaml
app_version: "app-v0.2.0"
android_build_number: 7
core_version: "v0.3.8" # tag v0.3.8
gateway_version: "gateway-v0.2.0"
api_contract_version: "/api/v1" # gateway-v0.2-design.md §4 + §4.7, tidak berubah
capabilities:
  text_chat: true # + status per pesan, kirim ulang aman, salin/pilih teks, posisi baca
  attachments: false
  push_notifications: false
signing: "APK rilis ditandatangani keystore owner (F-APP-04), SHA-256 sertifikat fbcf02fa…22ea"
test_evidence: "docs/app/app-v0.2-progress.md (flutter analyze 0 issue, flutter test 483/483 mock, uji HP owner H1-H9 lulus 9 Des 2026)"
```

`app-v0.2.1` (12 Desember 2026, tag `app-v0.2.1`):

```yaml
app_version: "app-v0.2.1"
android_build_number: 8
core_version: "v0.3.9" # tag v0.3.9, konteks pesan yang dibalas
gateway_version: "gateway-v0.2.0"
api_contract_version: "/api/v1" # reply_to_message_id sudah ada sejak gateway-v0.2.0, kontrak tidak berubah
capabilities:
  text_chat: true # + balas pesan HYERA tertentu (D6), Kirim tanpa kutipan (F-APP-23)
  attachments: false
  push_notifications: false
signing: "APK rilis ditandatangani keystore owner, SHA-256 sertifikat fbcf02fa…22ea (sama dengan app-v0.2.0)"
test_evidence: "docs/app/app-v0.2-progress.md (flutter test 514 mock, uji HP owner H10-H16 9-12 Des 2026)"
```

`app-v0.2.2` (13 Desember 2026, tag `app-v0.2.2`):

```yaml
app_version: "app-v0.2.2"
android_build_number: 9
core_version: "v0.3.10" # PA bb419083 live saat uji H17-H22
gateway_version: "gateway-v0.2.0"
api_contract_version: "/api/v1" # tidak berubah
capabilities:
  text_chat: true # + chip sumber dokumen (D7), Tulis ulang tidak menimpa draf (VD-B22), ikon dan menu sesuai prototype
  attachments: false
  push_notifications: false
signing: "APK rilis ditandatangani keystore owner, SHA-256 sertifikat fbcf02fa…22ea (sama dengan app-v0.2.1)"
test_evidence: "docs/app/app-v0.2-progress.md (flutter test 602 mock, uji HP owner H17-H22 13 Des 2026)"
```

---

## 5. Daftar Keputusan Terbuka Owner (Untuk Dicicil Sambil `v0.3.0` Berjalan)

Daftar ini tidak menghalangi pekerjaan `v0.3.0` dan cukup diputuskan sebelum `app-v0.1.3` / `app-v0.1.4`.

> **4 Desember 2026:** jawaban usulan untuk no. 2–6 dirumuskan sebagai keputusan GW1–GW8 di [gateway-v0.1-design.md §11](gateway-v0.1-design.md#11-keputusan-owner), menunggu persetujuan owner. Brief App berikutnya: [agent-prompt-app-v0.1.3.md](agent-prompt-app-v0.1.3.md).


1. ~~**Perangkat Android Target:** model HP, versi Android/API level, serta kondisi OEM aktual untuk uji APK & batasan baterai/izin.~~ **Terjawab (3 Des 2026):** Tecno Camon 40 Pro, Android 16 (API 36); `minSdk` 26. Lihat ADR-APP-001.
2. ~~**Akses Jaringan Gateway:** akses privat via **LAN / VPN (mis. Tailscale/WireGuard)** lebih dulu, atau tunnel/reverse proxy HTTPS publik (`hyera.my.id/api/...`) yang terlindungi auth ketat?~~ **Terjawab (4 Des 2026):** Tailscale + Tailscale Serve HTTPS `*.ts.net` (GW1).
3. ~~**Implementasi Minimal Gateway (`services/gateway/`):** apakah menggunakan service ringan **FastAPI (Python)** terpisah di Docker Ubuntu (dengan memory limit ketat di server 8 GB RAM) atau kandidat lain?~~ **Terjawab (4 Des 2026):** FastAPI di container `hyera-gateway`, `mem_limit` 256 MB, `services/gateway/` (GW2).
4. ~~**Mekanisme Enrollment & Token:** one-time pairing token/QR dari CLI/n8n server → JWT short-lived + refresh token terotasi, atau opaque session token di PostgreSQL?~~ **Terjawab (4 Des 2026):** pairing **QR** sekali pakai (10 menit) dari CLI server + kode teks cadangan → token opaque di Postgres; idle 30 hari, maks 90 hari, maks 2 perangkat, tanpa refresh token (GW3).
5. ~~**Strategi Riwayat Awal `App v0.2`:** apakah thread personal Android langsung terhubung ke `=session:personal:<chatId>` Telegram melalui projection table `hyera_messages`, atau dipisah eksplisit pada alpha awal?~~ **Terjawab (4 Des 2026):** satu memori dengan Telegram (`=session:personal:<chatId>`), diterapkan di `gateway-v0.2.0` (GW4).
6. **Lokasi Source & Distribusi APK:** monorepo (`apps/hyera_app/` dan `services/gateway/` di repo ini) serta distribusi via sideload APK internal terverifikasi. *Sebagian terjawab (3 Des 2026):* monorepo `apps/hyera_app/` disetujui owner. **Terjawab penuh (4 Des 2026):** `services/gateway/` di monorepo (GW2); distribusi sideload APK ke HP owner, signed build saat `app-v0.1.5` (GW5).
