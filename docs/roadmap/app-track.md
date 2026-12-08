# 👑 HYERA Roadmap — HYERA App — Parallel Development Track

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 15. HYERA App — Parallel Development Track

**Status:** PLANNED / NEXT untuk App v0.1, belum ada APK atau backend App yang tervalidasi. **Baseline:** Core v0.2.5 released. **Product direction:** Android-first, cross-platform by design, native capabilities when needed. Aplikasi merupakan interface HYERA, bukan runtime agent atau duplikasi business logic. Telegram tetap aktif selama dan setelah pengembangan.

### 15.1 Strategi sequencing dan component releases

| Core milestone | App track target (indikatif, bukan lockstep) | Integrasi yang dihasilkan |
| :--- | :--- | :--- |
| Alya v0.2.5 (RELEASED) | Mulai App v0.1 | Snapshot produksi, ADR identity, API dan security gate. |
| Alana v0.3 (NEXT) | App v0.1 foundation → v0.2 chat | Native chat dengan Core existing tidak menunggu OCR/RAG; attachment hanya sesudah Alana siap. |
| Astrid v0.4 | App v0.2 → v0.3 multimodal | Planner, voice, dokumen sesuai capability Core. |
| Aurel v0.5 | App v0.4 proactive | Delivery adapter, notification routing, operational evidence. |
| Amara v0.6 | App v0.5 command center | Finance/wealth dashboard sesuai data authoritative. |
| Athena v0.7 | App compatibility dengan optional Hermes | Engine-independent API; tidak menunggu Hermes untuk chat atau finance. |
| Beatrice v1.0 | App v1.0 production Android | Signed APK, migration, regression, supportability. |
| Bianca / Bella | App v1.x memory & approvals | Preference/memory controls dan authenticated approval UI. |
| Brenda v1.4 | Flutter web / Windows | Desktop responsive web, executable Windows opsional. |
| Belvina / Bridget | Context & prediction UI | Consent, freshness, forecast uncertainty. |
| Brielle / Blair | Home control & native/ambient PoC | HA adapter, BARDI, voice satellite, Kotlin bila diperlukan. |

Core dan App memiliki backlog serta tag independen; contoh `v0.3.0` dan `app-v0.1.0-alpha.1`. App v0.2 berarti keluarga fitur chat, bukan Core v0.2 Alya. Kompatibilitas diverifikasi dengan matrix `{app_version, android_build_number, core_version, api_contract_version, capabilities, test_evidence}`. Tidak ada klaim Core v0.2.5 sudah mempunyai API App. Jika ada perubahan Core untuk adapter, rilis pada patch/core berikut yang disepakati, jangan ubah tag v0.2.5 atau menyisipkan fitur ke Alya yang telah locked. Satu developer boleh mengerjakan dua track secara bergantian; 'parallel' adalah pemisahan lifecycle, bukan kewajiban bekerja serentak. Rilis App dapat dibangun di atas Core versi yang diuji, tidak harus menunggu pasangan indikatif dalam tabel.

### 15.2 Minimal stack, progressive adoption

| Fase | Komponen | Kebijakan |
| :--- | :--- | :--- |
| App v0.1–v0.2 | Flutter SDK/Dart, Riverpod, GoRouter, Dio, Flutter Secure Storage | Hanya lima komponen inti client (SDK + empat library); test bawaan Flutter. Tidak menambah ORM, database lokal, codegen atau arsitektur berlapis berlebihan tanpa kebutuhan. |
| Development | VS Code atau Antigravity pada Windows; Flutter SDK, Android SDK, JDK, Gradle, ADB | Android Studio opsional sebagai SDK manager, emulator, profiler/native debugging. Build/test pada laptop atau perangkat fisik, bukan server 8 GB. Jalankan `flutter doctor`, pin versi kompatibel dan commit `pubspec.lock`. |
| Backend | n8n existing + lightweight authenticated gateway | FastAPI kandidat, bukan syarat framework; kontrak OpenAPI dan boundary keamanan wajib, pilih implementasi minimal melalui ADR. Gunakan Postgres existing sesuai scope dan schema terpisah, tanpa direct DB dari client. |
| App v0.3 | Plugin audio record/playback, file picker, TTS jika dibutuhkan | Evaluasi permission, codec, maintenance, license, Android support. STT/TTS provider via backend; jangan simpan API key di APK. Streaming bila backend mendukung; progress bukan token streaming palsu. |
| App v0.4 | FCM dan plugin notification yang kompatibel | Bukan dependensi App v0.1–v0.2; push token registry, permission, payload minimal, fallback Telegram. |
| App v0.5+ | Chart library bila perlu, Drift/SQLite bila cache offline dibutuhkan | Drift bukan default. Awali dengan server pagination + in-memory state; cache persisten memerlukan data classification, logout purge dan retention. |
| Athena | Hermes (conditional) | Advanced runtime di backend, bukan SDK wajib App. |
| Brielle/Blair | Home Assistant dan optional native bridge | Control UI tetap Dart. Kotlin hanya untuk capability yang tak tercakup plugin dan lolos PoC. |
| Brenda | Flutter web, Windows desktop opsional | Uji platform support setiap plugin; secure storage dan auth web memiliki threat model berbeda, jangan menyalin mekanisme mobile mentah. |

