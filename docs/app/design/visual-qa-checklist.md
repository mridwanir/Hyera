# Visual QA & Acceptance Gate

Status: dijalankan per rilis App terhadap implementasi Flutter; hasil dan bukti tiap baris dicatat di dokumen progres ([app-design-v1.0-progress](../app-design-v1.0-progress.md), [app-v0.1-progress](../app-v0.1-progress.md), [app-v0.2-progress](../app-v0.2-progress.md)). Baris tanpa bukti di dokumen progres berarti belum dijalankan. Each row requires actual evidence, result PASS/FAIL/SKIP with reason, build/commit, device, date, theme and locale. P0/P1 failures block design release in affected scope; P2/P3 backlog with owner decision. Do not substitute screenshots for security tests.

| ID | Priority | Test | Expected |
|---|---|---|---|
| VQA-01 | P1 | Home both themes | persona master intact, hero/gradient/halo, minimal layout |
| VQA-02 | P1 | 320/360/390/430 logical widths, short screen | no overflow, scroll, composer reachable |
| VQA-03 | P1 | wide >=840 / landscape | rail, max content width 720, correct branch |
| VQA-04 | P1 | text scale 1.0/1.3/2.0 | no truncation of critical text, no overlap |
| VQA-05 | P1 | TalkBack & touch | labels, logical order, 48dp targets, focus visible |
| VQA-06 | P1 | color contrast solid + actual gradients | 4.5 normal, 3 large/control; status not color-only |
| VQA-07 | P1 | System/Light/Dark switch | correct tokens, OS follows, no restart required |
| VQA-08 | P1 | ID/EN | all UI strings translated, no broken format, long labels wrap |
| VQA-09 | P2 | reduced motion/background | loops stopped, static fallback, no forced delay |
| VQA-10 | P1 | Home/Chat/Settings navigation/back | branch state preserved; no obscured content |
| VQA-11 | P0 | signedOut/start/401/revoke | pairing redirect; protected routes inaccessible |
| VQA-12 | P0 | valid/invalid/expired QR, manual, camera denial | existing security validator; camera stops |
| VQA-13 | P0 | chat capability false/unknown | no submit or fake ready; loading/error distinct |
| VQA-14 | P1 | offline/Tailscale fail | safe message, read retry, no data leak |
| VQA-15 | P0 | submit double tap, lost ack, same ID retry | no duplicate write; preserve canResend |
| VQA-16 | P0 | queued/running/job failure/unknown | no fake progress/success; no blind resend after ack |
| VQA-17 | P0 | logout online/offline | local clear and correct remote-status wording |
| VQA-18 | P0 | confirmation future | exact preview, expired/mismatch blocked, no bypass |
| VQA-19 | P0 | attachment/voice absent | no unsupported upload or microphone access |
| VQA-20 | P1 | keyboard & multiline chat | composer visible, content wraps, scroll appropriate |
| VQA-21 | P1 | asset missing / SVG/Lottie fail | static original fallback; no crash |
| VQA-22 | P1 | profile device performance | measure frame timings, no sustained jank in normal interactions |
| VQA-23 | P0 | sanitized logging and mock separation | no tokens, raw errors, user data or demo in real mode |
| VQA-24 | P1 | golden screenshots | stable light/dark Home, Chat, Settings, Pairing, error states |
| VQA-25 | P0 | existing regression + gates | tests retain assertions; APP-G scope and Telegram regression preserved |
| VQA-26 | P2 | launcher icon | correct adaptive/round display on Android |

Evidence template: `ID | build/commit | device/dp | theme | locale | result | screenshot/test log | issue | owner decision`. Capture synthetic content only, redact sensitive data. Widget tests use fake repositories, deterministic time, reduced motion; golden tests run fixed font and DPR; don't regenerate goldens to hide regression. Manual test on Tecno Camon 40 Pro with both themes, keyboard, permissions, offline and real gateway only within approved scope. Require analyze clean, full test results, build evidence, no unresolved P0/P1, rollback path and owner review. Conditional future rows marked N/A with reason, not PASS.

## App v0.2 (`app-design-v1.1`, 8 Des 2026)

Status: NOT RUN (desain + prototipe HTML saja). Format bukti sama dengan di atas. Spesifikasi: `screen-specifications.md` bagian "App v0.2".

