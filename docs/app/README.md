# 📱 HYERA App — Blueprint Awal `v0.1.x` (Flutter Foundation)

> **Parallel Development Track (`docs/app/README.md`)**  
> *Android-first, cross-platform by design, native capabilities when needed.*  
> *Acuan utama: [versioning.md §15](../versioning.md#15-hyera-app--parallel-development-track) & [§13.3](../versioning.md#133-prioritas-terdekat)*

| Atribut | Keterangan |
| :--- | :--- |
| Status | **`app-v0.1.4` selesai 7 Des 2026 (menunggu tag).** Chat ke Core terbuka lewat [`gateway-v0.2.0`](gateway-v0.2-design.md) (`text_chat: true`) dan Core `v0.3.6` ([desain](../alana/v0.3.6-design.md)): kirim pesan, polling job, riwayat dari server, kartu konfirmasi Ya/Batal, Hentikan. Teruji dengan mock (394 test) dan di HP owner ke server sungguhan. Progres dan bukti: [app-v0.1-progress.md](app-v0.1-progress.md). Brief: [agent-prompt-app-v0.1.4.md](agent-prompt-app-v0.1.4.md). Kontrak: [gateway-v0.2-design.md §4/§4.7](gateway-v0.2-design.md#47-pembekuan-kontrak-sisi-app-7-desember-2026). Proyek Flutter ada di [`apps/hyera_app/`](../../apps/hyera_app/). `ADR-APP-001` dan `ADR-APP-002` `Accepted`; ADR-APP-003 s.d. 005 masih `Proposed`. <br>Riwayat: `app-v0.1.3` (4 Des 2026, di-tag): pairing QR + token opaque ke `gateway-v0.1.0`, Settings/Logout. Redesign *Pure Sanctuary v1.0* (di-merge 7 Des 2026, tag `app-design-v1.0`, [progres](app-design-v1.0-progress.md), [paket desain](design/README.md)), dirilis bersama `app-v0.1.4`. |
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

ADR di bawah awalnya berstatus **`Proposed`** agar pemilik proyek memiliki waktu meninjau keputusan arsitektur secara bertahap tanpa menunda fokus teknis `v0.3.0`. `ADR-APP-001` disahkan owner pada 3 Desember 2026. Pengesahan ADR yang menyentuh kontrak intake, idempotency, dan konfirmasi (**khususnya `ADR-APP-004`**) sengaja **ditunda hingga `v0.3.0 Alana` selesai**.

| ADR | Topik | Status | Ketergantungan |
| :--- | :--- | :---: | :--- |
| [ADR-APP-001](ADR-APP-001-flutter-foundation.md) | Flutter-first, stack minimal 5 komponen, strategi tag `app-v`, kriteria native bridge | **`Accepted`** (3 Des 2026) | Terjawab: Tecno Camon 40 Pro / Android 16, `minSdk` 26, monorepo, `id.my.hyera.app` |
| [ADR-APP-002](ADR-APP-002-api-gateway-security.md) | Batas API `/api/v1`, kandidat gateway, HTTPS/LAN/VPN, enrollment & auth, threat model | **`Accepted`** (4 Des 2026) | Terjawab [gateway-v0.1-design.md §11](gateway-v0.1-design.md#11-keputusan-owner): Tailscale, FastAPI 256 MB, pairing QR sekali pakai + token opaque |
| [ADR-APP-003](ADR-APP-003-identity-session-mapping.md) | Unified `hyera_user_id`, mapping channel/device, canonical thread & session key `=` | `Proposed` | Mode riwayat terjawab (4 Des 2026): satu memori dengan Telegram (GW4). Pemetaan intake diterapkan di `gateway-v0.2.0`. |
| [ADR-APP-004](ADR-APP-004-async-jobs-idempotency-confirmation.md) | Kontrak async message/job, idempotency, action log, dan alur konfirmasi R1/R2 | `Proposed` *(Ditunda)* | **Menunggu `v0.3.0` di-tag** (generalisasi guard tulis & bentuk intake dokumen) |
| [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md) | Retensi data, redaksi log, kebijakan cache client, backup state baru & rollback | `Proposed` | Skema tabel baru & backup server |

---

## 3. Peta Sub-Rilis `App v0.1` & Gerbang Keamanan `APP-G01–G08`

Rincian target `app-v0.1.0` s.d. `app-v0.1.5` mengikuti [versioning.md §15.5](../versioning.md#155-detailed-app-roadmap-v01v05):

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

### Status gate `APP-G04`–`APP-G08` (sesudah `app-v0.1.4` + `gateway-v0.2.0` + Core `v0.3.6`, 7 Desember 2026)

PASS hanya bila buktinya tertaut. Bukti App: contract/unit/widget test di [`apps/hyera_app/test/`](../../apps/hyera_app/test/) (mock, 394 lulus) dan uji HP owner ([progres §Fase 5](app-v0.1-progress.md#hasil-uji-hp-owner-server-sungguhan-7-desember-2026)). Bukti gateway: [gateway-v0.2-progress.md](gateway-v0.2-progress.md) (pytest fake 270 / Postgres 16 lokal 313). Bukti Core: [v0.3.6-design.md bagian B](../alana/v0.3.6-design.md#bagian-b--adapter-app-gateway-v020).

| Gate | Status | Bukti | Yang belum terbukti |
| :--- | :---: | :--- | :--- |
| `APP-G04` schema, rate limit, ukuran body, correlation ID, error teredaksi | **PASS** | App: `test/contract/v1_models_contract_test.dart` (field hilang/tipe salah/status asing → error aman), `test/http_repository_v1_test.dart` (409/413/422/429 + `Retry-After`/503), `test/contract/api_v1_contract_test.dart` (correlation ID, HTML/stacktrace tidak bocor). Gateway Fase 2: validasi §4.1, 4001 karakter/body > 16 KB → 413, batas aktif 2 → 429, 10/menit dan 300/hari, log tanpa teks/token. | — |
| `APP-G05` session key byte-for-byte, isolasi thread, tanpa catatan internal | **sebagian** | Core B.2 smoke test: `session_key` giliran App identik byte dengan jalur Telegram, memori dimuat/disimpan. Gateway Fase 2: `conversation_id` lain → 404, IDOR job/cancel/riwayat/reply → 404, `confirmation_id` tidak ada di riwayat. App: body tidak pernah memuat `user_id`/`chat_id`/session key (`api_v1_contract_test`). | Belum ada bukti uji riwayat App di server sungguhan bahwa tidak ada `[Konteks balasan]`/catatan memori internal. Uji HP "App dan Telegram berdekatan, memori satu" tidak ada di hasil owner. |
| `APP-G06` idempotency end-to-end | **sebagian** | Gateway Fase 2: replay, 409 payload beda, dua key beda, konkuren 5 thread (juga Postgres). App: tap ganda, ack hilang → kirim ulang key sama tanpa pesan ganda, F-APP-15, `outcome_unknown` ditampilkan tanpa kirim ulang (`chat_controller_v1_test.dart`). HP owner: hapus → Ya → terhapus sekali. | Replay setelah ack hilang dan timeout dengan `outcome_unknown` belum dijalankan di server sungguhan (hanya mock dan pytest). |
| `APP-G07` action policy dan reply binding tidak bisa dilewati client | **PASS** | App tidak punya jalur mengirim `confirmation_id`; tombol Ya/Batal hanya `POST /messages` biasa (`http_repository_v1_test`: kunci body persis lima field; `chat_controller_v1_test`: kedaluwarsa diblokir di client, keputusan tetap di server). Gateway: field tambahan → 422, `reply_to_message_id` bukan pesan asisten milik user → 404. Core B.3: pengikatan `binding=reply` lewat `app_message_ref`, tool tulis menolak tanpa pratinjau. HP owner: Ya → terhapus sekali, Batal → data tetap. | Catatan: `F-ALANA-46` (terbuka) membuat satu "ya" tidak diteruskan model ke tool. Itu gagal-aman (tidak ada tulis tanpa persetujuan), bukan jalan pintas. |
| `APP-G08` polling/timeout/cancel tanpa tulis ganda; regresi Telegram | **sebagian** | App: polling mengikuti `retry_after_ms`, batas ±200 dtk (waktu virtual), cancel `queued`/`running`, app dibuka ulang di tengah job → jawaban dari riwayat tanpa kirim ulang (`chat_controller_v1_test.dart`, `chat_screen_v1_test.dart`). Gateway Fase 3: timeout 180 dtk, cancel `queued` tidak sampai n8n, job yang sudah diklaim tidak dikirim ulang, restart tanpa kirim ulang. Regresi Telegram: [v0.3.6 B.1](../alana/v0.3.6-design.md#b1-langkah-1--refaktor-turn-context-tanpa-perubahan-perilaku-dipublikasikan-7-des-2026) (4 kasus) dan [B.2](../alana/v0.3.6-design.md#b2-langkah-2--pintu-app-di-pa--hyera-app-intake-dipublikasikan-7-des-2026-1415-wib) (4 eksekusi) semua sukses. | Cancel dan timeout belum diuji di server sungguhan dari HP. Regresi Telegram B.1/B.2 adalah 8 giliran terarah, bukan baseline penuh 11 kasus + gate `v0.2.5`/`v0.3.0`. |

---

## 4. Compatibility Matrix (Diisi Setiap Rilis App)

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

`app-v0.1.4` (7 Desember 2026, menunggu tag `app-v0.1.4`):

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