Estimasi strategi pemilik: **90–95% pekerjaan Dart/Flutter**, **5–10% Kotlin bila diperlukan**. Ini arah desain, bukan hasil pengukuran LOC/effort atau jaminan seluruh plugin tersedia. Native configuration (AndroidManifest, Gradle, permissions, signing) tetap dapat diperlukan walau tidak menulis Kotlin custom. Mulai dengan widget standar/plugin; native extension baru ketika ada gap nyata. Native app Flutter Android adalah APK, bukan PWA wrapper. Web/desktop reuse business presentation dan API, tetapi layout/permissions disesuaikan.

### 15.3 Unified API, shared identity dan staging architecture

```mermaid
flowchart TD
    TG[Telegram adapter - verified webhook or existing trigger] --> N[Normalized intake]
    AN[Flutter Android] --> G[HTTPS gateway - auth and authorization]
    WEB[Web / Windows - future] --> G
    VO[Voice device - scoped identity future] --> G
    G --> N
    N --> I[Server-side identity and conversation resolver]
    I --> J[Durable message / job and dedup state]
    J --> P[Policy and reply binding]
    P --> C[Shared Personal Assistant Core - n8n]
    C --> W[Workspace and Finance existing tools]
    C --> H[Hermes - optional Athena]
    C --> HA[Home Assistant adapter - optional Brielle]
    HA --> DEV[Allowlisted devices]
    C --> V[Result verification]
    V --> J
    J --> O[Channel-specific delivery / outbox]
    O --> TGOUT[Telegram text / HTML fallback]
    O --> APP[App status / history / push]
    O --> VOOUT[Voice response - permission-aware]
    I <--> DB[(Postgres identity and chat state)]
    J <--> DB
```

**Staging first:** App v0.1 mock/synthetic gateway dapat dikerjakan tanpa mengubah production. Lakukan snapshot export, smoke test baseline, branch/staging dengan credential uji. Ekstraksi bertahap dari Personal Assistant existing: normalisasi input teks/transkripsi, auth mapping, reusable core sub-workflow, formatter/delivery khusus channel. Telegram trigger dan verified user/chat policy tetap berjalan. `chat_id` adalah identifier yang valid hanya dalam update Telegram yang diterima dari jalur terpercaya; bukan password dan tidak boleh digunakan sebagai bukti identitas native. Webhook Telegram harus diverifikasi sesuai metode deployment, allowlist sender/chat/thread; jangan menerima klaim Telegram ID dari request App sebagai bukti autentikasi. Tidak membuka n8n editor (tetap localhost sesuai Alya), webhook internal, Postgres, Google OAuth credential, model secret, Hermes atau HA token ke client. Private gateway-to-n8n transport dengan service auth dan scope; n8n memeriksa envelope terpercaya, bukan raw user headers. Gateway dapat berada di LAN/VPN dengan TLS yang sah; akses luar rumah melalui jalur aman, tanpa expose port editor. CORS bukan autentikasi.

**ADR wajib sebelum chat production (App v0.2):**

| ADR usulan | Keputusan yang harus ditetapkan |
| :--- | :--- |
| ADR-APP-001 | Flutter-first, minimal dependencies, platform target, repo/tag strategy, native bridge criteria. |
| ADR-APP-002 | API boundary, gateway implementation, HTTPS/network, authentication, provisioning/revoke, threat model. |
| ADR-APP-003 | Unified user identity, conversation/thread mapping dan migration/fallback session key `=`. |
| ADR-APP-004 | Async message/job contract, idempotency, action log, ordering, retries, cancellation. |
| ADR-APP-005 | Data retention, log redaction, cache, notification privacy; backup/restore dan staged rollback. |

