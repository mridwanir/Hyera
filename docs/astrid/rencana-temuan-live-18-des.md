# Rencana perbaikan temuan live owner 18 Des 2026 (F-ALANA-72 App, 79, 80)

Status: **rencana saja, belum ada perubahan workflow, database, atau kode.** Menunggu review supervisor sebelum Fase 4 (7 hari).
Dasar: briefing eks `3708`, PA `3711`–`3731`; pembacaan read-only workflow live dan `tests/alana/astrid_core.js` pada 18 Des 2026.

## 0. Ringkasan

| # | Temuan | Akar masalah (terverifikasi) | Usulan | Menyentuh |
|---|---|---|---|---|
| 1 | F-ALANA-72 (App) | `Siapkan Simpan` di Morning Briefing hanya mengisi memori chat dan `hyera_checkin_state`; tidak ada INSERT ke `hyera_messages`. Check-in dan Weekly Review juga tidak | Sub-workflow baru `Project Proactive Message` (satu jalur untuk semua pesan proaktif) + kolom `app_message_ref` di `hyera_checkin_state` | Morning Briefing, Check-in, Weekly Review, PA (2 node), migrasi |
| 2 | F-ALANA-79 | Estimasi hanya dibaca dari item registry (`it.est`); task Google tanpa tautan registry selalu "estimasi belum ada" | Tabel kecil `hyera_task_estimates` (per `task_ref` = id Google Task), tool `estimate_write`, dipakai Astrid Plan + saran blok | Astrid Plan, tool baru, PA (prompt + 1 tool), migrasi |
| 3 | F-ALANA-80 | `suggestBlocks` hanya mengisi celah dalam jam kerja (09–17) sesuai kapasitas; sisa langsung menjadi "belum mendapat alokasi" | Jawaban utuh: agenda, blok jam kerja, sisa tugas dengan opsi (a) slot opsional 19.00–21.00 dan (b) hari berikutnya yang punya kapasitas | `astrid_core.js`, Astrid Plan (baca kalender beberapa hari), prompt PA (sedikit) |

Kapasitas resmi (4 jam, buffer 25%, jendela 09–17) **tidak berubah**. Tidak ada penulisan kalender.

## 1. F-ALANA-72 bagian App (briefing tidak tampil di App)

### 1.1 Temuan
- Morning Briefing live `db1b3b4c`: alur `Loop Potongan` → `Siapkan Simpan` → `Save Briefing to Chat Memory` + `Record Briefing State`. Tidak ada tulis ke `hyera_messages`.
- Check-in `OABy2x0flwNxIoBs` (versi live dicatat saat implementasi) dan Weekly Review `K5wY2cWnWvUpX9oD` punya pola simpan yang sama (memori chat + `hyera_checkin_state`), jadi App juga tidak melihat pesan proaktif lain.
- Jalur balasan App sudah ada: `Resolve Replied Message` di PA membaca `hyera_messages` (role assistant, `personal-default`) lewat `app:<uuid>`, lalu `Attach Reply Context` membuat blok [Pesan yang dibalas]. Begitu briefing ada di `hyera_messages`, balasan App ke briefing **otomatis** membawa isinya (tanpa perubahan PA).
- Yang belum terikat: referensi task (`T1..Tn`). `Resolve Reply Context` memakai `hyera_checkin_state.telegram_message_id`; balasan App tidak punya itu. Blok [Pesan yang dibalas] tetap memuat judul task, jadi "yang kedua" masih bisa dicocokkan, tetapi `task_id` persis tidak ikut.

### 1.2 Rancangan
1. **Sub-workflow baru `Hyera Tool - Project Proactive Message`** (inputs: `text` bersih, `checkin_telegram_message_id`, `chat_id`). Satu node Postgres:
   - `INSERT INTO hyera_messages` (conversation `personal-default`, user owner dari `hyera_conversations`, `role='assistant'`, `job_id` NULL, `reply_to_message_id` NULL, teks dipotong 16000).
   - `message_id` deterministik `md5('proactive:' || chat_id || ':' || telegram_message_id)::uuid` dengan `ON CONFLICT (message_id) DO NOTHING`, jadi retry tidak menggandakan.
   - Lanjut `UPDATE hyera_checkin_state SET app_message_ref = 'app:' || message_id` untuk baris `(chat_id, telegram_message_id)`.
   - Teks yang diproyeksikan = `full_text` (teks biasa dari `Format Telegram`) **tanpa** `memory_context` dan tanpa banner uji. Briefing mode uji (manual) tidak diproyeksikan (sama seperti `Siapkan Simpan` yang sudah melewatinya).
   - Kegagalan proyeksi tidak boleh menghentikan briefing (sudah terkirim ke Telegram): `onError: continueRegularOutput` + alert `degraded` seperti `Record Briefing State`.
