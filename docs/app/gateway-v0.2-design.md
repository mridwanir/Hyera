# 💬 Rancangan HYERA Gateway `gateway-v0.2.0` + App `app-v0.1.4` — Chat Nyata ke Core Alana

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 7 Des 2026 (tag `gateway-v0.2.0`) · **DISETUJUI owner 7 Desember 2026 (GW9–GW20, §16, atas usulan supervisor dengan perubahan GW16, GW19, GW20).** Fase 0 selesai. Belum ada kode, migrasi, atau perubahan workflow. Fase 1 (spike) dimulai sesudah tag Core `v0.3.5`. |
| Pasangan | `app-v0.1.4` (chat nyata di App) dan satu rilis Core kecil untuk adapter intake (usulan `v0.3.6`, GW17; `v0.3.5` sudah dipakai hotfix kategori & latensi 6 Des 2026) |
| Dasar | [gateway-v0.1-design.md §10](gateway-v0.1-design.md) (garis besar dan kontrak inti PA), [api-v1-contract-draft.md §2–§3](api-v1-contract-draft.md), [ADR-APP-003](ADR-APP-003-identity-session-mapping.md), [ADR-APP-004](ADR-APP-004-async-jobs-idempotency-confirmation.md), [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md), [alana/v0.3.4-design.md §7.1 dan §13](../alana/v0.3.4-design.md) |
| Keputusan owner yang sudah berlaku | GW1 Tailscale, GW2 FastAPI 256 MB, GW3 pairing QR + token opaque, **GW4 satu memori dengan Telegram (`=session:personal:<chatId>`)**, D7 Alana (agen App mulai setelah `v0.3.4` ditutup; sudah ditutup 5 Des 2026) |
| Gate | `APP-G03` (bagian transport gateway → n8n), `APP-G04`–`APP-G08` ([README App §3](README.md)) |
| Revisi | 6 Desember 2026 (sesi review Core, sesudah hotfix [`v0.3.5`](../alana/v0.3.5-design.md)): nomor Core adapter `v0.3.5` → `v0.3.6`, baseline PA diperbarui, dan §6.3 ditambahkan. Isi lain tetap dari draft sesi `gateway-v0-2-design` (`622a4bc`). |

---

## 1. Tujuan

`gateway-v0.1.0` hanya mengurus pintu masuk (pairing, token, `me`). Versi ini membuat pintu itu **berguna**: pesan teks dari App sampai ke asisten pribadi (PA) di n8n, dan jawabannya kembali ke App, dengan memori yang sama dengan Telegram.

1. `POST /api/v1/messages` menerima pesan teks dan langsung membalas `202` dengan `job_id` (tidak menunggu LLM; baseline PA sebelum hotfix `v0.3.5`: `p50 19,1 s` / `p95 36,4 s`, diukur ulang di Fase 1 karena hotfix memangkas ±3 dtk pemuatan memori per giliran).
2. `GET /api/v1/jobs/{id}` dipoll App sampai job selesai. Hasilnya `result.text`, atau `awaiting_confirmation` bila PA menahan aksi tulis.
3. **Idempotency:** kirim ulang pesan yang sama (timeout, app dibuka ulang, jaringan putus) tidak pernah membuat dua giliran PA dan tidak pernah menulis dua kali.
4. **Konfirmasi** aksi tulis (R1) dari App memakai `hyera_pending_confirmations` yang sama dengan Telegram. Tidak ada jalur yang melewati policy (`APP-G07`).
5. **Satu memori dengan Telegram:** giliran App memakai session key `=session:personal:<chatId>` byte-for-byte. Client tidak pernah mengirim atau mengetahui `chat_id`/session key.
6. `GET /api/v1/conversations/personal-default/messages` mengembalikan riwayat tampilan yang bersih, supaya App tidak kehilangan percakapan saat ditutup (App tidak punya database lokal, ADR-APP-005).
7. `app-v0.1.4` membuka layar Chat sungguhan di HP owner (`capabilities.text_chat: true`).

**Telegram tetap jalur utama dan fallback.** Mematikan chat App (`GATEWAY_CHAT_ENABLED=0`) mengembalikan semuanya ke Telegram tanpa menyentuh ledger, Tasks, atau `hyera_chat_histories`.

## 2. Scope dan anti-scope

| Masuk `gateway-v0.2.0` / `app-v0.1.4` | Tidak masuk (versi lain) |
| :--- | :--- |
| `POST /api/v1/messages`, `GET /api/v1/jobs/{id}`, `POST /api/v1/jobs/{id}/cancel`, `GET /api/v1/conversations/personal-default/messages` | Attachment, foto, dokumen, suara dari App (`app-v0.3.x`) |
| Tabel baru `hyera_conversations`, `hyera_messages`, `hyera_jobs` (+ rollback) | `hyera_channel_accounts`, `hyera_notification_outbox`, push/FCM, SSE (`/jobs/{id}/events`) |
| Dispatcher job di dalam proses gateway; transport gateway → n8n terautentikasi privat | Endpoint publik lewat `hyera.my.id`/cloudflared untuk gateway |
| Workflow baru `Hyera App Intake` + pintu masuk App di PA (rilis Core tersendiri) | Perubahan prompt PA, tool tulis, atau aturan policy Alana |
| Konfirmasi lewat balasan "ya"/"batal" berpengikat ke pesan konfirmasi | Endpoint konfirmasi terstruktur `POST /actions/{id}/confirm` (GW11 usulan: ditunda) |
| Chat teks di App: kirim, polling, riwayat, batal, konfirmasi, error aman | Drift/SQLite, cache offline, Kotlin custom, wake word, Markdown kaya, thread selain `personal-default` |
| Uji otomatis (pytest dengan n8n palsu) + smoke test lewat tailnet + regresi Telegram | Mencerminkan pesan Telegram ke riwayat App (GW13 usulan: ditunda) |

## 3. Arsitektur

```mermaid
flowchart LR
    HP[HP Android - app HYERA] -- HTTPS tailnet --> GW[hyera-gateway FastAPI 256 MB]
    GW -- insert job + pesan user --> PG[(Postgres)]
    GW -- POST webhook internal, Bearer + HMAC --> N8N[hyera-n8n via hyera-net]
    N8N -- klaim job, tulis hasil + pesan asisten --> PG
    N8N --> PA[Hyera Personal Assistant]
    PA -- =session:personal:chatId --> MEM[(hyera_chat_histories)]
    GW -- poll DB, sweeper timeout --> PG
    TG[Telegram] --> CF[cloudflared] --> N8N
```

Prinsip:

- **Gateway adalah satu-satunya pintu client.** n8n tidak pernah dijangkau dari HP. Gateway tidak pernah membaca `hyera_chat_histories` dan tidak tahu chat ID Telegram.
- **n8n yang menyusun identitas Core.** `TELEGRAM_CHAT_ID` (env n8n yang sudah ada) dipakai n8n untuk membentuk `=session:personal:<chatId>`. Gateway hanya mengirim `conversation_id: personal-default`. Ini menjaga aturan "client tidak pernah mengirim `user_id`/`chat_id`/session key" dan GW6 (hak minimum role `hyera_gateway`).
- **Hasil lewat database, bukan lewat koneksi HTTP yang menggantung.** Webhook n8n membalas segera ("diterima"); eksekusi PA berjalan di n8n; hasilnya ditulis n8n ke `hyera_jobs` dan `hyera_messages` dalam satu pernyataan SQL atomik. Gateway restart tidak menghilangkan hasil.
- **Satu giliran aktif per percakapan.** Dispatcher memproses job `personal-default` satu per satu (FIFO). Ini mengurangi risiko tulis paralel ke `hyera_chat_histories` (`F-ALANA-28`) dari sisi App.

