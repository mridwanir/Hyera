# HYERA API `/api/v1` — Kontrak yang Berlaku

| Atribut | Keterangan |
| :--- | :--- |
| Status | `BERJALAN` (dokumen hidup; berlaku untuk `gateway-v0.4.0`, `API_CONTRACT_VERSION = "v1"`) |
| Diperbarui | 20 Desember 2026, diturunkan dari kode `services/gateway/gateway/` pada `c491f28` |
| Pemilik | SUP (Gateway); DOC menjaga dokumen ini tetap sinkron dengan kode |
| Aturan | **Kode menang.** Bila dokumen ini, desain per versi, dan kode berbeda, yang berlaku adalah kode; selisihnya dicatat di §7 |

Dokumen ini merangkum kontrak yang berlaku sekarang. Alasan, alternatif, dan keputusan owner tetap di desain per versi: [gateway-v0.1](gateway-v0.1-design.md) (pairing, sesi), [gateway-v0.2](gateway-v0.2-design.md) (chat async), [gateway-v0.3](gateway-v0.3-design.md) (unggah, voice note), [gateway-v0.4](gateway-v0.4-design.md) (Finance baca-saja). Draf awal sisi client: [api-v1-contract-draft.md](api-v1-contract-draft.md) (historis).

## 1. Umum

- **Base path** `/api/v1`, diakses App lewat tailnet (alamat server tidak ditulis di repo).
- **Auth perangkat:** `Authorization: Bearer <token>`. Token opaque didapat dari pairing (`POST /auth/enroll`), disimpan gateway sebagai hash. Sesi habis setelah 30 hari tidak dipakai atau 90 hari sejak pairing, mana yang lebih dulu. Maks 2 perangkat aktif.
- **Header respons:** setiap respons membawa `Cache-Control: no-store` dan `X-Correlation-ID: corr-<16 hex>`. Respons Finance juga membawa `Pragma: no-cache`.
- **Badan respons sukses** selalu memuat `api_contract_version: "v1"`.
- **Badan error:**

  ```json
  { "code": "<kode>", "safe_message": "<teks aman untuk pengguna>", "correlation_id": "corr-…", "retryable": true }
  ```

  `safe_message` ditetapkan gateway (tidak pernah berisi data Core atau angka). `retryable` mengikuti §5.
- **Batas badan permintaan JSON:** 16 KB (`413 payload_too_large`). Unggah berkas punya batas sendiri (§6).

## 2. Endpoint publik