**Identity mapping yang direkomendasikan (belum diimplementasikan):** `hyera_user_id` internal stabil → akun Telegram terpercaya dan Android device/session terdaftar → canonical `conversation_id` → legacy `effective_session_key`. Default single-owner: shared personal thread yang sama; thread baru memiliki ID terpisah, tidak otomatis merge. Gateway sendiri yang resolve `=session:personal:<chatId>` untuk thread legacy; client tidak mengirim key atau chatId otoritatif. Thread-specific key dipertahankan persis sesuai data aktual, tidak menebak format. Gunakan alias mapping yang tersimpan, bukan menghapus `=` atau bulk rename. Tabel `hyera_chat_histories` tetap dipakai melalui core; window 12 adalah konteks LLM, bukan API full history. Riwayat tampilan client dapat memerlukan projection pesan terpisah (pagination, status, timestamp, redaction); catatan internal memoryContext bukan user-visible chat. Tidak menggandakan penulisan memory; satu pemilik append, transaksi/locking untuk urutan percakapan dan reconcile. Bila shared history belum aman, gunakan session terpisah secara eksplisit di ADR dan label UI; jangan klaim sinkronisasi sampai lulus test.

**State proposal (cek inventory v0.2.5 sebelum membuat tabel; reuse state yang sudah ada):** `hyera_users`, `hyera_channel_accounts`, `hyera_devices`, `hyera_conversations`, `hyera_messages`, `hyera_jobs`, `hyera_notification_outbox`. Pertahankan action log, dedup dan reply binding Alya. Tabel baru hanya jika fungsi belum ada; gunakan foreign key, unique constraint, retention dan transactional updates. Ledger dan Tasks tetap sumber data authoritative. Backup baru mencakup identity mapping, message/reply references, pending action/job, idempotency dan outbox; hindari restore pending jobs yang otomatis mengulang side effect.

### 15.4 Proposed API contract v1 dan security gate

Seluruh route di bawah **usulan**, bukan endpoint existing. Kontrak OpenAPI/fixture dibekukan sebelum App v0.2; pilih polling minimal pada awal, SSE setelah backend mendukung. HTTPS + Bearer access token (JWT signed dengan validasi `iss`, `aud`, `exp`, signature dan algoritme allowlist, atau opaque token dengan lookup/revoke) melalui enrollment perangkat single-owner. Token dibuat oleh backend/auth provider yang dipilih, bukan string statis dalam APK. Short-lived access + refresh rotation/revoke bila menggunakan refresh; login/pairing one-time expiring credential yang diterbitkan secara out-of-band; rate limit dan audit. Secure Storage menyimpan credential native sesuai mekanisme platform; tidak menyimpan password/secret server. Logout/revoke membatalkan akses aktif sesuai design, tidak hanya menghapus token lokal. Web nanti memakai session aman (mis. HttpOnly Secure SameSite cookie dengan CSRF protection) atau strategi lain melalui ADR, bukan storage token mobile mentah.

| Endpoint | Tujuan | Scope / semantics |
| :--- | :--- | :--- |
| `GET /api/v1/health` | Liveness minimal | Tidak mengungkap workflow, credentials, version sensitif; readiness detail authenticated. |
| `POST /api/v1/auth/enroll` | Pair device single-owner | One-time credential, expiry, rate limit; tidak ada open signup. |
| `POST /api/v1/auth/refresh` / `POST /api/v1/auth/logout` | Rotate/revoke session | Bila refresh dipakai, replay detection; logout server-side. |
| `GET /api/v1/me` | Identity dan capabilities | Token authenticated, scope server-derived. |
| `GET /api/v1/conversations/{id}/messages?cursor=...` | History paginated | Owner/scope check; sanitized user-visible projection, tanpa internal memory prompt. |
| `POST /api/v1/messages` | Submit normalized request | Auth + idempotency key; `202 Accepted` jika queued; `409` bila key sama payload berbeda. |
| `GET /api/v1/jobs/{id}` | Poll status/result | Owner check; `Retry-After` atau backoff; status eksplisit. |
| `POST /api/v1/jobs/{id}/cancel` | Request cancellation | Best effort; cancel tidak membatalkan action yang telah committed. Rekonsiliasi sebelum retry. |
| `POST /api/v1/actions/{id}/confirm` | Konfirmasi policy jika diperlukan | Server-side target/payload hash, expiry, single use, identity binding; App v0.2 dapat memakai alur konfirmasi teks existing dahulu, endpoint khusus jika diperlukan. |
| `GET /api/v1/jobs/{id}/events` | SSE opsional (App v0.3+) | Auth, replay cursor/sequence, reconnect; tidak mengeksekusi ulang job. |

Contoh request sintetis (tanpa data pribadi):