### 3.1 Siklus satu pesan

1. App `POST /messages` (header `Idempotency-Key` = `client_message_id`). Gateway memvalidasi, lalu **satu transaksi**: sisipkan `hyera_messages` (role `user`) dan `hyera_jobs` (`queued`) dengan kunci unik idempotency. Balas `202`.
2. Dispatcher mengambil job `queued` tertua yang percakapannya tidak punya job `running`, mengubahnya menjadi `running`, lalu `POST` ke webhook `Hyera App Intake`.
3. `Hyera App Intake` memverifikasi Bearer + HMAC + usia timestamp, **mengklaim job** (`UPDATE hyera_jobs SET n8n_execution_id = $exec WHERE job_id = $id AND status = 'running' AND n8n_execution_id IS NULL`; 0 baris = duplikat, berhenti), lalu membalas `200` ke gateway.
4. Workflow menormalkan pesan ke bentuk intake PA (§6) dan memanggil PA lewat Execute Workflow. PA bekerja seperti giliran Telegram (memori, tool, guard, konfirmasi).
5. Node akhir menulis hasil: `UPDATE hyera_jobs ... WHERE job_id = $id AND status = 'running'` + `INSERT hyera_messages` (role `assistant`) dalam satu CTE. Bila baris job sudah tidak `running` (batal/timeout), pesan asisten tetap disisipkan (balasan ada di riwayat), status job tidak diubah.
6. App memoll `GET /jobs/{id}` dan menampilkan `result.text`.

## 4. Kontrak endpoint (mengikat setelah owner setuju; client dan gateway sama-sama merujuk bagian ini)

Aturan umum mengikuti [gateway-v0.1-design.md §6](gateway-v0.1-design.md): semua 2xx memuat `api_contract_version: "v1"`, error flat `{ code, safe_message, correlation_id, retryable }`, `Cache-Control: no-store`, `X-Correlation-ID` di-echo, OpenAPI mati, semua endpoint di bawah wajib Bearer, body JSON maks 16 KB.

### 4.1 `POST /api/v1/messages` → `202`

| Field request | Aturan |
| :--- | :--- |
| `client_message_id` | wajib; `msg-<16 hex>` (server menerima `[A-Za-z0-9_-]{8,64}`); **harus sama** dengan header `Idempotency-Key`, selain itu `422` |
| `conversation_id` | wajib; hanya `personal-default`. Lainnya → `404 not_found` (isolasi thread, `APP-G05`) |
| `type` | wajib; hanya `text` |
| `text` | wajib; setelah trim 1–4000 karakter, tanpa karakter kontrol selain `\n`/`\t`. Lebih panjang → `413 payload_too_large` |
| `reply_to_message_id` | `null` atau ID **pesan asisten server** (uuid) pada percakapan yang sama milik user; bila tidak ditemukan → `404 not_found` (IDOR ditolak sama seperti tidak ada) |

Field lain (terutama `user_id`, `chat_id`, `effective_session_key`, `channel`, `device_id`, `source_ref`) → `422 invalid_request`, bukan diabaikan diam-diam (sama dengan enroll v0.1).

Respons `202`:

```json
{
  "api_contract_version": "v1",
  "request_id": "req-…",
  "message_id": "<uuid pesan user>",
  "job_id": "<uuid>",
  "status": "queued",
  "status_url": "/api/v1/jobs/<uuid>"
}
```

`status_url` relatif (menutup salah satu hal terbuka di draft §4). Client tetap membangun URL dari `job_id`.

**Idempotency** (kunci unik `(device_id, idempotency_key)`):

| Kasus | Hasil |
| :--- | :--- |
| Key + payload sama (replay) | `202` dengan `request_id`/`message_id`/`job_id` yang sama; `status` = status saat ini. Tidak ada pesan atau job baru. |
| Key sama, payload beda (hash `sha256` dari `{conversation_id, type, text, reply_to_message_id}` kanonik) | `409 idempotency_conflict` |
| Dua permintaan bersamaan dengan key sama | Satu menang lewat `INSERT ... ON CONFLICT`; yang kalah membaca baris pemenang dan mengembalikan respons replay |
| Dua pesan identik, key beda | Dua pesan, dua job |
| Tanpa header | `422 invalid_request` |

Key disimpan selama job-nya (retensi §8.4); replay sesudah itu dianggap pesan baru (jendela cukup panjang dibanding batas client).

**Batas aktif:** maks **2** job `queued`/`running` per user (satu berjalan + satu antre). Lewat itu → `429 rate_limited` + `Retry-After`. Bila chat dimatikan (`GATEWAY_CHAT_ENABLED=0`) → `503 chat_unavailable` (`retryable: false`).

### 4.2 `GET /api/v1/jobs/{id}`

`id` harus uuid milik user pemanggil; selain itu `404 not_found` (tanpa membedakan "bukan milikmu").

| Field respons | Keterangan |
| :--- | :--- |
| `job_id`, `status` | lihat §7 |
| `retry_after_ms` | hanya saat status belum final; 800 → 2000 → 4000 (naik per poll, dibatasi 5000) |
| `result.assistant_message_id`, `result.text` | saat `succeeded`/`partial`/`awaiting_confirmation` |
| `result.source_status` | `ok`/`partial`/`empty_source`/`error` atau `null`. Di v0.2.0 diisi bila Core menyediakannya; bila tidak, `null` (tidak pernah dikarang) |
| `confirmation` | hanya saat `awaiting_confirmation`: `{ confirmation_id, summary, expires_at, action_type }` |
| `error` | `{ code, safe_message, retryable, correlation_id }` saat `failed`/`cancelled` |
| `outcome_unknown` | `true` bila job sempat berjalan lalu timeout/dibatalkan, sehingga aksi tulis mungkin sudah terjadi |

`summary` memakai teks pratinjau yang sudah ditampilkan PA (label item), bukan payload mentah.

### 4.3 `POST /api/v1/jobs/{id}/cancel`

| Status saat ini | Hasil |
| :--- | :--- |
| `queued` | `200`, status `cancelled`. Dispatcher tidak akan mengirimnya ke n8n. |
| `running` | `200`, status `cancel_requested`. Gateway berhenti menunggu; n8n **tidak bisa dihentikan di tengah**, jadi bila eksekusi sudah jalan, hasilnya diabaikan untuk job (status akhir `cancelled`, `outcome_unknown: true`), balasan asisten tetap tercatat di riwayat. Bila n8n belum mengklaim, klaim ditolak (`status <> 'running'`) dan tidak ada eksekusi. |
| Final (`succeeded`, `failed`, …) | `200`, status apa adanya (idempoten) |

Cancel hanya menghentikan **menunggu**; ia tidak membatalkan aksi tulis yang sudah berjalan. Kebijakan ini ditampilkan jujur di App (§10).

