# HYERA Gateway (`gateway-v0.1.0`)

Pintu masuk HYERA App: health, enrollment (pairing QR sekali pakai), token sesi yang bisa dicabut, dan `me`. Rancangan mengikat: [docs/app/gateway-v0.1-design.md](../../docs/app/gateway-v0.1-design.md). Langkah deploy owner: [docs/app/gateway-v0.1-deploy.md](../../docs/app/gateway-v0.1-deploy.md).

| Berkas | Isi |
| :--- | :--- |
| `gateway/app.py` | FastAPI: endpoint §6, error flat, correlation ID, batas body 16 KB, log JSON |
| `gateway/auth.py` | Token `hyr_…`, kode pairing Crockford, hash ber-pepper, masa berlaku |
| `gateway/db.py` | Antarmuka `Store` + `PostgresStore` (role `hyera_gateway`) |
| `gateway/ratelimit.py` | Rate limit in-memory satu proses |
| `gateway/cli.py` | `init-owner`, `pair`, `devices`, `revoke` |
| `tests/` | pytest: store palsu dalam memori, uji kontrak, uji integrasi Postgres opsional |

## Uji di laptop

```powershell
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements-dev.txt
.venv\Scripts\python -m pytest -q
```

`tests/test_postgres_store.py` dilewati kecuali `GATEWAY_TEST_DB_URL` diisi dengan database uji kosong (lihat docstring berkas itu). Jangan arahkan ke Supabase produksi.

## Env

| Variable | Isi |
| :--- | :--- |
| `GATEWAY_DB_URL` | Connection string role `hyera_gateway` (bukan `postgres`) |
| `GATEWAY_TOKEN_PEPPER` | Minimal 32 karakter acak (`openssl rand -hex 32`). Mengganti nilai ini membatalkan semua token dan kode pairing. |

## Catatan perilaku

- `pairing_code` diterima dalam bentuk kanonik tanpa strip (F-APP-09) maupun `XXXX-XXXX`, huruf kecil, spasi, dan alias Crockford (I/L → 1, O → 0). Format yang salah dihitung sebagai percobaan gagal.
- Kode yang salah tidak bisa dikaitkan ke satu kode (hanya hash yang disimpan), jadi setiap kegagalan menambah percobaan **semua** kode aktif; setelah 5 kali kode hangus. `pair` baru menghanguskan kode lama yang belum terpakai.
- Body dengan field apa pun di luar `pairing_code`, `device_name`, `platform`, `app_version` ditolak `422` (termasuk `user_id`, `chat_id`, `effective_session_key`).
- IP klien untuk rate limit: entri paling kanan `X-Forwarded-For` (ditambahkan Tailscale Serve), dipercaya hanya bila peer langsung beralamat privat/loopback.
- `expires_at` = waktu paling awal antara batas idle (30 hari sejak terakhir dipakai) dan batas absolut (90 hari sejak pairing). `last_seen_at` diperbarui paling sering sekali per menit.
