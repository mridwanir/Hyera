# Rencana perbaikan temuan live owner 18 Des 2026 (F-ALANA-72 App, 79, 80)

Status: `HISTORIS` (rencana dijalankan tahap A–E 18–19 Des 2026; hasil di [astrid.md §12](astrid.md) dan [findings.md](../findings.md)) · **rencana saja, belum ada perubahan workflow, database, atau kode.** Menunggu review supervisor sebelum Fase 4 (7 hari).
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

## 8. Tahap B — migrasi gabungan (siap dijalankan owner) — 18 Desember 2026

Branch disinkronkan dengan `main` (merge bersih, tanpa konflik). Tes offline: `test_astrid_status_core` 24/24 (Q8 hijau; Q9 saya perbaiki karena masih mengunci tanggal `app-v0.3.0`, sekarang memakai tag App terbaru), `test_astrid_blocks` 31/31, `test_astrid_core` 43/43, `test_astrid_registry_core` 26/26, dan tes lain yang berjalan hijau. Dua tes gagal hanya karena fixture biner tidak ada di checkout ini (`test_alana_core`, `test_sheet_core`; dibuat oleh `make_*_fixtures.py`), bukan karena perubahan ini.

Berkas: `db/migrations/core_v0.4.0_002_task_estimates_app_ref.sql` dan `db/migrations/core_v0.4.0_002_rollback.sql`.

### 8.1 Isi
- Tabel `hyera_task_estimates` (`task_ref` PK = id Google Task; `estimated_minutes` 1–480; `prev_minutes` dan `write_ref` untuk "batal estimasi"; `source`; `created_at`/`updated_at` dengan trigger `hyera_touch_updated_at`). RLS aktif tanpa policy, `REVOKE` dari `anon`/`authenticated`, tanpa hak untuk gateway.
- Kolom `hyera_checkin_state.app_message_ref` (format `app:<uuid>` dicek constraint, unik per `(chat_id, app_message_ref)` bila terisi).
- Aditif, idempoten (`IF NOT EXISTS` / DO-blok), satu transaksi. Tidak mengubah baris yang ada; Google Tasks tidak tersentuh.

### 8.2 Uji lokal (postgres:16-alpine sementara, container dihapus sesudahnya)
Prasyarat `v0.2.5_001` dijalankan dulu. Hasil: jalan 1x lalu 2x (idempoten, hanya NOTICE "skipping"); RLS `t`; 3 indeks ada; 0 hak untuk `anon`/`authenticated`; trigger `updated_at` bekerja; menolak `task_ref` kosong, menit 0 dan 481, format `app_message_ref` salah, dan ref duplikat; rollback menghapus tabel + kolom tanpa menyentuh baris `hyera_checkin_state` lain; rollback dua kali dan migrasi ulang sesudah rollback tetap berjalan.

### 8.3 Perintah untuk owner (di server, format sama dengan migrasi lain)

```bash
cd /home/hyera-serv/hyera
set -a; source .env; set +a
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  sh -c 'psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/core_v0.4.0_002_task_estimates_app_ref.sql && psql "$SUPABASE_DB_URL"'
```

Di prompt `psql`:

```sql
-- 1 baris, rls = t:
SELECT relname, relrowsecurity AS rls FROM pg_class WHERE relname = 'hyera_task_estimates';
-- 0:
SELECT count(*) FROM public.hyera_task_estimates;
-- 1 baris: app_message_ref | text
SELECT column_name, data_type FROM information_schema.columns
 WHERE table_name = 'hyera_checkin_state' AND column_name = 'app_message_ref';
-- 0:
SELECT count(*) FROM public.hyera_checkin_state WHERE app_message_ref IS NOT NULL;
-- 3 baris:
SELECT indexname FROM pg_indexes WHERE indexname IN
 ('hyera_checkin_state_app_ref_uq','hyera_task_estimates_write_idx','hyera_task_estimates_updated_idx');
-- harus 0 baris:
SELECT grantee, privilege_type FROM information_schema.role_table_grants
 WHERE table_name = 'hyera_task_estimates' AND grantee IN ('anon', 'authenticated');
```

Rollback (hanya sesudah workflow yang memakainya dikembalikan; menghapus data estimasi):

```bash
docker run --rm -it --network host -v "$PWD/db/migrations:/m:ro" -e SUPABASE_DB_URL postgres:17-alpine \
  psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f /m/core_v0.4.0_002_rollback.sql
```

### 8.4 Langkah sesudah owner mengonfirmasi (tahap C)
Sub-workflow proyeksi + Morning Briefing/Check-in/Weekly Review, `estimate_write` + Astrid Plan membaca `hyera_task_estimates`, dua node PA (binding balasan App), uji, publish. Pesan uji manual tidak diproyeksikan ke riwayat App.

## 9. Tahap C — implementasi F-ALANA-72 (App) dan F-ALANA-79 — 18 Desember 2026

Migrasi `core_v0.4.0_002` sudah dijalankan owner. Semua versi live dicek sama dengan catatan sebelum publish.

### 9.1 Versi live dan rollback

| Workflow | Live baru | Rollback |
|---|---|---|
| Hyera Tool - Project Proactive Message `Z0EDL0DTcVaGRv3n` (baru) | `4be9f430-3714-4684-94d7-f93a2fdd59e4` | arsipkan/unpublish (belum dipakai siapa pun sebelum ini) |
| Hyera Tool - Estimate Write `SkTsZyhT5EW7LJHb` (baru) | `193d6fb2-973e-413d-b910-44b8fd60c489` | arsipkan/unpublish |
| Hyera Tool - Astrid Plan `luJ0vCTpIoqXiFbC` | `7b88d30a-b4f5-409b-815c-082cba40b513` | `06608197-92f6-4c98-b88c-e60904116bf3` |
| HYERA Morning Briefing `hyera-morning-briefing` | `1783505e-2288-4620-868e-9de541a2347f` | `db1b3b4c-9a16-4da2-b938-b55ca5ed52a2` |
| Hyera Check-in `OABy2x0flwNxIoBs` | `e8dd7bcc-b1e7-4ff9-9ed3-ea4e9962dbe4` | `a036bab1-a1d1-47fc-8e56-23056e54b8fe` |
| Hyera Weekly Review `K5wY2cWnWvUpX9oD` | `f1ad5912-77ef-4aad-88bc-c2d7b10db7b9` | `398d2b10-127f-45db-8fdc-a2ae2e364be8` |
| Hyera Personal Assistant `IPG2nNtxD2szLLGq` | `0248b2b4-d32b-4f15-8073-4f28eebfabeb` | `6b660397-5410-45ce-bd21-c30330e1faa8` |

Urutan rollback bila perlu: PA, lalu Briefing/Check-in/Weekly Review, lalu Astrid Plan; migrasi `core_v0.4.0_002_rollback.sql` hanya sesudah semuanya dikembalikan.

