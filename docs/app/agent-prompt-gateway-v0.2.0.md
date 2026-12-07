# Prompt Eksekusi — HYERA Gateway `gateway-v0.2.0` Chat Nyata (untuk agen Claude Code Gateway)

> Status brief: DIJALANKAN 7 Desember 2026, hasil: tag `gateway-v0.2.0` (`f06dcf5`)

> Dokumen ini adalah **brief** yang dibaca agen gateway. Owner membuka sesi Claude Code baru di project `D:\Project\Hyera`; sesi itu membuat worktree dan branch-nya sendiri secara otomatis (di bawah `.claude/worktrees/`). Root project (`main`) adalah basis; jangan bekerja langsung di `main`.
> Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang** (keputusan teknis didelegasikan owner ke supervisor, 7 Des 2026). Hal di luar itu tetap harus ditanyakan.

> **Status per 7 Desember 2026:** Keputusan GW9–GW20 disetujui owner; kontrak App dibekukan di [gateway-v0.2-design.md §4 dan §4.7](gateway-v0.2-design.md#47-pembekuan-kontrak-sisi-app-7-desember-2026) (termasuk **Revisi 1**). Spike Fase 1 selesai ([§12.1](gateway-v0.2-design.md#121-hasil-spike-fase-1-7-desember-2026-sesi-supervisor)). Agen App sudah menyelesaikan client `app-v0.1.4` Fase 1–4 terhadap mock (branch `feat/app-v0.1.4`, belum di-merge) dan menunggu server. Sisi n8n (`Hyera App Intake`, pintu App di PA, migrasi Core `v0.3.6_001`) dikerjakan **paralel oleh sesi supervisor**. Tugasmu adalah Fase 3 desain: kode gateway, migrasi gateway, dan uji otomatis, **tanpa menyentuh server atau n8n**.

## Cara menjalankan (diketik owner di sesi Claude Code baru pada project `D:\Project\Hyera`)

| Kapan | Ketik | Fungsi |
| :--- | :--- | :--- |
| **Pesan 1 (mode plan)** | `Baca docs/app/agent-prompt-gateway-v0.2.0.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana Fase 1–4. Jangan mengubah kode.` | Owner/supervisor mengecek rencana. |
| **Pesan 2 (inti)** | `Kerjakan gateway-v0.2.0 sesuai brief docs/app/agent-prompt-gateway-v0.2.0.md mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, OK merge, serta OK tag.` | Agen bekerja sampai kode + test siap deploy. |

**Batas sesi ini:** hanya `services/gateway/`, migrasi gateway di `db/migrations/`, dan dokumen gateway yang disebut di Wewenang. Client App (`apps/`), n8n, workflow, database live, dan server adalah wilayah agen lain, supervisor, dan owner.

---

Kamu adalah agen pelaksana **HYERA Gateway `gateway-v0.2.0` — Chat Nyata**. Gateway `v0.1.0` (pairing, token, `me`) sudah live. Versi ini menambah antrean job asinkron: App mengirim pesan, gateway menyimpannya dan mengirim job ke n8n, n8n menulis hasilnya ke database, App memoll job dan memuat riwayat. Gateway **tidak pernah** memanggil LLM, membaca memori Core, menjalankan aksi tulis, atau mengetahui chat ID Telegram.

## 0. Sumber kebenaran (baca seluruhnya sebelum bertindak)

1. **Desain mengikat:** `docs/app/gateway-v0.2-design.md` seluruhnya, terutama §3 (arsitektur, siklus satu pesan), **§4 + §4.7 + Revisi 1** (kontrak App, tidak boleh diubah), §5 (identitas), §6.1 (transport + HMAC), §7 (state job, timeout, cancel), §8 (data, hak akses, retensi), §9 (konfirmasi), §11 (rate limit, log), §12.1 (hasil spike), §13 (gate), §16 (keputusan GW9–GW20).
2. **Kontrak gateway ↔ n8n:** §3 brief ini. Supervisor membangun sisi n8n persis sesuai bagian itu; jangan mengubahnya sepihak.
3. `docs/app/gateway-v0.1-design.md` (pola error flat, `X-Correlation-ID`, IDOR, log, audit) dan kode `services/gateway/` yang sudah ada (`app.py`, `db.py` dengan `Store` Protocol + `PostgresStore`, `tests/fake_store.py`, `ratelimit.py`, `cli.py`).
4. `db/migrations/gateway_v0.1_001_identity_devices.sql` + rollback (pola migrasi, RLS, `REVOKE`, role `hyera_gateway`) dan `docs/app/gateway-v0.1-deploy.md` (pola runbook owner).
5. ADR `docs/app/ADR-APP-002` s.d. `ADR-APP-005`.
6. **Fixture bersama** `v1_*.json` di branch `feat/app-v0.1.4` (`apps/hyera_app/test/fixtures/`, belum di `main`). Baca dengan `git show feat/app-v0.1.4:apps/hyera_app/test/fixtures/<nama>` (branch lokal, repo yang sama).
7. `docs/aturan-pengembangan.md` (git, privasi, credential).

Jika brief ini bertentangan dengan dokumen 1, ikuti dokumen 1 dan catat konfliknya di laporan.

## 1. Wewenang (sudah disetujui)

- Bekerja di worktree dan branch milik sesi ini (dibuat otomatis, basis `main`). Boleh mengganti nama branch menjadi `feat/gateway-v0.2.0`.
- Mengubah dan menambah `services/gateway/**` (kode, test, `README.md`, `Dockerfile` bila perlu untuk modul baru).
- **Satu perubahan dependensi yang sudah disetujui:** memindahkan `httpx==0.29.0` (sudah dipin di `requirements-dev.txt`) ke `requirements.txt` untuk klien n8n. Tidak ada dependensi lain.
- Membuat `db/migrations/gateway_v0.2_001_conversations_jobs.sql` dan `db/migrations/gateway_v0.2_001_rollback.sql`.
- Menyalin fixture `v1_*.json` dari branch `feat/app-v0.1.4` ke `services/gateway/tests/fixtures/` (salinan byte-identik, tanpa diedit).
- Membuat `docs/app/gateway-v0.2-deploy.md` (draf runbook owner, §5 Fase 4) dan `docs/app/gateway-v0.2-progress.md` (progres + bukti).
- Menjalankan `pytest` (lokal, n8n palsu). Postgres uji lokal di container sementara (pola `GATEWAY_TEST_DB_URL` di `tests/test_postgres_store.py`) boleh dipakai bila Docker tersedia di laptop; bila tidak, catat sebagai "belum diuji ke Postgres".
- Commit lokal di branch dengan stage eksplisit (`services/gateway/**`, `db/migrations/gateway_v0.2_*`, dua dokumen di atas).

**Tidak termasuk wewenang (wajib tanya):** `git push`, merge ke `main`, tag, dependensi lain, mengubah `docs/app/gateway-v0.2-design.md` atau dokumen gateway v0.1, `apps/**`, n8n/MCP n8n, `workflows/`, migrasi Core (`db/migrations/v0.3.6_*`, dikerjakan supervisor), `docker-compose.yml`, `.env`, server, Tailscale, cloudflared, `CHANGELOG.md`/`README.md` root/`docs/versioning.md`.

## 2. Aturan keras

- **Kontrak App beku.** Bentuk JSON, kode error, status, dan header di §4/§4.7/Revisi 1 tidak berubah. Setiap respons gateway diuji terhadap fixture `v1_*.json` (kunci dan tipe sama; nilai uuid/waktu boleh beda). Bila fixture dan desain bertentangan, **STOP dan laporkan**; jangan memilih sendiri.
- **Kompatibel dengan `v0.1.0`.** Endpoint `health`, `enroll`, `me`, `logout`, CLI, dan test lama tetap lulus tanpa assertion dilemahkan. `me.capabilities.text_chat` hanya `true` bila `GATEWAY_CHAT_ENABLED=1` **dan** URL, token, serta secret n8n terisi.
- **Idempotency di database, bukan di memori.** `UNIQUE (device_id, idempotency_key)` + `INSERT … ON CONFLICT`; dua permintaan bersamaan dengan key sama menghasilkan satu pesan dan satu job (uji dengan thread/konkurensi nyata pada fake store dan, bila tersedia, Postgres).
- **Tanpa replay buta.** Dispatcher mengirim job ke n8n paling banyak dua kali (sekali + satu retry hanya bila tidak ada ack). Job yang sudah punya `n8n_execution_id` tidak pernah dikirim lagi. Saat start, job `running` tidak dikirim ulang.
- **State di database.** Dispatcher dan sweeper berjalan di proses yang sama (asyncio, di lifespan FastAPI), tanpa antrean di memori; restart tidak kehilangan apa pun. Satu job berjalan per percakapan (FIFO).
- **Rahasia dan privasi.** Tidak ada token, secret HMAC, URL tailnet, chat ID, atau teks pesan/jawaban di kode, test, fixture, log, audit, atau dokumen. Log JSON per baris sesuai §11 (tanpa teks pesan). Perbandingan signature/token konstan-waktu.
- **Hak minimum.** Role `hyera_gateway` hanya mendapat hak pada tiga tabel baru (§8.2). Tidak ada akses ke `hyera_chat_histories`, `hyera_pending_confirmations`, atau tabel Core lain.
- **Batas memori 256 MB.** Tanpa cache besar; ukuran pool koneksi tetap kecil.

## 3. Kontrak gateway ↔ n8n (ditetapkan supervisor; sisi n8n dibangun sesuai ini)

### 3.1 Permintaan dispatch

- `POST {GATEWAY_N8N_URL}`; default URL `http://hyera-n8n:5678/webhook/hyera-app-intake` (jaringan Docker `hyera-net`, tidak lewat internet).
- Header: `Authorization: Bearer {GATEWAY_N8N_TOKEN}`, `Content-Type: application/json`, `X-Correlation-ID`, `X-Hyera-Timestamp: <detik Unix, integer>`, `X-Hyera-Signature: v1=<hex HMAC-SHA256(GATEWAY_N8N_HMAC_SECRET, timestamp + "." + raw_body)>`. `raw_body` adalah byte persis yang dikirim (serialisasi JSON sekali, lalu dipakai untuk tanda tangan dan body).
- Body (tanpa field lain):

```json
{
  "job_id": "<uuid>",
  "message_id": "<uuid pesan user>",
  "conversation_id": "personal-default",
  "text": "<teks user, sudah divalidasi>",
  "reply_to_ref": "app:<assistant_message_id>" ,
  "correlation_id": "<id>"
}
```

  `reply_to_ref` = `null` bila tidak ada `reply_to_message_id`.
- Sebelum `POST`, dispatcher mengubah job `queued` → `running` dan mengisi `dispatched_at` (satu `UPDATE … WHERE status = 'queued'`; 0 baris = job sudah dibatalkan, lewati).
- **Ack:** n8n membalas segera (sebelum PA berjalan). `200 {"accepted": true}` = diterima; `200 {"accepted": false, "reason": "duplicate"}` = job sudah diklaim eksekusi lain. **Keduanya dianggap ack** (tidak ada retry). Timeout 5 dtk, error jaringan, atau status non-2xx = tanpa ack → satu retry; gagal lagi → job `failed`, `error_code = core_unavailable`, `outcome_unknown = false`, `finished_at` terisi (hanya bila `n8n_execution_id` masih `NULL`).
- n8n yang mengisi `hyera_jobs.n8n_execution_id` (klaim atomik `… WHERE job_id = $1 AND status = 'running' AND n8n_execution_id IS NULL`). Gateway tidak pernah menulis kolom itu.

### 3.2 Penulisan hasil oleh n8n (gateway hanya membaca)

n8n memakai kredensialnya sendiri dan menulis dalam satu CTE:

- `INSERT hyera_messages` (role `assistant`, `message_id = gen_random_uuid()`, `conversation_id`/`user_id` dari baris job, `job_id`, `text` teks bersih ≤ 16000 karakter, `reply_to_message_id = NULL`), **selalu**, juga bila job sudah tidak `running` (balasan terlambat tetap masuk riwayat).
- `UPDATE hyera_jobs SET status = <succeeded | awaiting_confirmation | partial | failed>, assistant_message_id = <id di atas>, confirmation = <jsonb atau NULL>, source_status = <teks atau NULL>, error_code = <NULL atau 'core_error'>, finished_at = now() WHERE job_id = $1 AND status = 'running'`.
- `confirmation` (hanya untuk `awaiting_confirmation`) = `{ "confirmation_id": "<id>", "summary": "<teks>", "expires_at": "<ISO 8601>", "action_type": "<teks>" }`. Gateway memproyeksikan field ini ke respons §4.2 dan ke item riwayat §4.7 (item asisten yang `message_id`-nya sama dengan `assistant_message_id` job tersebut). `confirmation_id` **tidak** dimasukkan ke item riwayat (§4.7: hanya `summary`, `expires_at`, `action_type`).
- Kode error dari n8n hanya `core_error`; gateway memetakan ke `safe_message`.

### 3.3 Tanggung jawab sweeper gateway (tiap 15 dtk)

| Kondisi | Tindakan |
| :--- | :--- |
| `queued` > 60 dtk | `failed`, `core_unavailable`, `outcome_unknown = false` |
| `running` > 180 dtk sejak `dispatched_at` | `failed`, `job_timeout`, `outcome_unknown = (n8n_execution_id IS NOT NULL)` |
| `cancel_requested` dan `n8n_execution_id IS NULL` lebih dari 10 dtk sejak `cancel_requested_at` | `cancelled`, `outcome_unknown = false` (n8n tidak akan bisa mengklaim karena status bukan `running`) |
| `cancel_requested` dan `n8n_execution_id IS NOT NULL` | `cancelled`, `outcome_unknown = true` segera setelah pesan asisten untuk job itu ada, atau paling lambat batas 180 dtk |
| Sekali per jam | Hapus `hyera_jobs` > 30 hari dan `hyera_messages` > 90 hari (§8.4), lewat `purge` yang sudah ada |

Sweeper tidak pernah mengirim ulang job. Setiap perubahan oleh sweeper memakai `WHERE status = <status lama>` supaya tidak menimpa hasil n8n yang datang bersamaan.

### 3.4 Kolom tambahan terhadap tabel §8.1

`hyera_jobs.assistant_message_id uuid NULL` (diisi n8n; sumber `result.assistant_message_id`). Kolom lain sesuai §8.1. `status` `CHECK` memuat seluruh state §7: `queued`, `running`, `succeeded`, `awaiting_confirmation`, `partial`, `failed`, `cancel_requested`, `cancelled`.

## 4. Konfigurasi baru (env gateway)

| Variabel | Wajib | Keterangan |
| :--- | :--- | :--- |
| `GATEWAY_CHAT_ENABLED` | tidak (default `0`) | Kill switch GW18. `0` → `text_chat: false`, `POST /messages` → `503 chat_unavailable`; `GET /jobs`, cancel, dan riwayat tetap berfungsi. |
| `GATEWAY_N8N_URL` | tidak | Default `http://hyera-n8n:5678/webhook/hyera-app-intake` |
| `GATEWAY_N8N_TOKEN` | bila chat aktif | ≥ 32 karakter acak; sama dengan kredensial Header Auth n8n |
| `GATEWAY_N8N_HMAC_SECRET` | bila chat aktif | ≥ 32 karakter acak; sama dengan secret di n8n |

Chat aktif dengan token/secret kosong atau terlalu pendek → gateway tetap start, `text_chat: false`, satu baris log peringatan tanpa nilai.

## 5. Rencana kerja dan kriteria selesai

Catat progres dan bukti (output perintah ringkas, tanggal absolut, commit) di `docs/app/gateway-v0.2-progress.md`.

### Fase 0 — Preflight dan laporan (**STOP**)
- Pastikan branch sesi ini berbasis `main` terbaru; `git status` bersih.
- Baseline `pytest` di `services/gateway/` (catat jumlah lulus/dilewati).
- Daftar fixture `v1_*.json` di `feat/app-v0.1.4` dan petakan masing-masing ke endpoint/status §4.
- Laporan: rencana Fase 1–4, file yang akan diubah/dibuat, desain modul (store, dispatcher, sweeper, klien n8n), strategi test (fake store, n8n palsu, konkurensi, Postgres opsional), hal yang ambigu di desain atau brief (jangan diputuskan sendiri). **STOP.**

### Fase 1 — Migrasi + store
- Migrasi `gateway_v0.2_001` + rollback: tiga tabel §8.1 (+ §3.4), indeks, RLS aktif, `REVOKE ALL … FROM anon, authenticated` (pola `v0.1_001`), grant `hyera_gateway` §8.2, baris `hyera_conversations` **tidak** disisipkan oleh migrasi (dibuat CLI).
- CLI `init-conversation` (idempoten; `legacy_binding = 'telegram-owner'`; tanpa chat ID).
- `Store` Protocol + `PostgresStore` + `FakeStore` untuk: submit pesan (idempotent), ambil job milik user, cancel, daftar riwayat berkursor, klaim dispatch, tandai gagal, operasi sweeper, hitung job aktif, purge.
- **Selesai bila:** test store lulus di fake store; migrasi + rollback berjalan bersih di Postgres uji bila tersedia (naik → turun → naik).

### Fase 2 — Endpoint §4
- `POST /api/v1/messages`, `GET /api/v1/jobs/{id}`, `POST /api/v1/jobs/{id}/cancel`, `GET /api/v1/conversations/personal-default/messages`, perubahan `GET /api/v1/me`.
- Validasi §4.1 (field identitas → `422`, header ≠ body → `422`, 4001 karakter / body > 16 KB → `413`, `conversation_id` lain → `404`, `reply_to_message_id` bukan pesan asisten milik user → `404`), batas 2 job aktif → `429` + `Retry-After`, rate limit §11 (10/menit, 300/hari per perangkat), `retry_after_ms` 800 → 2000 → 4000 (maks 5000) hanya untuk state belum final, kursor riwayat opak, audit `message_submit`/`job_cancel`/`job_timeout` tanpa isi.
- **Selesai bila:** setiap baris tabel §4.1–§4.7 dan kasus G04–G06 (bagian gateway) punya test; respons cocok dengan fixture `v1_*.json`.

### Fase 3 — Dispatcher, klien n8n, sweeper
- Klien n8n (§3.1) dengan HMAC; dispatcher FIFO satu job berjalan per percakapan; sweeper §3.3; start/stop rapi di lifespan; tidak berjalan bila chat nonaktif (kecuali sweeper, yang tetap menutup job lama).
- n8n palsu di test (server lokal atau transport `httpx` tiruan) untuk: ack, ack `duplicate`, timeout → retry → ack, dua kali gagal → `core_unavailable`, verifikasi signature (test menghitung ulang HMAC dari body yang diterima), hasil ditulis "n8n" ke store lalu `GET /jobs` mengembalikan `succeeded`/`awaiting_confirmation`/`failed core_error`, cancel `queued` tidak pernah sampai n8n, cancel `running`, timeout 180 dtk (jam disuntikkan, bukan `sleep`), restart dengan job `running` tidak dikirim ulang.
- **Selesai bila:** seluruh test lulus; tidak ada `sleep` nyata > 1 dtk di suite.

### Fase 4 — Runbook, progres, penutupan (**STOP**)
- `docs/app/gateway-v0.2-deploy.md` (pola `gateway-v0.1-deploy.md`): ambil kode, migrasi `gateway_v0.2_001` (+ cara rollback), `init-conversation`, isi `.env` (4 variabel §4, cara membuat nilai acak tanpa mencetaknya ke chat), `docker compose up -d --build hyera-gateway`, cek `docker stats` < 256 MB, cek `me.capabilities.text_chat`, rollback (`GATEWAY_CHAT_ENABLED=0`). Langkah sisi n8n (env `NODE_FUNCTION_ALLOW_BUILTIN=crypto`, kredensial Header Auth, blok cloudflared `/webhook/hyera-app-*`, migrasi Core) **cukup dirujuk** sebagai "bagian supervisor", jangan ditulis ulang.
- `services/gateway/README.md` diperbarui (endpoint baru, env, cara uji). Versi modul `0.2.0`.
- `pytest` penuh (jumlah dicatat), tanpa secret di repo (`git grep` untuk pola token/URL tailnet, hasil dicatat).
- Laporan akhir: hasil per fase dengan bukti, temuan `F-GW-xx`, hal yang belum diuji (mis. Postgres nyata, n8n nyata), lalu **dua pertanyaan: "OK push branch?" dan "OK merge ke main?"**. Tag `gateway-v0.2.0` baru sesudah uji gabungan (desain §12 Fase 6–8), bukan di sesi ini.

## 6. Kondisi berhenti

- Akhir Fase 0 dan Fase 4 (STOP terjadwal).
- Kontrak §4/§4.7, fixture, dan brief §3 saling bertentangan atau ambigu.
- Butuh dependensi selain `httpx`, perubahan dokumen desain, `apps/**`, n8n, server, atau migrasi Core.
- Test `v0.1.0` gagal dan tidak bisa diperbaiki tanpa melemahkan assertion.
- Konflik git di luar `services/gateway/`, `db/migrations/gateway_v0.2_*`, dan dua dokumen milikmu.

## 7. Rollback

- Setiap fase berupa commit terpisah; rollback = `git revert` per fase. `main` tidak tersentuh sampai owner menyetujui merge.
- Di server: `GATEWAY_CHAT_ENABLED=0` mematikan chat tanpa mengubah data; migrasi punya skrip rollback terpisah. Telegram tidak terpengaruh.

## 8. Gaya laporan

Bahasa Indonesia. Setiap klaim "lulus" disertai output perintah ringkas. Jangan menulis yang direncanakan seolah sudah jadi, dan jangan menulis keputusan owner yang tidak pernah diberikan. Bedakan jelas "diuji dengan fake store/n8n palsu", "diuji dengan Postgres lokal", dan "diuji dengan server sungguhan".
