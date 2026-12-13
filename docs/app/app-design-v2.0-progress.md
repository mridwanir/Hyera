# `app-design-v2.0` "Aurora Hybrid" — Progres

Brief: [agent-prompt-app-design-v2.0.md](agent-prompt-app-design-v2.0.md). Branch: `claude/agent-prompt-baseline-reconciliation-36155d`.

| Tahap | Status |
| :--- | :--- |
| 0 — rekonsiliasi baseline | Disetujui 13 Des 2026 |
| A — Fondasi + Home + Chat | Diterima dengan revisi 13 Des 2026; **revisi selesai dikerjakan, menunggu review (STOP)** |
| B — Planner + Activity | Belum |
| C — More + kluster | Belum |
| Penutupan (CHANGELOG paket) | Belum |

## Keputusan Tahap 0 (13 Des 2026)

> Nomor 2 dan 3 sudah diganti oleh "Revisi Slice A" di bawah.

1. Back dari Chat → layar asal; tanpa asal → Beranda; label "Kembali"; VQA-41 diperbarui. Inti R8 tetap.
2. Nav produksi Beranda · HYERA · Pengaturan; Planner dan Activity disembunyikan; "Lainnya" menunggu isi.
3. Batas lampiran mengikuti [gateway-v0.3-design.md §4](gateway-v0.3-design.md) (GW22): 1 dokumen, atau 1–5 foto, atau 1 voice note per pesan; 20 MB per berkas; voice note 2 menit (batas App). **Usulan sampai GW22 disetujui owner.** v1.4 (`4afa97b`) hanya rujukan perilaku D8–D10.
4. Default lain di laporan Tahap 0 diterima.

## Revisi Slice A (keputusan owner 13 Des 2026)

Menggantikan keputusan Tahap 0 nomor 2 dan 3.

1. Nav produksi lima tujuan Home · Planner · HYERA · Activity · More; Pengaturan di More.
2. Area tanpa data: placeholder "Segera hadir" + Mode contoh (sakelar mati bawaan), untuk Home, Planner, Activity, kluster More.
3. Chat ditulis sebagai perilaku (layar penuh tanpa nav, Back ke asal, draf/posisi/sesi tetap); implementasi mengikuti kajian kelayakan pola B.
4. Material: mesh statis; frosted hanya satu grup backdrop per layar; tanpa blur per kartu/baris; tanpa mesh beranimasi; sakelar "Kurangi efek".
5. Batas dan kontrak mengikuti gateway-v0.3 §4 dan §4.4a.

## Perbedaan eksplisit dari desain yang dirilis (`app-design-v1.3`)

| Area | Dirilis | v2.0 |
| :--- | :--- | :--- |
| Nav | Beranda, Chat, Pengaturan | Home, Planner, HYERA, Activity, More; Pengaturan di More |
| Chat | ← ke Beranda | ← ke layar asal; drawer |
| Home | avatar + "HYERA", tombol ke Chat | wordmark, kalimat tetap, kartu "Segera hadir", kotak tulis dengan draf bersama, latar Aurora |
| Modul tanpa data | tidak ada layarnya | placeholder + Mode contoh |
| Pengaturan | Tema, perangkat | + "Kurangi efek", "Tampilkan data contoh" |
| Lampiran, suara, berbagi | tidak ada | D8, D9, D10 |
| Token | — | + `auroraMist`, `auroraBloom`, 3 ukuran; token lama tidak berubah |
| D1–D7, R5, VD-B22, konfirmasi | — | tidak berubah |

## Pilihan desain yang perlu dilihat saat review

- Back di Planner/Activity/More → Home (dulu Back di Pengaturan menutup App).
- Layar detail (Finance … Pengaturan) tanpa nav, dengan ←.
- Label nav dan nama modul berbahasa Inggris (mengikuti spesifikasi), isi berbahasa Indonesia.
- Frosted menyala secara bawaan (satu grup backdrop); "Kurangi efek" mematikan blur dan latar Aurora.
- "Buka Chat" di placeholder hanya untuk yang sudah bisa dijawab Core (agenda, tugas, keuangan, dokumen).
- Tombol menu di kanan header, drawer dari kiri. Kajian kelayakan Q2 menilai ini tidak lazim; belum diubah.

## P7 — Kebutuhan kontrak untuk supervisor

Ditutup oleh gateway-v0.3 §4.4a (Revisi 1): durasi voice note, balas + lampiran, `DELETE /uploads/{id}`, `410 upload_expired`.

| Prioritas | Kebutuhan terbuka | Dipakai di | Keterangan |
| :---: | :--- | :--- | :--- |
| P2 | Daftar kode penolakan unggah + `safe_message` (besar, jenis, kuota, campuran) | D8/D9 | §4.1 belum merinci semuanya |
| P2 | `limits.max_voice_seconds` | batas 2 menit | sekarang konstanta App |
| P2 | Konteks hari ini (mode/fokus, prioritas, acara berikutnya, konfirmasi tertunda, waktu data) | kartu Home | belum ada rancangan |
| P2 | Data agenda dan tugas (baca) | Planner | Slice B |
| P2 | Feed aktivitas + status belum dibaca | Activity | Slice B |
| P3 | Keuangan, pengetahuan, proyek, riwayat tindakan | kluster More | Slice C |

## Verifikasi Slice A

- Kontras: pasangan baru dihitung (warna solid dan komposit frosted), semua lulus; baris `added: "2.0"` di `design-tokens.json`.
- Prototipe `design/references/prototype-v2.0.html` (revisi): diuji di browser (localhost): 320/360/412 dp × terang/gelap × skala 1,0/1,3/2,0 × placeholder/mode contoh, semua layar termasuk drawer: tanpa overflow, label nav terpotong, atau tombol < 48 dp (animasi dimatikan saat mengukur); alur Back, draf, drawer, mode contoh tanpa aksi, "Kurangi efek", dan `410 upload_expired` lulus; tanpa error konsol.
- **Belum:** Flutter/HP (VQA-60–77 NOT RUN), TalkBack, predictive back nyata, performa di HP, layar ≥ 840 (prototipe hanya HP), `flutter test`.