### 9.2 Perubahan
- **Proyeksi (F-ALANA-72).** Sub-workflow `Project Proactive Message`: satu SQL (message_id = `md5('proactive:' || chat || ':' || telegram_message_id)::uuid`, `ON CONFLICT DO NOTHING`) menyisipkan pesan asisten ke `hyera_messages` (`personal-default`, `job_id` NULL, teks bersih tanpa blok konteks internal) lalu mengisi `hyera_checkin_state.app_message_ref`. Kegagalan (percakapan tidak ada, teks kosong, error DB) mengirim alert `degraded` dan tidak menghentikan briefing. Morning Briefing, Check-in, dan Weekly Review memanggilnya lewat node `Proyeksikan ke App` setelah node `Record ... State` (tanpa menunggu, `onError` lanjut). Eksekusi uji (manual) tidak memproyeksikan karena node `Siapkan Simpan` / `Ambil Potongan Terakhir` sudah mengembalikan kosong pada mode uji.
- **Ikatan balasan App.** Hanya node `Resolve Reply Context` di PA yang berubah: parameter ke-5 `app_reply_ref` dan CTE `ra` (`app_message_ref = ref` pada chat yang sama → binding `reply`). `Attach Reply Context` TIDAK perlu diubah: kodenya sudah memakai `checkinForTurn` yang hanya mengosongkan binding `recent` pada reply App, sehingga binding `reply` dari `ra` langsung menghasilkan blok `[Konteks balasan]` dengan `T1..Tn` dan id task.
- **estimate_write (F-ALANA-79).** Sub-workflow tanpa LLM: Google Tasks aktif → `planEstimate` (kode yang sama dengan `tests/alana/estimate_core.js`) → satu SQL upsert/cancel → hasil. Tulis langsung + gema + "batal estimasi"; satu angka untuk beberapa tugas tanpa mode → `needs_clarification`, tidak menyimpan; `total` dibagi kelipatan 5 dengan sisa ke tugas terakhir; id harus ada di daftar tugas aktif. Batal = perubahan terakhir dalam 2 jam (hapus baris baru atau kembalikan `prev_minutes`); batal berulang tidak membatalkan batch lama kecuali baris terbaru masih punya `write_ref`.
- **Astrid Plan membaca estimasi.** Query `Load Registry` menambah kolom `estimates` (`hyera_task_estimates`); kode `estOf(task_id)` dipakai bila item registry tidak punya estimasi (registry menang). Berlaku juga bila registry gagal dimuat tetapi tabel terbaca.
- **PA:** node tool `estimate_write` (deskripsi memuat aturan; prompt sistem tidak diubah) dan perubahan `Resolve Reply Context` di atas.

### 9.3 Uji
- Offline: `test_estimate_core` 11/11 (baru), `test_astrid_core` 46/46 (+3 kasus estimasi), `test_astrid_blocks` 31/31, `test_astrid_registry_core` 26/26, `test_astrid_status_core` 24/24, `test_reply_context_core` 30/30.
- Proyeksi, tabel nyata, baris berlabel UJI (eksekusi `3770`): dua panggilan berurutan menghasilkan 1 baris (idempoten), role assistant, conv `personal-default`, `job_id` NULL, teks identik (koma, kutip, markdown, emoji), `app_message_ref` = `app:` + id deterministik; baris uji dihapus (sisa pesan UJI 0 dan sisa baris state uji 0, dipastikan di eksekusi `3786`).
- estimate_write, tabel dan Google Tasks nyata (eksekusi `3775`; dua tugas aktif sungguhan, estimasi dibersihkan sesudahnya, sisa baris 0): dua tugas tanpa mode → `needs_clarification`, tabel tetap 0; `total 90` → 45+45; satu tugas 60 menimpa 45 dengan `prev_minutes=45`; batal → kembali 45; batal lagi → "tidak ada yang bisa dibatalkan"; `Load Registry` asli mengembalikan `estimates` berisi dua task.
- Ikatan balasan (eksekusi `3786`, SQL persis `Resolve Reply Context`): ref App cocok → `reply` + `task_references`; app tanpa reply → `recent`; ref App tak dikenal → `recent` (dikosongkan oleh Attach); reply Telegram → `reply`; chat lain → kosong.
- Astrid Plan pin data (eksekusi `3774`): estimasi dari tabel dipakai (kapasitas, blok), tanpa "estimasi belum ada"; Astrid Plan live setelah publish (eksekusi `3798`, kalender dan task nyata, read-only): berjalan, 7 hari ke depan terbaca, tanpa kesalahan.
- Agen ("OpenAI - uji agen", fixture `planEstimate` stateless, prompt PA ringkas memuat aturan 13 asli dan `registry_write` sebagai pengecoh), satu kasus per run: (1) `3787` "tugas 1 dan 2 estimasinya 90 menit" → satu panggilan dengan id benar, mode kosong, jawaban menanyakan masing-masing atau total; (2) `3789` "masing-masing 90 menit" → agen memanggil dua kali per tugas (hasil benar tetapi batal hanya mencabut yang terakhir) → deskripsi diperketat ("SEKALI untuk semua tugas") dan diulang `3792`: satu panggilan, `mode=each`; (3) `3794` "nomor 3 sekitar 1 jam" → `id-rev`, 60 menit, mode kosong; (4) `3796` "batal estimasi" → `action=cancel`. `registry_write` tidak pernah dipilih. Catatan: harness memakai prompt ringkas, bukan prompt PA penuh, dan balasan App sungguhan (`app_reply_ref` dari gateway) tidak diuji dari App.
- Panggilan model tahap C: 10 (5 run agen × 2). Total tersisa dari anggaran ≤ 18: 8.

### 9.4 Yang belum terbukti (butuh uji live owner)
1. Briefing 07.30 muncul di App (node `Proyeksikan ke App` hanya jalan pada produksi; tidak bisa dijalankan dari uji manual).
2. Balasan dari App ke briefing ("nomor 1 selesai") terikat ke task nomor 1.
3. Estimasi lewat chat Telegram/App nyata lalu saran blok memakainya.

### 9.5 Uji live owner
1. **Besok 07.30:** Morning Briefing tiba di Telegram dan muncul sebagai pesan HYERA di riwayat App (teks bersih, tanpa blok konteks internal).
2. **Balas briefing itu dari App** (swipe/reply pada pesan briefing) dengan "nomor 1 selesai": Hyera harus merujuk task nomor 1 briefing (dan meminta/menjalankan konfirmasi sesuai alur update task biasa), bukan menebak task lain.
3. **Beri estimasi:** "estimasi nomor 1 dan 2 sekitar 90 menit": Hyera harus bertanya "masing-masing atau total?" tanpa menyimpan; jawab "masing-masing"; Hyera menggemakan daftar dan cara batal. Lalu "bagaimana membagi waktu hari ini?": blok memakai estimasi itu (tanpa "estimasi belum ada" untuk dua tugas tadi). Coba juga "batal estimasi".
4. Check-in 12.00/17.00 dan Weekly Review Minggu 22.00 juga muncul di App (opsional, otomatis).

## 10. Tahap D — rencana (belum dikerjakan; menunggu review supervisor) — 18 Desember 2026

Temuan live owner 12.00–12.14 WIB: F-ALANA-81 (P1), F-ALANA-82 (P2), F-ALANA-83 (P2). Fakta yang saya cek di kode: `daily_plan` (Build Plan) hanya menerima `manual`, `now_override`, `catatan`, `blok`; kalender dibaca apa adanya; `next_days` memakai `lookahead_days` (default 7, maksimum 14) dan `work_days`; tidak ada daftar libur. Satu-satunya tool tulis Calendar di PA adalah `create_calendar_event` (membuat saja; tidak ada update/hapus event).

