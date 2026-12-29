# 🎯 HYERA Core v0.4 Astrid — Blueprint MVP "Executive Morning"

| Atribut | Keterangan |
| :--- | :--- |
| Status | `BERJALAN` · **Live, belum di-tag:** tahap A–E live per 19 Des 2026, observasi 21–27 Des 2026, tag `v0.4.0` sesudahnya ([status.md](../status.md)). Semula: rancangan supervisor 15 Des 2026, keputusan AS1–AS5 disetujui owner 15 Des 2026. Detail teknis dipastikan di Fase 0 agen workflow ([brief](agent-prompt-v0.4.0.md)) |
| Masukan desain | `HYERA-COLLAB-017` (ChatGPT Design Lab, 15 Des 2026), diterapkan di §10 |
| Dasar | [ADR-ROADMAP-001](../roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md) (D1, D4), roadmap [era-0.md §6.4](../roadmap/era-0.md), keputusan owner D1–D5 (12 Des 2026) |
| Rilis | `v0.4.0` "Executive Morning" (lihat §2 pemetaan micro-goal), **diperluas 18 Des 2026 menjadi "Astrid Sekretaris" (§12)**: tag menunggu tahap E + pengamatan 7 hari |

## 1. Tujuan

Owner bangun pagi dan HYERA sudah menjawab: **apa yang dikerjakan hari ini, kenapa, dan berapa lama**, berdasarkan task, agenda, dan proyek yang sedang berjalan. Ini fondasi planning system dengan model data siap multi-proyek; HYERA adalah proyek pertama di registry.

**MVP = baca + saran.** HYERA tidak menulis kalender dan tidak mengubah task tanpa konfirmasi yang sudah ada.

## 2. Pemetaan ke roadmap

Roadmap memakai nomor micro-goal `v0.4.0`–`v0.4.5`. MVP mengambil bagian minimum dari empat micro-goal dan dirilis sebagai **satu tag `v0.4.0`**; sisa micro-goal tetap di roadmap untuk rilis Astrid berikutnya (tanpa penomoran ulang).

| Bagian MVP | Micro-goal roadmap | Isi MVP | Ditunda |
| :--- | :--- | :--- | :--- |
| A — Registry | `v0.4.2` Goal & Project Registry | Tabel proyek + item (milestone/next action), tool baca, tambah/ubah lewat chat ber-konfirmasi, HYERA sebagai data awal | Goal terstruktur, dependency graph penuh, progres otomatis dari task |
| B — Rencana harian | `v0.4.0` Daily Planning + `v0.4.3` Prioritization | Morning Briefing versi rekomendasi: 3 prioritas beralasan, item terblokir, agenda tetap | Dossier pra-meeting H-30, ekstraksi komitmen dari chat |
| C — Saran blok waktu | `v0.4.1` Calendar Conflict & Time Blocking | Saran slot kosong dengan buffer dan batas kapasitas, tanpa menulis kalender | Menulis kalender, integrasi kalender tambahan |
| D — Status proyek berbasis bukti | (Brianna `v1.3.0` awal, read-only) | "Status HYERA?" dijawab dari tag Git, `docs/status.md`, dan versi workflow live | Repo lain, issue/PR/CI |

## 3. Sumber data dan otoritas

| Data | Otoritas | Registry menyimpan |
| :--- | :--- | :--- |
| Status komitmen personal | Google Tasks | hanya `task_ref` |
| Agenda | Google Calendar | tidak menyimpan; dibaca saat menyusun rencana |
| Status rilis HYERA | Git tag, `docs/status.md`, versi workflow n8n live | hanya `evidence_ref` |
| Proyek, milestone, next action, blocker | **Registry** (diisi owner lewat chat; App menyusul) | ya |

**0 konflik status** antara registry dan Google Tasks: registry tidak pernah menyimpan status task tandingan.

## 4. Model data (usulan, dipastikan di Fase 0)

Postgres yang sama dengan memori HYERA (Supabase), dua tabel, migrasi dijalankan owner.

