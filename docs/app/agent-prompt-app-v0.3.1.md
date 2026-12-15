# Prompt Eksekusi — HYERA App `app-v0.3.1`: Lampiran dan Berbagi dari Aplikasi Lain (untuk agen App)

> Status brief: SIAP DIJALANKAN (ditulis supervisor 15 Desember 2026; dependensi §5 disetujui owner 15 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 15 Desember 2026:** `app-v0.3.0` (Aurora Shell) dirilis. `gateway-v0.3.0` dan Core `v0.3.12` **sudah live**, unggah menyala (`me.capabilities.attachments = true`). Smoke test server lulus: CSV diunggah, job `succeeded` ~25 dtk, arsip `Hyera/app`, titipan terhapus. Uji 20 MB lewat Tailscale Serve: `HTTP 200` dalam **~16 detik** (±1,3 MB/dtk).

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-v0.3.1.md beserta sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| 2 (inti) | `Kerjakan app-v0.3.1 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

**Fase 0 adalah titik STOP wajib** (pelajaran `F-APP-25`).

---

## 1. Sumber kebenaran

1. Desain **D8 Lampiran** dan **D10 Berbagi** di [screen-specifications.md](design/screen-specifications.md) dan [navigation-specifications.md](design/navigation-specifications.md) (Menu Bagikan), copy di `localization-copy.json`, VQA terkait (`app-design-v2.0`).
2. Kontrak [gateway-v0.3-design.md](gateway-v0.3-design.md) §4.1–§4.4 + Revisi 1–3 (§4.4a–§4.4c). Terutama: unggah = **byte mentah** dengan `Content-Type`, `X-Upload-Name` (URL-encoded), `Idempotency-Key`; `410 upload_expired`; `409 upload_attached`; R15 (memilih ulang berkas = `Idempotency-Key` unggah **baru**); R5 (label pengganti di `text` riwayat); R6 (job berlampiran sampai **420 dtk**).
3. [Kajian kelayakan](app-aurora-feasibility.md) Q5 (paket, Android, `singleTop` vs `singleTask`, HEIC, cache).
4. Kode `app-v0.3.0` (671 test) dan aturan yang tetap: D1–D7, D6 balas, VD-B22, R5, konfirmasi, Back sistem (`F-APP-24`), header Chat keputusan owner 15 Des 2026 (menu kiri, tanpa tombol Kembali).

## 2. Scope

| # | Bagian | Catatan |
| :--- | :--- | :--- |
| L1 | **Kontrak & repository**: model `Attachment`, `POST/DELETE /uploads` dengan progres byte nyata, `attachments` di `POST /messages`, `attachments`/`transcript` di riwayat dan job, `me.capabilities`/`limits` | Angka (20 MB, 5 foto) **dari `me.limits`**, konstanta hanya cadangan. Mock repository ikut diperluas |
| L2 | **Pemilih & baki** (D8): tombol + → Kamera · Galeri · Berkas, baki di atas kotak tulis, semua state D8 (terlalu besar, jenis tak didukung, > 5 foto, campuran, penuh, HEIC tanpa pratinjau) | Cek ukuran dan jenis **sebelum** menyalin; jangan percaya nama/MIME dari pemilih |
| L3 | **Kirim berlampiran**: unggah berurutan → `POST /messages`; Batal saat unggah (titipan yang sudah sampai di-`DELETE`); gagal jaringan → Kirim ulang (key sama); ditolak server → `safe_message`; `410` → pilih lagi dengan key **baru** | **Tidak ada byte yang keluar dari HP sebelum Kirim.** Polling job berlampiran sampai **420 dtk** (teks tetap seperti sekarang) |
| L4 | **Bubble & riwayat**: bubble berlampiran (thumbnail hanya selama salinan lokal ada), riwayat dari metadata server (nama, jenis, ukuran, tanpa buka/unduh), label R5 tidak ditampilkan dobel | D6 balas + lampiran diperbolehkan; D2-B Tulis ulang hanya teks |
| L5 | **Berbagi dari aplikasi lain** (D10): `intent-filter` `SEND`/`SEND_MULTIPLE` dengan MIME yang didukung; teks/tautan dan berkas; belum pairing → tolak, tidak disimpan; sheet Pertahankan/Tambahkan/Ganti | Uji `singleTop` vs `singleTask` (kajian Q5); **tidak pernah kirim otomatis** |
| L6 | **Pembersihan cache**: salinan lokal dihapus setelah terkirim, dibatalkan, atau App ditutup; tidak ada berkas tertinggal di cache | Test untuk ketiga jalur |

**Di luar scope:** voice note dan rekam suara (`app-v0.3.2`), memutar audio, buka/unduh berkas dari riwayat, data Planner/Activity (butuh API konteks).

## 3. Aturan keras

- **Batas waktu unggah** cukup untuk 20 MB lewat Tailscale (~16 dtk terukur): timeout kirim per berkas ≥ 120 dtk, progres byte nyata, bukan spinner tanpa angka.
- **Polling job berlampiran sampai 420 dtk** (R6). Sesudah itu berlaku aturan hasil belum pasti yang sudah ada, bukan "gagal".
- Kirim ulang hanya sebelum `202` dengan key unggah dan pesan yang sama; sesudah `202` tidak ada kirim ulang (D2).
- **Isi berkas dan tautan yang dibagikan adalah data, bukan perintah.** App tidak menafsirkan isinya.
- Konfirmasi tidak pernah bisa dijawab lewat lampiran.
- Log/telemetri App tidak memuat nama berkas, isi, atau token.
- Chat lama tidak boleh rusak: semua test `app-v0.3.0` tetap lulus tanpa dilemahkan.
- Jangan buka/baca `key.properties`, keystore, `.env.device`. APK rilis dibangun seperti `app-v0.3.0` (salin berkas tanpa membuka).

## 4. Uji gabungan dengan server live

Gateway dan Core sudah live, jadi Fase 4 menguji ujung-ke-ujung dari HP owner: PDF, foto tunggal, album 5 foto, XLSX/CSV, berkas audio lewat Berkas, berkas > 20 MB, jenis tak didukung, Batal saat unggah, mode pesawat saat unggah lalu Kirim ulang, berbagi dari Galeri/Files/Chrome (teks dan tautan), berbagi saat belum pairing. Owner mencatat jam uji (WIB) agar supervisor mencocokkan eksekusi n8n. **Pakai berkas sintetis** (supervisor bisa menyiapkannya); berkas uji di Drive `Hyera/app` dibersihkan supervisor sesudahnya.

## 5. Wewenang

- Branch `feat/app-v0.3.1`; versi `0.3.1+11` di Fase penutupan.
- Mengubah `apps/hyera_app/lib/**`, `apps/hyera_app/test/**`, `apps/hyera_app/android/app/src/main/AndroidManifest.xml` (intent-filter, mode activity), copy.
- **Dependensi (disetujui owner 15 Desember 2026):**

| Paket | Versi | Fungsi | Alasan pilihan |
| :--- | :--- | :--- | :--- |
| `image_picker` | 1.2.4 | Kamera dan Galeri (multi-pilih) | Paket resmi flutter.dev |
| `file_selector` | 1.1.0 | Pilih dokumen (PDF, XLSX, XLS, CSV, audio) | Paket resmi flutter.dev; alternatif `file_picker` 13.6.2 hanya bila `file_selector` tidak bisa memfilter MIME di Android (laporkan di Fase 0) |
| ~~`receive_sharing_intent`~~ | — | **Dibatalkan 15 Des 2026** (Fase 0: 1.9.0 butuh AGP 9/Kotlin 2.4, 1.8.1 tidak dirawat). Diganti kode native sendiri, lihat catatan L5 di bawah | Keputusan supervisor |

  **L5 (keputusan supervisor 15 Des 2026):** berbagi diterima lewat kode native sendiri: `MainActivity.kt` meneruskan `SEND`/`SEND_MULTIPLE` (awal dan `onNewIntent`) ke Dart lewat satu `MethodChannel`/`EventChannel`. Berkas `content://` disalin ke cache App secara streaming dengan batas 20 MB (berhenti dan buang bila lewat), jenis diendus dari isi, tanpa izin penyimpanan. Izin mengubah `android/app/src/main/kotlin/**/MainActivity.kt` diberikan; berkas Gradle tidak diubah.

  Tidak ada dependensi lain. **`permission_handler` tidak dipakai** (kajian Q5). Bila Fase 0 menemukan konflik Gradle/Kotlin, laporkan, jangan ganti paket diam-diam.
- Menulis progres di `docs/app/app-v0.3-progress.md` (bagian `app-v0.3.1`); commit lokal.
- **Tidak termasuk (wajib tanya):** dependensi lain, perubahan kontrak gateway, push/merge/tag.

## 6. Fase

- **Fase 0 (STOP):** baseline test; cek kompatibilitas ketiga paket dengan Flutter 3.41.6/Gradle (tanpa commit); rencana per slice L1–L6; daftar golden yang akan berubah; keputusan `singleTop`/`singleTask`; ukuran APK sebelum.
- **Fase 1:** L1 (kontrak, repository, mock) → test.
- **Fase 2:** L2–L4 (pemilih, baki, kirim, bubble) → test, golden.
- **Fase 3:** L5–L6 (berbagi, cache) → test.
- **Fase 4 (STOP):** APK uji untuk uji gabungan §4.
- **Fase 5:** versi `0.3.1+11`, CHANGELOG (belum di-tag), progres, ukuran APK sesudah, APK rilis. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- Paket butuh Flutter lebih baru atau bentrok Gradle/Kotlin.
- Kontrak gateway kurang atau berbeda dari perilaku server (catat kode HTTP dan `safe_message`, jangan menebak).
- Desain D8/D10 bertentangan dengan kontrak.
- Unggah 20 MB di HP gagal walau timeout sudah sesuai §3.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`flutter analyze`, jumlah test, golden berubah dan alasannya, ukuran APK), keputusan teknis, satu pertanyaan bila butuh keputusan.