### 4.4 `GET /api/v1/conversations/personal-default/messages`

Query: `limit` (1–50, default 30), `before` (kursor opak dari respons sebelumnya). Urutan terbaru dulu.

Item: `{ message_id, role: "user"|"assistant", text, created_at, job_id, reply_to_message_id }`. Respons memuat `next_cursor` (atau `null`). Tidak pernah memuat `[Konteks balasan]`, `[Konfirmasi tertunda]`, atau teks internal memori (`APP-G05`): proyeksi `hyera_messages` hanya berisi teks bersih dari user dan jawaban akhir asisten.

### 4.5 `GET /api/v1/me` (perubahan)

`capabilities.text_chat` menjadi `true` bila `GATEWAY_CHAT_ENABLED=1` **dan** gateway sudah mengonfigurasi transport n8n. `attachments` dan `push_notifications` tetap `false`. App tidak boleh membuka input chat bila `text_chat` bukan `true`.

### 4.6 Error baru

| HTTP | `code` | `retryable` | Kapan |
| :---: | :--- | :---: | :--- |
| 409 | `idempotency_conflict` | tidak | Key sama, payload beda |
| 413 | `payload_too_large` | tidak | `text` > 4000 karakter atau body > 16 KB |
| 422 | `invalid_request` | tidak | Field identitas, header/body key tidak sama, tipe tidak didukung |
| 429 | `rate_limited` | ya | Batas kirim/aktif terlewati (`Retry-After`) |
| 503 | `chat_unavailable` | tidak | Chat dimatikan lewat flag |
| (di job) | `core_unavailable` | ya | n8n tidak menerima job (ditolak/tidak terjangkau) |
| (di job) | `job_timeout` | tidak | Melewati batas waktu (§7) |
| (di job) | `core_error` | ya | PA/n8n melaporkan kegagalan |
| (di job) | `cancelled` | tidak | Dibatalkan user |

`safe_message` untuk semua kode ditetapkan di gateway (bahasa Indonesia, tanpa detail internal). Kegagalan dari n8n **tidak pernah** meneruskan pesan mentah; n8n hanya mengirim `error_code` dari daftar tertutup, gateway memetakan ke `safe_message`.

### 4.7 Pembekuan kontrak sisi App (7 Desember 2026)

**Keputusan supervisor (owner menyerahkan keputusan teknis; dikonfirmasi lewat instruksi owner 7 Des 2026 "lanjutkan hingga agen App bisa bekerja menuju app-v0.1.4"):** §4.1–§4.6 + butir di bawah **dibekukan sebagai kontrak App `v1`** sekarang, sebelum spike Fase 1. Alasan: spike menguji bagian dalam server (pintu PA, HMAC, hak Postgres, memori paralel), bukan bentuk JSON yang dilihat App. Bila spike memaksa perubahan yang terlihat App, perubahan itu dicatat sebagai revisi bernomor di bagian ini dan agen App diberi tahu sebelum dipakai. Ini memajukan sebagian Fase 2 (§12) untuk sisi App saja; brief gateway tetap ditulis sesudah spike.

Penjelasan yang ikut dibekukan:

| Hal | Aturan |
| :--- | :--- |
| ID | `message_id`, `job_id`, `assistant_message_id` berupa string uuid dari server. App tidak mengurai isinya. |
| `202` replay | Respons replay sama persis dengan respons pertama kecuali `status` (status job saat ini). |
| `GET /jobs/{id}` | `retry_after_ms` hanya ada saat `queued`/`running`/`cancel_requested`. `result` hadir untuk `succeeded`/`partial`/`awaiting_confirmation`; `error` untuk `failed`/`cancelled`; `outcome_unknown` (boolean, default `false`) selalu ada. `confirmation` hanya untuk `awaiting_confirmation`: `{ summary, expires_at, action_type }` dan `confirmation_id` (informasi saja; App **tidak pernah** mengirimnya balik). |
| Status tak dikenal | Dipetakan ke `unknown`, polling berhenti, App menampilkan "Status belum diketahui, buka riwayat". |
| `POST /jobs/{id}/cancel` → `200` | `{ api_contract_version, job_id, status }`. |
| Riwayat §4.4 | Item asisten boleh memuat `confirmation: { summary, expires_at, action_type }` bila pesan itu pratinjau konfirmasi; `null` selain itu. App menampilkan tombol Ya/Batal hanya bila `expires_at` belum lewat; keputusan akhir tetap di Core (pesan "ya" ke konfirmasi kedaluwarsa dijawab PA dengan teks). Item user tidak pernah memuat `confirmation`. |
| Konfirmasi dari App | Tombol mengirim `POST /messages` biasa: `text` persis `"ya"` atau `"batal"`, `reply_to_message_id` = `message_id` pesan asisten pratinjau. Tidak ada field lain. |
| Teks jawaban | `result.text` dan `text` riwayat adalah teks bersih (GW20): tanpa HTML, tanpa penanda Markdown. App menampilkannya sebagai teks biasa yang bisa dipilih/disalin. |
| Satu pesan aktif | UI hanya mengizinkan satu pesan aktif (`queued`/`running`); server tetap membatasi 2 (`429`). |
| Polling | Ikuti `retry_after_ms` (dibatasi 5000 ms). Batas total ±200 dtk per job; lewat itu berhenti, tampilkan "Status belum diketahui, buka riwayat". Tidak ada kirim ulang otomatis setelah `202`. |
| Kirim ulang | Hanya bila `POST /messages` gagal **sebelum** `202` dan error `retryable`; memakai `client_message_id` yang sama. |
| Fixture bersama | JSON contoh untuk setiap respons dan error §4 disimpan di `apps/hyera_app/test/fixtures/` (nama `v1_*.json`); pytest gateway memakai salinan file yang sama. |

**Revisi 1 (7 Desember 2026, atas pertanyaan agen App Fase 1):**

| Hal | Aturan |
| :--- | :--- |
| Array riwayat §4.4 | Respons `GET /conversations/personal-default/messages` = `{ "api_contract_version": "v1", "items": [ … ], "next_cursor": "<opak>" \| null }`. Nama field array **`items`**, urutan terbaru dulu. Halaman kosong = `items: []`, `next_cursor: null`. |
| Kode error di client | Kode HTTP §4.6 (`idempotency_conflict`, `payload_too_large`, `rate_limited`, `chat_unavailable`) dikenali client dengan nama persis; kode dalam `job.error.code` (`core_unavailable`, `job_timeout`, `core_error`, `cancelled`) dipetakan ke pesan aman bawaan bila `safe_message` kosong. `retryable` selalu mengikuti nilai dari server bila ada; default client bila tidak ada: `chat_unavailable`, `idempotency_conflict`, `payload_too_large` = `false`, `rate_limited` = `true` (dengan `Retry-After`). |

## 5. Identitas dan pemetaan sesi (`GW4`, `APP-G03`, `APP-G05`)

