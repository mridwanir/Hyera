# Prompt Eksekusi — HYERA App `app-v0.3.2`: Voice Note + Waktu Pesan (untuk agen App)

> Status brief: DIJALANKAN (dirilis sebagai `app-v0.3.2`, 18 Desember 2026)

> Status brief semula (18 Des 2026): **Fase 1–5 selesai di `feat/app-v0.3.2`, menunggu rilis supervisor (belum di-tag).** Semula: SIAP DIJALANKAN **setelah `app-v0.3.1` dirilis** (ditulis supervisor 15 Desember 2026; dependensi §5 disetujui owner 15 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 15 Desember 2026:** gateway dan Core siap menerima voice note (`type: voice`, `X-Audio-Duration-Ms`, transkrip di riwayat). Transkripsi suara asli lewat Telegram benar (eks `3289`). Audio uji buatan TTS pernah tertranskripsi ngawur (`F-ALANA-69`, terbuka): **rilis ini yang membuktikan voice note App dengan suara asli.**

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru (yang sudah berisi `app-v0.3.1`).

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-v0.3.2.md beserta sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| 2 (inti) | `Kerjakan app-v0.3.2 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

**Fase 0 adalah titik STOP wajib** (pelajaran `F-APP-25`).

---

## 1. Sumber kebenaran

1. Desain **D9 Voice note** di [screen-specifications.md](design/screen-specifications.md), komponen `VoiceRecorderBar`, `VoiceReviewBar`, `VoiceNoteBubble`, copy dan VQA terkait (`app-design-v2.0`).
2. Kontrak [gateway-v0.3-design.md](gateway-v0.3-design.md) §4.1 (audio `audio/mp4`, `audio/ogg`, `audio/mpeg`, `audio/webm`), §4.4a R1 (`X-Audio-Duration-Ms` 1–120000, `duration_ms` di riwayat), §4.4b R8 (`type: voice` = tepat 1 audio rekaman App), §4.4c R14 (label "Pesan suara").
3. [Kajian kelayakan](app-aurora-feasibility.md) Q5 (izin `RECORD_AUDIO`, format, `minSdk` 26).
4. Kode `app-v0.3.1` (unggah, progres, Kirim ulang, 410 → key baru) dipakai ulang; jangan dibuat jalur unggah kedua.

## 2. Scope

| # | Bagian | Catatan |
| :--- | :--- | :--- |
| V1 | **Rekam**: ketuk mulai, ketuk berhenti; maks 2 menit; pengumuman 1:50; berhenti otomatis 2:00 ke Dengar ulang (tidak terkirim); < 1 dtk dibuang; terputus (telepon, App ke belakang) → simpan yang terekam + "Rekaman terhenti" | Format **m4a/AAC (`audio/mp4`)**. Gelombang hanya dari amplitudo nyata |
| V2 | **Izin mikrofon**: penjelasan → dialog sistem; ditolak → SnackBar; ditolak permanen → sheet "Buka Pengaturan HP" | Lewat API `record`, tanpa `permission_handler` |
| V3 | **Dengar ulang**: putar/jeda, durasi, Hapus, Kirim; Back tidak membuang | |
| V4 | **Kirim**: unggah lewat jalur `app-v0.3.1` dengan `X-Audio-Duration-Ms`, `type: voice`; voice note dikirim sendiri (tanpa teks/lampiran lain); draf teks tidak tersentuh | Polling 420 dtk seperti job berlampiran |
| V5 | **Bubble & transkrip**: `VoiceNoteBubble` (putar hanya selama salinan lokal ada), "Transkrip: …" bila server mengembalikannya, bisa Salin; riwayat "Voice note · m:ss" tanpa putar | Mic tidak tampil bila baki lampiran terisi |
| W1 | **Jam di setiap bubble** (permintaan owner 16 Des 2026, pola WhatsApp): teks kecil `HH.mm` waktu lokal HP di pojok kanan bawah bubble; untuk pesan owner berdampingan dengan ikon status D1. Pesan yang masih `sending` tanpa jam. Label semantik bubble memuat jam | Waktu dari `createdAt` server untuk riwayat; pesan lokal memakai waktu kirim lalu diganti waktu server setelah diterima |
| W2 | **Pemisah hari/tanggal** di antara pesan beda hari: chip kecil di tengah, "Hari ini", "Kemarin", nama hari untuk 2–6 hari lalu ("Senin"), selain itu "14 Des 2026" (tahun ditulis bila beda tahun berjalan). Tidak lengket (non-sticky) di rilis ini | Dihitung dari zona waktu HP; tidak memengaruhi posisi baca D4 |
| W3 | **Tombol ke pesan terbaru**: tombol bulat kecil ikon panah bawah di kanan bawah, 12 dp di atas kotak tulis/kutipan, muncul saat posisi baca lebih dari satu tinggi layar dari dasar; ketuk = gulir ke dasar (animasi bila dekat, lompat bila jauh). Bila ada jawaban baru yang belum terlihat, tombol memuat **badge jumlah**; tombol ini **menggantikan** `NewMessagesPill` (D4) agar tidak ada dua kontrol | Aturan D4 lain tetap: posisi tidak melompat sendiri saat jawaban datang; Kirim tetap gulir ke dasar. Area sentuh 48 dp, label "Ke pesan terbaru" |
| W4 | **Kotak tulis gaya WhatsApp (keputusan owner 16 Des 2026, mengikat, menggantikan tata letak kotak tulis/tombol + di desain D8/D9)**: (1) kolom input berbentuk pil; **di dalam kolom, sisi kanan**: ikon **lampiran** (membuka sheet Galeri · Berkas) dan ikon **kamera** (langsung membuka kamera sistem, satu foto); (2) **di luar kolom, kanan**: satu tombol bulat yang menampilkan **mikrofon**, dan berubah menjadi **Kirim** saat kolom difokus/keyboard muncul; (3) begitu ada teks diketik, ikon **kamera hilang**, tinggal ikon lampiran; kamera muncul lagi bila teks dikosongkan; (4) baki lampiran terisi → tombol kanan = Kirim (mic tidak tampil, aturan D9 tetap) | Konsekuensi yang diterima owner: saat keyboard terbuka dengan kolom kosong, tombol kanan = Kirim (nonaktif sampai ada teks/lampiran), jadi merekam voice note dilakukan setelah keyboard ditutup. Mic tetap ketuk-mulai/ketuk-berhenti (D9). Ikon di dalam kolom area sentuh 48 dp, label semantik "Lampirkan berkas", "Buka kamera", "Rekam pesan suara", "Kirim". Animasi pergantian ikon mengikuti token motion 180 ms; "Kurangi efek" = tanpa animasi |

**Di luar scope:** TTS/"Dengarkan" (VD-B26, belum disetujui), mic yang selalu menyala, menjawab konfirmasi dengan suara, pemisah tanggal lengket (sticky).

W1–W4 tidak butuh kontrak atau dependensi baru (`intl` sudah ada). Tampilan memakai token `app-design-v2.0`; detail visual kecil diputuskan agen dan dicatat di progres. Golden Chat akan berubah (jam + pemisah): commit terpisah.

## 3. Aturan keras

- **Tidak pernah merekam tanpa ketukan owner**, tidak ada perekaman di latar belakang, indikator merekam selalu terlihat.
- Suara tidak bisa menjawab kartu konfirmasi: transkrip "ya" tidak mengikat kartu tanpa balasan ke kartu itu (aturan D6/konfirmasi tetap).
- Berkas rekaman di cache dihapus setelah terkirim, dihapus owner, atau App ditutup.
- Log tidak memuat isi audio, transkrip, atau token.
- Semua test `app-v0.3.1` tetap lulus tanpa dilemahkan.
- Jangan buka/baca `key.properties`, keystore, `.env.device`.

## 4. Uji gabungan (Fase 4, HP owner, suara asli)

1. Voice note 5–10 dtk berbahasa Indonesia dengan kata kunci (mis. "jeruk biru") → transkrip benar dan HYERA menjawab sesuai. **Ini bukti untuk `F-ALANA-69`.**
2. Rekaman 2 menit penuh (berhenti otomatis), lalu kirim.
3. Rekaman < 1 dtk; batal saat merekam; telepon masuk saat merekam.
4. Izin ditolak lalu diberikan lewat Pengaturan.
5. Mode pesawat saat unggah → Kirim ulang.
6. TalkBack: mulai/berhenti dengan satu ketukan.

Owner mencatat jam uji (WIB); supervisor mencocokkan eksekusi n8n dan transkrip di riwayat. Bila transkrip suara asli ngawur, **STOP**: supervisor memutuskan format cadangan (ogg/opus, Android 10+) bersama agen workflow.

## 5. Wewenang

- Branch `feat/app-v0.3.2`; versi `0.3.2+12` di Fase penutupan.
- Mengubah `apps/hyera_app/lib/**`, `apps/hyera_app/test/**`, `AndroidManifest.xml` (`RECORD_AUDIO`), copy.
- **Dependensi (disetujui owner 15 Desember 2026):**

| Paket | Versi | Fungsi | Alasan pilihan |
| :--- | :--- | :--- | :--- |
| `record` | 6.2.1 | Rekam m4a/AAC, amplitudo, izin mikrofon | Versi terakhir yang cocok Flutter 3.41.6 (7.x butuh 3.44) |
| `just_audio` | 0.10.6 | Dengar ulang sebelum kirim dan putar bubble lokal | Aktif dipelihara; dipakai hanya untuk berkas lokal |

  Tidak ada dependensi lain.
- Menulis progres `docs/app/app-v0.3-progress.md` (bagian `app-v0.3.2`); commit lokal.
- **Tidak termasuk (wajib tanya):** format selain m4a, dependensi lain, perubahan kontrak, push/merge/tag.

## 6. Fase

- **Fase 0 (STOP):** baseline; cek kompatibilitas `record`/`just_audio` dengan Gradle/Kotlin; rencana V1–V5; golden yang berubah; rencana uji.
- **Fase 1:** V1–V3 (rekam, izin, dengar ulang) → test.
- **Fase 2:** V4–V5 (kirim, bubble, transkrip) → test, golden.
- **Fase 4 (STOP):** APK uji untuk §4.
- **Fase 5:** versi `0.3.2+12`, CHANGELOG (belum di-tag), progres, ukuran APK, APK rilis. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- `record` 6.2.1 tidak bisa dibangun atau tidak menghasilkan m4a yang diterima gateway.
- Transkrip suara asli tidak sesuai (lihat §4).
- Butuh dependensi atau kontrak di luar Wewenang.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`flutter analyze`, jumlah test, golden, ukuran APK), keputusan teknis, satu pertanyaan bila butuh keputusan.