```json
{
  "client_message_id": "msg-demo-001",
  "conversation_id": "personal-default",
  "type": "text",
  "text": "Tampilkan task hari ini",
  "reply_to_message_id": null
}
```

`Authorization: Bearer <access_token>` dan `Idempotency-Key: <stable_client_event_id>` pada request. Channel, user/device ID, timestamp server dan session key efektif diisi oleh adapter dari identity terverifikasi; tidak dapat di-override oleh body. Client time hanya metadata. `reply_to_message_id` adalah ID global yang dipetakan ke check-in/Telegram message ID, task references dan effective session key; validasi referensi dan expiry di server. Tombol atau jawaban singkat tidak mengubah action target berdasarkan dugaan.

```json
{
  "request_id": "req-demo-001",
  "message_id": "msg-server-001",
  "job_id": "job-demo-001",
  "status": "queued",
  "status_url": "/api/v1/jobs/job-demo-001"
}
```

Lifecycle usulan: `queued → running → awaiting_confirmation → running → succeeded | failed | partial | cancelled`; jalur `queued/running → cancel_requested` kemudian terminal status atau status committed yang sebenarnya. `succeeded` hanya bila hasil/tindakan terverifikasi. `partial` bukan gagal total; status sumber `ok/partial/empty_source/error` terpisah dari job status. `unknown_outcome` action internal jika provider timeout sesudah write, harus direkonsiliasi; UI tidak menyarankan retry buta. Error response `code`, `safe_message`, `correlation_id`, `retryable`; jangan expose node stacktrace/secrets. Final payload dapat memuat `assistant_message_id`, `text`, `parts`, `source_status`, `evidence_refs`, `pending_action_id`; `parts` opsional, plain text fallback selalu ada. Chart menggunakan API numerik tervalidasi bila tersedia (bukan parsing string WoW untuk menciptakan angka yang tidak ada). Versikan kontrak dan tambah field backward-compatible, jangan ubah makna `perubahan` WoW existing. 401 invalid/expired, 403 scope invalid, 404 unavailable/unknown resource tanpa enumeration, 409 conflict, 413 oversized, 422 invalid, 429 throttled, 5xx upstream/gateway failure. Test invalid schema dan request body limit.

**P0 gate — wajib PASS sebelum App v0.2 menghubungi real backend chat (mock UI boleh sebelumnya):**

- [ ] APP-G01: HTTPS certificate validation; cleartext/bypass TLS tidak tersedia pada build yang mengakses data real; credential tidak tertanam di APK/repo/log.
- [ ] APP-G02: Enrollment owner-only, invalid/expired/revoked token ditolak; device revoke/logout dan refresh replay (bila ada) terbukti.
- [ ] APP-G03: AuthZ pada setiap conversation/job/action endpoint; spoofed user/chat/session key, forged callback, IDOR ditolak; private upstream n8n juga terautentikasi.
- [ ] APP-G04: Versioned request/response, schema validation, rate limit, size limit, correlation ID dan sanitized errors lulus contract test.
- [ ] APP-G05: ADR identity/session disetujui; lookup key `=session:personal:<chatId>` secara byte-for-byte, thread isolation, history internal tidak bocor. Uji cross-channel synthetic; jika strategi separated disepakati, uji isolasi dan jangan klaim shared chat.
- [ ] APP-G06: Idempotency end-to-end pada replay/timeout/concurrent submissions; payload mismatch ditolak; dua transaksi identik yang sah berbeda ID tetap tercatat; unknown write direkonsiliasi.
- [ ] APP-G07: Action policy dan reply binding Alya tidak terlewati; expired/mismatched action dan ambiguous task ditolak atau meminta klarifikasi.
- [ ] APP-G08: Long job tidak menggantung request; poll/reconnect, timeout, cancellation, no duplicate write; Telegram baseline regression dan restore/rollback staging lulus.

Gate ditandatangani pemilik dengan fixture/result dan versi yang diuji. Tidak ada status PASS yang diasumsikan dari v0.2.5; semua gate App baru berstatus planned.

### 15.5 Detailed App roadmap v0.1–v0.5

#### App v0.1 — Flutter Foundation [NEXT]