| Aturan | Penegakan |
| :--- | :--- |
| Identitas hanya dari token → `user_id`/`device_id` | Sama dengan v0.1; field identitas di body `422` |
| `personal-default` → `=session:personal:<chatId>` **byte-for-byte** | Dibentuk **di n8n** dengan SQL/ekspresi yang sama dengan jalur Telegram (`'=session:personal:' || chat_id`), bukan disalin teks. Gateway tidak menyimpan chat ID. `hyera_conversations` hanya menyimpan penanda simbolik `legacy_binding = 'telegram-owner'`. |
| Awalan `=` tidak dinormalisasi, tidak ada rename massal | Berlaku ke seluruh pekerjaan ini (ADR-APP-003 §2) |
| `source_ref` Core untuk giliran App | `app:<message_id>` (uuid pesan user). Skema `tg:<chat_id>:<message_id>` tidak berubah. |
| Pengikat konfirmasi App | `app:<assistant_message_id>` pada kolom baru `hyera_pending_confirmations.app_message_ref` (§9), lalu `payload.bound_ref = app:<message_id>` pada giliran pembalas, sejajar `F-ALANA-23` |
| `user_text` untuk `search_drive`/`read_drive_file`/`save_drive_file` | Diisi dari `text` pesan App apa adanya (kontrak inti PA, gateway-v0.1 §10) |
| Pesan Telegram tidak muncul di riwayat App | Default GW13; memori LLM tetap satu |

Pemilik dicek di server pada setiap `job_id`/`reply_to_message_id`/`conversation_id` (pola IDOR yang ditetapkan di gateway-v0.1 §7).

## 6. Transport gateway → n8n dan bentuk intake

### 6.1 Jalur dan autentikasi (`APP-G03`)

| Lapis | Aturan |
| :--- | :--- |
| Jaringan | Gateway memanggil `http://hyera-n8n:5678/webhook/...` lewat `hyera-net`. Tidak keluar ke internet, tidak lewat Tailscale atau cloudflared. |
| Lapis 1: Header Auth | Webhook `Hyera App Intake` memakai kredensial **Header Auth** n8n (`Authorization: Bearer <GATEWAY_N8N_TOKEN>`); ditolak sebelum eksekusi bila salah. Token 32 byte acak, diisi owner. |
| Lapis 2: HMAC + timestamp | Header `X-Hyera-Timestamp` dan `X-Hyera-Signature: v1=<hmac_sha256(secret, timestamp + "." + body)>`. n8n menolak bila selisih waktu > 60 detik atau tanda tangan salah (perbandingan konstan-waktu), sehingga rekaman permintaan tidak bisa diputar ulang. Diimplementasikan dengan node Crypto n8n; ketersediaan di versi n8n yang dipakai dibuktikan di spike (§12 Fase 1). |
| Lapis 3: jalur tidak terekspos publik | n8n juga terjangkau publik lewat cloudflared (`hyera.my.id`, untuk Telegram). Path `/webhook/hyera-app-*` diblokir di ingress cloudflared (404) bila memungkinkan (GW16). Apa pun hasilnya, **uji wajib**: permintaan dari internet tanpa kredensial tidak menghasilkan eksekusi apa pun. |
| Rahasia | `GATEWAY_N8N_TOKEN`, `GATEWAY_N8N_HMAC_SECRET` (dan di sisi n8n kredensial/env pasangannya) hanya di `.env` server dan kredensial n8n. Tidak di repo, log, atau chat. Penambahan env ke service n8n di `docker-compose.yml` butuh restart n8n yang dijadwalkan owner. |
| Isi permintaan | `{ job_id, message_id, conversation_id: "personal-default", text, reply_to_ref, correlation_id }`. Tanpa chat ID, user ID, atau token perangkat. |
| Tanpa retry buta | Gateway mencoba ulang `POST` **satu kali** hanya bila tidak ada balasan "diterima" (timeout 5 d). Aman karena klaim job (§3.1 langkah 3) membuat eksekusi ganda mustahil. Gateway tidak pernah mengulang job yang sudah punya `n8n_execution_id`. |

### 6.2 Bentuk intake PA

Referensi jalur Telegram yang harus dipertahankan (kontrak inti PA `v0.3.4`; baseline PA sesudah hotfix `v0.3.5` = `98056d29`, rollback `bb48e789`):

- `user_text` untuk tool Drive diambil dari teks user giliran itu, bukan dari model.
- Pengikatan konfirmasi `F-ALANA-23` (`bound_ref`) dan "pindahkan yang tadi" lewat reply. App memakai `app:<…>` + `reply_to_ref`.
- `Archive To Drive` hanya mengarsip sumber `tg:`/`test:`; pesan App tidak diarsip.
- `Repair Memory` (fail-open) tetap berjalan setelah `Attach Reply Context`.
- Guard dokumen 10 menit dan `hyera_pending_confirmations` per chat: dokumen Telegram menahan tulis dari App dan sebaliknya (diterima, diuji).

Pendekatan teknis (GW9): `Hyera App Intake` (webhook, auth, klaim, penulis hasil) memanggil PA lewat **Execute Workflow**. PA mendapat pintu masuk tambahan `Execute Workflow Trigger` dan satu node normalisasi yang menghasilkan item berbentuk sama dengan keluaran `Filter`/`Unify Input` Telegram (`clean_text`, `has_untrusted_doc: false`, ID pesan, `source_ref = app:<id>`, `chat_id` dari env n8n). `Domain Router` dan `Postgres Chat Memory` yang kini merujuk trigger Telegram menurut nama harus bisa membaca kedua asal. Setelah agen, satu cabang `IF asal = app` menggantikan kirim Telegram dengan teks bersih (field `plain` dari logika `Format Telegram`, tanpa penanda Markdown dan tanpa HTML; GW20). **Jalur Telegram tidak berubah selain cabang itu.** Alternatif (mengekstrak inti PA menjadi sub-workflow yang dipanggil kedua trigger) memberi struktur lebih bersih tetapi menyentuh jalur Telegram lebih banyak; dipilih hanya bila spike menunjukkan pendekatan pertama tidak bisa menjaga jalur Telegram utuh.

### 6.3 Kondisi Core sesudah hotfix `v0.3.5` (berlaku untuk spike Fase 1)

- **Memori:** `hyera_chat_histories` kini dibatasi 200 baris terakhir per sesi; sisanya dipindah harian ke `hyera_chat_histories_archive` (Cleanup). Giliran App menambah baris pada sesi yang sama, jadi batas ini berlaku juga. Gateway tetap tidak membaca kedua tabel itu.
- **Latensi:** pemuatan memori turun dari 1,6–1,8 dtk (dua kali per giliran) karena tabel kecil. Baseline `p50`/`p95` untuk batas `running` 180 d (§7) diukur ulang di spike.
- **Kategori cashflow:** cluster Finance memuat daftar kategori resmi dari kamus. Giliran App yang mencatat transaksi mendapat perilaku yang sama tanpa perubahan di intake.
- **Prompt Supervisor:** `STATUS AKTIF` dan `Waktu sekarang` kini ada di akhir prompt. Normalisasi App (§6.2) wajib mengisi `domain_badge` dan `reply_context` seperti jalur Telegram, karena keduanya masih dirujuk di prompt.

## 7. Job: state, timeout, cancel

```text
queued ──► running ──► succeeded
   │          ├──────► awaiting_confirmation   (final untuk job; konfirmasi dijawab lewat pesan baru)
   │          ├──────► partial                 (hanya bila Core melaporkan source_status partial)
   │          ├──────► failed                  (core_error | core_unavailable | job_timeout)
   │          └──► cancel_requested ──► cancelled
   └─────────────────────► cancelled
```

