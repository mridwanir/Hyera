# Tahap E "Sekretaris" — rencana Fase 0 (18 Desember 2026)

Status: `HISTORIS` (rencana dijalankan 19 Des 2026; hasil di [astrid.md §12](astrid.md) dan `F-ALANA-84`..`92` di [findings.md](../findings.md)) · menunggu review supervisor. Belum ada workflow atau kode yang diubah. Branch sudah disinkronkan dengan main (merge `6774ee9`).

## 1. Temuan dari kode sekarang

- `tests/alana/astrid_core.js` (730 baris, `buildPlan`) menghitung `computeCapacity` (jendela 09–17, buffer 25%, batas 240 menit), `suggestBlocks`/`suggestEvening` (blok 60–90 menit), `nextCapacityDays` (hari kerja dulu, Sabtu opsi tambahan), dan teks "kapasitas fokus". Keluaran saat ini bukan linimasa.
- Jam kerja ada di tabel `hyera_astrid_settings` (key `capacity`) dan `DEFAULT_CAP` di kode. Mengubah ke 08–16 cukup lewat UPDATE data + default kode; **tidak perlu migrasi skema**.
- Blok HYERA dikenali hanya dari `isHyeraBlock` (penanda `extendedProperties` atau awalan `[HYERA-BLOK]`). Blok lama tanpa penanda tidak dikenali (akar F-ALANA-85).
- F-ALANA-84: kalimat "Sabtu 4 jam" (dari `nextCapacityDays`) dan "Sabtu tidak dihitung" (dari jalur hari/rentang) lahir dari dua jalur hitung berbeda.

## 2. Rencana per bagian

| Bagian | Rencana | Yang disentuh |
|---|---|---|
| E-a | Default 08:00–16:00, jeda 10–15 menit menggantikan buffer persen, blok bawaan 60 menit, batas 4 jam jadi peringatan "padat". Fungsi baru `buildTimeline(day)` → item berurutan `{type: event/blok/kosong, start, end, label}` + `unscheduled[]` + usulan slot per task (slot pertama yang muat). Teks hasil memakai format brief §1. | `astrid_core.js`, tes, Astrid Plan (kode), UPDATE `hyera_astrid_settings` |
| E-b | Satu fungsi hitung per hari (`dayTimeline`) dipakai jalur hari ini, rentang, hari berikutnya, dan Sabtu. Sabtu = hari opsi dengan fungsi yang sama; Minggu hanya bila diminta. Menghapus dua jalur terpisah. | `astrid_core.js`, tes, Astrid Plan |
| E-c | Blok dikenali juga dari `hyera_action_log` (event id hasil `create_calendar_event`): Astrid Plan menambah satu query baca ke log lalu `isHyeraBlock` menerima set id. Blok yang task-nya selesai tidak dihitung sibuk (cocokkan lewat `task_id` di penanda/log). Saat task ditandai selesai dan masih punya blok mendatang → tawarkan hapus lewat `update_calendar_event` (konfirmasi). | Astrid Plan (query log), `astrid_core.js`, deskripsi tool PA |
| E-d | Alur acara bergeser: override 81a → linimasa baru → daftar dampak (jam kosong baru, blok HYERA tertabrak → usul geser, meeting lain tertabrak → peringatan) → tawarkan ubah event. Satu konfirmasi memuat ubah event + geser beberapa blok. Update Calendar Event sudah mendukung konfirmasi gabungan; yang baru: usulan dampak dari core dan batch lintas blok. | `astrid_core.js`, Update Calendar Event (cek batch), PA (deskripsi) |
| E-e | Tawaran jadwal: task tanpa jam → slot konkret; "ya" → blok HYERA bertanda lewat Create Calendar Event; beberapa task sekaligus → satu konfirmasi multi-aksi. Koreksi durasi lewat `estimate_write` (sudah ada). | Create Calendar Event (cek multi-aksi), PA |
| E-f | Prompt PA: aturan satu linimasa ("agenda/tugas/jadwal" memanggil `daily_plan`, format §1, dilarang menyebut jam kosong/kapasitas tanpa hasil tool), hapus rujukan "kapasitas fokus" di prompt dan deskripsi tool. | PA (prompt + deskripsi `daily_plan`) |
| E-g | Pembersih Markdown di sub-workflow Project Proactive Message memakai **fungsi yang sama** dengan jawaban PA ke App. Langkah pertama: temukan node pembersih di jalur jawaban PA, lalu pakai ulang kodenya (tidak membuat versi baru). | Project Proactive Message |
| E-h | Morning Briefing memakai linimasa (agenda + blok + kosong), maks 3 prioritas, tanpa kata "kapasitas fokus". Keluaran dari Astrid Plan; Morning Briefing hanya menyesuaikan penyusun teks. | Morning Briefing |

## 3. Urutan publish dan versi dasar

Kelompok 1 (E-a, E-b, E-c): Astrid Plan → lapor. Kelompok 2 (E-d, E-e, E-f): Update/Create Calendar Event bila perlu, lalu PA → lapor. Kelompok 3 (E-g, E-h): Project Proactive Message, lalu Morning Briefing → lapor.

Versi live dasar yang harus cocok sebelum tiap perubahan: PA `4562745d`, Check-in `43034bbb`, Weekly Review `a97c0224`, Morning Briefing `3a8e48ba`, Astrid Plan `06c7c8b6`, Update Calendar Event `b6269be4`, Create Calendar Event `19a9d280`, Project Proactive Message `4be9f430`. Bila beda, STOP dan koordinasi. Rollback tiap publish = versi dasar ini.

## 4. Uji

- Offline (0 panggilan model): linimasa, pergeseran maju/mundur, tabrakan blok vs meeting, Sabtu konsisten di semua jalur, blok usang, durasi bawaan 60, jam kantor 08–16, libur. Tes lama (62 + 31) diperbarui karena asumsi 09–17 dan "kapasitas" berubah; perubahan tiap ekspektasi dicatat.
- Harness satu kasus per run, maks 12 panggilan = 6 kasus brief §5 (tiap kasus 2 panggilan model: pemilihan tool + jawaban).
- Uji Calendar nyata hanya di tanggal kosong (kandidat 30 Des 2026) dengan event uji, dihapus sesudahnya.

## 5. Risiko

1. **Prompt PA** diubah di kelompok 2 sekaligus dengan perilaku `daily_plan` yang berubah; risiko regresi jawaban. Mitigasi: harness 6 kasus sebelum publish dan rollback PA `4562745d`.
2. **Tes lama** mengunci perilaku kapasitas; menggantinya wajib disertai alasan per tes agar tidak menutupi regresi.
3. **Blok lama dari log** bisa salah mengenali event yang kemudian diedit owner. Aturan: log hanya menambah daftar id; hapus tetap lewat konfirmasi dan pengecekan ulang event.
4. **Morning Briefing** berjalan 07.30; publish kelompok 3 dilakukan hanya bila ada celah sebelum jadwal berikutnya dan rollback siap.
5. Proyeksi App (E-g): pembersih berbeda antara jalur PA dan proaktif adalah penyebab `**` mentah; memakai kode yang sama menghindari selisih.

## 6. Pertanyaan untuk supervisor

1. Batas blok maksimum 90 menit (`block_max`) tetap dipakai untuk menggabung task bila estimasi ≥ 60, atau semua blok bawaan 60 menit saja?
2. Malam 19.00–21.00 ("hanya bila jam kantor penuh") tetap berlaku untuk Sabtu juga?