2. **Migrasi kecil** `core_v0.4.1_001_app_projection.sql` (+ rollback; owner yang menjalankan): `ALTER TABLE hyera_checkin_state ADD COLUMN IF NOT EXISTS app_message_ref TEXT` + indeks unik parsial `(chat_id, app_message_ref) WHERE app_message_ref IS NOT NULL`. Hak role n8n sudah ada.
3. **Pemanggil**: Morning Briefing (setelah `Siapkan Simpan`, paralel dengan dua node simpan yang ada), Check-in (setelah `Record Check-in State`), Weekly Review (setelah `Record Weekly Review State`). Dampak urutan: `Record ... State` harus selesai dulu karena `UPDATE` memakai baris itu.
4. **PA (2 node, opsional tetapi disarankan)**: `Resolve Reply Context` menambah cabang App: `s.app_message_ref = $app_reply` (binding `reply`); `Attach Reply Context` tidak lagi menganggap "reply App" bebas task-ref. Ini membuat balasan App ke briefing/check-in terikat ke `task_references` yang sama seperti Telegram. Bila supervisor ingin PA tidak disentuh sebelum v0.3.13, langkah 4 ditunda; langkah 1–3 saja sudah menampilkan briefing di App dan membuat balasan ke briefing membawa isinya.

### 1.3 Pertanyaan terbuka (butuh pihak gateway/App)
- Apakah App mengambil pesan tanpa `job_id` (mis. daftar pesan per percakapan berdasarkan `seq`)? Kode gateway tidak ada di worktree ini; pastikan `GET messages` tidak memfilter `job_id IS NOT NULL`.
- Apakah perlu notifikasi App saat pesan proaktif masuk? Di luar cakupan perbaikan ini (hanya riwayat).

### 1.4 Uji
- SQL (workflow TEMP, tabel nyata): proyeksi 1x, retry (tidak dobel), `app_message_ref` terisi, teks tanpa blok konteks internal, hapus baris uji.
- Pin data pada draft Morning Briefing/Check-in/Weekly Review: cabang proyeksi dipanggil hanya untuk mode produksi.
- Agen (kredensial uji, satu kasus per run): PA dengan `app_reply_ref` ke pesan briefing uji → "yang kedua" merujuk task ke-2 dan tidak menebak.
- Perkiraan panggilan model: ≤ 6.

## 2. F-ALANA-79 (estimasi task Google)

### 2.1 Rancangan
- **Tabel** `public.hyera_task_estimates`: `task_ref TEXT PRIMARY KEY` (id Google Task, 1–200), `estimated_minutes INTEGER NOT NULL CHECK (BETWEEN 1 AND 480)`, `source TEXT NOT NULL DEFAULT 'owner'`, `updated_at TIMESTAMPTZ NOT NULL DEFAULT now()`. RLS aktif, `REVOKE` dari `anon, authenticated`. Tidak menyimpan judul task (judul tetap dari Google). Baris yatim (task selesai/hilang) dibersihkan oleh job pembersih harian yang ada atau dibiarkan (kecil); usulan: hapus baris `updated_at > 90 hari` oleh `Cleanup Document Cache Daily` pada fase berikutnya, bukan sekarang.
- **Tidak mengubah Google Tasks.** Satu sumber estimasi per task: urutan prioritas pembacaan `registry item.est` → `hyera_task_estimates` → "estimasi belum ada".
- **Tool `estimate_write`** (sub-workflow baru, tanpa LLM, id task dari daftar yang diberikan, bukan dari model): input `task_refs` (1..n), `minutes`, `mode` (`each`/`total`). Aturan keras di kode:
  - satu task: `mode` boleh kosong, simpan `minutes`;
  - **lebih dari satu task dengan satu angka dan `mode` kosong → status `needs_clarification`**, tool tidak menyimpan apa pun; PA menanyakan "masing-masing atau total?";
  - `each` → setiap task `minutes`; `total` → `round(minutes / n)` dibulatkan ke kelipatan 5, selisih ke task terakhir, dan jawaban menyebut hasil pembagiannya.
  - Upsert, hasil mengembalikan daftar `judul → menit` untuk dibalas ke user (jejak yang bisa dikoreksi).