### 10.1 Rancangan per temuan
**F-ALANA-83 (paling mandiri, dikerjakan pertama).**
- `daily_plan` menerima `tanggal` (satu tanggal) atau `dari`..`sampai` (maksimum 14 hari). Kapasitas dihitung per hari memakai fungsi yang sama dengan `next_days`; hasilnya daftar per tanggal (kapasitas fokus, agenda, alasan bila nol).
- Daftar libur nasional statis di pengaturan Astrid (kunci `holidays`: tanggal ISO + nama; isi awal 25 Des, 1 Jan, plus libur 2027 yang saya pastikan dulu). Hari libur = kapasitas 0 kecuali `catatan` owner menyatakan tetap kerja (parameter `kerja_tetap`).
- Aturan PA: dilarang menyebut kapasitas tanpa hasil tool; bila tanggal di luar rentang, bilang tidak dihitung, bukan "tidak tersedia".

**F-ALANA-82.**
- Event blok buatan HYERA diberi penanda `extendedProperties.private.hyera_block=1` plus baris awal deskripsi `[HYERA-BLOK]` (cadangan bila properti tidak terbaca). `create_calendar_event` mendapat parameter `blok_tugas` yang menambahkan penanda; nilai lain tidak berubah.
- Build Plan memisahkan event bertanda: tidak dihitung sibuk, dikembalikan sebagai `allocated_blocks` (judul, jam, task terkait). Penataan ulang menghitung dari nol tanpa blok lama.
- Memindah/menghapus blok lama butuh tool baru `update_calendar_event` (lihat 10.2), selalu ber-konfirmasi dan hanya untuk event bertanda HYERA. Event lama yang dibuat sebelum penanda ada (dua event uji owner tadi) dikenali lewat kecocokan judul dengan task dan konfirmasi owner.

**F-ALANA-81 (P1).**
- `daily_plan` menerima override sementara: `free_from` (HH:MM, agenda hari ini dianggap selesai pada jam itu; bagian setelahnya bebas) dan `cancel_events` (judul/id yang dianggap batal), keduanya hanya untuk perhitungan, tidak menulis kalender. Hasil menandai "memakai perubahan dari owner, kalender belum diubah".
- Aturan PA: bila owner menyebut agenda selesai lebih cepat/batal/mundur, panggil `daily_plan` dengan override agar rencana langsung benar, lalu tawarkan mengubah event di Calendar lewat `update_calendar_event` (ber-konfirmasi). Tanpa konfirmasi, kalender tidak disentuh.

### 10.2 Hal yang perlu keputusan supervisor
1. **Tool baru `update_calendar_event`** (ubah jam/hapus event; ber-konfirmasi memakai pola konfirmasi `create_calendar_event`, bukan lewat `Google Calendar` langsung). Ini perluasan tulis Calendar; saya usulkan boleh dengan konfirmasi untuk event bertanda HYERA dan event lain milik owner hanya ubah jam akhir/mulai. Setuju atau dibatasi hanya event bertanda?
2. Libur nasional: cukup daftar statis 2026–2027 di pengaturan, diperbarui manual tiap tahun?
3. Perubahan terhadap prompt PA diperlukan (aturan 15 dan 16, dan penyesuaian deskripsi `daily_plan`/`create_calendar_event`). Dikoordinasikan sesuai aturan "tidak ada perubahan PA tanpa koordinasi".

### 10.3 Urutan, uji, dan batasan
Urutan: 83 → 82 → 81 (dependensi: 82 dan 81 memakai tool update). Tiap tahap: tes offline (tambahan di `test_astrid_core.js`), uji pin data Astrid Plan, lalu harness "OpenAI - uji agen" satu kasus per run (kasus: kalimat 81 asli; "atur ulang agar empat tugas dapat alokasi" dengan blok bertanda; "kapasitas Rabu–Jumat 23–25 Des"; satu kasus penolakan mengarang kapasitas). Perkiraan ≤ 14 panggilan model. Event uji di Calendar hanya sementara dan dihapus. Publish sesudah lulus, dengan versi live dicatat dan rollback. Tidak ada migrasi baru (daftar libur dan penanda memakai pengaturan/extendedProperties yang sudah ada); bila pengaturan Astrid ternyata butuh kolom, saya berhenti dan minta migrasi.

## 11. Tahap D — bukti dan status — 18 Desember 2026

Urutan sesuai persetujuan supervisor: 83 → 82 → 81. Bagian 83 dan 82 live; bagian 81 live **sebagian** (penyesuaian agenda sementara). Ubah/hapus event Calendar **tertahan menunggu migrasi `core_v0.4.0_003`** (owner yang menjalankan).

### 11.1 Versi live dan rollback

| Workflow | Sebelum (rollback) | Sesudah (live) | Bagian |
|---|---|---|---|
| Astrid Plan | `7b88d30a-b4f5-409b-815c-082cba40b513` | `06c7c8b6-72e3-4bcb-998d-fc6ecfc69359` | 83 (+82, +81a input override) |
| Personal Assistant | `0248b2b4-d32b-4f15-8073-4f28eebfabeb` | 83 `bc874ebf-da6e-4c6b-a862-bc62264c5aaf` → 82 `e09102d0-d61b-4f0b-ae9b-e0ab41219474` → 81a `164d1130-0ba1-4424-a78c-3acf410a06ce` | 83/82/81a |
| Create Calendar Event | `d322f1ba-f218-4455-b4fd-8ae81e182df7` | `19a9d280-8935-46fc-b206-a25f8abee473` | 82 (input `blok_tugas`) |
| Cluster Workspace & Notes | `c4fd1deb-6373-43e0-b1b7-599a7565acbc` | `f902baab-64bd-445b-a4a4-d4f422fc7ba9` | 82 (input tool `blok_tugas`) |
| Project Proactive Message | `4be9f430-…` (isi sama) | `4be9f430-3714-4684-94d7-f93a2fdd59e4` | `errorWorkflow` diset (draft dipublikasi) |
| Estimate Write | `193d6fb2-…` (isi sama) | `193d6fb2-973e-413d-b910-44b8fd60c489` | `errorWorkflow` diset |
| Update Calendar Event (BARU, belum disambung ke PA) | — | `b6269be4-7980-488b-bb2d-c5194e9deb73` | 81 (tertahan) |

Update Calendar Event adalah workflow baru yang belum dipanggil siapa pun; rollback = arsipkan.

### 11.2 Isi perubahan

- **F-ALANA-83**: daftar libur statis 2026–2027 (libur nasional + cuti bersama) di `tests/alana/astrid_core.js`; `daily_plan` menerima `tanggal` atau `dari`/`sampai` (maks 14 hari, tidak boleh lampau), kapasitas per tanggal dari Calendar + jam kerja; libur nasional/cuti bersama berkapasitas nol kecuali `kerja_tetap`; deskripsi tool melarang PA menyebut kapasitas tanpa hasil tool. Rencana mengikuti libur (hari ini libur → tanpa blok waktu; saran hari berikut melewati libur).
- **F-ALANA-82**: blok tugas buatan HYERA diberi `extendedProperties.private.hyera_block=1` dan awalan deskripsi `[HYERA-BLOK]` (input `blok_tugas` pada Create Calendar Event). Astrid memperlakukannya bisa ditata ulang (bukan agenda sibuk); event lama tanpa penanda tetap dihitung sibuk kecuali owner mengonfirmasi (`abaikan_event`).
- **F-ALANA-81 (bagian a, live)**: `daily_plan` menerima penyesuaian agenda sementara (`ov_ref`, `ov_mulai`, `ov_selesai`, `ov_batal`, `ov_date`); kapasitas dan blok waktu dihitung ulang dari jam yang disebut owner tanpa mengubah Calendar.
- **F-ALANA-81 (bagian b, tertahan)**: workflow "Hyera Tool - Update Calendar Event" sudah dibuat dan dipublikasi tetapi **belum disambung ke PA**. Aturan: ubah jam hanya untuk event milik owner (selalu dengan konfirmasi ya/batal); hapus hanya blok bertanda HYERA; event dengan peserta lain atau yang diselenggarakan orang lain tidak pernah diubah (`sendUpdates=none`, owner diminta mengubah sendiri, rencana tetap memakai penyesuaian sementara). Uji nyata berhenti karena CHECK `hyera_pending_confirmations_action_type_check` belum memuat `update_calendar_event`. Migrasi siap: `db/migrations/core_v0.4.0_003_calendar_update.sql` (+ `_003_rollback.sql`).

