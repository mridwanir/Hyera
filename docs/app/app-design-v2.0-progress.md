# `app-design-v2.0` "Aurora Hybrid" — Progres

Brief: [agent-prompt-app-design-v2.0.md](agent-prompt-app-design-v2.0.md). Branch: `claude/agent-prompt-baseline-reconciliation-36155d`.

| Tahap | Status |
| :--- | :--- |
| 0 — rekonsiliasi baseline | Disetujui 13 Des 2026 |
| A — Fondasi + Beranda + Chat | **Selesai dikerjakan, menunggu review (STOP)** |
| B — Planner + Activity | Belum |
| C — More + kluster | Belum |
| Penutupan (CHANGELOG paket) | Belum |

## Keputusan Tahap 0 (13 Des 2026)

1. Back dari Chat → layar asal; tanpa asal → Beranda; label "Kembali"; VQA-41 diperbarui. Inti R8 tetap.
2. Nav produksi Beranda · HYERA · Pengaturan; Planner dan Activity disembunyikan; "Lainnya" menunggu isi.
3. Batas lampiran mengikuti [gateway-v0.3-design.md §4](gateway-v0.3-design.md) (GW22): 1 dokumen, atau 1–5 foto, atau 1 voice note per pesan; 20 MB per berkas; voice note 2 menit (batas App). **Usulan sampai GW22 disetujui owner.** v1.4 (`4afa97b`) hanya rujukan perilaku D8–D10.
4. Default lain di laporan Tahap 0 diterima.

## Perbedaan eksplisit dari desain yang dirilis (`app-design-v1.3`)

| Area | Dirilis | v2.0 |
| :--- | :--- | :--- |
| Nav | Beranda, Chat, Pengaturan | Beranda, HYERA (tengah), Pengaturan |
| Chat | cabang shell; ← ke Beranda | rute di atas shell; ← ke layar asal; drawer |
| Beranda | avatar + "HYERA", tombol ke Chat | wordmark, kalimat tetap, kotak tulis dengan draf bersama, latar Aurora |
| Kotak tulis | teks + Kirim | + lampiran dan mic bila kapabilitas ada |
| Lampiran, suara, berbagi | tidak ada | D8, D9, D10 |
| Token | — | + `auroraMist`, `auroraBloom`, 3 ukuran; token lama tidak berubah |
| D1–D7, R5, VD-B22, konfirmasi | — | tidak berubah |

## Pilihan desain yang perlu dilihat saat review

- Tombol menu di kanan header, drawer dari kiri (mengikuti spesifikasi §3); tanpa geser dari tepi.
- Byte berkas baru keluar dari HP setelah Kirim.
- Voice note: ketuk mulai, ketuk berhenti (bukan tahan); Back saat merekam menghentikan, tidak membuang.
- Berbagi saat belum pairing: ditolak, isi tidak disimpan.
- Jenis lain (.docx dll.) ditolak (usulan GW24). Brief v2.0 §2 masih menyebut "simpan ke Drive": supervisor mohon selaraskan setelah GW24 diputuskan.

## P7 — Kebutuhan kontrak untuk supervisor

| Prioritas | Kebutuhan | Dipakai di | Sudah ada di rancangan `gateway-v0.3`? |
| :---: | :--- | :--- | :--- |
| P0 | `me.capabilities.attachments`, `voice_notes`; `limits.max_upload_bytes`, `max_images_per_message` | gating, teks batas | Ya (§4.4) |
| P0 | `POST /uploads` idempotent; kode penolakan + `safe_message` (besar, jenis, kuota, campuran) | D8/D9 | Ya (§4.1); daftar kode belum lengkap |
| P0 | `POST /messages` dengan `attachments`; `text` opsional | D8/D9 | Ya (§4.2) |
| P0 | Riwayat/job membawa `attachments` (jenis, nama, ukuran, mime) | bubble riwayat | Ya (§4.3) |
| P1 | **Durasi** voice note di metadata | "Voice note · m:ss" di riwayat | **Belum** |
| P1 | `transcript` di job dan riwayat | D9 | Ya, opsional (§4.3) |
| P1 | `reply_to_message_id` bersama `attachments` | D6 + D8 | **Belum disebut** |
| P1 | Cara App membuang titipan yang batal dikirim (batas 10 belum terpakai) | Batal unggah | **Belum** (hanya sapu 24 jam) |
| P1 | Kode khusus titipan kedaluwarsa saat `POST /messages` | "Pilih lagi" | **Belum** |
| P2 | `limits.max_voice_seconds` | batas 2 menit dari server | **Belum** |
| P2 | Teks keterangan untuk audio yang dipilih dari Berkas (boleh/tidak) | D8 | `text` opsional; perlu dipastikan |
| P2 | Konteks hari ini (mode/fokus, prioritas, acara berikutnya, konfirmasi tertunda, waktu data) | Beranda varian B | Belum ada rancangan |
| P3 | Feed aktivitas + status belum dibaca | pintasan Aktivitas | Slice B |

## Verifikasi Slice A

- Kontras: pasangan baru dihitung (warna solid dan komposit frosted), semua lulus; baris `added: "2.0"` di `design-tokens.json`.
- Prototipe `design/references/prototype-v2.0.html`: 360 dan 412 dp × terang/gelap × skala teks 1,0 dan 2,0 pada Beranda (2 varian × 4 state), Chat, drawer, sheet lampiran, baki, perekam, konfirmasi, sumber: tanpa overflow horizontal, tanpa tombol < 47 px, tanpa error console. Alur D8–D10 dan Back diuji otomatis dengan klik. Perbaikan setelahnya (kolom kartu, perekam 200%, tombol + saat penuh) dicek ulang pada 320, 360, dan 412 dp (bersih).
- **Belum:** Flutter/HP (VQA-60–74 NOT RUN), TalkBack, predictive back nyata, performa blur, lebar 320 dp, layar ≥ 840 (prototipe hanya HP), `flutter test`.