| ID | Priority | Item | Test | Expected |
|---|---|---|---|---|
| VQA-27 | P1 | D1 | Kirim pesan sukses, light/dark | Mengirim… → Terkirim → Diproses… → label hilang setelah jawaban; tidak ada label untuk pesan riwayat |
| VQA-28 | P0 | D1/D2 | Mode pesawat saat kirim → hidupkan → Kirim ulang | Bubble tetap + "Gagal terkirim" + penjelas; kirim ulang memakai key sama; satu jawaban; 0 duplikat di `hyera_action_log` |
| VQA-29 | P0 | D2 | Job `failed` vs `outcome_unknown` vs `unknown` | Gagal diproses = kartu merah + Tulis ulang (tidak mengirim otomatis); belum pasti = kartu kuning, **tanpa** tombol kirim/tulis ulang |
| VQA-30 | P1 | D2 | `429` dengan `Retry-After`; ada pesan aktif lain | Tombol nonaktif dengan hitung mundur/alasan; aktif setelahnya; satu ketukan satu kirim |
| VQA-31 | P1 | D2 | Kode bantuan | `correlation_id` hanya di "Detail"; tidak ada uuid/id lain di layar |
| VQA-32 | P1 | D3 | Tahan pesan user & HYERA → Salin teks / Pilih teks | Sheet tampil; SnackBar "Disalin"; isi papan klip identik (termasuk sitasi/URL); TalkBack punya aksi kustom Salin |
| VQA-33 | P1 | D4 | Gulir ke atas lalu jawaban datang; ketuk pill; gulir manual ke dasar | Posisi tidak bergeser; pill muncul sekali; ketuk → ke jawaban baru; pill hilang di dasar; kirim sendiri selalu ke dasar |
| VQA-34 | P1 | D5 | Pilih Gelap → tutup App → buka lagi; simulasi gagal simpan | Tema tetap Gelap tanpa kilatan terang; gagal simpan → catatan tampil, tema tetap berlaku sesi ini; tetap setelah Keluar (R6) |
| VQA-35 | P0 | D6 | Balas lewat menu dan geser; ✕; ganti target | `reply_to_message_id` = id pesan asisten yang dipilih; ✕ membuang kutipan, draf tetap; tidak ada "Balas" untuk pesan user/lokal/kartu |
| VQA-36 | P1 | D6 | Ketuk kutipan di bubble; kutipan riwayat yang aslinya belum dimuat; `404` | Gulir + sorot; teks generik; "Kirim tanpa kutipan" membuat pesan baru |
| VQA-37 | P0 | D6 | Teks internal | `[Konteks balasan]`, id konfirmasi, uuid tidak pernah tampil di bubble/kutipan/riwayat |
| VQA-38 | P1 | D7 | Jawaban dengan 0/1/4 sitasi, format tak dikenal, nama panjang, nama mirip id (diperluas `app-design-v1.2`: lihat VQA-42–49) | Chip benar; +N lainnya; fallback teks apa adanya; "Dokumen" untuk nama mirip id; chip tidak bisa diketuk; tautan Drive tetap seperti v0.1.5 |
| VQA-39 | P1 | D1–D7 | Lebar 320/360/390/412, skala teks 1,3/2,0, keyboard terbuka | Tanpa overflow; aksi wrap; kotak tulis + kutipan terlihat; target ≥ 48 dp (✕, Kirim ulang, pill, +N) |
| VQA-40 | P2 | D1–D7 | Reduced motion | Tanpa putar/sorot/geser animasi; status tetap terbaca; tidak ada pengumuman berulang per poll |
| VQA-41 | P1 | R8 | Buka Chat di HP (360/412) dan tablet ≥ 840; buka drawer lalu Back; Back sistem (gestur dan tombol navigasi) dari Chat; keluar-masuk saat job berjalan | HP: tanpa nav kapsul di Chat; header: menu di **kiri**, drawer dari kiri, **tanpa tombol Kembali**; geser dari tepi tidak membuka drawer; Back menutup drawer dulu, lalu → **layar asal**, tanpa asal → Home (bukan keluar App) (owner 15 Des 2026; App `app-v0.2.x` masih ← "ke Beranda"); sheet/keyboard ditutup dulu; draf, kutipan, posisi gulir, job tetap. ≥ 840: rail tetap |

