# Brief agen workflow — Astrid v0.4.0 Tahap E "Sekretaris"

> Status brief: `BERJALAN` (semula: SIAP DIJALANKAN (ditulis supervisor 18 Desember 2026, keputusan owner 18 Des 2026). Lanjutan tahap A–D di [rencana-temuan-live-18-des.md](rencana-temuan-live-18-des.md). Aturan produk: [astrid.md §12](astrid.md).)

## 1. Tujuan

HYERA bertindak seperti **sekretaris**: tahu jam setiap acara, bereaksi bila acara bergeser, menyebut jam kosong nyata, dan menawarkan jam konkret untuk task yang belum terjadwal. Owner tidak membedakan "agenda", "tugas", dan "jadwal": jawabannya satu linimasa.

Contoh target (sintetis):

> **Jumat, 18 Des**
> • 08.00–14.00 Pelatihan (selesai lebih cepat dari jadwal 16.00)
> • 14.15–15.15 Kirim laporan uji (blok tugas)
> • 15.30–16.00 kosong
> Belum dijadwalkan: Uji alur Telegram — mau aku jadwalkan Senin 08.00–09.00?

## 2. Keputusan owner yang mengikat (18 Des 2026)

| # | Keputusan |
| :--- | :--- |
| E1 | Jam kantor **08.00–16.00 WIB** Senin–Jumat (bukan 09.00–17.00); libur nasional + cuti bersama tetap nol |
| E2 | Acara dilaporkan bergeser → susun ulang dulu, lalu **tawarkan** ubah event Calendar; ubah hanya setelah "ya" |
| E3 | Durasi blok bawaan **60 menit** bila estimasi belum ada; koreksi owner disimpan lewat `estimate_write` |
| E4 | Bahasa jam kosong nyata; jeda 10–15 menit antar kegiatan; malam hanya bila jam kantor penuh; batas 4 jam = peringatan "padat", bukan larangan |
| E5 | "Agenda/tugas/jadwal" = satu linimasa (event + blok HYERA + jam kosong + "Belum dijadwalkan") |

## 3. Pekerjaan

| Bagian | Isi | Temuan |
| :--- | :--- | :--- |
| E-a | Pengaturan Astrid: jendela 08–16, jeda 10–15 mnt, durasi bawaan 60, batas 4 jam jadi peringatan. Mesin `astrid_core.js`: keluaran **linimasa** (item berurutan: event, blok HYERA, kosong) + daftar belum terjadwal + usulan slot per task | E1, E3, E4 |
| E-b | Satu sumber perhitungan untuk semua jalur (hari ini, rentang, opsi hari berikutnya, Sabtu). Sabtu = opsi tambahan dengan perhitungan yang sama; Minggu tidak ditawarkan kecuali diminta | **F-ALANA-84** (kontradiksi "Sabtu 4 jam" vs "Sabtu tidak dihitung") |
| E-c | Blok HYERA dikenali juga dari `hyera_action_log` (event id hasil `create_calendar_event`) selain penanda; blok yang task-nya selesai tidak dihitung sibuk; saat task ditandai selesai dan masih punya blok mendatang → tawarkan hapus (konfirmasi) | **F-ALANA-85** (blok lama 19.00–21.00 tgl 18 Des tidak bisa dihapus dan tetap dihitung sibuk) |
| E-d | Alur "acara bergeser": override sementara (sudah ada, 81a) → linimasa baru → daftar dampak (jam kosong baru; blok HYERA tertabrak → usul geser; meeting lain tertabrak → peringatan) → tawarkan ubah event (81b, konfirmasi). Satu konfirmasi boleh memuat ubah event + geser beberapa blok | E2 |
| E-e | Tawaran jadwal: task tanpa jam → slot konkret pertama yang muat (60 mnt bawaan); "ya" → blok HYERA bertanda. Beberapa task sekaligus → satu konfirmasi multi-aksi | E3, E5 |
| E-f | PA: aturan prompt **satu linimasa** — pertanyaan "agenda/tugas/jadwal [hari ini/besok/minggu ini]" memanggil `daily_plan` (bukan hanya Google Tasks atau hanya Calendar) dan menjawab format §1. Dilarang menyebut jam kosong/kapasitas tanpa hasil tool | E5 |
| E-g | Proyeksi pesan proaktif ke App: bersihkan Markdown dengan pembersih yang **sama** seperti jawaban PA ke App (jangan membuat pembersih berbeda), di sub-workflow Project Proactive Message | tampilan `**tebal**` mentah di App |
| E-h | Morning Briefing memakai linimasa (agenda + blok + kosong) dengan maks 3 prioritas; tanpa istilah "kapasitas fokus" | E4, E5 |

## 4. Wewenang dan batas

- Boleh: mengubah Astrid Plan, PA (prompt + deskripsi tool + node terkait), Update/Create Calendar Event, Project Proactive Message, Morning Briefing, `astrid_core.js` + tes, pengaturan Astrid. Migrasi hanya bila benar-benar perlu (tulis SQL + rollback, owner menjalankan).
- Tidak boleh: menulis Calendar tanpa konfirmasi; mengubah event yang punya peserta lain; menyentuh Cluster Finance/Log Cashflow (wilayah sesi `v0.3.13`); push/merge/tag.
- Sebelum mengubah workflow: catat versi live; bila beda dari catatan terakhir (PA `4562745d`, Check-in `43034bbb`, Weekly Review `a97c0224`, Morning Briefing `3a8e48ba`) → STOP dan koordinasi.

## 5. Uji

- Offline: `astrid_core.js` + `test_astrid_*` (linimasa, pergeseran maju/mundur, tabrakan blok vs meeting, Sabtu konsisten di semua jalur, blok usang, durasi bawaan 60, jam kantor 08–16, libur). 0 panggilan model.
- Harness "OpenAI - uji agen", satu kasus per run, **maks 12 panggilan**: (1) "agenda aku hari ini apa?" → linimasa; (2) "tugas besok?" → linimasa besok, bukan daftar Google Tasks saja; (3) "acara X selesai 2 jam lebih cepat" → jam kosong + tawaran ubah event; (4) "acara X mundur 1 jam" → blok tertabrak diusulkan geser; (5) task tanpa jam → tawaran slot 60 mnt; (6) "Sabtu masih kosong?" konsisten dengan opsi hari berikutnya.
- Uji nyata Calendar hanya di tanggal kosong dengan event uji, hapus semua sesudahnya.

## 6. Alur dan STOP

1. **Fase 0:** baca blueprint §12 + kode sekarang, tulis rencana singkat (bagian E-a..E-h, workflow yang disentuh, urutan publish, risiko) → **STOP review supervisor**.
2. Kerjakan per kelompok: (E-a, E-b, E-c) → publish + lapor; (E-d, E-e, E-f) → publish + lapor; (E-g, E-h) → publish + lapor. Setiap publish: versi live + rollback dicatat.
3. Catat F-ALANA-84/85 di `docs/findings.md`; bukti di dokumen tahap E (boleh bagian baru di rencana-temuan-live-18-des.md).
4. Daftar uji live owner di akhir: linimasa hari ini/besok, acara selesai cepat, acara mundur, tawaran jadwal + "ya", Sabtu, briefing 07.30 di App tanpa `**`.

Setelah tahap E live dan lulus uji owner, **pengamatan 7 hari** (acceptance §8) dimulai; tag `v0.4.0` sesudahnya.