Catatan terhadap [ADR-APP-004](ADR-APP-004-async-jobs-idempotency-confirmation.md): lifecycle di ADR mencantumkan `awaiting_confirmation → running`. Di sini job berakhir pada `awaiting_confirmation`; jawaban "ya/batal" adalah **pesan baru → job baru**, selaras dengan cara Alana mengikat konfirmasi ke giliran pembalas. ADR diperbarui saat disahkan.

| Batas | Nilai usulan (GW14) | Perilaku |
| :--- | :--- | :--- |
| `queued` terlalu lama | 60 d | `failed`, `core_unavailable`, `outcome_unknown: false` |
| Ack webhook n8n | 5 d (satu retry) | gagal dua kali tanpa `n8n_execution_id` → `failed`, `core_unavailable` |
| `running` terlalu lama | 180 d | `failed`, `job_timeout`, **`outcome_unknown: true`** bila n8n sempat mengklaim. Jawaban yang datang terlambat tetap disisipkan sebagai pesan asisten di riwayat, status job tidak berubah (App memuat riwayat untuk melihatnya). |
| Sweeper | tiap 15 d di gateway | Menerapkan batas di atas; tidak pernah mengirim ulang job |
| Gateway restart | Saat start: job `queued` dilanjutkan; job `running` dibiarkan (n8n tetap menulis hasil) lalu tunduk pada sweeper | Tidak ada replay otomatis job `running` (ADR-APP-005 §3, `APP-Q13`) |

`unknown_outcome` setelah timeout/cancel **tidak** direkonsiliasi otomatis; App menampilkan "Hasil tidak pasti, periksa Tasks/Keuangan atau tanya Hyera" dan **tidak** menawarkan kirim ulang otomatis.

## 8. Data

### 8.1 Migrasi `db/migrations/gateway_v0.2_001_conversations_jobs.sql` (+ rollback)

Additive; RLS aktif; `REVOKE ALL ... FROM anon, authenticated`; pola sama dengan `gateway_v0.1_001`. Skrip rollback terpisah.

| Tabel | Kolom inti | Catatan |
| :--- | :--- | :--- |
| `hyera_conversations` | `conversation_id text PK` (`personal-default`), `user_id FK`, `legacy_binding text` (`telegram-owner`), `created_at` | Satu baris, dibuat CLI `init-conversation` (atau `init-owner`) |
| `hyera_messages` | `message_id uuid PK`, `seq bigserial UNIQUE`, `conversation_id FK`, `user_id FK`, `role` (`user`/`assistant`), `text`, `job_id`, `reply_to_message_id`, `created_at` | Proyeksi bersih. `CHECK` panjang `text` ≤ 16000. Indeks `(conversation_id, seq DESC)` |
| `hyera_jobs` | `job_id uuid PK`, `user_id`, `device_id`, `conversation_id`, `message_id`, `idempotency_key`, `payload_hash bytea`, `status` (`CHECK` pada §7), `error_code`, `outcome_unknown bool`, `confirmation jsonb`, `source_status`, `n8n_execution_id`, `created_at`, `dispatched_at`, `finished_at`, `cancel_requested_at` | `UNIQUE (device_id, idempotency_key)`. Indeks parsial status aktif untuk dispatcher/sweeper. **Tambahan implementasi (F-GW-02, diterima supervisor 7 Des 2026):** `assistant_message_id` (brief gateway §3.4), `request_id` (replay §4.7 mengembalikan nilai yang sama) dan `correlation_id` (untuk `error.correlation_id` dan body dispatch §6.1) |

### 8.2 Hak akses

- `hyera_gateway`: `SELECT/INSERT/UPDATE` pada tiga tabel baru, `DELETE` pada `hyera_jobs`/`hyera_messages` untuk pembersihan. Tidak ada akses ke `hyera_chat_histories`, `hyera_pending_confirmations`, atau tabel Core lain.
- n8n memakai kredensial Postgres-nya yang sudah ada untuk `UPDATE hyera_jobs` dan `INSERT hyera_messages`. **Diverifikasi di spike** bahwa kredensial itu menulis ke tabel baru (RLS/grant) tanpa memperluas hak `hyera_gateway`.

### 8.3 Perubahan skema Core (rilis Core tersendiri, GW17)

`db/migrations/v0.3.6_001_app_intake.sql` (+ rollback), additive: kolom `hyera_pending_confirmations.app_message_ref text` (dan `CHECK`/indeks), serta pelonggaran pembacaan `Resolve Pending Confirmation` agar konfirmasi bersumber `app:` dikenali lewat `app_message_ref` (bukan `telegram_message_id`). Konfirmasi yang lahir di App tidak punya `telegram_message_id`, sehingga **tidak terlihat dari Telegram** (GW12).

### 8.4 Retensi (ADR-APP-005, GW15)

`hyera_messages` 90 hari, `hyera_jobs` 30 hari (pembersihan di sweeper, sekali per jam, memakai `purge` yang sudah ada). `hyera_gateway_audit` tetap 90 hari. Semua tabel ikut `pg_dump` `backup_db.sh` (skema `public`); setelah restore job `queued`/`running` lama **tidak** di-replay.

## 9. Konfirmasi (`APP-G07`)

1. Giliran App yang memicu tool tulis ber-guard membuat baris `hyera_pending_confirmations` (`source_ref = app:<message_id>`, `chat_id` dari env n8n). PA membalas pratinjau dan `Hyera App Intake` mengikat baris itu ke pesan asisten (`app_message_ref = app:<assistant_message_id>`), lalu mengisi `confirmation` di job. Status job: `awaiting_confirmation`.
2. App menampilkan pratinjau + tombol **Ya** dan **Batal**. Tombol hanya mengirim pesan biasa (`text: "ya"` / `"batal"`, `reply_to_message_id` = pesan asisten pratinjau) lewat `POST /messages`.
3. Gateway memverifikasi `reply_to_message_id` (milik user, pesan asisten) dan meneruskannya sebagai `reply_to_ref = app:<assistant_message_id>`. n8n mengikat konfirmasi lewat `app_message_ref` yang persis sama (atau satu-satunya konfirmasi `app:` yang masih aktif), menyetel `payload.bound_ref = app:<message_id>`, dan **tool konfirmasi/batal mengabaikan `confirmation_id` dari model** bila berbeda (perilaku `F-ALANA-23` yang sudah ada).
4. Yang menentukan eksekusi tetap `payload_hash`, kedaluwarsa, sekali pakai, dan guard dokumen di Core. Gateway tidak pernah menjalankan aksi, tidak punya endpoint "confirm" yang melewati PA, dan tidak mengirim `confirmation_id` dari client ke Core.
5. Konfirmasi kedaluwarsa atau sudah dipakai → PA menjawab dengan teks jelas (perilaku `F-ALANA-23`), App menampilkannya apa adanya.

## 10. Rencana `app-v0.1.4` (dirinci di brief setelah owner setuju)