## D7 locator bertipe (`app-design-v1.2`, 9 Des 2026)

Status: NOT RUN (desain + prototipe HTML). Kasus P2-xx = tabel contoh di `screen-specifications.md` §D7-E. Setiap baris diuji **terang dan gelap**. Unit/widget test parser boleh memakai tabel D7-E sebagai fixture (input → chip → badan → teks salin).

| ID | Priority | Item | Test | Expected |
|---|---|---|---|---|
| VQA-42 | P1 | D7 | P2-01, P2-02, P2-03, P2-04 (halaman, bagian, Brain Dump, campuran) | Chip "nama · hlm. N" / "nama · bagian N" sesuai jenis, urutan sesuai teks; badan tanpa sitasi dan tanpa spasi ganda sebelum tanda baca |
| VQA-43 | P1 | D7 | P2-05, P2-06, P2-07 (dedup) | Duplikat persis dan ejaan locator beda (`hal 5` = `hlm. 5`) jadi satu chip; nama sama dengan `hlm. 2`/`hlm. 7`/`bagian 2` tetap tiga chip |
| VQA-44 | P1 | D7 | P2-08, P2-09, P2-10 (> 3 sumber, nama panjang, nama mirip id) | 3 chip + "+2 lainnya" (ketuk → 5 chip); nama dipotong tengah dengan ekstensi; "Dokumen" tanpa id di layar |
| VQA-45 | P0 | D7 | P2-11a–d, P2-12a–e, P2-13a–b, P2-15, P2-16d (yang tidak boleh jadi chip) | Teks tampil apa adanya, tidak ada teks yang hilang; sitasi di URL/code span/blok kode tetap; jawaban hanya-sitasi tidak kosong; `error`/`empty_source` tanpa chip |
| VQA-46 | P1 | D7 | P2-14, P2-16a–c, P2-17, P2-18 (partial, rentang, sitasi di baris sendiri, tanpa sitasi) | Catatan partial di bawah chip; rentang "hlm. 8–10" / "bagian 2–3", rentang sama jadi satu angka; baris yang hanya berisi sitasi hilang; tanpa sitasi = tanpa baris "Sumber" |
| VQA-47 | P0 | D7/D3 | Salin teks pada P2-04, P2-05, P2-10, P2-16a | Papan klip identik dengan `result.text` (termasuk semua sitasi, duplikat, id, dan tanda `-` asli); tidak dirakit dari chip |
| VQA-48 | P1 | D7 | Skala teks 2,0 di lebar 320 dan 360 untuk P2-04, P2-08, P2-09 | Chip tumbuh tinggi (≥ 32), teks chip wrap, `Wrap` pindah baris; tidak ada overflow horizontal; "+N lainnya" tetap ≥ 48 × 48 dp |
| VQA-49 | P1 | D7 | TalkBack pada P2-02, P2-08, P2-10, P2-16a | Urutan: teks jawaban → "Sumber" → tiap chip "Sumber: <nama utuh>, halaman N" / "…, bagian N" / "…, halaman 8 sampai 10"; "Dokumen" untuk nama mirip id; "+N" dibaca "Tampilkan 2 sumber lainnya" sebagai tombol; chip tidak diumumkan sebagai tombol |

## D7 parser v1.3, aksesibilitas chip, dan "Tulis ulang" vs draf (`app-design-v1.3`, 9 Des 2026)

Status: NOT RUN di HP. Sudah diverifikasi di desain: 51 input tabel D7-E dijalankan sebagai fixture terhadap kode parser prototipe (semua cocok), dan prototipe dicoba di lebar 360 dan 412, terang dan gelap, tanpa error console. Skala teks 2,0 dan TalkBack belum bisa disimulasikan di prototipe. Kasus P2-xx = tabel di `screen-specifications.md` §D7-E; "VD-B22" = §D2-B. Setiap baris diuji **terang dan gelap**.

