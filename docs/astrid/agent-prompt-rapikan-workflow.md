# Brief agen workflow — Merapikan Personal Assistant dan mengarsipkan workflow lama

> Status brief: `BERJALAN` (29 Desember 2026; lingkup disetujui owner 29 Des 2026). R1 dan R2 selesai dan live sebagai `a8a15d49-4d08-495a-b332-1871eeb6b017`. Owner memilih tidak menjalankan uji §6; kebenarannya diamati dari pemakaian nyata. R3 (arsip) belum dikerjakan. Temuan: `F-ALANA-115`. Dikerjakan **sebelum** perbaikan Astrid di [astrid.md §13](astrid.md).

## 1. Tujuan

Kanvas `Hyera Personal Assistant` (PA) mudah dibaca, tanpa sisa yang tidak pernah jalan. **Perilaku HYERA tidak berubah.** Ini bukan refactor dan bukan optimasi kecepatan.

## 2. Keadaan awal (diperiksa supervisor 29 Des 2026)

| Hal | Nilai |
| :--- | :--- |
| PA | `IPG2nNtxD2szLLGq`, versi live = draf = `fd57f183-3d14-455f-afe8-19fb03f834d5`, 99 node + 1 sticky note |
| Rollback | publish ulang `fd57f183-3d14-455f-afe8-19fb03f834d5` |
| Node nonaktif / tidak tersambung | tidak ada |
| Node yang tidak pernah jalan | `Hyera Bapenda Agent`, `OpenAI Chat Model1`, `Postgres Chat Memory1`. `Domain Router` menetapkan `isBapenda = false` sejak `v0.2.5`, sehingga `If1` selalu ke cabang personal |
| Node bertumpuk | 34 pasangan (jarak < 96 px pada kedua sumbu). `update_calendar_event`, `Direct Calendar?`, `Direct Confirm Calendar Event` di `[0,0]`; `registry_write` dan `daily_plan` di `[3280,624]` |

## 3. Pekerjaan

### R1 — Lepas sisa Bapenda (4 node)

1. Sambungkan `Direct Confirm?` output **1** (false) langsung ke `Hyera, AI Assistant`.
2. Hapus `If1`, `Hyera Bapenda Agent`, `OpenAI Chat Model1`, `Postgres Chat Memory1`.
3. `Domain Router` dan `Plan Direct Confirm` **tidak diubah**: keluarannya (`session_key`, `domain`, `domain_badge`) masih dipakai. Isi memori chat lama di database tidak disentuh.

### R2 — Tata letak

1. Pindahkan node dengan `setNodePosition` saja. Target: **0 pasangan bertumpuk**, alur kiri ke kanan.
2. Kelompokkan menurut fungsi, masing-masing dengan node group atau sticky note berlabel bahasa Indonesia sederhana: Masuk Telegram · Masuk App · Dokumen, gambar, suara · Konteks dan memori · Konfirmasi langsung · Asisten dan tool · Kirim balasan.
3. **Jangan** mengganti nama node, memakai `removeNode` lalu `addNode` untuk memindahkan node, atau mengubah parameter. `addNode` lewat MCP menghilangkan pengaturan node, dan nama node dirujuk di ekspresi.

### R3 — Arsipkan 4 workflow nonaktif

| Workflow | ID | Versi terakhir |
| :--- | :--- | :--- |
| Hyera Tool - Log Investment (v1) | `ALyjojFroU2QUoVP` | `df3c536a-1973-4ade-a261-94e2571bb67c` |
| Hyera Tool - Log Investment v2 | `1nRPYxfInmcdvUpo` | `97652861-0052-4c16-8bc6-5efc8d94ec8c` |
| HYERA Task Nudge | `hgVXtPUwlRftY2c3` | `0457e88a-f363-4388-919b-3f46eaf3f646` |
| HYERA Evening Wrap-Up | `eEGZYGeMiuvJRL7x` | `17141f5b-e780-462e-ae4e-aa5e90ca5827` |

Sebelum tiap arsip: pastikan workflow itu masih nonaktif dan tidak ada node di workflow live mana pun yang memanggil ID-nya. Deskripsi Log Investment v2.1 (`6viLAxx5duPIaN0U`) menyebut v2 sebagai rollback; itu hanya teks, tidak perlu diubah. **Arsip, bukan hapus.** Berkas JSON-nya akan hilang dari `workflows/` saat owner menjalankan `push_workflows.sh` berikutnya; versi lama tetap ada di riwayat Git.