| Metode dan path | Auth | Ringkasan | Sejak |
| :--- | :---: | :--- | :--- |
| `GET /api/v1/health` | — | `{status: "ok"}` tanpa versi atau konfigurasi. Rate limit per IP | `gateway-v0.1.0` |
| `POST /api/v1/auth/enroll` | — | Tukar kode pairing sekali pakai (berlaku 10 menit) dengan token perangkat. Salah → `401 pairing_invalid`; batas perangkat → `409 device_limit` | `gateway-v0.1.0` |
| `GET /api/v1/me` | Bearer | `user.display_name`, `device` (id, nama, `enrolled_at`, `expires_at`), `capabilities` (§3), `limits` (`max_upload_bytes`, `max_images_per_message`) | `gateway-v0.1.0` |
| `POST /api/v1/auth/logout` | Bearer | Mencabut token perangkat ini | `gateway-v0.1.0` |
| `POST /api/v1/messages` → `202` | Bearer | Kirim pesan (`type`: `text`, `attachment`, `voice`) ke Core lewat job async. Wajib `client_message_id` sama dengan header `Idempotency-Key` (`[A-Za-z0-9_-]{8,64}`). Teks maks 4000 karakter; opsional `reply_to_message_id`, `attachments` (maks 5 gambar per pesan) | `gateway-v0.2.0`; lampiran `gateway-v0.3.0` |
| `GET /api/v1/jobs/{job_id}` | Bearer | Status job: aktif `queued`, `running`, `cancel_requested`; final `succeeded`, `awaiting_confirmation`, `partial`, `failed`, `cancelled`. `retry_after_ms` hanya saat aktif | `gateway-v0.2.0` |
| `POST /api/v1/jobs/{job_id}/cancel` | Bearer | Minta pembatalan | `gateway-v0.2.0` |
| `GET /api/v1/conversations/{conversation_id}/messages` | Bearer | Riwayat, terbaru dulu. Hanya `personal-default` (lainnya `404`). Query hanya `limit` (1–50, bawaan 30) dan `before` (kursor opak) | `gateway-v0.2.0` |
| `POST /api/v1/uploads` → `201` | Bearer | Titip satu berkas (badan biner). Header wajib `Idempotency-Key`, `X-Upload-Name`, `Content-Type`; opsional `X-Audio-Duration-Ms` (1–120000) untuk voice note. Isi diendus; klaim jenis yang tidak cocok → `415` | `gateway-v0.3.0` |
| `DELETE /api/v1/uploads/{upload_id}` | Bearer | Buang titipan yang belum dipakai. Sudah dipakai di pesan → `409 upload_attached` | `gateway-v0.3.0` |
| `GET /api/v1/finance/summary` | Bearer | Ringkasan periode (`period=this_month\|last_month`, bawaan `this_month`) | `gateway-v0.4.0` |
| `GET /api/v1/finance/transactions` | Bearer | Daftar transaksi, `limit` bawaan 30 maks 100, `cursor` opak (maks 512 karakter). Data berubah di antara halaman → `409 stale_cursor` | `gateway-v0.4.0` |
| `GET /api/v1/finance/transactions/{ref}` | Bearer | Satu transaksi. `ref` harus `[A-Za-z0-9_-]{1,64}`; selain itu `404` tanpa memanggil Core | `gateway-v0.4.0` |
| `GET /api/v1/finance/portfolio` | Bearer | Portofolio investasi | `gateway-v0.4.0` |

Endpoint Finance mengembalikan **amplop baca** (`schema_version`, `status` ok/partial/empty/error, `revision`, `freshness`, `payload`) dari workflow Core *Hyera App Read*; bentuk lengkapnya di [gateway-v0.4-design §3–§4](gateway-v0.4-design.md). Angka dikirim sebagai string desimal; App tidak menghitung. Header `Cache-Control: no-cache` dari App memaksa baca baru (melewati cache).

## 3. Capabilities di `GET /me`

| Kunci | `true` bila | Sejak |
| :--- | :--- | :--- |
| `text_chat` | `GATEWAY_CHAT_ENABLED=1` dan transport ke n8n terkonfigurasi | `gateway-v0.2.0` |
| `attachments` | `GATEWAY_UPLOADS_ENABLED=1` dan penyimpanan titipan siap | `gateway-v0.3.0` |
| `voice_notes` | sama dengan `attachments` | `gateway-v0.3.0` |
| `push_notifications` | selalu `false` (belum ada) | `gateway-v0.1.0` |
| `finance_read` | `GATEWAY_FINANCE_READ_ENABLED=1` dan klien baca terkonfigurasi | `gateway-v0.4.0` |

App menampilkan fitur hanya bila kuncinya `true`. Bila fitur mati, endpointnya menjawab `503` (`chat_unavailable`, `uploads_unavailable`, `feature_disabled`).

## 4. Endpoint internal (bukan untuk App)

Listener terpisah (bawaan port 8081, hanya di jaringan Docker internal), auth `Authorization: Bearer <token internal>`:

| Metode dan path | Ringkasan |
| :--- | :--- |
| `GET /internal/v1/uploads/{id}` | n8n mengunduh byte titipan yang sudah terpasang di pesan |
| `DELETE /internal/v1/uploads/{id}` | n8n menandai selesai; gateway menghapus berkasnya |

## 5. Kode error