| Release | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| app-v0.1.0 | Init Flutter project di Windows via VS Code/Antigravity; lint/test; minimal deps, Android debug build. | `flutter analyze` dan unit/widget smoke test lulus; APK berjalan di HP target, tanpa credential produksi. |
| app-v0.1.1 | Design system, responsive layout, navigation GoRouter, Riverpod state dan feature-first UI/data separation. | Home, Chat, Settings shell dapat dinavigasi; empty/loading/error states dan accessibility dasar diuji. |
| app-v0.1.2 | Repository + Dio client, mock server dan fixture; API/identity/job ADR draft, contract tests. | Fake response bisa diganti backend tanpa ubah UI; contract version terdeteksi, malformed response aman. |
| app-v0.1.3 | Auth/enrollment prototype HTTPS, Secure Storage, interceptor/token refresh bila dipilih, revoke/logout. | Auth gate G01–G03 lulus staging; tidak ada direct n8n secret, token tidak dicetak. |
| app-v0.1.4 | Unified intake/core adapter staging, identity resolver, reply mapping, job/state, rate limits dan read-only connectivity test. | G04–G07 lulus dengan fixture dan synthetic data; legacy `=` dipertahankan; tidak mengubah tag Alya. |
| app-v0.1.5 | Foundation & security gate, backup/rollback, signed internal test build opsional. | G01–G08 PASS, ADR accepted, Telegram tetap berfungsi; App v0.2 diizinkan. |

**Anti-scope:** Drift, FCM, custom Kotlin, wake word, HA, Hermes production, attachment, dashboard analytics baru. Tidak membuat gateway public tanpa auth. UI mock bukan klaim chat berhasil.

#### App v0.2 — Conversational Interface

| Release | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| app-v0.2.0 | Native text chat ke authenticated gateway; stable message ID, `202` job status, polling/backoff, error/timeout. | App mengirim pertanyaan read-only ke core dan memperoleh hasil benar; status source error bukan nol. |
| app-v0.2.1 | Conversation/history pagination, canonical message ordering, resend status, transient failure UI. | History tidak kehilangan pesan atau menampilkan memoryContext internal; reconnect tidak submit ulang. |
| app-v0.2.2 | Telegram–Android shared identity/thread, channel-independent response, authenticated pairing. | Pertanyaan di App dapat merujuk chat Telegram pada thread yang sama sesuai ADR; isolated thread tidak bocor. |
| app-v0.2.3 | Reuse Workspace/Finance write tools melalui policy; approval existing dan idempotency lintas channel. | Catat transaksi/create task sekali, reschedule/reopen tepat ID; konfirmasi dan F11/failure semantics tidak terlewati. |
| app-v0.2.4 | Reply binding proactive messages, global references, ambiguous/expired handling, duplicate/retry reconciliation. | Reply dari App ke check-in Telegram yang dipetakan memperbarui task yang benar; reply yang tidak valid ditolak/clarified. |
| app-v0.2.5 | Cross-channel release gate, performance audit, rollback. | Regression Telegram 11 baseline + gate Alya yang relevan + App matrix lulus; 0 P0/P1; APK internal usable untuk text chat. |

**Anti-scope:** semua fitur Core harus tetap berfungsi tanpa App; tidak mengimplementasikan ulang Finance atau Workspace di Dart. Tidak perlu native bridge untuk chat. Tidak menunggu Hermes atau long-term memory Bianca.

#### App v0.3 — Multimodal & Voice

| Release | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| app-v0.3.0 | Plugin recording, microphone permission, upload voice note ke STT existing melalui API. | Deny/revoke mic aman; ukuran/codec valid; transkripsi akurat sesuai fixture; duplicate upload tidak membuat aksi ganda. |
| app-v0.3.1 | TTS/voice playback via plugin atau backend; text fallback, audio controls. | Audio bisa dihentikan; kegagalan TTS tidak mengulang action; tidak ada audio sensitif diputar otomatis. |
| app-v0.3.2 | Attachment picker, validation/upload progress; PDF/XLSX/image hanya jika Alana capability tersedia. | File invalid/oversize ditolak; unsupported ditampilkan jujur; prompt injection dari file tidak mengeksekusi perintah. |
| app-v0.3.3 | Job events/SSE jika tersedia, reconnect cursor; cancel dan final result. | Partial progress tidak diklaim final; reconnect tidak submit ulang; streaming fallback polling. |
| app-v0.3.4 | Push-to-talk / optional real-time bidirectional voice PoC. | Interruptions, audio focus, battery, latency dan privacy diuji di HP; jika tidak layak tetap voice note + TTS. |

**Anti-scope:** always-on mic, system assistant, custom hotword, raw API keys di client. Real-time conversation tidak harus berarti full-duplex model streaming.

#### App v0.4 — Proactive Intelligence