| ID | Priority | Item | Test | Expected |
|---|---|---|---|---|
| VQA-50 | P0 | D7 | P2-19a/b, P2-20, P2-21a/b, P2-25, P2-31 (tautan Markdown, `HTTPS://`, kurung bersarang, blok kode, fence tak ditutup) | Teks tampil apa adanya bila tidak ada sitasi valid; sitasi valid lain di jawaban yang sama tetap jadi chip; tidak ada chip dari label tautan atau isi URL; tidak ada `Baca(`; byte di daerah kode/URL/tautan tidak berubah (spasi di akhir baris kode tetap). Unit test membandingkan byte |
| VQA-51 | P1 | D7 | P2-22a/b, P2-29, P2-30a/b, P2-32 (spasi ganda, CRLF, NBSP, banyak sitasi satu baris) | Spasi dirapikan hanya di batas pencabutan; tidak ada spasi sebelum tanda baca; `
` utuh; NBSP di tempat lain tidak berubah |
| VQA-52 | P1 | D7 | P2-23a/b/c, P2-24a/b (kelompok sitasi, tanda baca bertumpuk, label yatim) | Kelompok berpemisah `,`/`;` jadi `Biaya naik.` dengan semua chip; tanda baca bertumpuk → teks asli tanpa chip; baris berakhir `:` → sitasi itu tetap di teks, sitasi lain tetap jadi chip |
| VQA-53 | P1 | D7 | P2-14, P2-26a/b dengan `source_status: partial` | Catatan "Sebagian sumber tidak terbaca." tampil dengan chip (di bawah chip) dan tanpa chip (di bawah jawaban, tanpa label "Sumber" kosong); TalkBack membacanya setelah chip terakhir |
| VQA-54 | P1 | D7 | P2-27, P2-28 (nama berkoma, nama unicode/emoji panjang) | `Laporan, Desember.pdf · hlm. 3` satu chip; potong tengah di batas grapheme (tidak ada emoji terbelah atau karakter pengganti); label pembaca layar memakai nama utuh |
| VQA-55 | P1 | D7/a11y | TalkBack pada P2-08, ketuk "+2 lainnya" | Satu node per chip, ikon dan potongan teks tidak dibaca terpisah; setelah ketuk, fokus pindah ke chip ke-4 ("Sumber: Jadwal Kelas Contoh.pdf, halaman 3"), tidak melompat ke awal daftar atau hilang |
| VQA-56 | P1 | D7/a11y | Skala teks 2,0 di lebar 320 dan 360 dp: P2-09 dan satu sitasi bernama 28 karakter dengan `hlm. 1234–1240` | Teks chip wrap di dalam chip, chip tidak lebih lebar dari kolom jawaban, tanpa overflow horizontal; "+N lainnya" tetap ≥ 48 × 48 dp |
| VQA-57 | P1 | D7 | P2-08: ketuk "+N", gulir, ganti tab, kembali ke Chat; pesan lain dengan > 3 sumber; tutup lalu buka App | Pesan yang diperluas tetap diperluas; pesan lain tetap terlipat; setelah App ditutup semua terlipat lagi |
| VQA-58 | P0 | D2-B | Job `failed`, kotak tulis berisi draf lain → Tulis ulang; ulangi dengan kotak kosong dan dengan teks yang sama | Draf berbeda: sheet muncul dan draf tidak berubah sebelum memilih. Pertahankan / ketuk luar / geser bawah / back → draf utuh, 0 pesan terkirim, fokus kembali ke "Tulis ulang". Ganti → kotak tulis berisi pesan gagal, tanpa kirim otomatis. Kosong atau sama → tanpa sheet |
| VQA-59 | P1 | D2-B | Sheet VD-B22 di 320/360, skala teks 2,0, TalkBack | Judul diumumkan, fokus awal di "Pertahankan draf"; dua aksi tinggi ≥ 56 dp tetap terlihat (isi menggulir); ketuk ganda tidak mengganti dua kali; tanpa warna hardcode atau token baru |

## Aurora Hybrid Slice A (`app-design-v2.0`, 13 Des 2026)

Status: NOT RUN di App (desain + prototipe HTML). Setiap baris diuji **terang dan gelap**. Spesifikasi: bagian "Aurora" di `navigation-specifications.md`, `screen-specifications.md`, `color-typography.md`. Batas D8/D9 mengikuti gateway-v0.3 §4/§4.4a (disetujui).