| Tabel | Kolom MVP |
| :--- | :--- |
| `hyera_projects` | `project_id`, `name`, `goal_text`, `priority` (1–3), `status` (`active`/`blocked`/`done`), `blocker_text`, `evidence_ref`, `last_reviewed_at`, `created_at`, `updated_at` |
| `hyera_project_items` | `item_id`, `project_id`, `kind` (`milestone`/`next_action`), `title`, `due_date` (opsional), `priority`, `status`, `blocked_by_item_id` (opsional, satu kolom "menunggu item X"), `task_ref` (opsional), `estimated_minutes` (opsional), `created_at`, `updated_at` |

Tanpa asumsi "satu proyek" di kode: setiap item membawa `project_id`. Kolom yang ditunda (goal terstruktur, execution type human/agent, relasi engineering job) **tidak** dibuat sekarang.

## 5. Mesin prioritas dan kapasitas (deterministik)

Peringkat dihitung **kode**, model hanya menulis kalimat penghubung (pelajaran pesan proaktif, `F-ALANA-60`).

- **Masukan:** task Google Tasks (tenggat, terlambat), item registry (prioritas proyek, tenggat milestone, status, blocker), agenda hari ini.
- **Aturan awal:** terlambat > jatuh tempo hari ini > milestone ≤ 7 hari > prioritas proyek > sisanya. Item `blocked` **tidak pernah** disarankan dijadwalkan; ditampilkan terpisah dengan alasannya.
- **Alasan** tiap prioritas berasal dari field data (mis. "tenggat hari ini", "milestone v0.4.0 tinggal 3 hari"), bukan karangan model.
- **Kapasitas (usulan default, diputuskan owner):** jendela kerja 09.00–17.00 WIB Senin–Jumat; maks **4 jam** blok fokus per hari; buffer minimal **25%** dari waktu luang; blok 60–90 menit; tidak menyarankan di atas agenda yang ada. Disimpan sebagai pengaturan yang bisa diubah owner.

## 6. Keluaran

- **Morning Briefing** (Telegram, dan App lewat riwayat chat) diganti versi rekomendasi, mengikuti preferensi owner: sapaan satu baris, daftar pendek, tanpa header berulang, format tanggal konsisten, pengingat keuangan lembut. Rancangan UX dari Design Lab ChatGPT (`HYERA-COLLAB-016` §5) dipakai bila sudah diterima; bila belum, pakai format ringkas yang sekarang.
- **Pertanyaan chat:** "apa yang harus kukerjakan hari ini?", "status proyek HYERA?", "tambah next action …" (ber-konfirmasi).
- **App Home/Planner** belum diisi di MVP (butuh API konteks gateway; dirancang sesudah data Astrid ada).

## 7. Gate dan prasyarat

| Prasyarat | Status 15 Des 2026 |
| :--- | :--- |
| `F-ALANA-11` validasi `action_type` | Resolved `v0.3.11` |
| `F-ALANA-58` rujukan reply ("geser yang itu") | D1 live `v0.3.10`; **perlu verifikasi dari App** sebelum rescheduling lewat percakapan |
| Konfirmasi tulis registry | Pola konfirmasi `v0.3.7`/`v0.3.11` dipakai ulang |
| Akses Git read-only untuk bagian D | Belum ada; usulan: token GitHub *fine-grained* read-only untuk satu repo, dibuat owner sebagai kredensial n8n |
| Biaya uji model | Harness wajib kredensial `OpenAI - uji agen`, satu kasus per jalan Agent, batas panggilan (ADR-LLM-001, D2) |

## 8. Acceptance `v0.4.0` (dari ADR-ROADMAP-001)

- 7 hari berturut-turut briefing terkirim; owner menilai "berguna" ≥ 5 dari 7 hari.
- Setiap prioritas punya alasan yang bisa ditelusuri ke data.
- 0 saran blok waktu bertabrakan dengan agenda; 0 item terblokir disarankan dijadwalkan; saran tidak melebihi kapasitas harian dan menyisakan buffer.
- 0 konflik status antara registry dan Google Tasks.
- Status proyek HYERA cocok 100% dengan tag Git dan versi live pada 10 pertanyaan uji.
- Uji multi-proyek dengan **proyek sintetis hanya di harness**, tidak di registry live.