- **Konfirmasi:** ini data internal Hyera (bukan Google, bukan uang). Usulan: tulis langsung (R1) dengan gema hasil + "ketik *batal estimasi* untuk menghapus"; **bukan** alur konfirmasi tertunda. Keputusan supervisor (lihat §5).
- **Merujuk task:** PA memetakan "tugas 2 dan 3" ke `task_id` dari referensi terakhir (briefing/check-in/rencana; blok [Konteks balasan] atau hasil `daily_plan`), memakai mekanisme yang sama dengan `Update Task Status`. Bila tidak ada referensi pasti → bertanya, tidak menebak. Ini juga alasan §1.2 langkah 4 berguna untuk App.
- **Astrid Plan:** query registry di `Hyera Tool - Astrid Plan` ditambah `LEFT JOIN hyera_task_estimates` (atau satu query terpisah); `cands.est` memakai `it.est || taskEstimate[task_id]`. `suggestBlocks` dan hitung kapasitas sudah membaca `est` dari `ready`, jadi tidak ada perubahan algoritma.
- **Prompt PA (kecil):** satu bagian baru "estimasi tugas": panggil `estimate_write`; satu angka untuk banyak tugas → tanyakan; jangan menyimpulkan "gabungan" sendiri.

### 2.2 Migrasi
`core_v0.4.1_002_task_estimates.sql` + `core_v0.4.1_002_rollback.sql` (`DROP TABLE IF EXISTS public.hyera_task_estimates`). Ditulis lengkap pada tahap implementasi; owner yang menjalankan; saya tidak menjalankannya.

### 2.3 Uji
- Offline: parser `minutes/mode` (satu task, banyak task tanpa mode, `each`, `total` dengan pembagian ganjil, batas 1–480, id kosong).
- SQL TEMP pada tabel nyata (setelah migrasi): upsert, timpa, `needs_clarification` tidak menulis.
- `buildPlan` offline: task Google dengan estimasi dari tabel masuk hitungan kapasitas dan blok; registry menang bila keduanya ada.
- Agen: "estimasi tugas 2 dan 3 sekitar 90 menit" → tanya masing-masing/total; jawaban "masing-masing" → dua baris 90; "total" → 45+45. Perkiraan panggilan model: ≤ 8.

## 3. F-ALANA-80 (hari penuh: gambaran utuh)

### 3.1 Perilaku baru (urutan jawaban)
1. **Agenda** hari ini (sudah ada).
2. **Blok dalam jam kerja** (perilaku sekarang, kapasitas tidak berubah). Bila tidak ada celah: satu kalimat jujur ("jam kerja habis oleh agenda") bukan "tanpa celah" telanjang.
3. **Sisa tugas** (yang tidak teralokasi) dengan dua opsi eksplisit:
   - **(a) Opsional, di luar jam kerja:** slot dalam jendela usulan **19.00–21.00**, hanya di celah yang tidak menabrak agenda, memakai aturan blok yang sama (60–90 menit, transisi 10 menit, minimum 30). Setiap slot bertanda "opsional, di luar jam kerja". **Tidak dihitung dalam kapasitas 4 jam.** Batas: maksimal 2 jam (satu jendela), parameter `evening_start`, `evening_end`, `evening_max_min`.
   - **(b) Geser ke hari berikutnya** yang punya kapasitas: cari ke depan maksimal 7 hari; hari kerja Senin–Jumat, plus **Sabtu** ditawarkan sebagai hari pilihan (jendela kerja sama, ditandai "Sabtu, di luar hari kerja resmi"); hanya hari yang `usable_min` setelah agenda ≥ 60 menit. Jawaban menyebut tanggal, sisa kapasitas, dan peringatan bila tenggat tugas lebih awal dari hari usulan.
4. Penutup tetap: "Ini saran, belum ditulis ke kalender".

