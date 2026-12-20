# 📈 Progres `gateway-v0.3.0` — Berkas dan Voice Note dari App

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 15 Des 2026 (tag `gateway-v0.3.0`) · **RELEASED** `gateway-v0.3.0` (15 Desember 2026): di-merge supervisor, deploy owner sesuai runbook, smoke test lulus |
| Branch | `feat/gateway-v0.3.0` (dibuat dari `baaa7fc`; Revisi 2 `db1e1b0` ada di `main`, belum di-merge ke branch ini) |
| Acuan | [desain](gateway-v0.3-design.md) §4 + §4.4a + §4.4b, [brief](agent-prompt-gateway-v0.3.0.md), [runbook](gateway-v0.3-deploy.md) |

## Yang dikerjakan

| Fase | Isi |
| :--- | :--- |
| 1 | Migrasi `gateway_v0.3_001_uploads` + rollback; `Store`, `PostgresStore`, fake store; retensi metadata |
| 2 | `POST`/`DELETE /api/v1/uploads` (streaming, endus magic bytes, kuota, laju, idempotency); `POST /messages` berlampiran; lampiran di job dan riwayat; `me.capabilities` + `limits` |
| 3 | Listener internal (`internal.py`, `server.py`), dispatch `attachments`, sapu 24 jam + berkas yatim, batas job 420 dtk, CLI `sweep-uploads` dan `serve`, `Dockerfile` |
| 4 | Runbook, progres, README |

Tidak ada dependensi baru. `docker-compose.yml`, `.env`, `workflows/`, `apps/**`, dan dokumen desain tidak diubah.

## Bukti

| Uji | Hasil |
| :--- | :--- |
| Baseline sebelum perubahan | 270 lulus, 43 dilewati |
| `pytest` tanpa database | 360 lulus, 54 dilewati |
| `pytest` dengan `postgres:16-alpine` sementara | **414 lulus, 0 dilewati** |
| Memori Python saat unggah 20 MiB (tracemalloc, ASGI per potongan) | puncak **0,93 MiB** |
| `serve()` sungguhan (Windows) | `curl` 21 MiB → `413` terbaca klien; `SIGTERM` → kedua server berhenti bersih |

**Belum diuji:** build image Docker (`python:3.12-slim` tidak ada di laptop; test jalan di Python 3.14); RAM container (`docker stats`); Postgres 17 server; volume dan jaringan `hyera-net`; batas unggah Tailscale Serve; integrasi dengan n8n `v0.3.12`.

Dua test lama diperbarui hanya untuk `voice_notes`/`limits` (R9); fixture `v1_*.json` tidak diubah. Fixture Postgres lama ikut memasang migrasi v0.3.

## Keputusan saat implementasi (perlu ditinjau supervisor)

| # | Hal | Pilihan |
| :--- | :--- | :--- |
| K1 | Titipan yang sudah terikat (`DELETE /uploads`, atau dipakai di pesan lain) | `409 upload_attached` (`retryable: false`); kode baru, belum ada di kontrak |
| K2 | `DELETE /uploads` untuk ID tak dikenal atau milik perangkat lain | `404 not_found`; yang sudah terbuang tetap `204` |
| K3 | `GET /jobs` | Field `attachments` (metadata) ditambahkan. Respons job tidak punya `text` pesan owner, jadi label R5 hanya muncul di riwayat |
| K4 | Label audio | Selalu `Pesan suara`, juga untuk berkas audio `type: attachment` (jenis pesan tidak disimpan) |
| K5 | `DELETE` internal untuk titipan yang belum terikat | `204` tanpa menghapus |
| K6 | Unggah ulang (key + isi sama) sesudah titipan terhapus/kedaluwarsa | `200` dengan `upload_id` lama; `POST /messages` lalu menjawab `410` dan App harus memakai key baru |
| K7 | `type: text` dengan `attachments: []` | diterima (dianggap tanpa lampiran) |
| K8 | XLS dikenali dari nama stream `Workbook`/`Book`; XLSX bermakro dan direktori ZIP > 2000 entri ditolak `415` | |

## Catatan untuk agen lain

- **App:** polling App berhenti ±200 dtk (desain v0.2 §4.7), sedangkan job berlampiran boleh 420 dtk. `app-v0.3.x` perlu batas lebih panjang untuk job berlampiran. Unggah ulang sesudah `410` memakai `Idempotency-Key` baru.
- **Core `v0.3.12`:** unduh semua lampiran di awal (R6); `404` berarti job tidak lagi `running` atau titipan kedaluwarsa; transkrip ditulis ke `hyera_message_attachments` (`message_id`, `position = 0`) sebelum atau bersamaan dengan status job; maks 16000 karakter.
