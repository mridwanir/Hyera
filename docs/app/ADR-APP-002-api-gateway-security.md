# ADR-APP-002 — Batas API Gateway, Jaringan & Model Keamanan Autentikasi

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Accepted`** (4 Desember 2026, keputusan owner GW1–GW3, GW6 di [gateway-v0.1-design.md §11](gateway-v0.1-design.md#11-keputusan-owner)) |
| **Tanggal** | 1 Desember 2026 |
| **Acuan** | [versioning.md §15.3](../roadmap/app-track.md#153-unified-api-shared-identity-dan-staging-architecture), [§15.4](../roadmap/app-track.md#154-proposed-api-contract-v1-dan-security-gate) |

---

## Konteks
Client Android tidak boleh mengakses langsung editor n8n (`127.0.0.1:5678`), database PostgreSQL Supabase, Google OAuth credentials, maupun API key LLM (`OPENAI_API_KEY`). Selain itu, `chat_id` Telegram bukan token autentikasi. Diperlukan lapisan **Unified API Gateway (`/api/v1`)** di depan core n8n yang menjaga otorisasi, rate limiting, validasi skema, dan pembatasan akses.

## Keputusan yang Diusulkan
1. **Gateway ringan terpisah di `services/gateway/`:**
   * Kandidat kuat: service **FastAPI (Python)** dalam container terisolasi pada `hyera-net` Docker dengan batas memori ketat (mengingat server Ubuntu memiliki RAM 8 GB DDR4).
   * Transport `Gateway → n8n` melalui jaringan privat internal dengan *service token* & header envelope terverifikasi; n8n tidak membuka webhook production langsung tanpa autentikasi gateway.
2. **Keamanan transport & client:**
   * Wajib HTTPS dengan validasi sertifikat penuh (`APP-G01`); build yang mengakses data real dilarang mengizinkan cleartext HTTP atau *TLS bypass*.
   * `GET /api/v1/health` hanya mengembalikan status liveness minimal tanpa membocorkan versi sensitif, workflow, atau konfigurasi.
3. **Enrollment *Owner-Only* & Siklus Token:**
   * Tidak ada fitur pendaftaran terbuka (*open signup*). Pairing perangkat baru memakai *one-time expiring enrollment credential* yang diterbitkan secara out-of-band di server.
   * Token disimpan di `Flutter Secure Storage`; logout dan device revoke membatalkan sesi di database server (`hyera_devices`), bukan hanya menghapus token lokal (`APP-G02`).
4. **Otorisasi sisi server:**
   * Setiap endpoint conversation/job/action memverifikasi kepemilikan di server (`APP-G03`); nilai `user_id`, `chat_id`, maupun `effective_session_key` dari body request client diabaikan/ditolak.

## ~~Keputusan Terbuka yang Membutuhkan Masukan Owner~~ (terjawab, lihat bagian berikut)
1. **Topologi jaringan awal:** akses via **VPN privat (Tailscale/WireGuard) / LAN** lebih dulu, atau langsung lewat **HTTPS tunnel (`cloudflared`)** dengan subdomain terpisah dari editor n8n?
2. **Pilihan teknologi gateway:** setuju memakai **FastAPI** di container terpisah, atau opsi lain?
3. **Skema token:** short-lived JWT + rotating refresh token di Postgres, atau opaque bearer token dengan lookup/revoke di `hyera_devices`?
4. **Batas memori container gateway** pada server Ubuntu 8 GB RAM (mis. cap 256–512 MB).

## Keputusan Owner (4 Desember 2026)
Dijawab owner di chat dan dirinci di [gateway-v0.1-design.md §11](gateway-v0.1-design.md#11-keputusan-owner):
1. **Topologi jaringan (GW1):** Tailscale + Tailscale Serve HTTPS `*.ts.net`. Tidak lewat `hyera.my.id`/cloudflared.
2. **Teknologi gateway (GW2):** FastAPI di container `hyera-gateway` (`services/gateway/`).
3. **Skema token (GW3):** pairing sekali pakai via **QR** (owner menulis "one-tim Pairing via QR"; QR berisi `hyera-pair:v1:<KODE>` + kode teks cadangan) → token opaque dengan lookup/revoke di `hyera_devices`; idle 30 hari, maks 90 hari, maks 2 perangkat, tanpa refresh token.
4. **Batas memori (GW2):** 256 MB.
5. **Role database (GW6):** role khusus `hyera_gateway` dengan hak minimum; password diisi owner.

Bagian G03 "transport gateway → n8n terautentikasi" baru diterapkan dan diuji di `gateway-v0.2.0`.
