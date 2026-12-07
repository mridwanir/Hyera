# Progres `gateway-v0.2.0` (agen gateway)

> Brief: [agent-prompt-gateway-v0.2.0.md](agent-prompt-gateway-v0.2.0.md). Desain mengikat: [gateway-v0.2-design.md](gateway-v0.2-design.md).
> Cakupan sesi ini: `services/gateway/`, migrasi `gateway_v0.2_*`, dokumen ini dan runbook. Tidak menyentuh server, n8n, `apps/`, atau database live.
> Istilah uji: **fake** = FakeStore/n8n palsu; **PG lokal** = Postgres 16 di container sementara di laptop; **server** = belum ada.

## Fase 0 — Preflight (7 Desember 2026)

- Branch `feat/gateway-v0.2.0` (dinamai ulang dari `claude/gateway-v0-2-0-fase-1-06be09`), basis `main` `b5c57cb`, `git status` bersih.
- Baseline `pytest` di `services/gateway/`: **107 lulus, 3 dilewati** (Postgres opsional).
- Fixture bersama: 37 berkas `v1_*.json` di `feat/app-v0.1.4` (`apps/hyera_app/test/fixtures/`). Dipetakan dan disalin pada Fase 2.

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

## Temuan

| ID | Temuan | Dampak / keputusan |
| :--- | :--- | :--- |
| F-GW-01 | Klaim dispatch di Postgres awalnya tidak serial: dua klaim bersamaan sama-sama melihat "belum ada job `running`" (uji konkurensi menangkapnya). | Diperbaiki dengan `pg_advisory_xact_lock` di awal transaksi klaim. |
| F-GW-02 | Kolom `request_id` dan `correlation_id` ditambahkan ke `hyera_jobs`. Tidak ada di desain §8.1/brief §3.4, tetapi perlu: replay §4.7 harus mengembalikan `request_id` yang sama, `error.correlation_id` pada job, dan `correlation_id` di body dispatch §3.1. | Ditambahkan di migrasi; mohon supervisor mencatatnya di desain. |
| F-GW-03 | `purge()` (dipakai CLI `pair` dan sweeper) kini menyentuh tabel chat, jadi gateway v0.2.0 gagal di CLI/sweeper bila migrasi `gateway_v0.2_001` belum dijalankan. | Runbook: migrasi **sebelum** `docker compose up -d --build hyera-gateway`. |
| F-GW-04 | **Ambigu, perlu keputusan supervisor/owner:** batas `queued` 60 dtk (§3.3, GW14) dihitung dari `created_at`, sedangkan dispatcher memproses FIFO satu job per percakapan. Pesan kedua yang antre di belakang job pertama yang memakan > 60 dtk (p95 PA ±36 dtk, batas 180 dtk) gagal `core_unavailable` padahal n8n sehat. | Diimplementasikan persis sesuai brief (60 dtk dari `created_at`). Usul: hitung dari saat job menjadi giliran berikutnya, atau naikkan batas antre. Tidak diputuskan sendiri. |
| F-GW-05 | Batas aktif 2 menghitung `queued` + `running` (desain §4.1). Job `cancel_requested` tidak dihitung ke batas itu, tetapi dispatcher memperlakukannya sebagai masih menempati percakapan sampai sweeper menutupnya. | Mengikuti desain; dicatat agar tidak mengejutkan. |
