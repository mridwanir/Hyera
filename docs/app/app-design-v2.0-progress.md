# `app-design-v2.0` "Aurora Hybrid" — Progres

Brief: [agent-prompt-app-design-v2.0.md](agent-prompt-app-design-v2.0.md). Branch: `claude/agent-prompt-baseline-reconciliation-36155d`.

| Tahap | Status |
| :--- | :--- |
| 0 — rekonsiliasi baseline | Disetujui 13 Des 2026 |
| A — Fondasi + Home + Chat | **Diterima 15 Des 2026** (revisi `55c26b1`, di-merge ke main `fcc996a`) |
| B — Planner + Activity | **Diterima 15 Des 2026** (`6f4169f`) |
| C — More + kluster | **Diterima 15 Des 2026** (`33bba47`) |
| Penutupan (CHANGELOG paket) | **Selesai dikerjakan 15 Des 2026, menunggu review (STOP)** |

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

## Keputusan owner 15 Des 2026 — header Chat (mengikat)

Menggantikan pilihan desain Slice A "tombol menu di kanan header" dan label ← "Kembali" di Chat (Tahap 0 nomor 1).

- Tombol menu di **kiri** header Chat; drawer terbuka dari kiri.
- **Tidak ada tombol Kembali** yang terlihat di header Chat; keluar lewat Back sistem (gestur/tombol navigasi).
- Back tidak berubah: tutup drawer dulu, lalu ke layar asal (tanpa asal → Home); draf, posisi, sesi tetap. Geser dari tepi untuk drawer tetap mati.
- Alasan owner: tombol di kanan dengan drawer dari kiri tidak harmonis.
- Layar detail tetap memakai ← (label "Kembali"); tidak termasuk keputusan ini.
- **Untuk agen App:** `chat_screen.dart` (header), test, dan golden perlu mengikuti.

## Perbedaan eksplisit dari desain yang dirilis (`app-design-v1.3`)

| Area | Dirilis | v2.0 |
| :--- | :--- | :--- |
| Nav | Beranda, Chat, Pengaturan | Home, Planner, HYERA, Activity, More; Pengaturan di More; rail lima tujuan di ≥ 840 |
| Back | Back di Pengaturan menutup App | Planner/Activity/More → Home; layar detail → pembukanya |
| Chat | ← "Kembali ke Beranda" | tanpa tombol Kembali; Back sistem ke layar asal; tombol menu di kiri, drawer dari kiri |
| Home | avatar + "HYERA", tombol ke Chat | wordmark, kalimat tetap, kartu "Segera hadir", kotak tulis dengan draf bersama, latar Aurora |
| Planner, Activity, Finance, Knowledge, Goals & Projects, Action History | tidak ada layarnya | placeholder "Segera hadir" + Mode contoh; susunan data nyata (baca saja) dirancang untuk nanti |
| Pengaturan | Tema, perangkat, tentang, Logout | + "Kurangi efek", "Tampilkan data contoh", "Privasi dan data"; Pengaturan jadi layar detail |
| Lampiran, suara, berbagi | tidak ada | D8, D9, D10 (muncul hanya bila kemampuan server aktif) |
| Material | permukaan solid, gradient latar | mesh statis + frosted satu grup backdrop, dengan padanan solid |
| Token | — | + `auroraMist`, `auroraBloom`, 3 ukuran; token lama tidak berubah |
| D1–D7, R5, VD-B22, konfirmasi | — | tidak berubah |

## Pilihan desain Slice A (diterima 15 Des 2026)

- Back di Planner/Activity/More → Home.
- Layar detail (Finance … Pengaturan) tanpa nav, dengan ←.
- Label nav dan nama modul berbahasa Inggris, isi berbahasa Indonesia.
- Frosted menyala bawaan (satu grup backdrop), dengan "Kurangi efek".
- "Buka Chat" di placeholder hanya untuk yang sudah bisa dijawab Core.
- ~~Tombol menu di kanan header, drawer dari kiri (sesuai `aurora-design-spec`)~~ diganti keputusan owner 15 Des 2026 (menu di kiri). Tetap: mitigasi kajian Q2, tanpa geser dari tepi.

## Pilihan desain Slice B (diterima 15 Des 2026)