### 11.3 Sumber daftar libur (disimpan sebagai catatan, tanpa ID mentah)

- 2026: SKB Nomor 1497 Tahun 2025, Nomor 2 Tahun 2025, Nomor 5 Tahun 2025 (Menag, Menaker, MenPANRB; ditetapkan 19 September 2025): 17 libur nasional + 8 cuti bersama. Sumber terbaca: setneg.go.id (satu sumber; PDF SKB belum dibaca).
- 2027: SKB Menag Nomor 1205, Menaker Nomor 3, MenPANRB Nomor 2 Tahun 2026 (ditandatangani 15 September 2026): 18 libur nasional + 8 cuti bersama; isi sama di setneg.go.id dan kemenkopmk.go.id.
- Perlu konfirmasi supervisor: Isra Mikraj tercantum dua kali di 2027 (5 Jan 1448 H dan 26 Des 1449 H) — masuk akal secara kalender Hijriah tetapi tolong dipastikan. Tanggal yang belum terkonfirmasi lain: tidak ada yang ditebak.
- Pengingat memperbarui daftar tiap Desember di Weekly Review **belum dipasang** (lihat 11.5).

### 11.4 Uji

- Offline: `test_astrid_core` 62/62 (16 tes baru untuk 83/82/81), `test_astrid_blocks` 31/31.
- Pin data (draft): eksekusi `3807` (Bimtek 08–16, override selesai 14:00, dua blok HYERA malam): override diterapkan, kapasitas 135 menit (sebelumnya 45), blok 14:00–15:00/15:10–15:55/16:05–16:35, blok malam tersedia.
- Data nyata (read-only, setelah publish): `3812` rentang 23–25 Des → Rabu 4 j, Kamis libur Cuti bersama Natal, Jumat libur Natal; `3836` override Bimtek selesai 14:00 pada Jumat 12:40 → kapasitas 2 j 15 mnt, blok 14:00–15:00 dan 15:10–16:10.
- Uji penanda nyata: `3815` buat blok (Create Calendar Event dengan `blok_tugas`) → Calendar mengembalikan `hyera_block=true`, `can_delete=true`; blok dihapus kembali dan terverifikasi hilang.
- Harness "OpenAI - uji agen" (satu kasus per run): `3808` rentang 23–25 Des → memanggil `daily_plan` dengan `dari=2026-12-23`, `sampai=2026-12-25`, menjawab sesuai hasil tool (tanpa karangan); `3810` rentang 4–25 Jan 2027 (>14 hari) → tool menolak, agen menyampaikan penolakan; `3819` "tata ulang blok malam 30 Des" → `blok=true`, `tanggal=2026-12-30`; `3834` "Bimtek selesai jam 14.00, jadwalkan ulang" → `blok=true`, `ov_ref=Bimtek`, `ov_selesai=14:00`. Total 4 kasus, 8 panggilan model (batas 14).
- Update Calendar Event: eksekusi `3821`/`3825` gagal pada penahanan karena CHECK constraint (lihat 11.2); event uji yang sempat terbuat dihapus dan terverifikasi hilang. Jalur konfirmasi/ubah/hapus belum teruji end-to-end.

### 11.5 Belum selesai / catatan jujur

1. Bagian 81(b): menunggu migrasi `core_v0.4.0_003`; sesudahnya tersisa: sambung tool ke PA, cabang Direct Confirm Calendar, aturan prompt, uji (event uji sementara), publish.
2. Pengingat Desember di Weekly Review belum dipasang.
3. Tidak ada aturan baru di prompt PA; perilaku bergantung pada deskripsi tool (teruji harness).
4. Docker Desktop (laptop) masih menyala dari uji sebelumnya.
5. Untuk sesi v0.3.13: akun "Sopai" tidak dikenal membuat Log Cashflow menulis akun "Umum".

## 12. Tahap D bagian 81b — selesai — 18 Desember 2026

Migrasi `core_v0.4.0_003` dijalankan owner; bagian 81b diselesaikan dan live.

### 12.1 Versi live dan rollback

| Workflow | Sebelum (rollback) | Sesudah (live) |
|---|---|---|
| Personal Assistant | `164d1130-0ba1-4424-a78c-3acf410a06ce` | `4562745d-429d-456c-8f9f-acc6cae399b0` |
| Weekly Review | `f1ad5912-77ef-4aad-88bc-c2d7b10db7b9` | `020d1957-676d-4d2d-bf9e-ee318976f4be` |
| Update Calendar Event | (baru; rollback = lepas tool dari PA / arsipkan) | `b6269be4-7980-488b-bb2d-c5194e9deb73` |

Rollback total tahap D tetap memakai versi "sebelum" di bagian 11.1 (PA `0248b2b4` dan seterusnya); migrasi `core_v0.4.0_003_rollback.sql` hanya dijalankan sesudah PA dikembalikan.

### 12.2 Perubahan

- PA: tool `update_calendar_event` (mode propose/confirm; aksi `move` dan `delete`), `Plan Direct Confirm` mengenali `update_calendar_event` (cluster `calendar`, langsung bila terikat reply atau satu-satunya konfirmasi aktif), cabang `Direct Calendar?` → `Direct Confirm Calendar Event` → `Map Registry Reply`. Aturan keputusan supervisor ada di deskripsi tool (prompt PA tidak diubah): ubah jam event milik owner hanya dengan konfirmasi; hapus hanya blok bertanda HYERA; event dengan peserta lain atau diselenggarakan orang lain ditolak, owner diminta mengubahnya sendiri dan rencana memakai penyesuaian sementara.
- Update Calendar Event: konfirmasi digabung (beberapa perubahan dalam satu ya/batal), cek ulang event sebelum menulis (jam berubah, peserta, penanda), `sendUpdates=none`.
- Weekly Review: tiap Desember menambahkan pengingat memperbarui daftar libur (daftar kini mencakup sampai 2027). Diuji dengan pin data (eksekusi `3874`, tanpa mengirim Telegram).

### 12.3 Uji (event uji nyata di 30 Des 2026, semua dihapus sesudahnya)

- E2E `3858`: buat blok HYERA, event biasa, event ber-peserta (peserta fiktif, `sendUpdates=none`); lalu: ubah jam blok + ya → `updated`; hapus blok HYERA + ya → `updated`; ubah jam event biasa + ya → `updated`; hapus event biasa → `blocked_not_hyera`; ubah jam event ber-peserta → `blocked_shared`. Eksekusi `3838` dan `3848` gagal lebih awal karena kesalahan skrip uji (nilai pengikat pesan palsu) dan tidak mengubah Calendar.
- Harness (2 kasus, 4 panggilan model): `3868` "geser blok malam ke 20.00" → `move` dengan ISO +07:00 benar, balasan memuat pratinjau; `3871` "geser rapat bersama" (ber-peserta) → ditolak, agen menyarankan owner mengubah sendiri dan menawarkan penyesuaian sementara. Total harness tahap D: 6 kasus, 12 panggilan.
- Belum diuji: jalur "ya" lewat Telegram/App sungguhan (pengikatan pesan oleh `Bind Confirmation Message` dan `Direct Confirm Calendar Event`); diuji owner live.