## 9. Keputusan owner (disetujui 15 Desember 2026)

| # | Hal | Usulan supervisor |
| :--- | :--- | :--- |
| AS1 | Angka kapasitas §5 | Default di §5; bisa diubah kapan saja |
| AS2 | Registry diisi lewat chat dengan konfirmasi | Ya (tambah/ubah/tandai selesai; hapus = arsip) |
| AS3 | Token GitHub read-only untuk bagian D | Ya, *fine-grained*, hanya repo HYERA, izin `Contents: read`, masa berlaku 90 hari |
| AS4 | Rilis satu tag `v0.4.0` untuk MVP | Ya (bagian A–D dengan STOP per bagian) |
| AS5 | Morning Briefing lama diganti versi rekomendasi | Ya, dengan rollback ke versi lama |

## 10. Aturan tambahan dari Design Lab (`HYERA-COLLAB-017`, keputusan supervisor 15 Des 2026)

| Hal | Aturan MVP |
| :--- | :--- |
| Jumlah prioritas | **Maksimum 3, tidak wajib 3.** Tanpa item siap: tawarkan menyusun fokus bersama, jangan mengarang. Bila banyak terlambat/terblokir: sebut jumlah yang benar, detail saat diminta |
| Item terblokir | Tidak dijadwalkan. **Next action yang membuka blocker** (statusnya siap) boleh direkomendasikan dan naik satu tingkat di kelompok urgensinya |
| Tenggat | Berbasis tanggal WIB: tenggat hari ini = "jatuh tempo hari ini", **terlambat = tenggat < hari ini**. Bila Google Tasks memberi jam, pakai jam itu |
| Kapasitas | `min(batas fokus 240 mnt, jendela 09.00–17.00 − agenda − istirahat − buffer)`; agenda dan istirahat digabung sebagai **union interval** (tanpa pengurangan ganda). Istirahat bawaan 12.00–13.00 WIB. Buffer ≥ 25% waktu luang, dibagi 10–15 menit per transisi |
| Kalender gagal dimuat | **Tidak menyarankan blok waktu** (jangan menyimpulkan jam kosong); briefing menyebut sumber yang gagal |
| Durasi tidak diketahui | Label "estimasi belum ada"; tidak menghitung total pasti; owner boleh mengoreksi (`estimated_minutes`) |
| Briefing pagi | Prioritas + alasan + agenda + kapasitas; **blok waktu tidak wajib** di pesan proaktif, tersedia saat diminta ("tampilkan saran blok waktunya") |
| Penyimpanan saran | MVP **tidak menyimpan** saran atau penolakan: dihitung ulang setiap diminta, selalu berlabel "saran, bukan jadwal". "Jangan sarankan lagi hari ini" → backlog |
| Geser saran vs ubah komitmen | "Geser yang itu" ambigu → tanyakan: geser saran saja (tanpa write) atau ubah tenggat task (konfirmasi tulis yang sudah ada, before/after). Agenda kalender tidak pernah digeser |
| Konfirmasi registry | Pola konfirmasi deterministik yang ada (pratinjau dari sistem, Ya/Batal di kanal asal), `action_type` khusus registry yang divalidasi seperti `F-ALANA-11`; menandai milestone selesai tidak menutup proyek atau task |
| Planner "Mendatang" (App, nanti) | Besok sampai H+7, terpisah dari "Hari ini" |
| Keadaan | Kosong terverifikasi, sebagian, basi/offline, kelebihan kapasitas, semua terblokir, estimasi kosong, reply ambigu: perilaku mengikuti tabel `HYERA-COLLAB-017` §I |
| App | Read model untuk Home/Planner/Goals & Projects dirancang **sesudah** data Astrid ada (kontrak gateway baru); bukan bagian `v0.4.0` |

## 11. Copy keadaan khusus (`HYERA-COLLAB-019`, diterima supervisor 15 Des 2026)

Acuan teks untuk briefing dan jawaban Telegram (App nanti memakai teks yang sama). Angka dan tanggal di contoh diganti hasil kode; pilih hanya baris yang relevan, satu sapaan per briefing.