| Release | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| app-v0.4.0 | FCM plugin dan device token register/refresh/revoke; push permission. | Notification saat foreground/background sesuai platform; deny permission tidak memblokir chat; token logout dihapus server-side. |
| app-v0.4.1 | Morning Briefing melalui delivery/outbox adapter. | Satu event logis, user dapat memilih Telegram/App/keduanya; tidak membuat dua scheduler; retry idempotent. |
| app-v0.4.2 | Check-in 12/17/20/22.30, actionable notification/deep link. | Jawaban menggunakan global message/task reference dan policy; stale notification aman. |
| app-v0.4.3 | Weekly Review Minggu 22.00, detail report dan data status. | Data dan periode sama dengan Telegram; baseline nol tetap teks; error sumber ditampilkan. |
| app-v0.4.4 | Quiet hours, primary channel, notification preference, acknowledgement dan fallback. | Dedupe per event/channel; tidak membocorkan finance/task detail pada lock screen; user dapat mute/revoke. |
| app-v0.4.5 | Widget Android standar via plugin jika cocok, notification reliability gate. | Read-only widget/stale data indicator; deep link protected; jika plugin tidak layak tunda widget lanjutan ke Blair. |

**Anti-scope:** push notification dianggap guaranteed delivery, penyimpanan access token dalam payload, scheduler client sebagai otoritas waktu; custom foreground service tanpa PoC.

#### App v0.5 — Personal Command Center

| Release | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| app-v0.5.0 | Home: daily insight, agenda, prioritas, source freshness. | Semua angka/status datang dari API authoritative; skeleton/error/partial states jelas. |
| app-v0.5.1 | Finance: cashflow, WoW, portfolio; budgeting/net worth hanya sesuai Amara readiness. | Total sama dengan deterministic Core; tidak menganggap nilai portofolio sebagai net worth tanpa data kewajiban. |
| app-v0.5.2 | Planner: Calendar/Tasks, quick actions terotorisasi. | Update via core, konflik/retry tidak duplicate, status task tidak diubah tanpa instruksi. |
| app-v0.5.3 | Knowledge/Brain Dump, search dan dokumen sesuai Alana readiness. | Source links dan permission-aware retrieval; private attachment tidak bocor ke cache/log. |
| app-v0.5.4 | Goals/projects dan review sesuai Astrid; progress dari sumber. | Metrik konsisten; no invented progress; empty/partial dibedakan. |
| app-v0.5.5 | Activity/job history, basic confirmation/status, settings; production readiness. | Action audit/revoke terlihat sesuai scope; approval UI penuh menunggu Bella; app compatibility matrix dan release evidence lengkap. |

**Anti-scope:** dashboard membaca Sheets/DB langsung, semua state lokal, Home Assistant sebelum Brielle, terminal access sebelum Bella/Brianna. Drift hanya bila offline/history cache memberi nilai terukur; offline mode awal read-only atau draft yang tidak otomatis dieksekusi ketika reconnect tanpa idempotency/policy.

### 15.6 App v1.0 dan ekspansi multi-interface

**App v1.0 — Beatrice production:** signed release APK/AAB sesuai distribusi yang dipilih (single-user sideload terkontrol atau store bila kelak dibutuhkan), keystore backup aman, build number monotonik, upgrade test dari alpha, rollback API compatibility, auth revoke dan privacy review, crash/error telemetry teredaksi, user acceptance. App v1.0 tidak menjanjikan Play Store listing atau iOS. Minimum useful production scope: native chat, history sesuai ADR, text/voice note & TTS, proactive inbox/notifications, core dashboard, policy/reply binding, Telegram fallback. Fitur di App v0.5 yang belum mempunyai data Core ditampilkan disabled dengan alasan, tidak memakai dummy value seolah live.

**Brenda:** web pada Windows menjadi interface desktop utama yang direncanakan; evaluasi Flutter web performance/accessibility, browser auth/cookie, responsive layout dan package conditional imports. Windows executable opsional melalui build toolchain Windows jika manfaat OS integration jelas. Web tidak membutuhkan instalasi Android app; Telegram tetap channel independen. **Brielle:** Home Control UI menggunakan Dio ke HYERA Gateway, bukan HA token di app, API capabilities per entity. **Blair:** ambient voice dengan scoped device identity dan reminder via speaker; system assistant optional. **Bianca/Bella:** memory management dan approval center baru setelah backend policy dan lifecycle masing-masing siap. One app codebase dengan feature flags dan platform-specific adapters, bukan empat core yang berbeda.

### 15.7 Android native capabilities — separate PoC, bukan janji fitur