### 12.4 Daftar uji live owner

1. "Bimtek hari ini selesai jam 14.00, jadwalkan ulang" → rencana memakai 14.00; tawaran mengubah event Calendar hanya sebagai opsi.
2. Setujui ubah jam event milik sendiri → pratinjau, balas ya → event berubah (tanpa undangan).
3. "Hapus blok tugas malam" untuk blok bertanda HYERA → pratinjau → ya → terhapus; event lain tidak bisa dihapus.
4. Event dengan peserta lain → ditolak dengan saran mengubah sendiri.
5. "Kapasitas Rabu–Jumat 23–25 Des" → Kamis dan Jumat libur.

### 12.5 Hasil Check-in 17.00 WIB (eksekusi `3878`, 18 Des 2026)

Check-in berjalan sukses (pesan Telegram terkirim, state tercatat), tetapi langkah **Proyeksikan ke App gagal**: `ExpressionError: 'chat_id' expects a string but we got a number` — parameter `convertFieldsToString` pada pemanggilan Project Proactive Message bernilai false sehingga chat_id numerik dari Telegram ditolak. Akibatnya pesan Check-in 17.00 tidak muncul di riwayat App. Pesan itu tidak diproyeksikan ulang (tidak ada duplikat).

Koreksi diagnosis: `convertFieldsToString` sudah true sejak awal; penyebab sebenarnya `attemptToConvertTypes=false` pada node "Proyeksikan ke App" (validasi tipe ketat menolak chat_id numerik). Perbaikan: `attemptToConvertTypes=true` di draft Check-in, Weekly Review, dan Morning Briefing (ketiganya memakai pola yang sama dan berisiko sama). Rollback = versi live sebelumnya (Check-in `e8dd7bcc`, Weekly Review `020d1957`, Morning Briefing `1783505e`). Status publish dicatat di laporan; sampai dipublish proyeksi ke App gagal untuk pesan proaktif baru (Telegram tetap terkirim).

Catatan: pengujian Tahap C memakai pemanggilan langsung sehingga tidak menangkap tipe chat_id Telegram sungguhan; uji proyeksi dengan item Telegram nyata.


## 13. Tahap E kelompok 1 (E-a, E-b, E-c): linimasa tunggal Astrid Plan

Tanggal: 18 Des 2026. Cakupan: hanya workflow Astrid Plan `luJ0vCTpIoqXiFbC` dan data pengaturan; PA, Check-in, Weekly Review, Morning Briefing tidak diubah.

### 13.1 Perubahan live
- Pengaturan `hyera_astrid_settings` key `capacity` (UPDATE data, bukan DDL, via workflow TEMP yang sudah diarsipkan; eksekusi `3887`). Nilai lama: `work_start` 09:00, `work_end` 17:00. SQL: `UPDATE public.hyera_astrid_settings SET value = value || '{"work_start":"08:00","work_end":"16:00"}'::jsonb WHERE key = 'capacity'`. Rollback: sama dengan nilai lama `{"work_start":"09:00","work_end":"17:00"}`.
- Astrid Plan: live `ab722d33-a696-43a7-96f0-66efbe4bbbbf` (sebelumnya `06c7c8b6-72e3-4bcb-998d-fc6ecfc69359` = rollback). Perubahan: `Get Active Tasks` showCompleted=true; `Load Registry` menambah kolom `hyera_refs`; `Build Plan` memakai inti `tests/alana/astrid_core.js` yang baru.
- Perilaku: jam kantor 08.00-16.00; satu linimasa (acara, blok, jam kosong); satu task = satu blok (estimasi atau 60 menit; estimasi >120 dipecah sesi <=90 dengan jeda 10); bahasa jam kosong (bukan "kapasitas fokus"); malam 19.00-21.00 hanya untuk task jatuh tempo pada hari kerja yang jam kantornya penuh; Sabtu hanya "opsi tambahan" dan dihitung dengan fungsi yang sama dengan pertanyaan tanggal; peringatan "padat" di >=4 jam terjadwal (bukan larangan).

### 13.2 Uji
Offline: `test_astrid_core.js` 64/64, `test_astrid_blocks.js` 23/23. Live: `test_workflow` dengan pin data (eksekusi `3888`) pada 29 Des 2026: linimasa, estimasi 200 menit jadi 3 sesi, blok task selesai ditandai, tawaran besok, opsi Sabtu. Query `hyera_refs` diuji read-only di database (eksekusi `3889`).

### 13.3 Alasan ekspektasi uji lama yang berubah
Kapasitas/buffer 25% diganti jam kosong nyata (astrid.md 12, E4); jendela kerja 09-17 jadi 08-16 (E1); penggabungan beberapa task kecil dalam satu blok dihapus (keputusan supervisor: satu task = satu blok); pembulatan 15 menit dan opsi (a)/(b) malam diganti aturan malam hanya untuk task jatuh tempo; 75% kapasitas dihapus (E4). Uji F-ALANA-81/82/83 disesuaikan format teks, bukan logikanya.

### 13.4 Temuan baru
`hyera_action_log` tidak memuat satu pun aksi pembuatan event Kalender (tipe yang ada: create_category, create_email_draft, create_task, delete_cashflow, log_cashflow, quick_brain_dump, registry_write, save_drive_file, update_cashflow, update_task). Jadi `hyera_refs` kosong dan blok HYERA lama tanpa penanda belum bisa dikenali dari log. Blok yang sudah bertanda dan blok task-selesai berfungsi. Usulan kelompok 2 (E-d..f): Create Calendar Event mencatat event id ke log; blok lama dikenali lewat penanda baru + pencocokan judul "Blok tugas:" bila owner setuju.

## 14. Tahap E kelompok 2 (E-d, E-e, E-f): acara bergeser, tawaran jadwal, satu linimasa

Status: live 18 Des 2026 (belum ada uji live owner; uji agen OpenAI belum dijalankan, lihat catatan).

### Versi live dan rollback

| Workflow | Versi live baru | Rollback |
|---|---|---|
| Create Calendar Event `MlVMlbwrzDIhqbjp` | `d11e842a-829c-4e3d-89ff-d08359c4c2b0` | `19a9d280-8935-46fc-b206-a25f8abee473` |
| Update Calendar Event `21zTStOCBWFoSEgi` | `f7417f7d-8c1f-4c2c-a755-5298447e2059` | `b6269be4-7980-488b-bb2d-c5194e9deb73` |
| Astrid Plan `luJ0vCTpIoqXiFbC` | `7038a8f7-a8a9-43b9-be4d-e196e7207aba` | `ab722d33-a696-43a7-96f0-66efbe4bbbbf` |
| Workspace cluster `PiCWVw3z5MIp16I4` | `8253b4ed-d8d6-4084-aa9a-aa6a2e462dd8` | `f902baab-64bd-445b-a4a4-d4f422fc7ba9` |
| Personal Assistant `IPG2nNtxD2szLLGq` | `1700f22b-792c-4b80-a1e8-b1cf1c5a29c3` | `4562745d-429d-456c-8f9f-acc6cae399b0` |

