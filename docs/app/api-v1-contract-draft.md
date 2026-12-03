# HYERA API `/api/v1` — Draft Kontrak dari Sisi Client (`app-v0.1.2`)

| Atribut | Keterangan |
| :--- | :--- |
| Status | **DRAFT**: belum dibekukan dan **belum diimplementasikan di server** |
| Tanggal | 3 Desember 2026 |
| Acuan | [versioning.md §15.4](../versioning.md#154-proposed-api-contract-v1-dan-security-gate), [ADR-APP-002](ADR-APP-002-api-gateway-security.md), [ADR-APP-003](ADR-APP-003-identity-session-mapping.md), [ADR-APP-004](ADR-APP-004-async-jobs-idempotency-confirmation.md), [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md) |
| Implementasi client | `apps/hyera_app/lib/core/backend/models.dart`, `http_hyera_repository.dart`, `lib/core/api/` |
| Fixture | `apps/hyera_app/test/fixtures/*.json` (100% sintetis) |
| Contract test | `apps/hyera_app/test/contract/api_v1_contract_test.dart` |

Dokumen ini mencatat **setiap field yang benar-benar dibaca atau dikirim client** `app-v0.1.2`. Endpoint lain di §15.4 (`auth/*`, `conversations/{id}/messages`, `jobs/{id}/cancel`, `actions/{id}/confirm`, `jobs/{id}/events`) belum dipakai client dan tidak dibahas di sini. Pembekuan kontrak tetap menunggu ADR-APP-002 s.d. 004 `Accepted` (sebelum App v0.2).

---

## 1. Aturan umum

| Aturan | Perilaku client `app-v0.1.2` |
| :--- | :--- |
| Transport | HTTPS dengan validasi sertifikat penuh. Client tidak punya `badCertificateCallback`; sertifikat buruk menjadi `tls_error`. Base URL hanya dari `--dart-define=HYERA_API_BASE_URL` (default `http://localhost`, khusus mock). |
| Auth | **Belum dipakai.** Header `Authorization` tidak dikirim. Penyimpanan token (`TokenStore` di Flutter Secure Storage) sudah disiapkan tetapi kosong. |
| Format body | JSON object (`application/json`). Client membaca body sebagai teks lalu men-decode sendiri; body rusak, kosong, atau bukan object menjadi `invalid_response`. |
| Versi kontrak | **Usulan client:** setiap respons 2xx memuat field top-level `api_contract_version` (string). Client hanya menerima `"v1"`. Field hilang → `invalid_response`; versi lain → `unsupported_contract_version`. Lihat temuan F-APP-01. |
| Field tambahan | Diabaikan (forward-compatible). |
| Field wajib hilang / tipe salah | Seluruh respons ditolak sebagai `invalid_response`. Client tidak mengisi nilai default diam-diam (mis. menganggap hilang sebagai 0 atau kosong). |
| Identitas | Client **tidak pernah** mengirim `user_id`, `chat_id`, `effective_session_key`, channel, atau timestamp otoritatif. Server mengisinya dari identitas terverifikasi (ADR-APP-003). |

### Header request

| Header | Kapan | Nilai |
| :--- | :--- | :--- |
| `Accept` | Semua | `application/json` |
| `X-Correlation-ID` | Semua | `corr-<16 hex>`, baru untuk setiap request (`Random.secure`) |
| `Idempotency-Key` | `POST /api/v1/messages` (wajib) | Sama dengan `client_message_id`, stabil untuk pesan itu, termasuk saat dikirim ulang. Interceptor menolak submit tanpa key sebelum request keluar. |
| `Content-Type` | Request dengan body | `application/json` |

### Timeout client

`connect` 10 s, `send` 10 s, `receive` 15 s. Submit pesan tidak menunggu LLM (`202` + polling, ADR-APP-004).

---

## 2. Endpoint

### `GET /api/v1/health`

| Field respons | Tipe | Wajib | Dipakai untuk |
| :--- | :--- | :---: | :--- |
| `api_contract_version` | string | ✅ | Deteksi versi kontrak (ditampilkan di Home dan Settings) |
| `status` | string (non-kosong) | ✅ | Ditampilkan apa adanya (mis. `ok`) |

Tidak boleh memuat versi sensitif, nama workflow, atau konfigurasi (ADR-APP-002).

### `GET /api/v1/me`

| Field respons | Tipe | Wajib | Dipakai untuk |
| :--- | :--- | :---: | :--- |
| `api_contract_version` | string | ✅ | Deteksi versi |
| `user.display_name` | string | ✅ | Sapaan di Home |
| `capabilities.text_chat` | bool | ✅ | Dibaca; belum menggating UI di v0.1 |
| `capabilities.attachments` | bool | ✅ | Dibaca; belum menggating UI |
| `capabilities.push_notifications` | bool | ✅ | Dibaca; belum menggating UI |

### `POST /api/v1/messages` → `202 Accepted`

Body request (sesuai contoh sintetis di §15.4):

| Field | Tipe | Nilai dari client |
| :--- | :--- | :--- |
| `client_message_id` | string | `msg-<16 hex>`, sama dengan `Idempotency-Key` |
| `conversation_id` | string | `personal-default` (thread lain belum didukung) |
| `type` | string | `text` |
| `text` | string | Teks pengguna setelah di-trim; teks kosong tidak dikirim |
| `reply_to_message_id` | string \| null | Selalu `null` di v0.1 |

Respons:

| Field | Tipe | Wajib | Dipakai untuk |
| :--- | :--- | :---: | :--- |
| `api_contract_version` | string | ✅ | Deteksi versi |
| `request_id` | string | ✅ | Dibaca (diagnostik) |
| `message_id` | string | ✅ | Dibaca (ID server) |
| `job_id` | string | ✅ | Target polling |
| `status` | string | ✅ | Status awal (mis. `queued`) |
| `status_url` | string | ✅ | Dibaca. Client v0.1 memanggil `GET /api/v1/jobs/{job_id}`. |

Semantik idempotency yang diharapkan client (dan disimulasikan mock):

- Replay dengan key **dan** payload sama mengembalikan `request_id`/`message_id`/`job_id` yang sama, tanpa pesan ganda.
- Key sama tetapi payload berbeda menghasilkan `409` dengan error body (§3).
- Dua pesan identik dengan key berbeda tetap menjadi dua pesan.

### `GET /api/v1/jobs/{id}`

| Field respons | Tipe | Wajib | Dipakai untuk |
| :--- | :--- | :---: | :--- |
| `api_contract_version` | string | ✅ | Deteksi versi |
| `job_id` | string | ✅ | Identitas job |
| `status` | string | ✅ | Lifecycle (tabel di bawah) |
| `retry_after_ms` | int | — | Jeda polling berikutnya (dibatasi maks 5 s). Tanpa field ini, client memakai backoff 0,5 s → 5 s. |
| `result.assistant_message_id` | string | ✅ jika `result` ada | Dibaca |
| `result.text` | string | ✅ jika `result` ada | Balasan yang ditampilkan |
| `result.source_status` | string \| null | — | Ditampilkan apa adanya (`ok`/`partial`/`empty_source`/`error`); tidak dihitung client |
| `error.code` | string | ✅ jika `error` ada | Dibaca |
| `error.safe_message` | string | ✅ jika `error` ada | Ditampilkan ke pengguna |
| `error.retryable` | bool | ✅ jika `error` ada | Dibaca |
| `error.correlation_id` | string \| null | — | Ditampilkan sebagai "ID" untuk dilaporkan |

Pemetaan `status` di client (tanpa logika bisnis):

| `status` | Polling | Tampilan |
| :--- | :--- | :--- |
| `queued` | lanjut | "Antre" |
| `running`, `cancel_requested` | lanjut | "Diproses" |
| `succeeded` | berhenti | "Selesai" + `result.text`. Tanpa `result` → `invalid_response`. |
| `partial` | berhenti | "Selesai" + label "Sebagian (partial)" |
| `failed`, `cancelled` | berhenti | "Gagal" + `error.safe_message` |
| `awaiting_confirmation` | berhenti | Pesan "lanjutkan lewat Telegram" (UI konfirmasi belum ada) |
| nilai lain | berhenti | "Status pesan tidak dikenali aplikasi". Tidak crash, tidak ditebak. |

Polling maksimum 30 kali. Setelah itu client menampilkan "status belum diketahui; jangan kirim ulang". Error saat polling **tidak** memunculkan tombol kirim ulang karena pesan sudah diterima server.

---

## 3. Error

Body error yang diharapkan (flat, sesuai §15.4 dan ADR-APP-005):

```json
{
  "code": "idempotency_conflict",
  "safe_message": "ID pesan sudah dipakai untuk isi yang berbeda.",
  "correlation_id": "corr-demo-409",
  "retryable": false
}
```

| Kondisi | `code` client | `retryable` default | Catatan |
| :--- | :--- | :---: | :--- |
| 401 | `unauthorized` | tidak | |
| 403 | `forbidden` | tidak | |
| 404 | `not_found` | tidak | |
| 409 | `conflict` | tidak | |
| 413 | `payload_too_large` | tidak | |
| 400 / 422 | `invalid_request` | tidak | |
| 429 | `rate_limited` | ya | |
| 5xx | `server_error` | ya | |
| Timeout connect/send/receive | `timeout` | ya | |
| Tanpa koneksi | `network_unavailable` | ya | |
| Sertifikat TLS buruk | `tls_error` | tidak | Tidak pernah di-bypass |
| Body 2xx rusak, kosong, bukan object, field hilang, atau tipe salah | `invalid_response` | tidak | |
| `api_contract_version` tidak dikenal | `unsupported_contract_version` | tidak | |
| Submit tanpa `Idempotency-Key` | `client_error` | tidak | Ditolak sebelum request keluar |

Redaksi di client:

- `safe_message` dari server ditampilkan hanya bila berupa string 1–200 karakter tanpa baris baru. Selain itu client memakai pesan tetapnya sendiri.
- Body non-JSON (HTML, stacktrace, SQL) diabaikan seluruhnya.
- `ApiFailure` hanya menyimpan `code`, `safe_message`, `correlation_id`, `retryable`, dan status HTTP. Body, URL, header, dan token tidak pernah disimpan atau di-log, dan client tidak memasang interceptor logging.
- `retryable` dari server menimpa default bila bertipe bool.

---

## 4. Yang belum diputuskan (untuk ADR-APP-002/004)

- Mekanisme versi kontrak: field body `api_contract_version` (usulan client) atau header (F-APP-01).
- Bentuk `status_url` absolut vs relatif; client v0.1 tidak mengikutinya.
- Skema auth, refresh, dan revoke (`app-v0.1.3`).
- Batas ukuran `text` (server menegakkan `413`; client belum membatasi).