- Layar Chat nyata di belakang `capabilities.text_chat`; bila `false`, tetap "Chat belum tersedia".
- Kirim: `client_message_id` dibuat sekali per pesan dan dipakai ulang saat kirim ulang; teks tidak dikirim bila kosong/>4000 karakter (pesan jelas); satu pesan aktif sekaligus di UI.
- Polling mengikuti `retry_after_ms` sampai status final, **batas total ±200 detik** (menggantikan batas 30 kali draft v0.1.2); setelah itu "Status belum diketahui, buka riwayat" tanpa tombol kirim ulang otomatis.
- Riwayat: muat 30 pesan terakhir saat layar dibuka, gulir ke atas memuat lebih banyak (`before`). Setelah app dibuka ulang di tengah job, balasan muncul dari riwayat. Tanpa cache lokal.
- Konfirmasi: pratinjau + tombol Ya/Batal (§9). Batal-job: tombol "Hentikan" dengan teks jujur tentang batas cancel (§4.3).
- `outcome_unknown` → pesan khusus (§7). Error memakai `safe_message` server; kode baru dipetakan; token/URL/isi pesan tidak di-log.
- Anti-scope: attachment, suara, Markdown kaya (jawaban ditampilkan sebagai teks), notifikasi, Drift, thread lain.
- Pengujian: contract test dan mock diperbarui dari §4; uji HP owner terhadap server sungguhan.

## 11. Rate limit, ukuran, observabilitas (`APP-G04`)

| Item | Nilai usulan |
| :--- | :--- |
| Body | maks 16 KB (tetap); `text` maks 4000 karakter; jawaban asisten disimpan maks 16000 karakter (dipotong dengan penanda) |
| `POST /messages` | 10/menit dan 300/hari per perangkat; maks 2 job aktif per user |
| `GET /jobs/{id}`, `GET /messages` | memakai batas umum 120/menit per perangkat |
| Rate limiter | tetap in-memory satu proses (cukup untuk satu proses/perangkat; reset saat restart diterima) |
| Log | JSON per baris: waktu, route, status, durasi, `correlation_id`, `device_id`, `job_id`. **Tanpa teks pesan, jawaban, token, header Authorization, atau chat ID.** |
| Audit | `hyera_gateway_audit` menambah event `message_submit`, `job_cancel`, `job_timeout` tanpa isi |
| Correlation ID | `X-Correlation-ID` client diteruskan ke n8n dan dicatat di eksekusi n8n untuk korelasi |

## 12. Rencana fase (dengan STOP)

| Fase | Isi | Siapa | Selesai bila |
| :---: | :--- | :--- | :--- |
| 0 ✅ | Persetujuan §16 (GW9–GW20) — **disetujui owner 7 Des 2026** | Owner | Owner menyetujui/mengubah keputusan; ADR-APP-003/004 disiapkan untuk `Accepted` |
| 1 ✅ (sebagian, §12.1) | **Spike** di workflow `TEMP` (tanpa menyentuh PA live): (a) PA dengan `Execute Workflow Trigger` + normalisasi, jalur Telegram utuh; (b) tulis memori paralel Telegram + App, `Repair Memory`; (c) node Crypto/HMAC + Header Auth, uji jalur publik; (d) kredensial Postgres n8n menulis tabel baru; (e) bentuk hasil konfirmasi dan `source_status`. **STOP**, laporkan hasil ke owner | Claude Code (n8n MCP, fixture sintetis) | Setiap pertanyaan spike terjawab dengan bukti; keputusan GW9 dikunci |
| 2 | Kontrak final + brief: `agent-prompt-gateway-v0.2.0.md`, `agent-prompt-app-v0.1.4.md`, fixture bersama; kontrak §4 dibekukan. **Sisi App dimajukan 7 Des 2026:** §4.7 dibekukan dan [agent-prompt-app-v0.1.4.md](agent-prompt-app-v0.1.4.md) ditulis sebelum spike; brief gateway tetap sesudah spike. | Claude Code | Brief disetujui owner; kedua agen bisa jalan paralel di worktree terpisah |
| 3 | Gateway: kode + migrasi + CLI + uji pytest (n8n palsu untuk kasus ack/timeout/duplikat; uji kontrak dari tabel §4). Tanpa menyentuh n8n live. **Didelegasikan ke sesi agen gateway terpisah (persetujuan owner 7 Des 2026)** dengan brief [agent-prompt-gateway-v0.2.0.md](agent-prompt-gateway-v0.2.0.md), yang juga menetapkan kontrak gateway ↔ n8n (§3 brief); sesi supervisor mengerjakan Fase 4 paralel. | Agen gateway (Claude Code) | pytest lulus; tidak ada secret di repo |
| 4 | Core `v0.3.6`: `Hyera App Intake`, pintu App di PA, `Resolve Pending Confirmation` varian App, migrasi Core; harness ekstraksi menguji ulang kontrak inti PA; publish berurutan dengan versi rollback tercatat. **STOP**, owner jalankan `push_workflows.sh` | Claude Code + owner | Harness PA lulus; Telegram `11` baseline + gate `v0.2.5`/`v0.3.x` tetap lulus |
| 5 | Migrasi `gateway_v0.2_001`, `.env` (3 variabel baru), compose (env n8n), restart terjadwal, `docker compose up -d --build hyera-gateway`, blok path publik. Runbook `gateway-v0.2-deploy.md`. **STOP** | Owner (perintah disiapkan Claude Code) | Container sehat, RAM < 256 MB |
| 6 | Smoke test lewat tailnet dengan data sintetis (§13), lalu regresi Telegram | Claude Code (owner membuat kode pairing) | Semua kasus sesuai |
| 7 | Uji HP owner dengan `app-v0.1.4` (kirim, balasan, konfirmasi Ya/Batal, tutup-buka app di tengah job, Tailscale mati, kirim bersamaan dengan Telegram) | Owner + agen App | Daftar uji lulus; `APP-G03`–`G08` PASS untuk lingkup ini |
| 8 | OK push → OK tag `v0.3.6`, `gateway-v0.2.0`, `app-v0.1.4` (tiga tag independen); CHANGELOG/README/matrix kompatibilitas | Owner | Tag |

Gateway (Fase 3) dan App (`app-v0.1.4`) berjalan paralel setelah Fase 2 karena keduanya memakai kontrak §4 dan server/mock palsu; uji gabungan menunggu Fase 5. Aturan git sesuai proyek: server push workflow; laptop hanya push dokumen/kode yang disetujui, `pull` dulu, staging eksplisit, OK owner tiap push.

### 12.1 Hasil spike Fase 1 (7 Desember 2026, sesi supervisor)