## 4. Batas

- Hanya PA dan keempat workflow di R3. Tidak menyentuh prompt, deskripsi tool, model, kredensial, pengaturan workflow, database, migrasi, atau workflow lain, termasuk perbaikan `F-ALANA-109`–`114`.
- Tidak menjalankan PA dengan data nyata dan tidak memanggil model: **0 panggilan model** oleh agen.
- Tidak mengubah `workflows/*.json` di laptop. Tidak push, merge, atau tag.
- Bila versi live PA bukan `fd57f183…` saat mulai, atau berubah saat bekerja: **STOP** dan lapor.
- Masalah lain yang ditemukan: catat di laporan, jangan diperbaiki.

## 5. Alur

1. **Fase 0 (baca saja):** simpan salinan PA live ke folder sementara di luar repo, cocokkan dengan §2.
2. **Fase 1 (draf):** kerjakan R1 dan R2 di draf PA, **tanpa publish**. `update_workflow` menerima paling banyak 100 operasi per panggilan, jadi pisahkan R1 dari R2. Sesudah setiap panggilan, pastikan `activeVersionId` masih `fd57f183…`; bila ikut berubah, kembalikan versi itu dan **STOP**.
3. **Periksa dengan skrip** (salinan awal dibanding draf):
   - Himpunan node = awal dikurangi 4 node R1 (sticky note baru boleh ada).
   - Untuk setiap node lain, semua field selain `position` identik: `parameters`, `type`, `typeVersion`, `credentials`, `disabled`, `onError`, `retryOnFail`, `maxTries`, `alwaysOutputData`, `executeOnce`, `webhookId`, dan lainnya.
   - Koneksi identik, kecuali yang menyangkut 4 node R1 dan sambungan baru `Direct Confirm?`[1] → `Hyera, AI Assistant`.
   - `settings` workflow identik (`errorWorkflow` `yoafBeuNZIPGdK35`, `availableInMCP`, `executionOrder`, `binaryMode`).
   - Tidak ada ekspresi yang merujuk 4 node yang dihapus.
   - 0 pasangan node bertumpuk; semua node terjangkau dari trigger.
4. **STOP 1:** kirim laporan ke supervisor (versi draf, keluaran skrip, daftar kelompok). Supervisor memeriksa ulang sendiri.
5. **Fase 2:** setelah supervisor menyatakan lulus dan izin owner ada di sesi, publish PA, lalu pastikan versi aktif sama dengan draf yang diperiksa. Laporkan versi live baru dan rollback.
6. **STOP 2:** owner menjalankan uji §6. Bila ada yang gagal: publish ulang versi rollback, lalu lapor.
7. **Fase 3:** setelah uji owner lulus, kerjakan R3, lalu laporan akhir.

## 6. Uji owner sesudah publish

| # | Langkah | Hasil yang diharapkan |
| :--- | :--- | :--- |
| 1 | App, teks: "agenda aku hari ini apa?" | Jadwal hari ini |
| 2 | App, voice note dengan pertanyaan yang sama | Terjawab seperti nomor 1 |
| 3 | App, kirim satu PDF: "ini tentang apa?" | Isi PDF terjawab |
| 4 | App: "tambahkan agenda uji rapikan besok jam 6 sampai 7 pagi" (balas "ya" bila diminta), lalu "geser agenda uji rapikan ke jam 7 sampai 8" dan balas "ya" | Pratinjau perubahan muncul; setelah "ya", jam acara berubah. Hapus acara uji di Google Calendar sesudahnya |
| 5 | Telegram, teks: "tugas apa yang masih terbuka?" | Ada balasan (kualitas isinya urusan `F-ALANA-113`) |
| 6 | Telegram, kirim satu foto struk lama: "ini struk apa?" | Isi struk terjawab. Jangan minta dicatat |

## 7. Selesai bila

- Skrip §5 langkah 3 lulus dan diulang supervisor; enam uji owner lulus; tidak ada eksekusi gagal baru di PA.
- Empat workflow R3 terarsip, tanpa pemanggil.
- Laporan memuat: versi lama dan baru PA, jumlah node akhir (95 tanpa sticky note), dan cara rollback. Status `F-ALANA-115` diperbarui supervisor.