| ID | Priority | Item | Test | Expected |
|---|---|---|---|---|
| VQA-60 | P1 | Nav | Lima slot di 320/360/412, skala 1,3/2,0, TalkBack | Home · Planner · HYERA · Activity · More; label tidak dipatah/terpotong; tombol tengah ≥ 64 dp, "HYERA, buka Chat"; tidak menutup konten |
| VQA-61 | P0 | Material | Profil di HP owner 120 Hz: gulir Home/Planner; "Kurangi efek" hidup/mati | Raster sesuai anggaran; satu grup backdrop per layar; tanpa blur per kartu/baris; tanpa mesh beranimasi; "Kurangi efek" = solid penuh dan tersimpan; teks ≥ AA |
| VQA-62 | P1 | Placeholder | Home, Planner, Activity, More dan 4 layar detail tanpa mode contoh | Hanya kartu "Segera hadir"; tanpa angka/skeleton/badge; 0 panggilan jaringan baru; "Buka Chat" tidak mengisi atau mengirim |
| VQA-63 | P0 | Draf bersama | Ketik di Beranda → →; ketik di Chat → kembali | Satu draf, tidak tertimpa, **tidak pernah terkirim otomatis** |
| VQA-64 | P0 | Back | Tabel Back 1–8 dengan gestur predictive back Android 16; dari tiap tujuan akar, detail, drawer, deep link | Satu langkah per tekan; App hanya keluar dari Home |
| VQA-65 | P1 | Drawer | Buka/tutup, TalkBack, job berjalan, draf + kutipan, buka detail lalu Back | Fokus kembali ke tombol menu; tanpa percakapan baru; detail → Back ke Chat; draf, posisi, job tetap |
| VQA-66 | P0 | D8 batas | 1 dokumen, 5 foto, 7 foto, campuran, 25 MB, .docx, jenis palsu | Sesuai D8; tidak ada berkas dibuang diam-diam; penolakan jujur |
| VQA-67 | P0 | D8 kirim | Pantau jaringan sebelum Kirim; batal saat unggah; putus jaringan → Kirim ulang | 0 byte sebelum Kirim; batal = tidak terkirim; kirim ulang = satu berkas, satu pesan, satu eksekusi |
| VQA-68 | P1 | D8 riwayat/privasi | Tutup lalu buka App; Keluar | Riwayat metadata saja; salinan sementara terhapus sesudah `202`/Keluar |
| VQA-69 | P0 | D9 | Rekam, batal, 2:00, telepon masuk, App ke belakang, back | Mic hanya aktif saat merekam; tidak ada yang terkirim otomatis; rekaman terputus bisa didengar ulang |
| VQA-70 | P1 | D9 izin/a11y | Izin pertama, ditolak, ditolak permanen; TalkBack; skala 2,0 | Izin diminta saat mic ditekan; bisa dipakai tanpa gestur tahan; tombol ≥ 48 dp, tanpa overflow |
| VQA-71 | P0 | D10 | Bagikan teks, tautan, 1 berkas, banyak, saat ada draf/baki, belum pairing, `attachments:false`, offline | Sesuai tabel D10; tidak pernah kirim otomatis; belum pairing = isi tidak disimpan |
| VQA-72 | P0 | Konfirmasi | Lampiran / voice note berisi "ya" saat kartu tertunda | Tidak mengikat konfirmasi; hanya Ya/Batal pada kartu |
| VQA-73 | P1 | Regresi D1–D7 | Fixture D7 dan alur D1–D6, VD-B22 di Chat Aurora | Perilaku tidak berubah |
| VQA-74 | P2 | Lebar ≥ 840 / reduced motion | Tablet/landscape; animasi dimatikan | Rail lima tujuan; Chat tanpa tombol menu dan drawer; tanpa animasi nonesensial |
| VQA-75 | P0 | Mode contoh | Nyalakan; kunjungi semua layar terdampak; ketuk semua kartu/tombol; pantau jaringan dan Chat | Spanduk di tiap layar terdampak, label "Contoh" tiap kartu; 0 aksi, 0 panggilan, draf dan riwayat Chat tidak berubah |
| VQA-76 | P0 | Mode contoh | Instalasi baru; matikan lewat spanduk; tutup-buka App; `text_chat` nyata | Mati bawaan; mati = semua contoh hilang; pilihan tersimpan; Chat tidak pernah terpengaruh |
| VQA-77 | P1 | Mode contoh a11y | TalkBack, skala 2,0 di 320 dp, terang/gelap | "Contoh" dibaca sebelum isi; spanduk wrap tanpa menutupi konten |

