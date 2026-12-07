# Progres `gateway-v0.2.0` (agen gateway)

> Brief: [agent-prompt-gateway-v0.2.0.md](agent-prompt-gateway-v0.2.0.md). Desain mengikat: [gateway-v0.2-design.md](gateway-v0.2-design.md).
> Cakupan sesi ini: `services/gateway/`, migrasi `gateway_v0.2_*`, dokumen ini dan runbook. Tidak menyentuh server, n8n, `apps/`, atau database live.
> Istilah uji: **fake** = FakeStore/n8n palsu; **PG lokal** = Postgres 16 di container sementara di laptop; **server** = belum ada.

## Fase 0 — Preflight (7 Desember 2026)

- Branch `feat/gateway-v0.2.0` (dinamai ulang dari `claude/gateway-v0-2-0-fase-1-06be09`), basis `main` `b5c57cb`, `git status` bersih.
- Baseline `pytest` di `services/gateway/`: **107 lulus, 3 dilewati** (Postgres opsional).
- Fixture bersama: 36 berkas `v1_*.json` di `feat/app-v0.1.4` (`apps/hyera_app/test/fixtures/`). Dipetakan dan disalin pada Fase 2.

## Fase 1 — Migrasi + store (7 Desember 2026)

Hasil:

- `db/migrations/gateway_v0.2_001_conversations_jobs.sql` + `gateway_v0.2_001_rollback.sql`: tiga tabel, indeks, RLS aktif, `REVOKE ALL … FROM anon, authenticated`, grant minimum `hyera_gateway` (DELETE hanya `hyera_jobs`/`hyera_messages`), tanpa baris `hyera_conversations`.
- `services/gateway/gateway/db.py`: tipe `Job`, `NewMessage`, `SubmitResult`, dst., `Store` Protocol dan `PostgresStore` untuk submit idempoten, ambil job milik user, cancel, riwayat berkursor (`seq`), klaim dispatch, tandai gagal, sweeper, hitung aktif, dan `purge` (retensi 30/90 hari).
- CLI `python -m gateway init-conversation` (idempoten, `legacy_binding = 'telegram-owner'`, audit `init_conversation`, tanpa chat ID).
- `tests/fake_store.py` (FakeStore + helper `n8n_claim`/`n8n_write_result` yang meniru SQL brief §3.1–§3.2), `tests/test_store_chat.py` (tiap uji jalan di fake **dan** Postgres), `tests/test_postgres_migration_v02.py`, dua uji CLI.

Bukti (ringkas):

```text
fake            : pytest -q                      -> 140 passed, 39 skipped
PG lokal (16)   : GATEWAY_TEST_DB_URL=… pytest -q -> 179 passed
migrasi         : naik, naik lagi (idempoten), turun, turun lagi, naik   -> bersih (test_migration_up_down_up_is_clean)
hak akses       : hyera_gateway ditolak ke hyera_chat_histories / hyera_pending_confirmations,
                  tidak bisa DELETE hyera_conversations atau DROP; anon/authenticated ditolak ke ketiga tabel
konkurensi      : 8 thread key sama -> 1 created + 7 replay, 1 pesan, 1 job (fake dan PG lokal)
                  8 thread key beda, batas 2 -> tepat 2 created (fake dan PG lokal)
                  6 thread klaim dispatch -> tepat 1 klaim (fake dan PG lokal)
```

Test `v0.1.0` lama tidak dilemahkan. Satu perubahan fixture (bukan assertion): `test_postgres_store.py` kini ikut menjalankan migrasi v0.2 karena `purge()` menyentuh tabel baru (lihat F-GW-03).

## Fase 2 — Endpoint §4 (7 Desember 2026)

Hasil: `POST /api/v1/messages`, `GET /api/v1/jobs/{id}`, `POST /api/v1/jobs/{id}/cancel`, `GET /api/v1/conversations/personal-default/messages`, dan `GET /api/v1/me` (`text_chat` hanya `true` bila `GATEWAY_CHAT_ENABLED=1` dan URL + token + secret n8n terisi, token/secret ≥ 32 karakter). Log request memuat `job_id`; audit `message_submit` dan `job_cancel` tanpa isi (`job_timeout` oleh sweeper di Fase 3). Fixture: 36 berkas `v1_*.json` disalin byte-identik dari `feat/app-v0.1.4` ke `services/gateway/tests/fixtures/` (tanpa diedit).

