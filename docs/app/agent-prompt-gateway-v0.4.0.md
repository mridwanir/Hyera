# Prompt Eksekusi — HYERA Gateway `gateway-v0.4.0` Finance Baca-saja (untuk agen Claude Code Gateway)

> Status brief: DIJALANKAN (dirilis sebagai `gateway-v0.4.0`, 20 Desember 2026)

> Status brief semula: SIAP (19 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen gateway. Owner membuka sesi Claude Code baru di project `D:\Project\Hyera`. Sesi itu membuat worktree dan branch-nya sendiri secara otomatis dari `main`. Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 19 Desember 2026:** rancangan [gateway-v0.4-design.md](gateway-v0.4-design.md) ditulis supervisor atas keputusan owner di [ADR-ROADMAP-002](../roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md). Sisi n8n (workflow **Hyera App Read**) dibangun **paralel oleh agen workflow** (CNO-015) dengan kontrak §3 brief ini. Astrid sedang diobservasi (21–27 Des): jangan menyentuh apa pun di luar gateway. Tugasmu: kode gateway dan uji otomatis, **tanpa menyentuh server atau n8n**. Versi ini **tidak memerlukan migrasi database**.

## Cara menjalankan

| Kapan | Ketik |
| :--- | :--- |
| Pesan 1 (mode plan) | `Baca docs/app/agent-prompt-gateway-v0.4.0.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana Fase 1–3. Jangan mengubah kode.` |
| Pesan 2 (inti) | `Kerjakan gateway-v0.4.0 sesuai brief mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, merge, serta tag.` |

**Batas sesi ini:** hanya `services/gateway/` dan dokumen gateway yang disebut di Wewenang.

---

Kamu adalah agen pelaksana **HYERA Gateway `gateway-v0.4.0`**. Gateway `v0.3.0` (chat teks async + unggah berkas) sudah live. Versi ini menambah **endpoint baca Finance** untuk App (layar S08/S08b). Gateway menerima permintaan App, memanggil webhook baca internal n8n secara **sinkron**, memvalidasi amplop jawabannya, lalu meneruskannya ke App. Gateway **tidak** menghitung angka, tidak memanggil LLM, tidak memakai antrean job chat, dan **tidak menyimpan** data finansial: tidak di Postgres, tidak di disk, tidak di log.

## 0. Sumber kebenaran

1. **Desain mengikat:** [gateway-v0.4-design.md](gateway-v0.4-design.md) seluruhnya: §2 (pola), **§3 (amplop)**, **§4 (endpoint, portfolio, error)**, §6 (panggilan, cache, privasi), §8 (jawaban kontrak), §10 (risiko).
2. Keputusan: [ADR-ROADMAP-002](../roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md). Desain layar (untuk memahami pemakai): [design/finance-portfolio-extension.md](design/finance-portfolio-extension.md).
3. Kode `services/gateway/`: `app.py` (pola error flat, auth perangkat), `auth.py` (`Settings`, pola env + `ConfigError`), `n8n.py` (Bearer + `X-Hyera-Timestamp` + `X-Hyera-Signature` HMAC, tidak mencatat rahasia), `ratelimit.py` (`SlidingWindow`), `tests/` (n8n palsu, `test_contract.py`).
4. [gateway-v0.3-design.md](gateway-v0.3-design.md) dan [gateway-v0.2-design.md](gateway-v0.2-design.md) untuk pola yang sudah berlaku. ADR `ADR-APP-002` (keamanan).

## 1. Wewenang (sudah disetujui)

- Bekerja di worktree dan branch sesi ini. Boleh mengganti nama branch menjadi `feat/gateway-v0.4.0`.
- Mengubah dan menambah `services/gateway/**` (kode, test, fixture, `README.md`).
- Membuat `docs/app/gateway-v0.4-deploy.md` (draf runbook owner: env baru, urutan aktivasi setelah workflow App Read dipublish, smoke test `curl` tanpa mencetak angka ke terminal bersama, rollback) dan `docs/app/gateway-v0.4-progress.md`.
- Menjalankan `pytest` lokal (n8n palsu).
- Commit lokal dengan stage eksplisit.
- **Tidak termasuk (wajib tanya):** `git push`, merge, tag; **dependensi baru apa pun** (cukup `httpx` yang sudah ada); migrasi database; mengubah dokumen desain; `apps/**`; n8n dan `workflows/`; `docker-compose.yml` (perubahan ditulis sebagai usulan di runbook); `.env`; server.

## 2. Aturan keras

- **Kontrak lama tetap kompatibel.** App `app-v0.3.2` harus tetap bekerja persis: semua test kontrak lama lulus tanpa dilemahkan. Endpoint baru hanya **tambahan**. `GET /me` boleh menambah `capabilities.finance_read` (bool), field tambahan saja.
- **Tanpa persistensi data finansial.** Tidak ada tabel baru, tidak ada tulisan ke disk. Cache hanya di memori proses (§6.2 desain), dengan batas jumlah entri (mis. 64), dan dikosongkan saat restart.
- **Log tanpa angka.** Log hanya memuat endpoint, status, durasi, `request_id`, dan kode error. Tidak ada body jawaban, `ref`, query `period` mentah selain enum, atau nominal. **Wajib ada test** yang menjalankan semua endpoint finance dengan fixture berisi angka penanda unik, lalu memastikan angka itu tidak muncul di log yang tertangkap.
- **Header privasi.** Semua jawaban `/api/v1/finance/*` (termasuk error) memakai `Cache-Control: no-store` dan `Pragma: no-cache`.
- **Validasi amplop, bukan hitung ulang.** Gateway memeriksa bentuk amplop §3 (field wajib, enum `status`/`freshness`, `schema_version` major yang dikenal, Money berupa decimal string valid + `currency` + `scale`), lalu meneruskan payload **apa adanya**. Amplop yang tidak valid → `503 read_unavailable` (dicatat sebagai `envelope_invalid` di log, tanpa isi). Gateway tidak menjumlah, membulatkan, atau mengonversi.
- **Batas waktu dan beban.** Timeout total 5 detik per panggilan n8n, tanpa retry otomatis. Konkurensi maks 2 per perangkat dan 4 total. Single-flight untuk kunci yang sama. Rate limit 30 permintaan baca per menit per perangkat. Semua angka ini bisa diatur lewat env dengan nilai bawaan tersebut.
- **Bypass cache terbatas.** `Cache-Control: no-cache` dari App melewati cache, tetapi tetap terkena rate limit dan single-flight.
- **Aturan cache (dari `HYERA-COLLAB-023`, wajib):**
  - TTL absolut sejak jawaban diambil, tidak diperpanjang oleh hit.
  - Hit meneruskan `generated_at`/`source_as_of` asli.
  - Kunci cache `(device_id, op, params)`, dan auth perangkat tetap dijalankan pada setiap hit.
  - Muat ulang yang gagal, timeout, atau terkena rate limit tidak memperpanjang dan tidak menimpa entri lama.
  - Jawaban dari permintaan yang lebih lama tidak menimpa entri dari permintaan yang lebih baru.
  - Ukuran cache dibatasi dan entri kedaluwarsa dibuang.
- **Kill switch.** `GATEWAY_FINANCE_READ_ENABLED` bawaan `0`. Saat mati, endpoint finance mengembalikan `503` dengan kode `feature_disabled`, `capabilities.finance_read=false`, dan chat serta unggah tidak terpengaruh. Bila URL atau kredensial baca kosong atau pendek, fitur tetap mati (bukan terbuka).
- **Rahasia.** Token, secret HMAC, dan URL tidak pernah dicatat. Semua data uji sintetis (ticker `DEMO-*`, angka fiktif).

## 3. Kontrak gateway ↔ n8n (ditetapkan supervisor; agen workflow membangun sisi n8n sesuai ini)

1. **Permintaan:** `POST <GATEWAY_N8N_READ_URL>` (bawaan `http://hyera-n8n:5678/webhook/hyera-app-read`), header `Authorization: Bearer <GATEWAY_N8N_TOKEN>`, `X-Hyera-Timestamp`, `X-Hyera-Signature: v1=<hex>` (HMAC-SHA256 `GATEWAY_N8N_HMAC_SECRET` atas `timestamp + "." + raw_body`, sama dengan dispatch). Token dan secret **sama** dengan dispatch chat, jadi tidak ada kredensial baru di n8n.
2. **Badan:** `{"op": "...", "params": {...}, "request_id": "<uuid>"}`. `op` termasuk dalam:
   - `finance.summary`, params `{period: "this_month" | "last_month"}`
   - `finance.transactions`, params `{period, offset, limit}`
   - `finance.transaction`, params `{ref}`
   - `finance.portfolio`, params `{}`
   Gateway menerjemahkan `cursor` App menjadi `offset` + `revision` yang diharapkan. Bila `revision` amplop berbeda dari kursor, gateway menjawab `409 stale_cursor`. Kursor tidak transparan bagi App (base64url dari `{revision, offset}`).
3. **Jawaban:** `200` dengan badan `ReadEnvelope` (desain §3), termasuk ketika `status` = `error`. Dalam kasus itu gateway memetakan ke `503 read_unavailable` dan meneruskan `safe_error.message`. `404` dari n8n untuk `finance.transaction` diteruskan sebagai `404 not_found`. Non-2xx lain, badan yang tidak bisa diurai, atau timeout dipetakan ke `503 read_unavailable` atau `504 read_timeout`.
4. **Pemetaan ke App:** amplop sukses diteruskan sebagai badan `200`. Untuk `transactions`, gateway mengganti `payload.offset`/info halaman dengan `next_cursor` (atau `null` di halaman terakhir).

## 4. Konfigurasi baru (env gateway)

| Variabel | Bawaan | Keterangan |
| :--- | :--- | :--- |
| `GATEWAY_FINANCE_READ_ENABLED` | `0` | Kill switch |
| `GATEWAY_N8N_READ_URL` | `http://hyera-n8n:5678/webhook/hyera-app-read` | Webhook internal App Read |
| `GATEWAY_READ_TIMEOUT_S` | `5` | 1–15 |
| `GATEWAY_READ_CACHE_TTL_S` | `300` | 0 = tanpa cache |
| `GATEWAY_READ_RATE_PER_MIN` | `30` | Per perangkat |
| `GATEWAY_READ_MAX_CONCURRENCY` | `4` total / `2` per perangkat | Dua variabel |

## 5. Rencana kerja

### Fase 0 — Preflight (**STOP**)
Jalankan `pytest` sebagai baseline. Laporkan rancangan untuk:
- klien baca (pakai ulang `sign()` dari `n8n.py`, klien `httpx` async atau sync sesuai pola `app.py`)
- cache memori + single-flight + semafor konkurensi, termasuk perilakunya bila proses multi-worker (catat bila uvicorn dijalankan > 1 worker)
- validator amplop (tanpa dependensi baru, misalnya pydantic yang sudah dibawa FastAPI)
- format kursor
- daftar test
- usulan env di compose

Lalu **STOP**.

### Fase 1 — Klien baca + validator + cache
`read_client.py` (atau nama setara), validator amplop, cache TTL berbatas, single-flight, semafor, rate limiter baca. Unit test dengan n8n palsu: sukses, `status` error, 404, 500, badan rusak, timeout, amplop tidak valid, `schema_version` major tidak dikenal, single-flight (dua permintaan bersamaan = satu panggilan), konkurensi penuh → 503, TTL kedaluwarsa (absolut, tidak diperpanjang oleh hit), hit mempertahankan `generated_at` asli, bypass `no-cache` mengganti entri bila sukses, bypass yang gagal/timeout/rate-limited tidak menyentuh entri lama, balapan dua refresh (jawaban lama tidak menimpa yang baru), kunci cache terpisah per perangkat dan per params, hit tanpa token valid tetap 401.

### Fase 2 — Endpoint publik
`GET /api/v1/finance/summary`, `/transactions` (+ kursor, `limit` 1–100, `409 stale_cursor`), `/transactions/{ref}`, `/portfolio`. Auth perangkat sama dengan endpoint lain. `capabilities.finance_read` di `GET /me`. `422 invalid_period`. Header `no-store`. Test kontrak baru (`v1_finance_*.json` dengan fixture sintetis: ok, partial dengan `coverage` dan harga `null`, empty, error) dan **test log bebas angka**. Semua test lama tetap lulus.

### Fase 3 — Runbook, progres, penutupan (**STOP**)
`gateway-v0.4-deploy.md` (env, urutan: workflow App Read dipublish lebih dulu → set env → restart → `curl` dengan token uji, keluaran disalurkan ke `jq '.status, .freshness'` saja → `GATEWAY_FINANCE_READ_ENABLED=1`; rollback), `gateway-v0.4-progress.md`, hasil `pytest`, commit. Tanpa push, merge, atau tag.

## 6. Kondisi berhenti

- Kontrak lama harus diubah agar fitur jalan.
- Butuh dependensi baru.
- Validasi amplop menuntut gateway menghitung atau menafsirkan angka.
- Cache atau single-flight tidak bisa benar dijalankan dengan model proses gateway saat ini (mis. multi-worker), sehingga perlu Redis atau Postgres. Laporkan alternatif, jangan menambah penyimpanan.
- Kontrak §3 tidak cukup (temuan dari agen workflow lewat supervisor).

## 7. Rollback

`GATEWAY_FINANCE_READ_ENABLED=0` (chat dan unggah tetap jalan), atau kembali ke image `gateway-v0.3.0`. Tidak ada migrasi yang perlu di-rollback.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`pytest`, jumlah test), keputusan yang diambil, dan satu pertanyaan bila butuh keputusan.
