# ADR-APP-004 — Kontrak Async Job, Idempotensi & Konfirmasi Lintas Channel

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Proposed`** — pengesahan ditunda hingga Core `v0.3.0` di-tag |
| **Tanggal** | 1 Desember 2026 |
| **Acuan** | [versioning.md §15.4](../versioning.md#154-proposed-api-contract-v1-dan-security-gate), [alana.md §4](../alana/alana.md#4-pertahanan-deterministik-menyeluruh-pada-semua-write-tool-has_untrusted_doc) |

---

## Alasan Penundaan Pengesahan
Sesuai keputusan pemilik proyek (1 Desember 2026), pengesahan ADR ini **sengaja ditunda sampai Core `v0.3.0 Alana` di-tag**. Di `v0.3.0`, bentuk unified intake (dukungan dokumen + caption + `has_untrusted_doc`) serta mekanisme konfirmasi (generalisasi `hyera_pending_confirmations` dan `hyera_action_log` ke seluruh 6 write tools) sedang diperluas dan diuji. Membekukan kontrak job/idempotensi sebelum `v0.3.0` stabil akan memicu kerja ulang pada `app-v0.1.4` dan `app-v0.3.2`.

## Kerangka Awal yang Dicicil (Untuk Disempurnakan Pasca-`v0.3.0`)
1. **Model Async Request–Response (`202 Accepted`):**
   * Baseline latency `Hyera Personal Assistant` adalah `p50 19,1 s` / `p95 36,4 s` (`ALYA-025-08`). Oleh karena itu `POST /api/v1/messages` tidak menahan koneksi HTTP sinkron hingga LLM selesai, melainkan langsung mengembalikan `202 Accepted` dengan `{ request_id, message_id, job_id, status: "queued", status_url }` (target ack `p95 <= 2 s`).
   * Lifecycle target: `queued → running → awaiting_confirmation → running → succeeded | failed | partial | cancelled`.
2. **Idempotency Lintas Channel:**
   * Header `Idempotency-Key: <stable_client_event_id>` wajib pada setiap submit pesan; key sama dengan payload berbeda harus mengembalikan `409 Conflict`.
   * Adapter gateway akan meneruskan canonical `source_ref` (mis. `app:<user_id>:<message_id>`) ke core n8n yang sudah menggunakan `hyera_action_log` dan `hyera_pending_confirmations`.
3. **Konfirmasi & Reply Binding (`APP-G07`):**
   * `POST /api/v1/actions/{id}/confirm` dan `reply_to_message_id` global akan terikat ke `confirmation_id`, `payload_hash`, expiry, single-use, dan `action_type` hasil generalisasi `v0.3.0`.
   * Status sumber (`ok`, `partial`, `empty_source`, `error`) dipertahankan terpisah dari status job agar UI App tidak pernah menampilkan error sumber sebagai angka nol.

## Syarat Pengesahan (`Accepted`)
- [ ] Core `v0.3.0 Alana` selesai diuji dan di-tag (`hyera_document_logs`, `has_untrusted_doc`, seluruh 6 write tools ber-guard, dan skema final `hyera_pending_confirmations` stabil).
- [ ] Bentuk canonical `source_ref` lintas Telegram & App disepakati tanpa merusak `tg:<chat_id>:<message_id>`.
- [ ] Perilaku `POST /api/v1/jobs/{id}/cancel` dan rekonsiliasi `unknown_outcome` setelah write terdefinisi jelas.