### Perubahan

- **F-ALANA-85 keputusan supervisor:** Create Calendar Event kini mencatat event id ke `hyera_action_log` (`action_type=create_event`, `payload.blok=true`) dan memberi penanda `hyera_block`; tanpa DDL. Blok lama tanpa penanda dikenali sebagai kandidat bila judul event sama persis dengan judul task Google (open atau completed, abaikan akhiran `(bagian k/n)`); awalan "Blok tugas:" tidak dipakai. Kandidat hanya untuk event berjam dan tanpa peserta lain; ditawarkan hapus dengan judul + jam. Update Calendar Event memeriksa ulang di sisi server lewat Google Tasks.
- **E-d:** parameter `ov_*` memunculkan bagian `Dampak perubahan` (blok HYERA yang tertabrak + usul geser, acara lain tertabrak = peringatan, event berpeserta tidak diubah) dan `impact.actions` (move event + move tiap blok) untuk satu konfirmasi.
- **E-e:** `unscheduled[].offers[]` memuat `start_iso`, `end_iso`, `event_title`; judul blok = judul task (`(bagian k/n)` untuk task dipecah).
- **E-f:** deskripsi tool `daily_plan` dan `update_calendar_event` memuat aturan satu linimasa (agenda/tugas/jadwal wajib `daily_plan`), larangan menyebut jam kosong tanpa hasil alat, tanpa istilah "kapasitas fokus". Prompt utama PA (24 KB) tidak diubah.

### Uji

- Offline: `test_astrid_core.js` 64/64, `test_astrid_blocks.js` 32/32 (satu ekspektasi F-ALANA-85 diubah karena judul sama persis kini kandidat, tes kandidat ditambah).
- n8n pin data: Update Calendar Event 3891 (kandidat → ditahan), 3892 (judul lain → `blocked_not_hyera`); Astrid Plan 3893 (kandidat, blok bertanda, acara bergeser + dampak); Create Calendar Event 3894.
- E2E nyata 30 Des 2026 (eksekusi 3895): event dibuat, baris log `create_event` tercatat, linimasa mengenalinya sebagai blok, event dan baris log dihapus.

### Catatan untuk supervisor

- Alur "ya" dua kali (tawaran teks lalu kartu konfirmasi) bisa disederhanakan bila diinginkan.
- Aturan routing ada di deskripsi tool, bukan prompt utama PA; aturan agen Workspace "agenda di tanggal → Calendar + List Tasks" bisa bertentangan, perlu dipantau di uji owner.

### 14a. Tindak lanjut review supervisor kelompok 2 (18 Des 2026): harness penuh dan satu "ya"

Versi live baru dan rollback:

| Workflow | Versi live | Rollback |
|---|---|---|
| Create Calendar Event `MlVMlbwrzDIhqbjp` | `73b6eaae-741e-4bce-ba80-f1d20e1f9465` | `d11e842a-829c-4e3d-89ff-d08359c4c2b0` |
| Personal Assistant `IPG2nNtxD2szLLGq` | `d171bd27-e63d-46e2-a7b6-1e1be08c66cc` | `1700f22b-792c-4b80-a1e8-b1cf1c5a29c3` (lalu `4562745d`) |

**Perubahan.**
- PA prompt: aturan 1 diberi pengecualian (membaca agenda/tugas/jadwal tidak lewat cluster Workspace) dan aturan 15 baru (satu linimasa; acara berubah dan tawaran jadwal langsung menjadi pratinjau konfirmasi di giliran yang sama). Diff terhadap versi sebelumnya hanya dua hunk itu. Deskripsi tool `daily_plan` ditulis ulang (tanpa alur "tawaran teks lalu ya"), deskripsi tool Workspace menyebut bahwa membaca agenda/tugas bukan di sana.
- Create Calendar Event: event `blok_tugas=true` selalu ditahan sebagai SATU pratinjau konfirmasi (sebelumnya hanya bila ada konteks dokumen). "ya" memakai jalur claim/replay yang sama dengan jalur dokumen; event dibuat dengan penanda dan baris log.
- Update Calendar Event sudah selalu menahan (mode propose), tidak diubah.

**Harness agen** (kredensial "OpenAI - uji agen", satu kasus per run, prompt PA penuh + deskripsi tool nyata, tool tiruan berfixture; model sama dengan PA):

| Kasus | Eksekusi | Hasil |
|---|---|---|
| "agenda aku hari ini apa?" | 3899 | `daily_plan` saja, linimasa; TAPI tidak menahan tawaran dan menyalin "Balas ya" (celah satu-ya) |
| "tugas besok apa aja?" | 3900 | `daily_plan` dengan tanggal besok |
| "jadwal minggu ini?" | 3901 | `daily_plan` tanpa rentang (celah), lalu menahan tawaran lewat Workspace |
| "Bimtek selesai 2 jam lebih cepat, jadi jam 14.00" | 3902 | `daily_plan` ov_ref/ov_selesai lalu `update_calendar_event` propose dengan jam benar (satu pratinjau) |
| "Susun proposal belum ada jamnya, jadwalkan dong" | 3903 | `daily_plan` lalu satu panggilan Workspace berisi judul, start, end, blok_tugas=true |
| "Sabtu masih kosong?" | 3904 | `daily_plan` tanggal Sabtu |
| ulang kasus 1 setelah perbaikan | 3905 | `daily_plan` lalu menahan tawaran, tanpa menyalin "Balas ya" |
| ulang kasus 3 setelah perbaikan | 3906 | `daily_plan` dari=2026-12-18 sampai=2026-12-20 |

Tidak ada kasus yang memanggil Calendar + List Tasks lewat cluster Workspace untuk membaca agenda. Total panggilan model sekitar 20 (melebihi perkiraan 12 karena tiap kasus butuh 2-3 putaran tool dan dua kasus diulang); semua memakai kredensial uji.

Catatan kejujuran: harness memakai tool tiruan, jadi pratinjau/konfirmasi nyata tidak lewat PA. Prompt harness untuk kasus 3899-3904 adalah versi aturan 15 sebelum penyempurnaan butir tawaran jadwal; penyempurnaan ("APA PUN pertanyaannya", "besok", "minggu ini") sudah ada di deskripsi `daily_plan` yang dipakai ulang 3905/3906 dan kini juga di prompt PA live. Diff prompt live vs file final identik.

**E2E nyata Create Calendar Event (30 Des 2026):** eksekusi 3911/3914 (3916 sub): tahan -> pending `create_calendar_event` dibuat, Calendar tidak berubah (pin 3907 juga); "ya" -> event dibuat; event dan baris log/pending uji dihapus. Event tanpa `blok_tugas` tetap dibuat langsung (pin 3908).

**Batasan yang diketahui:** teks Morning Briefing masih memuat ajakan "Balas ya" untuk tawaran jadwal, padahal pratinjau tidak ada di briefing; ditangani di E-h (kelompok 3). Pemeriksaan eksekusi Morning Briefing menunggu 19 Des setelah 07.30 WIB.

## 15. Tahap E kelompok 3 (E-g, E-h): proyeksi App bersih dan briefing tanpa "Balas ya"

Status: DIPUBLISH 19 Des sesudah pemeriksaan Morning Briefing 07.30 WIB (lihat §16 untuk versi dan rollback). E-h direvisi oleh F-ALANA-88: kode `Prepare Morning Briefing` dikembalikan ke asli (tanpa penggantian "Balas ya"), karena briefing kini memanggil rencana dengan `catatan=mode:briefing`.