| PoC | Uji pada HP target | Keputusan |
| :--- | :--- | :--- |
| NATIVE-01 default digital assistant | OS/API/OEM/build, user memilih HYERA sebagai assistant, invocation gesture/button, permission dan fallback | Go jika dapat dipanggil stabil; bila tidak, gunakan App shortcut/push-to-talk. |
| NATIVE-02 foreground microphone/service | App foreground/background, screen-off, notification, mic revoked, Doze, battery optimization, reboot | Go hanya bila sesuai OS policy; jangan bypass pembatasan. |
| NATIVE-03 hotword Android | Deteksi `Hey Hyera`, locked/unlocked, noise, false accept/reject, thermal, battery drain dan privacy indicator | Independent go/no-go; always-on wake word tidak wajib production. |
| NATIVE-04 lock-screen voice/action | Akses saat terkunci, redaction, biometric/unlock confirmation untuk sensitive actions | Lock-screen tidak boleh membuka data atau mengeksekusi aksi sensitif tanpa auth. |
| NATIVE-05 advanced widget/native bridge | Plugin gap, lifecycle, typed Pigeon/MethodChannel, no-op/error platform fallback | Implement Kotlin minimal bila test membuktikan kebutuhan. |
| NATIVE-06 home voice satellite | Wake word hardware (terpisah dari Android), room identity, mic mute, guest policy, STT/TTS, offline/error | Adopt hanya bila hardware dan privacy/reliability memenuhi gate Blair. |

Jalankan PoC pada branch terpisah dengan synthetic requests, bukan produksi; hasil menyebut model HP, OS/API/OEM, firmware, target SDK, permissions, test conditions dan keputusan. OEM seperti Xiaomi, Samsung, Oppo dapat memiliki pembatasan yang berbeda; merek HP aktual belum diberikan. Android membatasi start foreground service dari background dan akses mic while-in-use pada versi target tertentu; Kotlin tidak menghapus pembatasan. Pengguna dapat menolak permission, mencabut assistant role, mute mic dan memakai chat normal. Jika plugin memenuhi kebutuhan, tidak perlu custom Kotlin. `VoiceInteractionService` tidak otomatis menjamin custom hotword/lock screen berhasil. Pigeon dipilih bila perlu typed bridge; MethodChannel cukup untuk interface sederhana. Tidak ada Kotlin quota yang harus dihabiskan.

### 15.8 QA, infrastructure, release dan rollback

**Cross-channel matrix (baru, PLANNED):**

| ID | Scenario | Expected result |
| :--- | :--- | :--- |
| APP-Q01 | Unauthorized, expired/revoked token, forged identity dan direct webhook | Ditolak; tidak ada tool call, memory write atau data leakage. |
| APP-Q02 | Chat Telegram lalu lanjut di Android; thread yang sama | Key efektif termasuk `=` sama sesuai ADR, context benar, history tidak duplikat. |
| APP-Q03 | Thread berbeda / voice device restricted | Tidak tercampur; data privat tidak keluar. |
| APP-Q04 | App retry setelah disconnect/timeout; same payload & ID | Same job/action reference; satu write maksimum yang terverifikasi. |
| APP-Q05 | Same key different payload; simultaneous Android/Telegram action | Conflict atau serialized/reconciled, bukan duplicate. |
| APP-Q06 | Dua transaksi dengan nominal sama tapi permintaan berbeda | Kedua transaksi sah dicatat sesuai ID berbeda. |
| APP-Q07 | Check-in lama, task duplicate title, stale/foreign reply ID | ID tepat atau clarification; tidak auto-complete. |
| APP-Q08 | WoW zero baseline, missing data, Sheets unavailable | Teks baseline tetap kontrak; source error bukan nol. |
| APP-Q09 | Long job, app killed/reopened, cancel setelah write | Status recoverable; cancellation tidak mengklaim rollback side effect. |
| APP-Q10 | Telegram formatting failure vs App rendering | Fallback tetap; internal instructions/HTML berbahaya tidak dieksekusi. |
| APP-Q11 | Permission microphone/notification denied; device logout | Chat tetap tersedia; token/revoke bekerja; tidak ada background mic tersembunyi. |
| APP-Q12 | Push delivery retry, notification click expired | Dedup per channel; safe deep link; auth required. |
| APP-Q13 | Restart gateway/n8n, restore key/state/outbox | Session dan lookup tetap benar; pending job tidak replay buta. |
| APP-Q14 | Hermes/HA disabled/unavailable | Native chat dan Telegram core tetap berjalan; capability disabled atau degraded jelas. |
| APP-Q15 | App lama vs API version baru | Compatible response atau upgrade required tanpa data corruption. |
| APP-Q16 | Approval payload/target berubah atau replay | Approval ditolak atau diminta ulang; no side effect. |
| APP-Q17 | Mobile network switching, slow connection, duplicate event | Status jelas, backoff, ordered history, no duplicate write. |
| APP-Q18 | Home device offline, IR ambiguous, guest voice (Brielle/Blair) | Unknown/offline bukan sukses; scoped policy, manual fallback. |