| Keadaan | Copy |
| :--- | :--- |
| Kosong terverifikasi | Belum ada komitmen tercatat hari ini. Mau kita susun fokus? |
| Tasks gagal | Data tugas belum berhasil dimuat. Agenda yang tersedia tetap bisa dilihat, tetapi prioritas tugas belum dapat dipastikan. |
| Kalender gagal | Data kalender belum berhasil dimuat. Berikut prioritas dari data tugas yang tersedia; saran blok waktu belum bisa dibuat. |
| Registry gagal | Data proyek belum berhasil dimuat. Prioritas berikut hanya berdasarkan data tugas yang tersedia. |
| Semua sumber gagal | Data hari ini belum berhasil dimuat. Saya belum bisa menyusun rekomendasi yang andal. |
| Data lama | Data terakhir: `<tanggal, jam> WIB`. Kondisi terbaru belum terverifikasi. |
| Kelebihan kapasitas | Saran fokus: `<x>` dari kapasitas `<y>`. `<n>` tugas belum mendapat alokasi; tenggatnya `<tanggal>`. Mau tinjau ulang rencana? |
| Semua terblokir | `<item>` menunggu `<alasan>`. Belum ada pekerjaan siap dikerjakan dari daftar ini. |
| Pembuka blocker ada | `<item>` masih menunggu `<blocker>`. `<next action>` bisa menjadi fokus berikutnya. |
| Durasi tidak diketahui | Durasi tugas ini belum diketahui. Total waktu fokus belum mencakup tugas tersebut. |
| Reply ambigu | Yang ingin digeser, saran waktu fokus atau tenggat tugas? |
| Reply kedaluwarsa | Rujukan ini tidak lagi dapat dipastikan. Sebutkan tugas yang dimaksud agar saya bisa memeriksanya kembali. |

"Kosong" hanya bila sumber terkait berhasil dibaca; kegagalan tidak pernah ditampilkan sebagai nol. Teks fallback tidak pernah memicu tulis.

## 12. Perluasan "Astrid Sekretaris" (keputusan owner 18 Desember 2026)

Pemakaian nyata 16–18 Des menunjukkan model "kapasitas fokus N menit" dan jawaban yang memisahkan task dari kalender tidak terasa seperti asisten. Owner memutuskan HYERA bertindak **seperti sekretaris**, dan `v0.4.0` diperluas (bukan ditunda ke `v0.4.1`) karena sebagian besar bahan bakunya sudah live (override agenda, ubah event ber-konfirmasi, blok bertanda HYERA, estimasi per task, kapasitas per tanggal + libur). Aturan di §12 **menggantikan** aturan §5, §10, dan §11 yang bertentangan.