- Tidak ada pemilih tanggal (spesifikasi Aurora §6 menyebutnya): cukup **Hari ini | Mendatang** (7 hari, dikelompokkan per tanggal). Lihat VD-B32.
- Planner versi pertama **baca saja**: tanpa kotak centang tugas, tanpa "Terima saran", tanpa ubah jadwal. Semua perubahan lewat Chat (VD-B31).
- Activity tanpa tombol Ya/Batal. Konfirmasi dari App dibuka ke kartu aslinya; konfirmasi dari Telegram hanya "Jawab di Telegram" (GW12).
- Filter "Belum dibaca" dan titik di nav hanya bila server memberi status baca.
- Begitu API suatu layar ada, layar itu menampilkan data nyata dan Mode contoh tidak berlaku lagi di sana.
- "Tambah lewat Chat" hanya membuka Chat dengan kotak tulis fokus; tanpa teks isian.

## Pilihan desain Slice C (diterima 15 Des 2026)

- Semua kluster **baca saja**; "Catat/Bahas di Chat" tanpa teks isian.
- Nominal Finance **tertutup bawaan** dan tertutup lagi setelah keluar; Mode contoh menampilkan angka fiktif.
- Knowledge tanpa buka/unduh berkas; ringkasan hanya bila server menyediakan.
- Action History tanpa ulang/batalkan; deep link hanya untuk tindakan dari App (GW12).
- Pengaturan: tambah grup "Data contoh" dan "Privasi dan data" (teks); tanpa bahasa, notifikasi, atau sakelar animasi.

### Ditunda, belum disetujui (keputusan supervisor 15 Des 2026)

| Hal | Alasan | Diputuskan kapan | Backlog |
| :--- | :--- | :--- | :--- |
| "Dengarkan" (TTS) | dependensi baru butuh izin owner; belum masuk rilis App mana pun | saat dijadwalkan ke rilis | VD-B26 |
| `FLAG_SECURE` di layar keuangan | **ditolak owner 19 Des 2026** (tangkapan layar diizinkan) | — | VD-B34 |

Keduanya tetap ada di desain dengan label "belum disetujui"; agen App **tidak** membangunnya.

## P7 — Kebutuhan kontrak terbuka (daftar penutupan)

Belum satu pun dirancang sebagai kontrak; tabel ini adalah kebutuhan, bukan API.

**Sudah ditutup:** gateway-v0.3 §4.4a (durasi voice note, balas + lampiran, `DELETE /uploads/{id}`, `410 upload_expired`), §4.4b R7 (kode penolakan unggah; teks dari `safe_message`), §4.4c (perilaku `409 upload_attached`, `DELETE` tak dikenal, key baru untuk unggah ulang).

| Prioritas | Kebutuhan | Dipakai di | Arah / catatan |
| :---: | :--- | :--- | :--- |
| P2 | `limits.max_voice_seconds` di `GET /me` | batas 2 menit (D9) | sekarang konstanta App |
| P2 | Konteks hari ini: mode/fokus, prioritas, acara berikutnya, konfirmasi tertunda, waktu data | kartu Home | API konteks gateway, belum dirancang (VD-B28) |
| P2 | Agenda (baca, per rentang tanggal): `id`, judul, mulai, selesai, sepanjang hari, jenis (acara/tugas/saran), `task_id`; prioritas hari ini; waktu data dan zona | Planner | sumber data agenda/blok waktu datang dari Astrid MVP |
| P2 | Tugas (daftar + detail): `id`, judul, status, tenggat, kanal asal, proyek | Planner, detail tugas | baca saja |
| P2 | Feed aktivitas berhalaman: `event_id` stabil (dedup), jenis, judul, ringkasan, teks penuh, waktu, status, `message_id` bila ada | Activity | API konteks gateway, belum dirancang; termasuk briefing/check-in yang kini hanya ke Telegram |
| P2 | Persetujuan di feed: kanal asal, status, masa berlaku, `message_id` kartu | detail aktivitas | tanpa endpoint jawab baru (GW12) |
| P3 | Status baca (`unread`, tandai dibaca) | filter dan titik nav | tanpa ini keduanya disembunyikan |
| P3 | Muat riwayat sampai pesan tertentu (`message_id`) | "Buka di Chat" / "Lihat di Chat" | untuk pesan yang belum termuat |
| P3 | Keuangan (baca): ringkasan per periode, kategori, transaksi (daftar + detail), portofolio dengan waktu harga, status sumber `ok`/`partial`/`empty_source`/`error` | Finance | total dihitung server |
| P3 | Pengetahuan: daftar dan detail dokumen/catatan, cari, ringkasan opsional; tanpa URL | Knowledge | dari Drive `Hyera` + Brain Dump |
| P3 | Proyek dan target: milestone, langkah berikutnya, hambatan, bukti, waktu data | Goals & Projects | sumber data belum ada di Core |
| P3 | Riwayat tindakan berhalaman: ID, jenis, waktu, status, kanal asal, rincian tersamar, `message_id` bila ada | Action History | kandidat sumber `hyera_action_log` |
| P3 | Kontrak tulis (selesai, jadwal ulang, terima saran) dengan konfirmasi | Planner | tidak dirancang (VD-B31) |

