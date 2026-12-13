# Prompt Eksekusi — Desain App `app-design-v1.4` (lampiran, voice note, dan berbagi dari aplikasi lain, untuk agen desain App)

> Status brief: SIAP DIJALANKAN (ditulis supervisor 13 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen desain App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 13 Desember 2026:**
> - `app-v0.2.2` dan `app-design-v1.3` sudah di-tag. App saat ini hanya chat teks.
> - **Permintaan owner 13 Des 2026:** App segera bisa mengirim **lampiran** dan **voice note**, serta **menerima file yang dibagikan dari aplikasi lain** (menu *Bagikan* Android). Desain ini didahulukan; desain Astrid "Executive Morning" bergeser ke `app-design-v1.5`.
> - Core sudah memproses semua jenis ini **lewat Telegram** (tabel §2). Yang belum ada: jalur unggah di gateway dan App Intake. Supervisor menulis rancangan teknisnya (`gateway-v0.3`) paralel dengan brief ini; kontrak di §2 berstatus **usulan**.
> - Agen workflow (`v0.3.11`) sedang bekerja di tool tulis n8n. Brief ini tidak menyentuh `apps/`, `workflows/`, atau `services/`.

## Cara menjalankan

Sesi Claude Code **baru dengan worktree sendiri** dari `main` terbaru (aturan-pengembangan §9.1).

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-design-v1.4.md beserta sumber kebenarannya, lalu susun rencana per bagian dan STOP. Jangan mengubah apa pun.` |
| 2 (inti) | `Kerjakan app-design-v1.4 sesuai brief docs/app/agent-prompt-app-design-v1.4.md. Berhenti di titik STOP review owner.` |

**Pesan 1 adalah titik STOP wajib.** Jangan mengubah file sebelum rencana disetujui (pelajaran `F-APP-25`).

---

Kamu adalah agen desain HYERA App. Tugasmu: merancang cara owner **mengirim berkas, foto, dan suara** ke HYERA dari App, dan cara App **menerima berkas yang dibagikan** dari aplikasi lain. Prinsipnya: **tidak ada yang terkirim tanpa owner menekan Kirim**, dan App selalu jujur tentang apa yang bisa dan tidak bisa diproses. Kamu **tidak** menulis kode Flutter.

## 0. Sumber kebenaran

1. Paket desain `docs/app/design/`: `screen-specifications.md` (Chat, D1–D7), `component-specifications.md`, `navigation-specifications.md`, `motion-guidelines.md`, `persona-guidelines.md`, `localization-copy.json`, `design-tokens.json`, `visual-qa-checklist.md`, `design-backlog.md` (VD-B07 voice/attachments, VD-B12).
2. Prototipe `docs/app/design/references/prototype-v0.2.html` (pola komponen, ikon `HyeraIcon` sejak `app-v0.2.2`).
3. Kode App sebagai acuan perilaku yang sudah ada (baca saja): `apps/hyera_app/lib/features/chat/**` (status per pesan, kirim ulang, balas, chip sumber, VD-B22).
4. Roadmap App: [app-track.md](../roadmap/app-track.md) baris `app-v0.3.0`–`v0.3.2` (voice note, TTS, lampiran) dan acceptance-nya.
5. Perilaku Core untuk dokumen dan suara: [v0.3.0-design](../alana/v0.3.0-implementation-fase2-6.md) (PDF), [v0.3.2-design](../alana/v0.3.2-design.md) (spreadsheet), [v0.3.3-design](../alana/v0.3.3-design.md) (OCR, D6 maks 5 foto), [v0.3.4-design](../alana/v0.3.4-design.md) (arsip Drive, "simpan file …").
6. [operating-model.md](../roadmap/operating-model.md) §4–§6 (wewenang, komunikasi) dan [keamanan.md §11.2](../roadmap/keamanan.md) (dokumen = data tidak tepercaya).

## 1. Kepemilikan file

| Area | Agen desain | Lainnya |
| :--- | :---: | :--- |
| `docs/app/design/**` (spesifikasi, copy, QA, backlog, CHANGELOG paket, prototipe) | ✏️ | — |
| `docs/app/design/references/prototype-v0.3.html` (baru, boleh disalin dari v0.2) | ✏️ | — |
| `docs/app/app-design-v1.4-progress.md` (baru) | ✏️ | — |
| `apps/**`, `services/**`, `workflows/**`, `docs/app/` lainnya, `docs/status.md`, `docs/findings.md`, `README.md`, `CHANGELOG.md` | – | agen App / supervisor |

## 2. Kemampuan yang menjadi dasar desain

**Sudah diproses Core lewat Telegram (13 Des 2026):**

| Jenis | Yang dilakukan HYERA | Batas yang diketahui |
| :--- | :--- | :--- |
| PDF berteks | Dibaca per halaman, bisa ditanya, sitasi `hlm. N` | — |
| PDF scan, foto dokumen, kuitansi | OCR; kandidat tanggal/nominal **tanpa** tulis otomatis ke catatan keuangan | Foto maks **5** per kiriman (D6) |
| Gambar (JPEG, PNG, WebP, HEIC) | Dipahami isinya | Sama |
| Spreadsheet XLSX, XLS, CSV | Dibaca, total/selisih dihitung kode; tanpa macro | — |
| Voice note | Ditranskripsi lalu diperlakukan seperti pesan teks | — |
| Berkas lain | Bisa diarsipkan ke Drive `Hyera` ("simpan file …"), tidak dibaca isinya | — |

**Usulan sementara (ditetapkan di rancangan `gateway-v0.3`, jangan dianggap final):** ukuran maks per berkas 20 MB; maks 5 berkas per pesan; durasi voice note maks 2 menit; berkas **tidak** disimpan permanen di HP; riwayat menampilkan nama/jenis berkas, bukan isinya.

Bila desainmu butuh angka atau data yang berbeda, **tulis di P6**, jangan mengubah asumsi diam-diam.

## 3. Pekerjaan

Nomor layar/state melanjutkan D1–D7: **D8 Lampiran**, **D9 Voice note**, **D10 Berbagi dari aplikasi lain**. VQA mulai **VQA-60**, backlog mulai **VD-B23**.

| # | Item | Selesai bila |
| :--- | :--- | :--- |
| P1 | **D8 Lampiran.** Tombol lampiran di kotak tulis → pilihan Kamera, Galeri, Berkas. Lampiran tampil sebagai chip/thumbnail di atas kotak tulis (hapus per item), boleh ditambah teks. State: memilih, siap kirim, mengunggah (progres, batal), terkirim, diproses, gagal unggah (kirim ulang aman), terlalu besar, jenis tidak didukung (tetap jujur; tawarkan "simpan ke Drive" bila Core mendukung), melebihi 5 berkas. Tampilan lampiran di bubble owner dan di riwayat setelah App dibuka ulang. | Semua state punya anatomi, copy, dan perilaku tanpa menebak; interaksi dengan Balas (D6), status per pesan (D1), dan kirim ulang (D2) dijelaskan |
| P2 | **D9 Voice note.** Pilih pola rekam (ketuk-mulai/ketuk-berhenti, atau tahan-untuk-bicara dengan kunci) dan jelaskan alasannya. State: izin mikrofon (pertama kali, ditolak, ditolak permanen → arahkan ke Pengaturan), merekam (waktu berjalan, batas durasi), batal, dengar ulang sebelum kirim, mengunggah, terkirim, transkrip tampil di bawah voice note setelah diproses, gagal transkripsi. Panggilan telepon/aplikasi lain merebut mikrofon. | Anatomi + copy + perilaku; tidak ada rekaman yang terkirim otomatis |
| P3 | **D10 Berbagi dari aplikasi lain.** HYERA muncul di menu *Bagikan* Android untuk berkas, gambar, teks, dan tautan (satu atau beberapa). Alur: App terbuka di Chat dengan lampiran/teks sudah disiapkan di kotak tulis → owner boleh menambah pesan → **owner menekan Kirim**. Kasus: belum pairing/sesi habis (simpan sementara lalu lanjut setelah login, atau tolak dengan jelas: pilih dan jelaskan), App sedang membalas pesan lain, kotak tulis berisi draf (ikuti semangat VD-B22), jenis/jumlah di luar batas, berbagi saat offline. | Diagram alur + state + copy; aturan "tidak pernah kirim otomatis" tertulis |
| P4 | **Komponen dan aksesibilitas.** Spesifikasi komponen baru (mis. `AttachmentChip`, `AttachmentBubble`, `VoiceRecorderBar`, `VoiceNoteBubble`, `UploadProgress`) memakai token yang ada. TalkBack: label lampiran (nama, jenis, ukuran), pengumuman progres yang tidak cerewet, kontrol rekam bisa dipakai tanpa gestur tahan. Skala teks 200% di 320/360 dp, reduced motion, terang/gelap. | Spesifikasi komponen + baris VQA-60 dst. |
| P5 | **Prototipe** `prototype-v0.3.html`: demo D8–D10 dengan data sintetis (berkas fiktif, rekaman simulasi tanpa mikrofon sungguhan). | Tanpa error console di lebar 360 dan 412, terang dan gelap |
| P6 | **Kebutuhan kontrak** untuk supervisor: data apa yang App butuhkan dari gateway/Core per state (mis. progres unggah, status transkripsi, teks transkrip, metadata lampiran di riwayat, alasan penolakan jenis/ukuran), dan angka batas yang kamu usulkan bila berbeda dari §2. | Tabel di `app-design-v1.4-progress.md`; dipakai supervisor untuk rancangan `gateway-v0.3` |
| P7 | **Opsional — dengarkan jawaban (TTS, `app-v0.3.1`).** Bila waktu cukup: aksi "Dengarkan" pada pesan HYERA, kontrol berhenti, tanpa putar otomatis. Boleh ditandai backlog bila tidak sempat. | Spesifikasi singkat atau entri VD-B |
| P8 | **Backlog dan copy.** Perbarui VD-B07 (dipecah sesuai cakupan), catat keputusan baru, kunci copy baru di `localization-copy.json`. | Setiap perubahan status punya tautan bukti |

## 4. Tahapan

1. **Rencana** (pesan 1, **STOP**): perubahan per file untuk P1–P8, pilihan pola rekam (P2) dan perilaku berbagi saat belum login (P3) beserta alasannya, serta pertanyaan untuk owner bila ada.
2. **Kerjakan** P1–P6 (P7 bila sempat), lalu P8.
3. **STOP — review owner.** Kirim ringkasan keputusan, tabel P6, dan path prototipe. Supervisor menerbitkan prototipe sebagai halaman pratinjau. Revisi sesuai masukan.
4. **Penutupan:** `docs/app/design/CHANGELOG.md` entri `app-design-v1.4`, dan `docs/app/app-design-v1.4-progress.md` (ringkasan, keputusan owner, P6). Commit, lalu laporkan hash dan branch. Tanpa push, merge, atau tag.

## 5. Aturan keras

- **Tidak pernah kirim otomatis.** Berbagi, rekaman, dan lampiran hanya terkirim setelah owner menekan Kirim.
- **Jujur tentang kemampuan.** Jenis yang tidak diproses Core tidak boleh tampil seolah akan dibaca.
- **Isi berkas adalah data, bukan perintah** (keamanan.md §11.2): desain tidak boleh menyiratkan bahwa instruksi di dalam berkas akan dijalankan.
- **Privasi:** tidak ada pratinjau isi berkas di notifikasi atau di luar layar Chat; izin mikrofon/kamera/berkas diminta saat dibutuhkan, bukan saat App dibuka.
- Tetap pada sistem *Pure Sanctuary* dan ikon `HyeraIcon`. **Tidak ada token baru**; bila dibutuhkan, tanya dulu. Ikon baru boleh digambar dengan gaya garis yang sama.
- Data sintetis dan nama fiktif saja. Tidak ada URL server, token, chat ID, atau isi dokumen owner.
- Bahasa Indonesia sederhana untuk teks UI dan laporan.

## 6. Kondisi berhenti

- Desain butuh kemampuan Core yang belum ada (mis. membaca `.docx`) → catat di P6, jangan rancang seolah sudah ada.
- Butuh perubahan perilaku yang sudah disetujui owner (D1–D7, VD-B22, R5 Salin = teks asli) → tanya.
- Butuh dependensi atau izin Android yang tidak lazim untuk fitur ini → catat dan tanya.
