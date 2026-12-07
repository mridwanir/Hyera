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

## Fase 3 — Dispatcher, klien n8n, sweeper (7 Desember 2026)

Hasil: `gateway/n8n.py` (Bearer + `X-Hyera-Timestamp` + `X-Hyera-Signature: v1=<HMAC-SHA256(secret, ts + "." + raw_body)>`, body diserialisasi sekali, tepat enam field, ack 200 `accepted:true` atau `duplicate`), `gateway/workers.py` (`Dispatcher` FIFO satu job berjalan per percakapan, maks dua `POST` per job, tanpa kirim ulang untuk job yang sudah punya `n8n_execution_id`/sudah tidak `running`; `Sweeper` tiap 15 dtk + purge tiap jam), start/stop di lifespan (sweeper selalu; dispatcher hanya bila chat aktif dan n8n terisi). `httpx==0.29.0` dipindah ke `requirements.txt` (satu-satunya perubahan dependensi).

Cakupan uji (`tests/test_workers.py`, n8n palsu = `httpx.MockTransport`, jam dan `sleep` disuntikkan): ack, ack `duplicate`, timeout → retry → ack (juga jaringan putus, 500, 401), dua kali gagal → `failed` `core_unavailable` `outcome_unknown=false` `finished_at` terisi dan tidak pernah lebih dari dua `POST`, job yang sudah diklaim n8n tidak dikirim ulang/gagal, cancel di tengah dispatch menghentikan retry, FIFO satu job per percakapan, signature dihitung ulang dari body yang diterima (plus teks UTF-8, secret salah, body diubah, timestamp diubah), hasil "n8n" → `succeeded`/`awaiting_confirmation`/`failed core_error` lewat `GET /jobs` (pesan mentah n8n tidak diteruskan), cancel `queued` tidak pernah sampai n8n, cancel `running` (belum/sudah diklaim), timeout 180 dtk dengan jam suntikan + audit `job_timeout` + jawaban terlambat masuk riwayat tanpa mengubah job, sweeper tidak menimpa hasil n8n, purge sekali per jam, restart dengan job `running` tidak dikirim ulang, loop tahan error store (log hanya jenis error), log tanpa token/secret/URL/teks, lifespan (chat aktif vs mati).

Bukti (ringkas):

```text
fake          : pytest -q                       -> 267 passed, 40 skipped (waktu ±5 dtk; tidak ada sleep nyata > 1 dtk: terpanjang 0,9 dtk)
PG lokal (16) : GATEWAY_TEST_DB_URL=… pytest -q -> 307 passed (±26 dtk, termasuk migrasi naik-turun tiap fixture)
PG lokal e2e  : tests/test_postgres_e2e.py       -> app + dispatcher + sweeper di atas Postgres sungguhan, "n8n" menulis hasil dengan SQL §3.2: lulus (diulang 6 kali, stabil setelah urutan klaim di handler diperbaiki)
```

Uji container lokal (bukan server sungguhan): image dibangun dari `services/gateway/Dockerfile`, dijalankan dengan `--memory 256m --cpus 0.5 --read-only` terhadap Postgres 16 lokal (role `hyera_gateway`, migrasi v0.1 + v0.2) dan n8n palsu di host yang memverifikasi Bearer + HMAC + usia timestamp lalu menulis hasil lewat SQL. Hasil: `me.capabilities.text_chat` `true`; `POST /messages` `202`; n8n palsu menerima enam field dengan `auth_ok: true`; `GET /jobs` `succeeded`; riwayat memuat dua pesan; `init-conversation` kedua kali "sudah ada"; `docker stats` **53 MiB / 256 MiB** (CPU 0,4%); 0 kemunculan token, secret, URL n8n, atau teks pesan di `docker logs`. Dalam satu run awal n8n palsu tidak terjangkau (salah path di skrip uji), dan job otomatis `failed core_unavailable` ±2 dtk sesudah `202`, sesuai desain.

## Fase 4 — Runbook, README, penutupan (7 Desember 2026)

- `docs/app/gateway-v0.2-deploy.md` (runbook owner, pola v0.1): ambil kode, migrasi + verifikasi hak akses, bangun dengan chat mati, `init-conversation`, empat variabel `.env` (nilai acak dibuat langsung ke `.env` tanpa dicetak), teruskan variabel di compose, cek `docker stats`/`text_chat`, rollback (`GATEWAY_CHAT_ENABLED=0`, kembali ke v0.1, rollback migrasi). Sisi n8n dirujuk sebagai "bagian supervisor".
- `services/gateway/README.md` diperbarui; versi modul `0.2.0` (`gateway.__version__`), Dockerfile dan `requirements.txt` bertanda v0.2.0.
- `git grep` pada berkas milik sesi ini (pola token `hyr_…`, `ts.net`, hex 64, Bearer panjang, chat ID angka): **0 temuan**. Satu-satunya kecocokan pola DSN adalah DSN Postgres uji lokal (`postgres:uji@127.0.0.1`) di README dan docstring uji, yang memang dokumentasi database uji sekali pakai.

## Belum diuji