| Pertanyaan | Hasil | Bukti | Keputusan |
| :--- | :--- | :--- | :--- |
| **(c) HMAC di n8n** | Node `Crypto` v2 hanya punya mode enkripsi simetris/asimetris, **tanpa hash/HMAC**. Di Code node `require('crypto')` ditolak ("Module 'crypto' is disallowed") dan WebCrypto `crypto.subtle` tidak tersedia. | `search_nodes` (Crypto v2: `symmetric`/`asymmetric`); TEMP `wuSvFqKwu0JKcOH1` eks. `2101` (diarsip). | Owner menambah `NODE_FUNCTION_ALLOW_BUILTIN=crypto` ke env service n8n (restart terjadwal yang sudah direncanakan di Fase 5), lalu verifikasi HMAC memakai `crypto.createHmac` + `timingSafeEqual`. Cadangan bila owner menolak: HMAC-SHA256 JavaScript murni di Code node (pola sama dengan pembaca ZIP `v0.3.2`), diuji dengan vektor RFC 4231. |
| **(c) Jalur publik** | `POST https://hyera.my.id/webhook/hyera-app-not-registered-probe` dari internet → `404` dengan pesan router webhook n8n. Artinya **semua** path `/webhook/*` diteruskan cloudflared ke n8n. | `curl` dari laptop owner, 7 Des 2026 (path tak terdaftar, tidak ada eksekusi). | Lapis 3 GW16 **wajib**: owner menambah aturan ingress cloudflared yang mengembalikan 404 untuk `/webhook/hyera-app-*` sebelum webhook App dipublikasikan. Uji ulang dari internet menjadi bagian gate G03. |
| **(d) Hak Postgres n8n** | Kredensial `Postgres account` n8n: bukan superuser, tetapi `BYPASSRLS` dan `CREATEROLE`, punya `CREATE` di `public`, bisa `INSERT` ke tabel ber-RLS. Role `hyera_gateway` sudah ada. PostgreSQL 17.12. | TEMP eks. `2101`. | n8n bisa menulis `hyera_jobs`/`hyera_messages` tanpa grant tambahan dan tanpa memperluas hak `hyera_gateway`. Catatan risiko (di luar scope, dicatat untuk owner): kredensial n8n lebih luas dari yang dibutuhkan (`CREATEROLE`). |
| **(a) Pintu App di PA** | 17 node PA merujuk `$('Listen for incoming events')` (trigger Telegram) atau `$('Filter')` lewat nama, termasuk node di jalur agen: `Domain Router`, `Resolve Reply Context`, `Resolve Pending Confirmation`, kedua `Call 'Hyera Cluster …'`, tiga tool Drive, `Bind Confirmation Message`, `Send a chat action`. Giliran yang masuk lewat trigger lain akan gagal di ekspresi itu. | Analisis statis definisi PA `212f0f42`. | GW9 tetap dipakai, tetapi dalam **dua langkah**: (1) refaktor tanpa perubahan perilaku — semua rujukan itu dialihkan ke satu node `Turn Context` (dibentuk dari `Unify Input` untuk Telegram), diuji dengan harness regresi Telegram lalu dipublikasikan sendiri; (2) baru menambah `Execute Workflow Trigger` + normalisasi App yang menghasilkan `Turn Context` yang sama dan cabang `IF asal = app` sesudah agen. |
| **(b) Memori paralel** dan **(e) bentuk konfirmasi** | Belum dijalankan. (e) sudah ditetapkan oleh desain §8.3/§9 (`app_message_ref`, karena `Bind Confirmation Message` sekarang memakai ID pesan Telegram). (b) butuh giliran Telegram + App bersamaan, jadi diuji pada harness Fase 4 setelah pintu App ada. | — | Dipindah ke harness Fase 4; kriteria tetap sesuai gate G08. |

**Kontrak sisi App (§4.7) tidak berubah** oleh hasil spike ini.

## 13. Gate `APP-G04`–`APP-G08`

| Gate | Bukti yang diminta |
| :--- | :--- |
| **G03 (bagian transport)** | Webhook tanpa Bearer → 401/403 tanpa eksekusi; Bearer benar + HMAC salah/timestamp kedaluwarsa (>60 d) → ditolak; permintaan dari internet (via `hyera.my.id`) tanpa kredensial → tidak ada eksekusi; kredensial/rahasia tidak muncul di log gateway atau n8n; gateway tidak punya akses tabel Core selain tiga tabel baru |
| **G04** | Validasi skema: body rusak/tipe salah/field identitas → `422`; `text` 4001 karakter → `413`; body > 16 KB → `413`; terlalu cepat → `429` + `Retry-After`; correlation ID selalu ada; seluruh error tanpa stacktrace/SQL; `safe_message` ≤ 200 karakter satu baris |
| **G05** | Giliran App menulis ke `hyera_chat_histories` dengan `session_id` **identik byte** dengan baris giliran Telegram (dibuktikan lewat SQL `=` di server dan jumlah baris, tanpa menampilkan chat ID); tidak ada `[Konteks balasan]`/`[Konfirmasi tertunda]` di `hyera_messages` maupun respons API (uji dengan skenario konfirmasi nyata); `conversation_id` selain `personal-default` → `404`; user/chat/session key dari client → `422`; IDOR: `job_id`/`reply_to_message_id` milik pihak lain atau acak → `404` |
| **G06** | Replay key+payload sama → respons identik, satu pesan, satu eksekusi PA; key sama payload beda → `409`; dua permintaan konkuren key sama → satu eksekusi; replay setelah timeout klien; webhook n8n dipanggil dua kali untuk job yang sama (simulasi retry) → satu eksekusi dan satu baris `hyera_action_log`; timeout dengan `outcome_unknown` tidak pernah menghasilkan penulisan kedua |
| **G07** | Aksi tulis dari App selalu berhenti di `awaiting_confirmation`; tidak ada endpoint yang mengeksekusi tanpa PA; "ya" tanpa konfirmasi aktif tidak mengeksekusi; "ya" dengan `reply_to` ke pesan lain/kedaluwarsa tidak mengeksekusi; dua konfirmasi aktif → pengikatan sesuai reply (kasus CONF-01/02 Alana); `confirmation_id` karangan model/client diabaikan; dokumen Telegram aktif menahan tulis dari App; konfirmasi App tak terlihat dari Telegram (GW12) |
| **G08** | App ditutup lalu dibuka saat job jalan → balasan muncul di riwayat; gateway di-restart saat job `running` → hasil tetap tercatat, tanpa replay; n8n mati → job `failed core_unavailable` ≤ batas waktu; timeout 180 d → `job_timeout` + `outcome_unknown`, balasan terlambat muncul di riwayat; cancel `queued` tidak pernah sampai n8n; cancel `running` tidak membuat tulis ganda; kirim bersamaan Telegram + App tanpa sesi memori macet (`F-ALANA-28`); regresi Telegram `11` baseline + harness Alana `v0.3.4` (97/97 unit, skenario Drive/konfirmasi) lulus; rollback terbukti (flag mati → Telegram normal) |

Semua uji memakai data sintetis. Teks uji tidak menyebut chat ID, token, atau URL tailnet.

## 14. Risiko