| Kode | HTTP | `retryable` | Kapan |
| :--- | :---: | :---: | :--- |
| `unauthorized` | 401 | — | Token tidak ada, salah, dicabut, atau kedaluwarsa |
| `pairing_invalid` | 401 | — | Kode pairing salah, kedaluwarsa, atau sudah dipakai |
| `not_found` | 404 | — | Path, job, percakapan, titipan, atau transaksi Finance tidak ada |
| `device_limit` | 409 | — | Sudah 2 perangkat aktif |
| `idempotency_conflict` | 409 | — | Kunci idempotensi sama, isi berbeda (pesan atau unggah) |
| `upload_attached` | 409 | — | Titipan sudah dipakai di pesan lain |
| `stale_cursor` | 409 | — | Kursor Finance dari `revision` lama |
| `upload_expired` | 410 | — | Titipan yang dirujuk pesan sudah kedaluwarsa |
| `payload_too_large` | 413 | — | Badan JSON > 16 KB, teks > 4000 karakter, berkas > 20 MB |
| `unsupported_media_type` | 415 | — | Jenis berkas tidak didukung atau isi tidak cocok dengan klaim |
| `invalid_request` | 422 | — | Badan atau query tidak valid |
| `invalid_period` | 422 | — | `period` Finance di luar `this_month`/`last_month` |
| `rate_limited` | 429 | ya | Batas §6 terlampaui; selalu dengan `Retry-After` (detik) |
| `chat_unavailable` | 503 | — | Chat dimatikan atau transport n8n belum siap |
| `uploads_unavailable` | 503 | ya | Unggah dimatikan, atau penyimpanan titipan penuh |
| `feature_disabled` | 503 | — | Finance dimatikan (kill switch) |
| `read_unavailable` | 503 | ya | Core atau sheet gagal, amplop tidak valid, terlalu banyak baca bersamaan (`Retry-After: 1`), **atau n8n menolak kredensial gateway (401/403)**. Yang terakhir sengaja tidak diteruskan sebagai `401`, supaya App tidak logout; log mencatat outcome `upstream_auth` |
| `server_error` | 503 / 500 | ya | `503` bila database tidak tersedia; `500` untuk galat tak terduga |
| `read_timeout` | 504 | ya | Core tidak menjawab dalam 5 detik |

Kegagalan **di dalam job** chat tidak memakai tabel di atas, tetapi `error_code` pada job: `core_unavailable` (retryable), `job_timeout`, `core_error` (retryable), `cancelled`.

## 6. Batas

| Hal | Batas |
| :--- | :--- |
| Umum per perangkat (dan `health` per IP) | 120 permintaan/menit |
| Pairing | 10 percobaan per IP per 15 menit; 20 kegagalan global per jam → semua pairing dikunci 1 jam |
| `POST /messages` | 10/menit dan 300/hari per perangkat; maks 2 job aktif per user (lebih → `429`, `Retry-After: 5`) |
| `POST /uploads` | 20/menit dan 200/hari per perangkat; ≤ 20 MB per berkas; ≤ 10 titipan belum terpakai per perangkat; total titipan ≤ 500 MB |
| Job berlampiran | batas waktu bawaan 420 detik (bisa diatur 180–3600) |
| Finance | 30 baca/menit per perangkat; 4 baca bersamaan per gateway, 2 per perangkat; timeout Core 5 detik; cache memori 5 menit (hanya ok/partial/empty), maks 64 entri |
| Riwayat | `limit` 1–50 |

## 7. Selisih kode vs desain (per `c491f28`)

| # | Hal | Kode (berlaku) | Desain |
| :--- | :--- | :--- | :--- |
| S1 | `capabilities.finance_read` di `GET /me` | Ada sejak `gateway-v0.4.0` | Tidak disebut di [gateway-v0.4-design](gateway-v0.4-design.md) (tercatat di [progres](gateway-v0.4-progress.md) Fase 2) |
| S2 | 401/403 dari n8n saat baca | `503 read_unavailable`, outcome log `upstream_auth` | Tidak disebut di desain; keputusan di [progres](gateway-v0.4-progress.md) butir 5 |
| S3 | Finance dimatikan | `503 feature_disabled` | Kode `feature_disabled` tidak disebut di desain v0.4 §4 |
| S4 | Terlalu banyak baca bersamaan | `503 read_unavailable` + `Retry-After: 1` | Desain menyebut batas konkurensi, tanpa kode error |

Selisih ini dicatat, bukan diperbaiki: desain per versi adalah catatan keputusan saat itu.