- Server sungguhan (Supabase, Tailscale Serve, `docker compose` produksi, restart n8n).
- n8n sungguhan (workflow `Hyera App Intake`, PA, node Crypto/`crypto.createHmac`, Header Auth, blok cloudflared): sisi n8n palsu hanya menirukan kontrak brief §3.
- Perilaku PA (memori `=session:personal:<chatId>`, konfirmasi, guard dokumen) dan kasus G05/G07/G08 yang melibatkan Core; itu uji gabungan desain §12 Fase 6–8.
- Pooler Supabase (`*.pooler.supabase.com`) dengan `statement_timeout` dan advisory lock di klaim dispatch: diuji hanya di Postgres 16 langsung. Bila pooler memakai mode transaksi, `pg_advisory_xact_lock` aman (berlaku per transaksi), tetapi belum dibuktikan di sana.

## Revisi sesudah verifikasi supervisor (7 Desember 2026)

- **F-GW-04 diputuskan supervisor dan diimplementasikan:** job `queued` hanya gagal `core_unavailable` bila percakapannya tidak punya job `running`/`cancel_requested` dan `now − GREATEST(created_at, finished_at terakhir job lain di percakapan itu) > 60 dtk`. Uji (fake dan Postgres): job kedua di belakang job pertama yang berjalan 150 dtk tidak gagal dan terkirim sesudah job pertama selesai; di belakang job yang timeout, hitungan 60 dtk mulai dari timeout-nya; job tunggal tak terkirim tetap gagal setelah 60 dtk. Hasil: fake 270 lulus / 43 dilewati; Postgres 16 lokal 313 lulus.
- **F-GW-07 diizinkan supervisor:** `docker-compose.yml` hanya blok `hyera-gateway` (tag `hyera-gateway:0.2.0`, empat env baru dengan `GATEWAY_CHAT_ENABLED` bawaan `0`); runbook §5 disesuaikan.

## Temuan

| ID | Temuan | Dampak / keputusan |
| :--- | :--- | :--- |
| F-GW-01 | Klaim dispatch di Postgres awalnya tidak serial: dua klaim bersamaan sama-sama melihat "belum ada job `running`" (uji konkurensi menangkapnya). | Diperbaiki dengan `pg_advisory_xact_lock` di awal transaksi klaim. |
| F-GW-02 | Kolom `request_id` dan `correlation_id` ditambahkan ke `hyera_jobs`. Tidak ada di desain §8.1/brief §3.4, tetapi perlu: replay §4.7 harus mengembalikan `request_id` yang sama, `error.correlation_id` pada job, dan `correlation_id` di body dispatch §3.1. | Ditambahkan di migrasi; mohon supervisor mencatatnya di desain. |
| F-GW-03 | `purge()` (dipakai CLI `pair` dan sweeper) kini menyentuh tabel chat, jadi gateway v0.2.0 gagal di CLI/sweeper bila migrasi `gateway_v0.2_001` belum dijalankan. | Runbook: migrasi **sebelum** `docker compose up -d --build hyera-gateway`. |
| F-GW-04 | **Diputuskan supervisor (lihat revisi di atas).** Semula ambigu: batas `queued` 60 dtk (§3.3, GW14) dihitung dari `created_at`, sedangkan dispatcher memproses FIFO satu job per percakapan. Pesan kedua yang antre di belakang job pertama yang memakan > 60 dtk (p95 PA ±36 dtk, batas 180 dtk) gagal `core_unavailable` padahal n8n sehat. | Diimplementasikan persis sesuai brief (60 dtk dari `created_at`). Usul: hitung dari saat job menjadi giliran berikutnya, atau naikkan batas antre. Tidak diputuskan sendiri. |
| F-GW-06 | `retry_after_ms` dihitung dari penghitung poll per job di memori (dibatasi 256 job). Restart gateway mengulang tangga dari 800 ms; dampak hanya pada jeda polling, bukan state. | Diterima. |
| F-GW-07 | `docker-compose.yml` service `hyera-gateway` hanya meneruskan `GATEWAY_DB_URL` dan `GATEWAY_TOKEN_PEPPER`. Tanpa empat baris tambahan, `GATEWAY_CHAT_ENABLED`/`GATEWAY_N8N_*` di `.env` tidak sampai ke container dan chat tetap mati. | Berkas di luar wewenang sesi ini; snippet tepat ada di runbook §5. Perlu diubah supervisor/owner sebelum deploy (juga tag image `0.2.0`). |
| F-GW-08 | Jika `GATEWAY_N8N_URL` diubah ke alamat yang tidak ada, job gagal `core_unavailable` ±2 dtk sesudah dikirim (dua percobaan, jeda 1 dtk). Tidak ada penghalang pengiriman beruntun karena dispatcher memproses satu job per tick. | Perilaku sesuai brief; hanya catatan operasional. |
| F-GW-05 | Batas aktif 2 menghitung `queued` + `running` (desain §4.1). Job `cancel_requested` tidak dihitung ke batas itu, tetapi dispatcher memperlakukannya sebagai masih menempati percakapan sampai sweeper menutupnya. | Mengikuti desain; dicatat agar tidak mengejutkan. |