## Untuk agen App

- Urutan yang disarankan: shell lima tujuan + placeholder + Mode contoh + Pengaturan (tanpa kontrak baru); lampiran/voice/berbagi bersama `gateway-v0.3`; susunan data nyata per layar setelah API-nya ada.
- Ikuti gateway-v0.3 §4.4b–§4.4c: job berlampiran dipantau sampai 420 detik; pilih ulang berkas memakai `Idempotency-Key` baru.
- Lokalisasi ID/EN belum disetujui (VD-B03): pakai teks ID.

## Yang belum diverifikasi (seluruh paket)

Semua bukti berasal dari prototipe HTML. VQA-60–96 **NOT RUN** di App: belum diuji di Flutter/HP, TalkBack, predictive back nyata, performa, dan layar ≥ 840.

## Verifikasi Slice C

- Prototipe: 1.080 pemeriksaan di pane browser (3 lebar × 2 tema × 3 skala × 8 keadaan; More, empat modul, 11 detail item, Pengaturan): tanpa gulir samping atau tombol/kolom < 48 dp; tanpa error.
- Alur lulus: nominal tertutup → tampil → tertutup lagi setelah keluar; Back detail → Chat bertahap; cari cocok/tidak cocok; deep link riwayat hanya untuk App; Logout batal/ya; "Dengarkan" berhenti saat keluar Chat; Mode contoh tanpa aksi.
- **Belum:** Flutter/HP (VQA-87–96 NOT RUN), TalkBack, predictive back nyata, layar ≥ 840, suara sungguhan (TTS hanya simulasi tampilan).

## Verifikasi Slice B

- Prototipe (`prototype-v2.0.html`, kontrol baru "Planner & Activity: data server"): 540 pemeriksaan di pane browser — 320/360/412 dp × terang/gelap × skala 1,0/1,3/2,0 × keadaan (placeholder, contoh, data, memuat, kosong, sebagian gagal, basi, offline), termasuk detail tugas dan aktivitas: tanpa gulir samping, label nav terpotong, atau tombol < 48 dp (animasi dimatikan saat mengukur); tanpa error.
- Alur lulus: persetujuan → fokus di kartu Chat → Ya → Back ke detail dengan status "Disetujui"; konfirmasi Telegram tanpa tombol; Back mempertahankan segmen Mendatang; Mode contoh tanpa aksi.
- Tanpa token, warna, atau ikon baru.
- **Belum:** Flutter/HP (VQA-78–86 NOT RUN), TalkBack, predictive back nyata, layar ≥ 840.

## Verifikasi Slice A

- Kontras: pasangan baru dihitung (warna solid dan komposit frosted), semua lulus; baris `added: "2.0"` di `design-tokens.json`.
- Prototipe `design/references/prototype-v2.0.html` (revisi): diuji di browser (localhost): 320/360/412 dp × terang/gelap × skala 1,0/1,3/2,0 × placeholder/mode contoh, semua layar termasuk drawer: tanpa overflow, label nav terpotong, atau tombol < 48 dp (animasi dimatikan saat mengukur); alur Back, draf, drawer, mode contoh tanpa aksi, "Kurangi efek", dan `410 upload_expired` lulus; tanpa error konsol.
- **Belum:** Flutter/HP (VQA-60–77 NOT RUN), TalkBack, predictive back nyata, performa di HP, layar ≥ 840 (prototipe hanya HP), `flutter test`.