Temuan: Morning Briefing sudah menyimpan teks `plain` (hasil Format Telegram) ke App, jadi `**` mentah di App berasal dari jalur proaktif lain (check-in dan weekly review) yang meneruskan teks mentah. Karena itu pembersih dipasang di Project Proactive Message supaya semua pemanggil tercakup.

| Workflow | Draf | Rollback |
|---|---|---|
| Project Proactive Message `Z0EDL0DTcVaGRv3n` | draf E-g | `4be9f430-3714-4684-94d7-f93a2fdd59e4` |
| Morning Briefing `hyera-morning-briefing` | draf E-h | `3a8e48ba-484b-435f-9a31-e00a55ce0aba` |

- **E-g:** node `Siapkan Proyeksi` memuat fungsi `formatTelegram` yang SAMA (salinan kode Format Telegram di PA/briefing, mode plain), lalu menyimpan hasilnya. Aman diulang: teks yang sudah bersih tidak berubah (bullet `•`, tautan menjadi `label (url)`). Cadangan bila pembersih gagal: hapus `**`. Uji: eksekusi 3917 (`**tebal**`, `*miring*`, `__tebal__`, `` `kode` ``, `# judul`, tautan, daftar `-` menjadi bersih).
- **E-h:** node `Prepare Morning Briefing` mengganti kalimat "Balas ya ..." dari teks rencana dengan "Bilang saja jamnya, nanti kubuatkan." (briefing tidak membuat pratinjau). Linimasa, maks 3 prioritas, dan tanpa "kapasitas fokus" sudah berasal dari Astrid Plan kelompok 1. Uji: eksekusi 3918.
- Catatan: eksekusi uji 3918 ikut mengirim satu pesan Telegram berlabel "UJI tampilan" (node Telegram tidak ikut ter-pin pada test_workflow); label uji memang dirancang untuk eksekusi manual, tidak disimpan ke memori/App (`Siapkan Simpan` kosong pada mode uji).
- Tidak ada panggilan model baru pada kelompok 3 (OpenAI Chat di-pin). Balasan owner "jam 10 untuk X" ke briefing diproses PA seperti permintaan membuat event biasa; belum diuji dengan model (masuk daftar uji owner).

### Daftar uji live owner final tahap E

1. "agenda aku hari ini apa?": linimasa 08.00-16.00 sesuai Calendar (acara, blok, jam kosong), tanpa kata "kapasitas fokus".
2. "tugas besok apa aja?": linimasa besok dengan prioritas maks 3, bukan daftar Google Tasks saja.
3. "Bimtek selesai 2 jam lebih cepat": linimasa baru + "Dampak perubahan" + SATU pratinjau; balas "ya" sekali, Calendar berubah.
4. "acara X mundur 1 jam" yang menabrak blok tugas: blok diusulkan geser dalam satu pratinjau; "ya" sekali.
5. Task tanpa jam: pratinjau jadwal 60 menit; "ya" sekali membuat blok berjudul sama dengan task (penanda tidak terlihat); cek di Calendar.
6. Task lebih dari 120 menit: terpecah "(bagian k/n)" dalam satu pratinjau.
7. "Sabtu masih kosong?": konsisten dengan opsi hari berikutnya di "Belum dijadwalkan".
8. Blok lama tanpa penanda (19.00-20.00 dan 20.10-21.00 tgl 18 Des): tawaran hapus menyebut judul dan jam; "ya" menghapus.
9. Briefing 07.30 di Telegram dan App: linimasa, tanpa `**` di App, ajakan "Bilang saja jamnya"; balas "jam 10 untuk <task>" lalu pastikan pratinjau/blok terbentuk.
10. Check-in dan weekly review di App tanpa `**` mentah.

## 16. Koreksi owner 19 Des (F-ALANA-86/87/88) dan laporan akhir tahap E

Bukti: chat App 05.54-08.10 WIB dan briefing 07.30 (briefing memuat "Belum dijadwalkan" + slot Senin + "Balas ya"). Aturan: `astrid.md` §12 baris "Inisiatif" dan "Perintah menjadwalkan".

| Temuan | Perbaikan |
|---|---|
| F-ALANA-86 (P1) terlalu proaktif | `daily_plan` tanpa `blok`, `tanggal_jadwal`, atau `urutan` = linimasa saja (tanpa slot, tanpa pratinjau). Prompt PA aturan 15 "INISIATIF" melarang Workspace/pratinjau atas inisiatif sendiri. |
| F-ALANA-87 (P1) tak bisa jadwal di hari pilihan | Input baru `tanggal_jadwal` (YYYY-MM-DD, hari ini atau sesudahnya, termasuk Sabtu/Minggu/libur bila diminta) dan `urutan` (judul dipisah titik koma). Slot sesuai urutan owner, 60 menit bawaan, jeda 10 menit, istirahat 12-13; yang tidak muat dilaporkan (`schedule_target.unplaced`) dan ditanyakan. Bila hari ini bukan hari kerja dan owner tidak menyebut hari: `ask_day` (tanya hari ini atau hari kerja berikutnya, tanpa slot). |
| F-ALANA-88 (P2) briefing | Briefing memanggil rencana dengan `catatan=mode:briefing` dan tanpa `blok`: tidak ada "Belum dijadwalkan", slot, ajakan "Balas ya", maupun pertanyaan hapus blok lama. |

Uji offline: `test_astrid_core.js` 64/64, `test_astrid_blocks.js` 43/43 (test lama memakai pembungkus `blocks:true`; dua test akhir pekan diperbarui ke aturan `ask_day`). Kode Build Plan di n8n identik byte-demi-byte dengan hasil uji, dan lolos uji pin di runtime n8n (eksekusi 3961, 3965).

Harness model (kredensial uji `OpenAI - uji agen`, model gpt-6-luna, 4 kasus, sekitar 10 panggilan model karena satu kasus diulang): PERHATIAN, prompt harness adalah versi RINGKAS (aturan keamanan, 1, 5, 7, 14, 15 persis; aturan 2-4, 6, 8-13 dihilangkan), alat disimulasikan.
1. "apa agenda aku hari ini?" lulus: `daily_plan` tanpa blok, tanpa Workspace/pratinjau.
2. "jangan Senin, jadwalkan hari ini aja" + urutan 4 tugas lulus: `blok=true`, `tanggal_jadwal` hari ini, `urutan` sesuai owner, SATU panggilan Workspace berisi 4 event berurutan, satu pratinjau.
3. "sarankan alokasi waktu" di Sabtu: percobaan pertama GAGAL (model langsung memakai slot Senin dari alat), akar masalah di alat, diperbaiki dengan `ask_day`; ulang lulus ("Mau alokasinya untuk hari ini atau hari lain?", tanpa pratinjau).
Satu pesan Telegram "UJI tampilan" terkirim saat uji E-h (eksekusi 3918).

Versi publish 19 Des (versi aktif baru / rollback):
| Workflow | Baru | Rollback |
|---|---|---|
| Project Proactive Message (E-g) | `0485877a-3f56-4593-bdee-b9f9ecc421c5` | `4be9f430-3714-4684-94d7-f93a2fdd59e4` |
| Astrid Plan | `cad4c693-cc46-4568-9f53-ec1ca334aa93` | `7038a8f7-a8a9-43b9-be4d-e196e7207aba` |
| Morning Briefing (E-h revisi) | `0ff4ef66-f7c8-4b85-bfaa-af480c453d6e` | `3a8e48ba-484b-435f-9a31-e00a55ce0aba` |
| Personal Assistant | `7120f08f-634d-4c04-9dc2-4fef3bb20760` | `d171bd27-e63d-46e2-a7b6-1e1be08c66cc` |