### 3.2 Kode
- `astrid_core.js`: fungsi baru `suggestEvening(left, busyIv, cfg)` (memanfaatkan `mergeIntervals` + pembangun celah yang sama, jangan menggandakan), `nextCapacityDays(settings, dayEventsByDate, nowDate, n)` dan perbaikan `blocksText` (bagian "sisa tugas" menjadi opsi (a)/(b)). `DEFAULT_CAP` mendapat kunci jendela malam; nilai dari `hyera_astrid_settings` bila ada, kalau tidak bawaan.
- `Astrid Plan`: **ubah rentang baca Calendar** dari hari ini menjadi hari ini + 7 hari (satu panggilan `getAll` dengan `timeMin/timeMax`, tanpa `fields`, belajar dari F-ALANA-76), lalu kelompokkan per tanggal WIB. Hanya diperlukan saat `blocks=true`; Morning Briefing (tanpa blok) tetap membaca hari ini saja supaya paritas briefing tidak berubah.
- Prompt PA: tidak ada aturan baru; teks dari tool disampaikan apa adanya (aturan yang sudah ada).
- Aturan keselamatan: tidak ada tulis kalender; slot malam hanya saran.

### 3.3 Uji
- Offline (`test_astrid_blocks.js` diperluas, 0 panggilan model): hari penuh (Bimtek 08–16, kapasitas 45 menit) → blok kerja sisa + slot 19.00–21.00 + opsi (b); agenda malam 19.30–20.30 → slot di celah yang tersisa; agenda menutup seluruh 19–21 → tidak ada slot, hanya opsi (b); kapasitas resmi tidak berubah (`usable_min` sama sebelum dan sesudah); 7 hari penuh → pesan jujur; Sabtu ditawarkan hanya bila hari kerja berikutnya tidak punya kapasitas atau tenggat mendesak (aturan urutan: tampilkan hari kerja terdekat dulu, Sabtu sebagai opsi tambahan); tugas tanpa estimasi di slot malam berlabel "estimasi belum ada".
- Parity: output `buildPlan` untuk hari kosong dan hari normal identik dengan sebelum perubahan (tes regresi yang ada harus tetap hijau).
- Agen (satu kasus, kredensial uji): "bagaimana membagi waktu hari ini" pada data hari penuh → jawaban memuat agenda, blok, opsi (a) dan (b). Perkiraan panggilan model: ≤ 4.

## 4. Urutan kerja yang diusulkan setelah disetujui

1. Tulis dan serahkan SQL (+ rollback) untuk §1.2 langkah 2 dan §2.2 kepada owner; menunggu dijalankan (sebelum itu semua yang butuh tabel/kolom ditahan).
2. Kerjakan §3 dulu (tanpa migrasi; mengubah `astrid_core.js` + Astrid Plan) dan uji offline.
3. §2 (estimasi), lalu §1 (proyeksi), masing-masing: draft → uji TEMP → catat live + rollback → publish → daftar uji owner.
4. Sebelum mengubah workflow apa pun: catat versi live tiap workflow; bila berbeda dari catatan (PA terakhir dicatat `654f5492`, Morning Briefing `db1b3b4c`, Astrid Plan `1ba1a2e5`, App Intake `044f8537`) → berhenti dan koordinasi (sesi v0.3.13 mengubah Cluster Finance dan PA).
5. Daftarkan F-ALANA-72 (dibuka lagi), 79, 80 di `findings.md`; ulangi uji owner Astrid yang relevan.

Perkiraan total panggilan model: ≤ 20 (dari anggaran 225; terpakai ±66 untuk Fase 2–3 dan hotfix 76–78).

## 5. Keputusan yang diminta dari supervisor

1. **Konfirmasi estimasi:** tulis langsung dengan gema (disarankan) atau lewat alur konfirmasi tertunda?
2. **Sentuh PA sekarang?** Langkah §1.2.4 (reply App terikat ke task-ref) dan prompt estimasi mengubah PA; menunggu v0.3.13 atau dikoordinasikan sebagai satu publish?
3. **Sabtu** pada opsi (b): sebagai opsi tambahan setelah hari kerja (disarankan) atau setara hari kerja?
4. **Jendela 19.00–21.00:** maksimal 2 jam dan terpisah dari kapasitas 4 jam (disarankan).

## 6. Di luar cakupan (dicatat untuk sesi v0.3.13)

Akun "Sopai" tak dikenal: `Log Cashflow` menulis dengan akun "Umum" tanpa bertanya. Tidak dikerjakan di sini.

## 7. Bukti tahap A (F-ALANA-80) — 18 Desember 2026

Keputusan supervisor: estimasi ditulis langsung + gema + opsi batal; PA boleh diubah sekarang (v0.3.13 mulai dari versi ini); Sabtu opsi tambahan setelah hari kerja; slot malam 19.00–21.00 maks 2 jam, terpisah dari kapasitas 4 jam, hanya bila ada tugas tanpa alokasi, selalu berlabel "opsional, di luar jam kerja".