## Aurora Hybrid Slice B (Planner + Activity)

Status: NOT RUN di App. Baris 78–80 berlaku sekarang (Mode contoh); 81–86 setelah API ada. Terang dan gelap.

| ID | Priority | Item | Test | Expected |
|---|---|---|---|---|
| VQA-78 | P1 | Susunan contoh | Planner Hari ini/Mendatang dan Activity di 320/360/412 dp, skala 1,0/1,3/2,0 | Tanpa overflow; segmen dan waktu wrap; semua kartu berlabel "Contoh"; ketuk → tanpa aksi |
| VQA-79 | P0 | Saran ≠ jadwal | Terang/gelap, grayscale, TalkBack | Saran dikenali dari teks + tepi; dibaca "belum terjadwal" |
| VQA-80 | P1 | TalkBack | Baris jadwal, tugas, kartu aktivitas | Satu node per baris; urutan jenis/waktu/judul/status masuk akal |
| VQA-81 | P0 | Tanpa tulis | Buka semua layar, ketuk semua; pantau jaringan | Hanya `GET`; tidak ada pesan terkirim atau tugas berubah |
| VQA-82 | P0 | Persetujuan | Kartu App menunggu, kartu Telegram, kedaluwarsa, kartu tidak ketemu | App: ke kartu asli; Telegram: tanpa tombol; tidak ada Ya/Batal di Activity |
| VQA-83 | P1 | State | Loading, kosong, sebagian gagal, basi, offline, sesi habis | Sesuai matriks; kosong ≠ gagal |
| VQA-84 | P1 | Back | Detail tugas/aktivitas, deep link ke Chat, lalu Back berulang | Kembali bertahap; segmen, filter, gulir, draf tetap |
| VQA-85 | P1 | Proses | Job berjalan → selesai → belum pasti | Satu kartu diperbarui; tanpa persentase |
| VQA-86 | P2 | Privasi | Ringkasan bernominal; TalkBack; Recents | Nominal tertutup di feed |

## Aurora Hybrid Slice C (More + kluster)

Status: NOT RUN di App. 87–89 berlaku sekarang; 90–96 setelah API atau persetujuan ada.

| ID | Priority | Item | Test | Expected |
|---|---|---|---|---|
| VQA-87 | P1 | Susunan contoh | More, S08–S11 di 320/360/412 dp, skala 1,0/1,3/2,0, terang/gelap | Tanpa overflow; berlabel "Contoh"; tanpa aksi |
| VQA-88 | P0 | Pengaturan | Tema, Kurangi efek, contoh, Logout (batal dan ya) | Semua nyata; tidak ada sakelar tanpa fungsi; Logout tidak berubah |
| VQA-89 | P1 | More | Buka More; pantau jaringan | Tanpa panggilan server dan tanpa angka |
| VQA-90 | P0 | Samar | Buka Finance, tampilkan, keluar, kembali; App ke belakang; TalkBack | Tertutup secara bawaan dan setelah keluar |
| VQA-91 | P0 | Angka jujur | Sumber `partial`, gagal, kosong | Tidak ada error yang tampil sebagai Rp 0; catatan sebagian tampil |
| VQA-92 | P0 | Tanpa tulis | Ketuk semua di S08–S11; pantau jaringan | Hanya `GET`/cari; tidak ada tindakan diulang atau disetujui |
| VQA-93 | P1 | Knowledge | Cari, kosong, detail tanpa ringkasan | Tanpa URL karangan; field kosong tidak tampil |
| VQA-94 | P1 | Back | Detail item → Chat → Back berulang | Bertahap sampai More |
| VQA-95 | P1 | Riwayat | Semua status; asal App dan Telegram | Deep link hanya untuk App |
| VQA-96 | P1 | Dengarkan | Bila disetujui: putar, keluar Chat, rekam, tanpa suara offline | Tidak otomatis; berhenti; teks tidak keluar HP |