| # | Risiko | Mitigasi |
| :---: | :--- | :--- |
| R1 | Menambah pintu masuk PA merusak jalur Telegram (57 node, banyak rujukan nama trigger) | Spike di `TEMP`; cabang App minimal; harness regresi wajib; versi rollback PA dicatat; Core dirilis sebagai versi tersendiri |
| R2 | Tulis paralel Telegram + App ke `hyera_chat_histories` membuat sesi macet (`F-ALANA-28`) | Serialisasi satu giliran per percakapan di sisi App; `Repair Memory` fail-open; spike (b); bila spike gagal, tambah kunci advisory di PA dan putuskan bersama owner |
| R3 | Webhook n8n terjangkau lewat cloudflared publik | Tiga lapis (§6.1), blok path di ingress, uji dari luar sebagai syarat gate |
| R4 | n8n/gateway restart di tengah job → job menggantung atau tulis ganda | Klaim atomik, tanpa replay, sweeper, `outcome_unknown` |
| R5 | Latensi PA melewati batas (Drive + banyak tool) | Batas 180 d dapat disetel; jawaban terlambat tetap masuk riwayat; ukur di Fase 6 |
| R6 | Kredensial Postgres n8n tidak bisa menulis ke tabel baru, atau terlalu luas | Spike (d); tidak memperluas hak `hyera_gateway` |
| R7 | Teks App berisi injeksi prompt | Sama dengan Telegram: policy deterministik Alana (`has_untrusted_doc`, guard tulis, konfirmasi R1); App tidak menambah izin |
| R8 | Kebocoran isi chat lewat log/audit | Aturan log §11; uji grep log pada smoke test |
| R9 | Perbedaan jam gateway/n8n merusak jendela HMAC 60 d | Keduanya di server yang sama; tetap diuji; jendela dapat dilonggarkan ke 120 d |
| R10 | Batas memori gateway 256 MB terlampaui oleh dispatcher/sweeper | Satu proses asyncio, tanpa antrean di memori (state di DB); `docker stats` pada Fase 5–6 |
| R11 | Konfirmasi App tak terlihat dari Telegram membingungkan | Default GW12 dinyatakan di UI App ("lanjutkan di App"); dapat diubah di versi lain dengan ADR |
| R12 | Output PA panjang/format HTML Telegram bocor ke App | Cabang App memakai keluaran agen mentah, tanpa `Format Telegram`; diuji dengan jawaban panjang dan tautan |

## 15. Batas yang tidak disentuh

- Workflow n8n, `workflows/`, PA, dan data produksi **tidak disentuh sampai Fase 1 disetujui** (dokumen ini saja yang dibuat sekarang).
- Tidak ada perubahan pada tag yang sudah ada (`v0.3.4`, `gateway-v0.1.0`, `app-v0.1.3`), prompt PA, tool tulis, kebijakan Alana, jadwal (check-in, weekly review, briefing), Telegram, `hyera_chat_histories`, atau `hyera_checkin_state`.
- Tidak ada alamat tailnet, token, kode pairing, password, rahasia HMAC, atau chat ID di repo atau dokumen; nilai-nilai itu diisi owner di `.env`/kredensial n8n.
- Tidak ada akses gateway ke `hyera_chat_histories` atau tabel Core.
- Tidak ada attachment, push, SSE, Drift, Kotlin custom, atau thread tambahan.

## 16. Keputusan owner (usulan default)

Lanjutan dari GW1–GW8 ([gateway-v0.1-design.md §11](gateway-v0.1-design.md)). **Disetujui owner 7 Desember 2026** atas usulan supervisor (sesi Claude Code workflow/Core). GW9–GW15, GW17, GW18 sesuai usulan awal; GW16, GW19, GW20 diubah (teks di bawah sudah versi final, alasan di kolom terakhir).

| # | Pertanyaan | Keputusan |
| :---: | :--- | :--- |
| GW9 | Cara PA menerima giliran App | **`Hyera App Intake` memanggil PA lewat Execute Workflow; PA mendapat `Execute Workflow Trigger` + normalisasi + satu cabang `IF asal = app` setelah agen.** Ekstraksi inti PA menjadi sub-workflow hanya bila spike menunjukkan cara ini tidak bisa menjaga Telegram utuh. |
| GW10 | Hasil job | **n8n menulis hasil langsung ke `hyera_jobs`/`hyera_messages`** (SQL atomik); webhook membalas "diterima" lebih dulu. Gateway tidak menahan koneksi ke n8n. |
| GW11 | Konfirmasi dari App | **Tombol Ya/Batal mengirim pesan "ya"/"batal" dengan `reply_to_message_id`**, memakai jalur pengikatan Alana yang ada. Endpoint terstruktur `POST /actions/{id}/confirm` ditunda ke versi berikutnya. |
| GW12 | Konfirmasi lintas channel | **Per channel:** konfirmasi yang lahir di App hanya dijawab di App; yang lahir di Telegram hanya di Telegram. Memori tetap satu. Jaga pratinjau selalu terlihat oleh yang menyetujui. |
| GW13 | Riwayat tampilan App | **Hanya pesan yang lewat App** (proyeksi `hyera_messages` bersih). Pesan Telegram tidak dicerminkan ke App (butuh perubahan jalur Telegram; dipertimbangkan setelah `app-v0.1.5`). |
| GW14 | Batas waktu job | **Antre 60 d, ack n8n 5 d (1 retry), jalankan 180 d**; setelah itu `failed` + `outcome_unknown`; balasan terlambat tetap masuk riwayat. Cancel berhenti menunggu, tidak membatalkan tulis yang sudah berjalan. |
| GW15 | Retensi + batas | **`hyera_messages` 90 hari, `hyera_jobs` 30 hari; `text` ≤ 4000 karakter; 10 pesan/menit dan 300/hari per perangkat; maks 2 job aktif.** |
| GW16 | Perlindungan webhook n8n | **Tiga lapis:** Header Auth + HMAC bertimestamp + blok path `/webhook/hyera-app-*` di ingress cloudflared. **Uji dari internet wajib lulus** (tanpa kredensial → tidak ada eksekusi) sebagai syarat gate. Bila blok path di cloudflared tidak bisa dibuat, dua lapis (Header Auth + HMAC) diterima dan risikonya dicatat di laporan Fase 5. *(diubah: blok path tidak lagi "bila bisa" tanpa konsekuensi)* |
| GW17 | Versi dan tag | **Tiga tag independen:** Core `v0.3.6` (adapter intake + migrasi Core, dirilis lebih dulu), `gateway-v0.2.0`, `app-v0.1.4`. Tidak menyisip ke tag lama (versioning §15.1). |
| GW18 | Kill switch | **`GATEWAY_CHAT_ENABLED` (env gateway)**; `0` → `text_chat: false` di `me` dan `503 chat_unavailable` di `messages`. Rollback = flag mati atau container dihentikan; Telegram tidak terpengaruh. |
| GW19 | Pelaksana | **Sesi supervisor (Claude Code workflow/Core)** mengerjakan spike, workflow Core (di `TEMP` lalu publish berurutan, konvensi Alana), dan gateway `services/gateway/`; **agen App** mengerjakan `app-v0.1.4` dengan brief **sesudah branch redesign Pure Sanctuary (`feat/app-pure-sanctuary`) di-merge**, supaya layar Chat tidak diubah dua kali; **owner** menjalankan langkah server (migrasi, `.env`, compose, restart n8n, `push_workflows.sh`, blok cloudflared) dan uji HP. Urutan: tag `v0.3.5` → Fase 1 spike. *(diubah: urutan terhadap redesign App ditetapkan)* |
| GW20 | Format jawaban | **Teks biasa yang sudah dibersihkan:** field `plain` dari formatter yang sama dengan Telegram (penanda Markdown seperti `**` dibuang, tanpa HTML Telegram, tanpa render Markdown di App v0.1.4). Tautan tampil sebagai teks. *(diubah: keluaran agen mentah penuh `**` dan akan tampil apa adanya di App)* |