### 7.1 Versi live dan rollback

| Workflow | Live baru | Rollback |
|---|---|---|
| Hyera Tool - Astrid Plan `luJ0vCTpIoqXiFbC` | `06608197-92f6-4c98-b88c-e60904116bf3` | `1ba1a2e5-c9a6-47ff-b9d4-b75c989b9529` |
| Hyera Personal Assistant `IPG2nNtxD2szLLGq` | `6b660397-5410-45ce-bd21-c30330e1faa8` | `654f5492-f6df-45e1-93aa-05d2275053b0` |

Perubahan: Astrid Plan (kode `Build Plan` dari `astrid_core.js`; node `Get Today Events` membaca sampai 7 hari ke depan HANYA bila `blok=true`, jadi Morning Briefing tidak berubah) dan satu parameter PA (deskripsi tool `daily_plan`: sampaikan pilihan (a)/(b) lengkap). Prompt PA tidak berubah.

### 7.2 Rancangan akhir
- `suggestBlocks` dipecah menjadi `gapsOf` + `packGaps` (logika blok jam kerja identik; semua uji lama tetap hijau) dan mengembalikan sisa antrean (`rest`, termasuk sisa tugas yang baru sebagian teralokasi).
- `suggestEvening`: jendela `evening_start`–`evening_end` (19:00–21:00), maks `evening_max_min` (120), tidak menabrak agenda, dibulatkan 15 menit bila sekarang sudah lewat 19:00, tidak ditawarkan bila tidak ada sisa tugas.
- `nextCapacityDays`: sampai `lookahead_days` (7) hari; maksimal 2 hari kerja dengan kapasitas ≥ 60 menit, lalu Sabtu terdekat sebagai opsi tambahan. Peringatan bila tenggat sisa tugas lebih awal dari hari yang ditawarkan.
- Kapasitas resmi tidak berubah (`usable_min` sama); tidak ada tulis kalender; kegagalan kalender tidak menampilkan opsi (a)/(b).
- Agenda hanya menampilkan acara hari ini walau kalender memuat 7 hari.

### 7.3 Uji
- Offline `tests/alana/test_astrid_blocks.js`: 31/31 lulus (14 kasus baru + 300 skenario acak untuk invarian slot malam dan hari berikutnya); `test_astrid_core.js` 43/43; `test_astrid_registry_core.js` 26/26. `test_astrid_status_core.js` gagal pada Q8 ("Matriks kompatibilitas tidak memuat baris untuk app-v0.3.2 (status.md)"): tidak terkait perubahan ini (isi `docs/status.md`), dilaporkan ke supervisor.
- Pin data pada draft Astrid Plan: `3738` (Kamis 17 Des, Bimtek 08–16, kapasitas 45 mnt): blok 16:00–16:45, (a) 19:00–20:00 dan 20:10–21:00, (b) Jumat 18 Des 1 j 30 mnt, Senin 21 Des 4 j, Sabtu 19 Des 4 j. (`3737` memakai versi lama karena parameter node salah jalur; diperbaiki lalu diulang.)
- Kalender nyata, ekspresi 7 hari (read-only): `3739` node `Cal 7 Hari` mengembalikan acara 18 Des.
- Harness agen ("OpenAI - uji agen", satu kasus): `3739` agen memanggil `daily_plan` dengan `blok=true` sekali dan menyampaikan agenda, blok, opsi (a) dan (b) dengan pertanyaan pilihan; tidak menulis kalender. Catatan jujur: harness memakai prompt PA ringkas (identitas + aturan keamanan + format) dan fixture `daily_plan` berisi teks `3738`; yang diuji adalah deskripsi tool baru.
- Panggilan model tahap A: 2 (total hotfix + temuan 18 Des: ±68 dari 225).

### 7.4 Uji live owner (setelah publish)
1. Pada hari penuh (agenda berjam panjang), kirim "bagaimana membagi waktu hari ini?": harus memuat agenda, blok jam kerja, sisa tugas, opsi (a) slot 19.00–21.00 berlabel "opsional, di luar jam kerja", dan opsi (b) hari berikutnya + Sabtu.
2. Pada hari biasa dengan banyak ruang: tidak ada opsi (a)/(b).
3. Morning Briefing 07.30 tetap sama seperti sebelumnya (tidak membaca 7 hari).