Per release: unit (parsing, state, IDs, policy contract), widget (loading/empty/error/retry/permission), integration (mock/staging), real Android smoke, end-to-end backend dan Telegram regression. Catat version matrix, build/test evidence, crash rate, p50/p95 time-to-ack dan time-to-completion, latency voice, RAM/CPU, token/turn, false duplicate, unauthorized actions dan recovery. Baseline PA p50 19,1 s/p95 36,4 s; target ack cepat melalui async queue, bukan menjanjikan jawaban instan. Usulan target ack p95 ≤2 s di jaringan stabil diuji pada perangkat nyata; final response target ditetapkan sesudah pengukuran App v0.2. Rute deterministik ringan dapat dioptimalkan terpisah, jangan memotong security/verification untuk latency. No P0/P1 blocker sebelum production; P2/P3 tercatat. Token/iteration/prompt optimization adalah backlog pasca Alya, bukan alasan mengubah gate historis.

**Infrastruktur aktual yang dilaporkan:** Ubuntu pada Intel Core i7 generasi 8, RAM 8 GB DDR4, Android phone dan Windows laptop. Server saat ini cukup untuk pilot lightweight API bila headroom terbukti; bukan benchmark. Prioritaskan cloud inference; jalankan Flutter build dan emulator (atau physical phone ADB) di Windows. Catat baseline `free -h`, `docker stats`, CPU/load, disk, swap dan latency pada peak Check-in/Weekly Review; uji n8n + gateway dulu, bukan Hermes + HA + local LLM sekaligus. Gunakan resource limits, log rotation, bounded concurrency, health checks, snapshot, isolated staging. Jika OOM/swap thrash atau rutinitas terganggu, stop pilot; evaluasi upgrade 16 GB atau 32 GB hanya bila perangkat mendukung dan metrik membutuhkan. Tidak wajib membeli server sekarang. Hermes/HA workload ditambahkan per fase, local inference/Whisper memerlukan benchmark terpisah (Cassandra/Blair). BARDI: tidak ada hardware saat ini; beli satu smart bulb compatible terlebih dahulu setelah verifikasi SKU/protocol/HA support, lanjut plug, TV/IR dan voice satellite sesuai hasil. Hindari vendor lock-in. Tidak ada asumsi semua BARDI dapat dikontrol via satu integrasi.

**Rollback:** App API feature flag dapat dimatikan tanpa mematikan Telegram; token/revoke berlaku; staged adapter cutover dan restore prior workflow snapshot. Pertahankan legacy identity alias, action ledger dan idempotency state; rollback bukan menghapus bukti write. Backward compatibility diuji sebelum rollout; database migration additive/reversible, backup terenkripsi. SDK/library lockfile dan APK signing key disimpan aman; jangan commit credential atau real financial data. CI hanya build/test dengan fixture sintetis; Antigravity/AI coding tool tidak otomatis mendapat akses production atau secret, review diff sebelum apply/deploy. Jangan merombak seluruh stack atas nama konsistensi.

### 15.9 Reference dan keputusan yang masih terbuka

Referensi teknis upstream (ditinjau 30 November 2026): [Flutter app architecture guide](https://docs.flutter.dev/app-architecture/guide), [Flutter architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations), [Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels), [Android foreground-service restrictions](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start), [Android foreground service types](https://developer.android.com/develop/background-work/services/fgs/service-types). Riverpod, Dio, Secure Storage dan GoRouter merupakan pilihan pemilik/arsitektur; bukan klaim seluruh package direkomendasikan resmi Flutter atau telah diuji bersama. Pin versi pada implementasi, validasi SDK/plugin, Windows tooling dan HP aktual. Referensi Home Assistant untuk discovery: [installation](https://www.home-assistant.io/installation/), [Tuya integration](https://www.home-assistant.io/integrations/tuya/), [Assist](https://www.home-assistant.io/voice_control/) — cek support SKU dan versi saat pengujian.

Keputusan terbuka: model HP/Android target, auth provider/enrollment, akses LAN/VPN vs internet HTTPS, implementasi minimal gateway, canonical history projection, job worker/polling integration, App repository location dan APK distribution. Semua harus diselesaikan melalui ADR atau evidence yang relevan, bukan ditebak dalam roadmap. FCM, Drift, Hermes, Home Assistant dan custom Kotlin belum diinstal/diuji untuk App. Tidak ada modifikasi source code, README, alya.md atau workflow produksi dalam revisi roadmap ini.