Pemetaan fixture → uji (`tests/test_chat_api.py`): `message_accepted`/`message_replay_running` (202 dan replay), `job_queued`/`job_running`/`job_succeeded`/`job_succeeded_null_source`/`job_partial`/`job_awaiting_confirmation`/`job_failed_core_error`/`job_failed_core_unavailable`/`job_failed_job_timeout`/`job_cancelled`/`job_cancel_requested`/`job_cancelled_outcome_unknown` (GET job), `cancel_ok`/`cancel_cancelled`, `history_empty`/`page1`/`page2`, `error_409`/`413`/`422`/`429`/`503` (dibandingkan penuh kecuali `correlation_id`). Fixture `*_invalid_*` adalah kasus negatif sisi client dan tidak dipakai gateway. Respons dibandingkan dengan fixture pada kunci dan tipe; teks `safe_message` kode job juga disamakan dengan fixture.

Bukti (ringkas):

```text
fake          : pytest -q                       -> 218 passed, 39 skipped
PG lokal (16) : GATEWAY_TEST_DB_URL=… pytest -q -> 257 passed
```

Cakupan baris tabel desain (§4.1–§4.7): validasi §4.1 (identitas/header/type/trim/kontrol/4001 → 413/body > 16 KB → 413/conversation lain → 404/`reply_to` tidak sah → 404), idempotency (replay, 409, dua key beda, konkuren lewat HTTP 5 thread), batas aktif 2 → 429 + `Retry-After`, 10/menit dan 300/hari, `503 chat_unavailable` dan kill switch (jobs/cancel/riwayat tetap jalan), `retry_after_ms` 800 → 2000 → 4000 (tidak melewati 5000) hanya untuk state belum final, `confirmation_id` hanya di respons job (tidak di riwayat), kursor riwayat opak, IDOR (job/cancel/riwayat/reply) → 404 tanpa pembeda, log tanpa teks/token, audit tanpa isi. Kasus G04–G06 bagian gateway tercakup uji di atas; uji bersama n8n nyata ada di Fase 6 desain.

## Temuan

| ID | Temuan | Dampak / keputusan |
| :--- | :--- | :--- |
| F-GW-01 | Klaim dispatch di Postgres awalnya tidak serial: dua klaim bersamaan sama-sama melihat "belum ada job `running`" (uji konkurensi menangkapnya). | Diperbaiki dengan `pg_advisory_xact_lock` di awal transaksi klaim. |
| F-GW-02 | Kolom `request_id` dan `correlation_id` ditambahkan ke `hyera_jobs`. Tidak ada di desain §8.1/brief §3.4, tetapi perlu: replay §4.7 harus mengembalikan `request_id` yang sama, `error.correlation_id` pada job, dan `correlation_id` di body dispatch §3.1. | Ditambahkan di migrasi; mohon supervisor mencatatnya di desain. |
| F-GW-03 | `purge()` (dipakai CLI `pair` dan sweeper) kini menyentuh tabel chat, jadi gateway v0.2.0 gagal di CLI/sweeper bila migrasi `gateway_v0.2_001` belum dijalankan. | Runbook: migrasi **sebelum** `docker compose up -d --build hyera-gateway`. |
| F-GW-04 | **Ambigu, perlu keputusan supervisor/owner:** batas `queued` 60 dtk (§3.3, GW14) dihitung dari `created_at`, sedangkan dispatcher memproses FIFO satu job per percakapan. Pesan kedua yang antre di belakang job pertama yang memakan > 60 dtk (p95 PA ±36 dtk, batas 180 dtk) gagal `core_unavailable` padahal n8n sehat. | Diimplementasikan persis sesuai brief (60 dtk dari `created_at`). Usul: hitung dari saat job menjadi giliran berikutnya, atau naikkan batas antre. Tidak diputuskan sendiri. |
| F-GW-06 | `retry_after_ms` dihitung dari penghitung poll per job di memori (dibatasi 256 job). Restart gateway mengulang tangga dari 800 ms; dampak hanya pada jeda polling, bukan state. | Diterima. |
| F-GW-05 | Batas aktif 2 menghitung `queued` + `running` (desain §4.1). Job `cancel_requested` tidak dihitung ke batas itu, tetapi dispatcher memperlakukannya sebagai masih menempati percakapan sampai sweeper menutupnya. | Mengikuti desain; dicatat agar tidak mengejutkan. |
