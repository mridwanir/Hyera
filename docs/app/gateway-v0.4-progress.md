# 📈 Progres `gateway-v0.4.0` — Finance Baca-saja untuk App

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 20 Des 2026 (tag `gateway-v0.4.0`) · **Dirilis 20 Desember 2026** (tag `gateway-v0.4.0` → `5152e71`); deploy dan smoke test owner 20 Des 2026 ([status.md](../status.md)). Semula: SIAP REVIEW 20 Des 2026 |
| Branch | `feat/gateway-v0.4.0` (dari `cbd5df8`; commit lokal saja) |
| Acuan | [desain](gateway-v0.4-design.md) §2–§6, [brief](agent-prompt-gateway-v0.4.0.md), [runbook](gateway-v0.4-deploy.md). Siklus CNO-016, Task GW-0400-01 |

## Yang dikerjakan

| Fase | Isi |
| :--- | :--- |
| 1 | `gateway/reads.py`: klien baca (Bearer + HMAC, `sign()` dari `n8n.py`, timeout total, tanpa retry), validator amplop `ReadEnvelope`, kursor, cache memori TTL absolut, single-flight, batas konkurensi. `Settings` + `RateLimiter.reads_minute` |
| 2 | `GET /api/v1/finance/{summary,transactions,transactions/{ref},portfolio}`, `capabilities.finance_read`, kill switch, header `no-store`+`Pragma`, log `finance_read` tanpa angka, templat route `{ref}` di log |
| 2b | Perbaikan dari uji silang supervisor: `revision: ""` sah saat `status=error`. Tambahan dari fakta produksi: 401/403 dari n8n → `503 read_unavailable`, outcome log `upstream_auth` |
| 3 | Runbook [gateway-v0.4-deploy.md](gateway-v0.4-deploy.md), progres ini, bump versi `0.4.0` (`__version__`, README, komentar Dockerfile) |

Tidak ada dependensi baru (hanya `httpx` dan pydantic bawaan FastAPI), tidak ada migrasi, tidak ada tabel atau berkas data finansial. `docker-compose.yml`, `.env`, `workflows/`, `apps/**`, dan dokumen desain tidak diubah (usulan env compose ada di runbook langkah 3).

## Bukti

| Uji | Hasil |
| :--- | :--- |
| Baseline sebelum perubahan (`pytest`, tanpa database) | 360 lulus, 54 dilewati |
| Setelah Fase 1–2 | 519 lulus, 54 dilewati |
| Akhir (`pytest`, tanpa database) | **578 lulus, 0 gagal, 54 dilewati** (+218 test baru); 54 yang dilewati = test Postgres, tidak terpengaruh |
| Uji silang: 47 amplop sintetis hasil proyeksi Core asli (4 op × ok/partial/empty/error) → `validate_envelope` | 47/47 lulus (`tests/test_core_envelopes.py`, fixture `core_envelopes_synthetic.json`) |
| Uji log bebas angka (nominal, `ref`, nama kategori, pesan `safe_error`, token, HMAC, URL; semua jalur 200/401/404/409/422/503/504, hit/miss/bypass) | Lulus; dengan templat route dicabut, uji ini gagal (bukan uji kosong) |

Test lama: hanya dua baris ditambah (`"finance_read": False` di ekspektasi `capabilities` pada `test_api.py::test_me` dan `test_chat_api.py::test_text_chat_true_when_enabled_and_configured`), disetujui supervisor (CNO-016-SUP-03). Fixture `v1_*.json` lama dan `test_contract.py` tidak diubah. Fixture baru: `v1_finance_*.json` (ok, partial, empty, error, 409, feature_disabled).

**Belum diuji:** build image Docker; RAM container (`docker stats`); panggilan nyata ke n8n `Hyera App Read` (hanya n8n palsu `httpx.MockTransport`; kontrak bentuk sudah diuji silang dengan keluaran proyeksi Core); latensi Google Sheets; paritas angka dengan Chat; perilaku di server/jaringan `hyera-net`. Semua itu bagian Fase 3 desain (owner + agen workflow) lewat runbook.

## Keputusan (jawaban supervisor Q1–Q5 mengikat; sisanya disetujui di CNO-016-SUP-03)

| # | Hal | Pilihan |
| :--- | :--- | :--- |
| Q1 | Halaman transaksi | n8n: `payload.items[]` + `payload.next_offset` (int atau null). Gateway mengganti dengan `next_cursor`; `items > limit` → `503` (tidak dipotong diam-diam) |
| Q2 | `revision` | Transaksi: hash seluruh isi periode. Kursor = `{v,rev,o}` base64url; `rev` beda → `409 stale_cursor` |
| Q3 | Detail transaksi | 404 dari n8n dan `200 status=empty` → `404 not_found` |
| Q4 | Log | `route` dicatat sebagai `/api/v1/finance/transactions/{ref}` agar `ref` tidak masuk log |
| Q5 | Bypass (`no-cache`) | Selalu flight baru (flight yang ada dimulai sebelum bypass datang); permintaan biasa sesudahnya ikut flight itu. Tetap kena semafor dan rate limit |
| 2a | `period` tidak ada | Bawaan `this_month`; nilai di luar enum `422 invalid_period` |
| 2b | Badan 200 | Amplop apa adanya + `api_contract_version:"v1"`; hanya `transactions` yang diubah (`next_offset` → `next_cursor`) |
| 2c | Amplop | Semua field wajib ada. `revision` boleh kosong **hanya** saat `status=error` |
| 2d | Validasi | Money di mana pun (objek bercirikan `amount`+`currency`): kunci tepat `{amount,currency,scale}`, decimal string, `IDR`/`USD`, scale 0–8. Konsistensi IDR=0/USD=2 tidak dipaksa |
| 2e | `ref` | Hanya `[A-Za-z0-9_-]{1,64}`, selain itu `404` tanpa memanggil n8n |
| 2f | Cache | Hanya ok/partial/empty; error, 404, timeout tidak pernah di-cache |
| 5 | Penolakan kredensial gateway oleh n8n (401 HMAC, 403 Bearer) | `503 read_unavailable` ke App (bukan 401, agar App tidak logout), outcome log `upstream_auth`; smoke test pertama di runbook memeriksa outcome ini tidak muncul |
| 6 | Amplop `finance.error/1` tanpa op (permintaan n8n tidak valid) | Gateway tidak pernah mengirim op semacam itu, jadi bila muncul menjadi `envelope_invalid` → `503` |

Kosakata `outcome` log: `ok`, `timeout`, `upstream_error`, `upstream_auth`, `envelope_invalid`, `core_error`, `not_found`, `busy`, `stale_cursor`. Isi log `finance_read`: `at`, `event`, `op`, `outcome`, `cache`, `duration_ms`, `request_id`.

## Model proses

`server.py`: satu proses, satu event loop, dua listener. Cache, single-flight, dan batas konkurensi aman di model ini dan hilang saat restart; bila kelak multi-worker, semuanya menjadi per-proses (dicatat di runbook). Tidak perlu Redis atau Postgres.

## Sisa untuk owner/supervisor

1. OK owner untuk push dan merge (agen gateway tidak mendorong atau menandai).
2. Pasang usulan env/image di `docker-compose.yml` (runbook langkah 3), lalu jalankan runbook. Tag rilis `gateway-v0.4.0` hanya setelah smoke test lulus.
3. Paritas angka dengan Chat diperiksa owner di HP, tanpa mencetak angka ke terminal bersama.