| Hal | Aturan baru |
| :--- | :--- |
| Jam kantor | **08.00–16.00 WIB**, Senin–Jumat, kecuali libur nasional/cuti bersama (menggantikan 09.00–17.00) |
| Linimasa tunggal | "Agenda", "tugas", dan "jadwal" berarti hal yang sama bagi owner. Jawaban selalu satu linimasa berurutan jam: event Calendar + blok tugas HYERA + jam kosong, lalu "Belum dijadwalkan: …" untuk task tanpa jam. Format inti: "ada agenda X jam A–B". Google Tasks tetap otoritas status task |
| Bahasa | Bicara dalam **jam kosong nyata** ("kamu kosong 14.00–16.00"), bukan "kapasitas fokus N menit". Batas 4 jam hanya peringatan "hari ini sudah padat", bukan larangan |
| Jeda | 10–15 menit antar kegiatan (menggantikan buffer 25% abstrak); istirahat siang tetap 12.00–13.00 |
| Acara bergeser | Owner melapor acara selesai lebih cepat/mundur/batal → HYERA langsung menyusun ulang sisa hari dengan jam baru (jam kosong baru, blok yang tertabrak), lalu **menawarkan** mengubah event di Calendar; diubah hanya setelah "ya". Event dengan peserta lain tidak diubah HYERA (owner ubah sendiri; rencana tetap memakai jam baru) |
| Tabrakan sesudah pergeseran | Blok tugas HYERA yang tertabrak ditawarkan untuk digeser ke jam kosong berikutnya (konfirmasi); meeting lain yang tertabrak → peringatan, tidak digeser |
| Inisiatif (atasan–sekretaris, 19 Des 2026) | HYERA **memberi tahu**, tidak mendorong penjadwalan. Saran blok, slot, atau pratinjau jadwal **hanya bila owner meminta** (minta dijadwalkan, saran waktu, saran fokus, "kapan aku kerjakan X"). Pertanyaan "agenda/tugas/jadwal hari ini" dijawab linimasa saja, tanpa membuat pratinjau konfirmasi. Briefing pagi tanpa daftar "Belum dijadwalkan" dan tanpa slot |
| Perintah menjadwalkan | Owner menyebut hari ("hari ini", "Sabtu", tanggal) dan/atau urutan prioritas → jadwalkan di hari itu sesuai urutan owner, termasuk Sabtu bila owner sendiri yang meminta. Tidak pernah menjawab "alat hanya memberi slot Senin" |
| Tawaran jadwal | Saat owner meminta: task tanpa jam → "mau aku jadwalkan jam xx.xx–xx.xx?"; "ya" membuat blok HYERA bertanda. Durasi bawaan **60 menit** bila estimasi belum ada; koreksi owner ("cukup 30 menit") disimpan sebagai estimasi |
| Malam dan akhir pekan | Malam (19.00–21.00) hanya ditawarkan bila jam kantor penuh, berlabel di luar jam kerja. Sabtu = opsi tambahan dengan perhitungan yang sama di semua jalur; Minggu tidak ditawarkan kecuali diminta |
| Blok usang | Blok HYERA yang task-nya sudah selesai tidak dihitung sibuk; saat task ditandai selesai dan masih punya blok mendatang, tawarkan hapus. Blok lama buatan HYERA tanpa penanda dikenali dari log aksi |
| Tetap berlaku | Peringkat prioritas deterministik (§5), maks 3 prioritas di briefing, item terblokir tidak dijadwalkan, kalender gagal → tidak menyimpulkan jam kosong, semua tulis lewat konfirmasi deterministik |

Brief pelaksanaan: [agent-prompt-v0.4.0-tahap-E.md](agent-prompt-v0.4.0-tahap-E.md). Acceptance §8 tetap, dengan kalimat "kapasitas" dibaca sebagai "jam kosong dan peringatan padat".

## 13. Hasil observasi dan backlog perbaikan (29 Desember 2026)

Observasi 21–27 Des 2026 **tidak lulus** §8 (target "berguna" ≥ 5 dari 7 hari tidak tercapai; owner menilai briefing belum berguna). Tag `v0.4.0` ditahan sampai owner memutuskan. Usulan 1 dan 2 (**tahap 1**) disetujui owner 29 Des 2026 dan akarnya sudah diverifikasi: [brief](agent-prompt-jadwal-menuruti-owner.md). Usulan 3–5 (**tahap 2**) masih **backlog**; akarnya belum diverifikasi.

| # | Usulan | Temuan |
| :--- | :--- | :--- |
| 1 | Hal baru bisa langsung dijadwalkan tanpa task; jam mengikuti permintaan owner; task lain tidak ikut dimasukkan | `F-ALANA-109`, `F-ALANA-112` |
| 2 | Acara yang diceritakan owner ditawarkan masuk Calendar, lalu agenda yang bentrok ditawarkan digeser | `F-ALANA-110`, `F-ALANA-116` |
| 3 | Bisa melihat hari lampau: agenda dan task selesai pada tanggal itu | `F-ALANA-111` |
| 4 | "Tugas terbuka" dijawab dengan daftar tugas saja | `F-ALANA-113` |
| 5 | Briefing ringkas: satu baris bila tidak ada yang baru; item sama tidak diulang tiap hari | `F-ALANA-114` |

Usulan uji ulang: permintaan nyata dari tabel temuan, menggantikan penilaian "berguna/kurang" harian.
