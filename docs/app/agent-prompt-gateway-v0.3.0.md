# Prompt Eksekusi — HYERA Gateway `gateway-v0.3.0` Berkas dan Voice Note dari App (untuk agen Claude Code Gateway)

> Status brief: DIJALANKAN (dirilis sebagai `gateway-v0.3.0`, 15 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen gateway. Owner membuka sesi Claude Code baru di project `D:\Project\Hyera`; sesi itu membuat worktree dan branch-nya sendiri secara otomatis. Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 13 Desember 2026:** rancangan [gateway-v0.3-design.md](gateway-v0.3-design.md) **disetujui owner** (GW21–GW28). Spike Fase 1 selesai (§9.1); uji batas unggah Tailscale ditunda ke deploy atas keputusan owner. Core `v0.3.12` (pintu berkas di n8n) dikerjakan **paralel oleh agen workflow** dengan kontrak §3 brief ini. Agen desain dan agen App sedang mengerjakan Aurora (`app-design-v2.0`, kajian kelayakan) dan tidak menyentuh gateway. Tugasmu: kode gateway, migrasi gateway, dan uji otomatis, **tanpa menyentuh server atau n8n**.

## Cara menjalankan

| Kapan | Ketik |
| :--- | :--- |
| Pesan 1 (mode plan) | `Baca docs/app/agent-prompt-gateway-v0.3.0.md beserta semua sumber kebenarannya, jalankan Fase 0, lalu laporkan rencana Fase 1–4. Jangan mengubah kode.` |
| Pesan 2 (inti) | `Kerjakan gateway-v0.3.0 sesuai brief mulai Fase 1. Berhenti hanya di titik STOP, Kondisi Berhenti, dan untuk OK push, merge, serta tag.` |

**Batas sesi ini:** hanya `services/gateway/`, migrasi gateway di `db/migrations/`, dan dokumen gateway di Wewenang.

---

Kamu adalah agen pelaksana **HYERA Gateway `gateway-v0.3.0`**. Gateway `v0.2.0` (chat teks async) sudah live. Versi ini menambah **titipan berkas sementara**: App mengunggah berkas, mengirim pesan yang menyebut `upload_id`, n8n mengunduh berkas lewat endpoint internal lalu memprosesnya dengan pipeline Telegram yang sudah ada, kemudian meminta gateway menghapusnya. Gateway **tidak pernah** membaca isi berkas selain untuk mengendus jenisnya, tidak memanggil LLM, dan tidak menyimpan berkas permanen.

## 0. Sumber kebenaran

1. **Desain mengikat:** [gateway-v0.3-design.md](gateway-v0.3-design.md) seluruhnya: §2 (prinsip), §3 (arsitektur), **§4 (kontrak) termasuk §4.4a Revisi 1 dan §4.4b Revisi 2** (durasi voice, balas + lampiran, `DELETE /uploads`, `410 upload_expired`), §5 (data), §7 (keamanan), §8 (retensi), §9.1 (hasil spike, terutama listener internal kedua), §10 (gate), §11 (GW21–GW28).
2. [gateway-v0.2-design.md](gateway-v0.2-design.md) (pola job, idempotency, dispatch HMAC, sweeper, error flat) dan kode `services/gateway/` (`app.py`, `db.py` `Store` + `PostgresStore`, `n8n.py`, `workers.py`, `ratelimit.py`, `cli.py`, `tests/`).
3. Migrasi `db/migrations/gateway_v0.1_001_*`, `gateway_v0.2_001_*` (pola RLS, `REVOKE`, role `hyera_gateway`) dan [gateway-v0.2-deploy.md](gateway-v0.2-deploy.md) (pola runbook owner).
4. ADR `ADR-APP-002` (keamanan gateway) dan `ADR-APP-005` (retensi).

## 1. Wewenang (sudah disetujui)

- Bekerja di worktree dan branch sesi ini; boleh mengganti nama branch menjadi `feat/gateway-v0.3.0`.
- Mengubah dan menambah `services/gateway/**` (kode, test, `README.md`, `Dockerfile` bila perlu untuk listener kedua dan folder titipan).
- Membuat `db/migrations/gateway_v0.3_001_uploads.sql` + `gateway_v0.3_001_rollback.sql`.
- Membuat `docs/app/gateway-v0.3-deploy.md` (draf runbook owner: migrasi, volume, port internal, env, kredensial n8n, uji batas unggah Tailscale dari [desain §9.2](gateway-v0.3-design.md), smoke test, rollback) dan `docs/app/gateway-v0.3-progress.md`.
- Menjalankan `pytest` lokal (n8n palsu). Postgres uji di container sementara bila Docker tersedia; bila tidak, catat "belum diuji ke Postgres".
- Commit lokal dengan stage eksplisit.
- **Tidak termasuk (wajib tanya):** `git push`, merge, tag; **dependensi baru apa pun** (pengendus MIME ditulis sendiri dari magic bytes, tanpa pustaka; unggah memakai badan mentah, tanpa `python-multipart`); mengubah dokumen desain; `apps/**`; n8n, `workflows/`; migrasi Core; `docker-compose.yml` (perubahan compose ditulis sebagai usulan di runbook, dipasang owner); `.env`; server; Tailscale; cloudflared.

## 2. Aturan keras

- **Kontrak v1 tetap kompatibel.** App `app-v0.2.2` (tanpa lampiran) harus tetap bekerja persis: `POST /messages` teks, `GET /jobs`, riwayat, `me`. Field baru hanya **tambahan**; test kontrak lama (`v1_*.json`) tetap lulus tanpa dilemahkan.
- **Streaming ke disk, bukan RAM.** Unggahan 20 MB tidak boleh ditampung utuh di memori; container tetap < 256 MB. Batas 16 KB untuk rute lain tetap. Tulis ke berkas sementara lalu pindahkan atomik setelah sha256 dan endus jenis lulus; berkas setengah jadi dihapus.
- **Endus dari isi.** MIME yang diklaim dan yang terendus dari magic bytes harus satu kelompok (§4.1 desain). `.pdf` berisi PNG → tolak. Ekstensi tidak dipercaya.
- **Endpoint internal terpisah.** `/internal/v1/*` hanya dilayani **listener kedua** (mis. port 8081) yang tidak dipublikasikan; listener publik 8080 menjawab `404` untuk `/internal/*`. Wajib `Authorization: Bearer <GATEWAY_INTERNAL_TOKEN>` (perbandingan konstan-waktu); token kosong/pendek → fitur unggah mati, bukan terbuka. Unduh hanya untuk berkas yang terikat ke job `running`.
- **Idempotency di database.** Unggah: `UNIQUE (device_id, idempotency_key)`; kunci + sha256 sama → hasil sama; isi beda → `409`. Pesan: `payload_hash` memasukkan daftar `upload_id`. Satu `upload_id` hanya bisa terikat ke satu pesan.
- **Aturan per pesan meniru Telegram:** 1 dokumen **atau** 1–5 gambar **atau** 1 audio; campuran → `422`.
- **Kuota sebelum menulis:** ≤ 20 MB per berkas, ≤ 10 titipan belum terpakai per perangkat, total ≤ 500 MB. Ditolak **sebelum** byte ditulis bila `Content-Length` melebihi; bila badan ternyata melebihi saat streaming, hentikan dan hapus.
- **Retensi:** `DELETE` internal menghapus byte segera; sweeper menghapus titipan > 24 jam (termasuk yang tak pernah dikirim) dan menandai `expired`. Metadata tetap.
- **Kill switch:** `GATEWAY_UPLOADS_ENABLED` bawaan `0` → `POST /uploads` `503`, `capabilities.attachments=false`; chat teks tidak terpengaruh.
- **Rahasia dan privasi:** tidak ada token, nama berkas, isi, atau transkrip di log/audit; log hanya `upload_id`, ukuran, `kind`, hasil. Nama berkas di disk = `upload_id`. Data uji sintetis (berkas buatan test).
- **Hak minimum:** role `hyera_gateway` hanya mendapat hak pada tabel baru dan tabel yang sudah ada sebelumnya.

## 3. Kontrak gateway ↔ n8n (ditetapkan supervisor; agen workflow membangun sisi n8n sesuai ini)

1. **Dispatch** (`POST` webhook App Intake, HMAC seperti v0.2): badan bertambah `attachments`: daftar `{ upload_id, kind, mime, name, size, sha256 }` (urutan sesuai kiriman App); kosong/absen untuk pesan teks. `text` boleh kosong bila ada lampiran.
2. **Unduh:** `GET http://hyera-gateway:<port-internal>/internal/v1/uploads/{upload_id}` dengan `Authorization: Bearer <GATEWAY_INTERNAL_TOKEN>` → `200` byte mentah, `Content-Type` = MIME terendus, `Content-Disposition: attachment; filename="<nama aman>"`, `Content-Length`. `404` bila tidak ada/kedaluwarsa/sudah dihapus/bukan job `running`; `401` tanpa token valid.
3. **Hapus:** `DELETE …/internal/v1/uploads/{upload_id}` → `204` (idempoten; sudah terhapus pun `204`).
4. **Transkrip voice note (opsional, untuk riwayat App):** n8n menulis transkrip ke `hyera_message_attachments.transcript` pada penulisan hasil yang sama dengan jawaban (gateway hanya membaca), atau tidak menulis sama sekali. Tetapkan kolom dan hak n8n di migrasi; laporkan pilihanmu di Fase 0.

## 4. Konfigurasi baru (env gateway)

| Variabel | Bawaan | Keterangan |
| :--- | :--- | :--- |
| `GATEWAY_UPLOADS_ENABLED` | `0` | Kill switch |
| `GATEWAY_UPLOAD_DIR` | `/data/uploads` | Volume titipan |
| `GATEWAY_INTERNAL_TOKEN` | kosong | ≥ 32 karakter acak; kosong → unggah mati |
| `GATEWAY_INTERNAL_PORT` | `8081` | Listener internal |
| Batas (opsional) | 20 MB, 5 gambar, 10 titipan, 500 MB | Hanya bila diperlukan untuk test; nilai produksi sesuai GW22 |

## 5. Rencana kerja

### Fase 0 — Preflight (**STOP**)
`pytest` baseline; rancangan listener kedua di uvicorn/FastAPI (satu proses, dua app/port, atau alternatif) dan dampaknya ke healthcheck; rancangan streaming unggah dalam batas 256 MB; tabel pengendus magic bytes per jenis; skema migrasi; pilihan transkrip (§3.4); daftar test; usulan perubahan compose. Lalu **STOP**.

### Fase 1 — Migrasi + store
`hyera_uploads`, `hyera_message_attachments`, hak `hyera_gateway` dan n8n; `Store` + `PostgresStore` + fake store.

### Fase 2 — Endpoint publik
`POST /api/v1/uploads`, perluasan `POST /messages`, lampiran di `GET /jobs` dan riwayat, `me.capabilities.attachments/voice_notes` + `limits`.

### Fase 3 — Endpoint internal, dispatch, sweeper
Listener internal, unduh/hapus, field `attachments` di dispatch, sweeper titipan 24 jam, kuota.

### Fase 4 — Runbook, progres, penutupan (**STOP**)
`gateway-v0.3-deploy.md` (termasuk uji unggah 20 MB lewat Tailscale sebagai langkah wajib sebelum `GATEWAY_UPLOADS_ENABLED=1`), `gateway-v0.3-progress.md`, hasil `pytest`, commit. Tanpa push/merge/tag.

**Test minimal:** unggah tiap jenis + jenis palsu; > 20 MB (header dan streaming); kuota per perangkat dan total; idempotency unggah (sama/konflik/bersamaan); pesan 1 dokumen / 5 gambar / 6 gambar / campuran / lampiran milik perangkat lain / lampiran kedaluwarsa / dipakai dua kali; dispatch membawa `attachments` dan HMAC valid; internal: tanpa token, token salah, dari listener publik (404), job bukan `running` (404), hapus idempoten; sweeper 24 jam; kill switch; RAM: unggah 20 MB tidak menaikkan memori proses secara berarti (ukur kasar); semua test v0.1/v0.2 tetap lulus.

## 6. Kondisi berhenti

- Kontrak lama harus diubah agar fitur jalan.
- Butuh dependensi baru.
- Listener kedua tidak bisa dibuat tanpa mengubah cara container dijalankan secara besar → laporkan alternatif.
- Streaming 20 MB tidak bisa dijaga di bawah batas memori.
- Kontrak §3 tidak cukup untuk n8n (temuan dari agen workflow lewat supervisor).

## 7. Rollback

`GATEWAY_UPLOADS_ENABLED=0` (chat teks tetap); image `gateway-v0.2.0`; migrasi rollback menghapus dua tabel baru.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`pytest`, ukuran memori), keputusan yang diambil, dan satu pertanyaan bila butuh keputusan.