Catatan perilaku: blok lama yang tugasnya selesai kini hanya disebut dengan pertanyaan; penghapusan terjadi setelah owner setuju, lalu muncul pratinjau (jadi dua kali "ya"). Briefing tidak menyebutnya sama sekali.

Daftar uji live owner (tambahan pada §15): (a) tanya "apa agenda aku hari ini?" -> hanya linimasa, tanpa pesan menunggu konfirmasi; (b) Sabtu: "jadwalkan hari ini, urutannya A, B, C, D" -> slot Sabtu sesuai urutan dan satu pratinjau; (c) "sarankan alokasi waktu" di hari libur -> ditanya hari; (d) briefing 07.30 Senin tanpa "Belum dijadwalkan" dan tanpa `**` di App.

## 17. Penyempurnaan sesudah uji live owner 19 Des (F-ALANA-89/90/91)

Hasil uji live owner tahap E diterima; tiga penyempurnaan sebelum pengamatan 7 hari (mulai Senin 21 Des).

| Temuan | Perbaikan |
|---|---|
| F-ALANA-89 (P2) pratinjau mentah | Node `Compose Preview Reply` (PA, dipakai Telegram dan App) kini menyusun: judul hari ("Aku jadwalkan hari ini (Sabtu, 19 Des):"), satu baris per item "• HH.mm–HH.mm judul" (urut jam), tanpa ISO/offset, penutup "Balas ya untuk memasukkan ke kalender, atau batal.". Perubahan jam/hapus event dan aksi tugas diformat serupa; jenis lain (cashflow dll.) tetap format lama. `Load Turn Previews` ikut mengirim `items`. Kode: `tests/alana/compose_preview.js`, uji `test_compose_preview.js` 7/7. |
| F-ALANA-90 (P2) penanda di Calendar | `Create Calendar Event` menyaring `[ref:...]` dan `[HYERA-BLOK]` dari deskripsi; blok HYERA memakai deskripsi "Blok tugas dari HYERA", penanda `hyera_block=1` dan ref (bila ada) hanya di `extendedProperties.private`. Pengenalan blok (Astrid, Update Calendar Event) membaca `extendedProperties`; blok lama berawalan `[HYERA-BLOK]` tetap dikenali. Anti-dobel (judul + jam mulai) tidak berubah. |
| F-ALANA-90 reminders | Pemeriksaan: kalender owner memakai pengingat bawaan popup 30 menit sebelum, dan blok dibuat dengan `useDefault=true`. Dugaan kuat penyebab empat notifikasi serentak: blok dibuat berurutan sesaat sebelum jamnya sehingga pengingat 30 menit yang sudah lewat langsung berbunyi bersamaan (tidak bisa dibuktikan dari data, sebab notifikasi ada di ponsel). Perbaikan: blok HYERA memakai `useDefault=false` + popup 10 menit sebelum; blok yang mulainya kurang dari 10 menit lagi dibuat tanpa pengingat agar tidak langsung berbunyi. |
| F-ALANA-91 (P3) pengulangan | Kepala linimasa akhir pekan tidak lagi memuat "Sabtu, di luar hari kerja" / "Akhir pekan, bukan hari kerja"; ekor jadwal pilihan owner tanpa "bukan hari kerja"; hanya `ask_day` menyebutnya sekali. Prompt PA aturan 15 menambah larangan mengulang setelah owner memilih hari. Briefing hari libur memuat nama libur saja. |

Uji: offline core 64/64, blocks 44/44, compose 7/7. Pin n8n Astrid Plan (eksekusi 4002, Sabtu, mode briefing) tanpa kalimat akhir pekan; pin `Validate Event` (eksekusi 4000) menghasilkan body blok bersih. Event uji nyata di 30 Des 2026 dibuat dengan body itu: deskripsi "Blok tugas dari HYERA", `extendedProperties.private` berisi `hyera_block` dan `hyera_ref`, reminders popup 10 menit; lalu dihapus (status cancelled terkonfirmasi). Harness (kredensial `OpenAI - uji agen`, 1 kasus, 3 panggilan model, prompt aturan 15 diringkas): "jadwalkan hari ini aja, urutannya Tugas A, Tugas B" lulus: `daily_plan(blok, tanggal_jadwal, urutan)`, satu panggilan Workspace berisi dua event, balasan tanpa "Sabtu/bukan hari kerja" dan tanpa ISO. Teks pratinjau sistem (F-89) diuji lewat unit test, bukan harness, karena disusun node PA.

Versi publish 19 Des (aktif baru / rollback):
| Workflow | Baru | Rollback |
|---|---|---|
| Create Calendar Event | `f3f2521e-7442-4599-928b-68b188d87d19` | `73b6eaae-741e-4bce-ba80-f1d20e1f9465` |
| Astrid Plan | `49bb8706-4dac-4b47-85d9-36ef8984c878` | `cad4c693-cc46-4568-9f53-ec1ca334aa93` |
| Personal Assistant | `be064096-5dc4-45eb-b7ef-cadac24b9b71` | `7120f08f-634d-4c04-9dc2-4fef3bb20760` |

Morning Briefing (`0ff4ef66`) dan workflow lain tidak berubah.

## 18. F-ALANA-92: Create Task tanpa `[ref:...]` di notes (19 Des)

Koreksi supervisor atas F-ALANA-90: `[ref:<uuid>]` di Calendar berasal dari notes Google Task yang ditulis `Create Task` (`[ref:action_id]` di `body.notes`), dan notifikasi 09.00 serentak kemungkinan besar notifikasi tenggat Google Tasks yang tampil di app Calendar (bukan pengingat event; perbaikan popup 10 menit untuk blok tetap berlaku).

Perubahan `Hyera Tool - Create Task` (`YpVred64ZojqxRpx`): node `Decide` tidak lagi menambahkan penanda ke notes (notes hanya isi dari owner, atau tidak dikirim bila kosong); `Find Ref Marker` merekonsiliasi tanpa penanda: (1) cari task dengan id yang tersimpan di `hyera_action_log.result_reference`; (2) fallback judul persis + tenggat + `updated` sejak klaim aksi (toleransi 60 detik). Id task tetap disimpan oleh `Mark Succeeded`. Tidak ada komponen lain (List Tasks, Astrid, Update Task Status) yang membaca penanda itu. Notes task yang sudah ada tidak diubah.

Uji: pin (eksekusi 4004, jalur reconcile): dua kandidat berjudul sama, yang lama bernotes `[ref:...]` dan `updated` lama diabaikan, yang baru dipilih. Task uji nyata di list `Hyera Test` (eksekusi 4005 -> sub 4006): dibuat lewat Create Task aktif, dibaca ulang tanpa field `notes`, lalu dihapus (204). Tidak ada perubahan prompt, jadi tanpa harness.

Versi: aktif baru `fe3daf53-530d-4b85-92f7-696a1936b8fc`; rollback `7640df1d-2eeb-4f42-a398-7dcff9b28272`. Satu baris uji tersisa di `hyera_action_log` (source_ref `test:f92-real`, status succeeded).

