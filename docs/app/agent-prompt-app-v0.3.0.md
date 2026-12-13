# Prompt Eksekusi — HYERA App `app-v0.3.0` "Aurora Shell" (untuk agen App)

> Status brief: SIAP DIJALANKAN **setelah** revisi Slice A desain `app-design-v2.0` (5 tujuan + placeholder + mode contoh) di-merge ke `main` oleh supervisor (ditulis supervisor 13 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Keputusan owner 13 Desember 2026:**
> - Rancangan Aurora (ChatGPT, `HYERA-COLLAB-014`) **diterapkan lebih dulu**, lengkap dengan lima tujuan **Home · Planner · HYERA · Activity · More**. Bagian yang datanya belum ada memakai **placeholder + mode contoh**: kartu "Segera hadir" yang jujur, dan sakelar **"Tampilkan data contoh"** di Pengaturan (mati secara bawaan) yang mengisi layar dengan data contoh berlabel.
> - Pengukuran material di HP owner (Android, 120 Hz, anggaran 8,3 ms/frame) — lihat §2.

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-v0.3.0.md beserta sumber kebenarannya, jalankan Fase 0, lalu STOP dan laporkan rencana. Jangan mengubah kode.` |
| 2 (inti) | `Kerjakan app-v0.3.0 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

**Fase 0 adalah titik STOP wajib** (pelajaran `F-APP-25`).

---

## 1. Sumber kebenaran

1. Paket desain `docs/app/design/` setelah revisi Slice A `app-design-v2.0` (navigasi, layar, komponen, token, copy, VQA-60 dst.), prototipe `references/prototype-v2.0.html`, [app-design-v2.0-progress.md](app-design-v2.0-progress.md).
2. [Kajian kelayakan](app-aurora-feasibility.md) (branch `claude/aurora-feasibility-study-c62740`, akan di-merge supervisor): Q1 pola B (Chat cabang tersembunyi), Q2 drawer, Q3 material, Q4 Home, Q7 test/rollback, Q8 slice.
3. Spesifikasi masukan [aurora-design-spec.md](design/aurora-design-spec.md).
4. Kode App saat ini (`app-v0.2.2`, 602 test) dan keputusan yang tetap berlaku: D1–D7, D6, D7, VD-B22, R5, D5, back Android (`F-APP-24`).

## 2. Aturan material (dari pengukuran HP owner, 13 Des 2026)

| Varian | Raster rata-rata | Frame > 16,7 ms | Keputusan |
| :--- | :---: | :---: | :--- |
| Mesh statis, permukaan solid | 6,4 ms | 0% | **Bawaan** |
| Mesh transparan tanpa blur | 7,1 ms | 0% | Boleh |
| Blur hanya di nav | 8,0 ms | 0% | Boleh |
| Blur nav + 4 kartu **dalam satu grup backdrop** | 7,6 ms | 0% | Boleh (satu lapisan backdrop bersama) |
| Blur nav + 4 kartu terpisah | 19,4 ms | 80% | **Dilarang** |
| Blur tiap baris daftar | 28,6 ms | 100% | **Dilarang** |
| Mesh beranimasi + blur | 20,1 ms | 85% | **Dilarang** |

Aturan: latar mesh **statis**; frosted hanya lewat **satu grup backdrop bersama** per layar (nav + kartu), tidak pernah blur per kartu atau per baris; tidak ada mesh beranimasi; teks panjang, error, konfirmasi, dan keuangan selalu solid. Sediakan sakelar "Kurangi efek" (solid penuh) untuk fallback.

## 3. Scope `app-v0.3.0`

| # | Bagian | Catatan |
| :--- | :--- | :--- |
| S1 | **Persiapan**: `Key` navigasi stabil di test, feature flag shell Aurora (rollback tanpa build baru bila memungkinkan), delegasi lokalisasi `id` | Lokalisasi penuh EN **di luar** rilis ini (lihat §5) |
| S2 | **Shell lima tujuan**: Home · Planner · HYERA (tombol tengah) · Activity · More. Pengaturan pindah ke dalam More. Rail layar lebar disesuaikan | HYERA membuka Chat layar penuh tanpa nav (**pola B**: cabang tersembunyi), Back kembali ke layar asal; draf, posisi baca, sesi tetap |
| S3 | **Drawer kiri di Chat** | Back menutup drawer dulu; menu sesuai desain |
| S4 | **Token dan material Aurora** sesuai §2 + sakelar "Kurangi efek" | Uji kontras dari desain |
| S5 | **Home H4**: varian produksi (persona, sapaan, entri Chat yang membawa draf tanpa kirim otomatis, status) + kartu placeholder | Empat state Home hanya berganti dari data nyata yang ada; tanpa data → state bawaan |
| S6 | **Planner, Activity, More (Finance, Knowledge, Goals & Projects, Action History)**: layar dengan susunan desain dan **kartu "Segera hadir"** yang menjelaskan isi nanti | Tidak memanggil endpoint apa pun yang belum ada |
| S7 | **Mode contoh**: sakelar "Tampilkan data contoh" di Pengaturan, mati bawaan, tersimpan lokal | Lihat aturan §4 |

**Di luar scope** (rilis berikut): lampiran, voice note, berbagi dari aplikasi lain (`app-v0.3.1`/`v0.3.2`, setelah `gateway-v0.3.0` + Core `v0.3.12`); data nyata Planner/Activity/Finance (butuh API konteks); lokalisasi EN penuh.

## 4. Aturan keras

- **Mode contoh tidak boleh bisa disangka data asli.** Saat aktif: spanduk "Mode contoh" tetap terlihat di setiap layar yang terdampak, setiap kartu contoh berlabel "Contoh", angka memakai nilai jelas fiktif (rupiah, nama fiktif). Data contoh **tidak pernah** dicampur dengan data asli, **tidak pernah** dikirim ke server, dan **tidak bisa** memicu aksi (tombol tulis/konfirmasi dari kartu contoh nonaktif atau membuka penjelasan). Mode contoh tidak memengaruhi Chat (Chat selalu nyata).
- Fixture contoh dipisah di folder sendiri (mis. `lib/features/demo/`), tidak diimpor oleh repository/data layer.
- **Chat live tidak boleh rusak:** D1–D7, VD-B22, balas, chip sumber, konfirmasi, kirim ulang aman. Test lama tetap lulus tanpa dilemahkan (yang berubah karena label/nav diganti padanannya dengan ketegasan sama).
- **Back Android 16** (gestur + predictive back) diuji di HP owner pada tiap perubahan navigasi (`F-APP-24`).
- Persona hanya `neutral.png` (VD-B09).
- Golden: commit golden terpisah per slice, dengan alasan.
- Jangan buka/baca `key.properties`, keystore, `.env.device`. APK rilis dibangun dengan cara yang sama seperti `app-v0.2.2` (salin berkas tanpa membuka).

## 5. Wewenang (sudah disetujui owner)

- Branch `feat/app-v0.3.0`; versi `0.3.0+10` di Fase penutupan.
- Mengubah `apps/hyera_app/lib/**`, `apps/hyera_app/test/**`, aset ikon baru `HyeraIcon`.
- Dependensi: **`flutter_localizations` (SDK Flutter) dan `intl`** untuk delegasi `id` — **berlaku setelah owner menyetujuinya** (status dicatat supervisor di sini). Tidak ada dependensi lain.
- Menulis progres `docs/app/app-v0.3-progress.md`; commit lokal.
- **Tidak termasuk (wajib tanya):** dependensi lain (rekam, pilih berkas, share), perubahan kontrak gateway, push/merge/tag.

## 6. Fase

- **Fase 0 (STOP):** baseline test, rencana per slice S1–S7, daftar golden yang akan berubah, rencana mode contoh (struktur fixture, cara mengunci aksi), rencana uji HP.
- **Fase 1:** S1–S3 (persiapan, shell, drawer) → test.
- **Fase 2:** S4–S5 (material, Home) → test.
- **Fase 3:** S6–S7 (placeholder, mode contoh) → test.
- **Fase 4 (STOP):** APK rilis untuk uji HP owner (daftar uji: Back/predictive back, draf Chat, drawer, mode contoh hidup/mati, "Kurangi efek", TalkBack, teks 200%, terang/gelap).
- **Fase 5:** versi `0.3.0+10`, golden Pengaturan/More, APK ulang, progres. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- Desain dan kajian bertentangan dan tidak bisa diselesaikan tanpa memilih → laporkan.
- Pola B tidak bisa menjaga draf/posisi baca → laporkan.
- Material melewati anggaran frame di HP owner walau sesuai §2 → laporkan, pakai solid.
- Butuh dependensi atau kontrak di luar Wewenang.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (`flutter analyze`, jumlah test, golden yang berubah dan alasannya), keputusan yang diambil, satu pertanyaan bila butuh keputusan.
