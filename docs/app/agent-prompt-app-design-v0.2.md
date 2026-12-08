# Prompt Eksekusi — Desain App v0.2 (`app-design-v1.1`, untuk agen desain App)

> Status brief: DIJALANKAN 8 Desember 2026, hasil: tag `app-design-v1.1` (`f400c33`)

> Dokumen ini adalah **brief** yang dibaca agen desain App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 8 Desember 2026:** ruang lingkup [app-v0.2-scope.md](app-v0.2-scope.md) **disetujui owner** (S1–S5). Sistem desain *Pure Sanctuary v1.0* (tag `app-design-v1.0`) sudah diimplementasikan di App. Agen workflow sedang mengerjakan Core `v0.3.8` (RAG) dan agen dokumentasi menata `docs/versioning.md`; keduanya tidak menyentuh `docs/app/design/` atau `apps/`.

## Cara menjalankan

Sesi Claude Code **baru dengan worktree sendiri** dari `main` terbaru (aturan-pengembangan §9.1). Usulan branch: `design/app-v0.2`.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-design-v0.2.md beserta sumber kebenarannya, lalu susun rencana desain per bagian. Jangan mengubah apa pun.` |
| 2 (inti) | `Kerjakan desain App v0.2 sesuai brief docs/app/agent-prompt-app-design-v0.2.md. Berhenti di titik STOP review owner.` |

---

Kamu adalah agen desain HYERA App. Tugasmu: merancang tampilan dan perilaku layar untuk App v0.2 **di atas sistem desain yang sudah ada**, sehingga agen App bisa mengimplementasikannya tanpa menebak. Kamu **tidak** menulis kode Flutter.

## 0. Sumber kebenaran (urut prioritas)

1. Kontrak dan keamanan: `docs/app/gateway-v0.2-design.md` (§4 pesan/job/riwayat, `reply_to_message_id`, §4.7 konfirmasi), `ADR-APP-004`, `ADR-APP-005` (tanpa database lokal; preferensi lokal hanya lewat keputusan S4).
2. Ruang lingkup: `docs/app/app-v0.2-scope.md` §2 dan §4.
3. Paket desain `docs/app/design/` (mulai dari `README.md`): tokens, komponen, layar, motion, copy, backlog, QA.
4. Kondisi App nyata (**hanya dibaca**): `apps/hyera_app/lib/features/chat/presentation/*.dart` dan golden `apps/hyera_app/test/goldens/*.png` (tampilan chat sekarang: riwayat, kartu konfirmasi, kedaluwarsa, `outcome_unknown`).
5. Prototipe `docs/app/design/references/prototype.html` (demo v1.0, bukan kontrak).

Bila desain butuh sesuatu yang tidak ada di kontrak (field atau status baru), **jangan mengarang kontrak**: tandai sebagai *butuh kontrak* di spesifikasi dan laporan.

## 1. Kepemilikan file

| Area | Agen desain | Lainnya |
| :--- | :---: | :--- |
| `docs/app/design/**` (spesifikasi, tokens, copy, backlog, QA, CHANGELOG paket, prototipe baru) | ✏️ | — |
| `docs/app/app-design-v1.1-progress.md` (baru) | ✏️ | — |
| `apps/`, `services/`, `docs/app/` selain di atas, `docs/versioning.md`, `docs/status.md`, `README.md`, `CHANGELOG.md` | – | agen App / supervisor / agen dokumentasi |

## 2. Wewenang (sudah disetujui owner)

- Menambah dan mengubah file di area ✏️ §1, termasuk prototipe HTML baru `docs/app/design/references/prototype-v0.2.html` (HTML/CSS/JS mandiri, tanpa CDN atau sumber eksternal, data sintetis).
- Menambah token baru **hanya** bila komponen baru membutuhkannya, dengan kontras teruji (WCAG AA) di terang dan gelap; token lama tidak diubah tanpa tanya.
- Membaca kode dan golden App untuk menyamakan dengan kondisi nyata.
- Commit lokal di branch sendiri dengan stage eksplisit. **Tanpa push, merge, atau tag.**

**Tidak termasuk wewenang:** mengubah kode/test Flutter, menambah dependensi, aset persona master, font binary, mengubah kontrak API, mengubah keputusan scope.

## 3. Yang dirancang (dari scope §2)

Untuk setiap item: spesifikasi komponen + layar (semua state: normal, memuat, gagal, offline, kosong, terang/gelap, teks panjang, layar sempit), teks Bahasa Indonesia di `localization-copy.json`, aturan aksesibilitas (label pembaca layar, area sentuh ≥ 48 dp), motion bila ada, dan baris QA di `visual-qa-checklist.md`.

| # | Rilis | Item |
| :--- | :--- | :--- |
| D1 | `app-v0.2.0` | **Status per pesan**: terkirim / diproses / gagal (dan `outcome_unknown` yang sudah ada). Tampil ringkas, tidak berisik untuk pesan yang sukses. |
| D2 | `app-v0.2.0` | **Kirim ulang** pesan gagal: tombol pada bubble gagal, pesan tidak hilang dari layar, jelas bahwa kirim ulang tidak menggandakan aksi. Bedakan "gagal terkirim" (aman diulang) dari "hasil tidak diketahui" (cek dulu, jangan anjurkan kirim ulang). |
| D3 | `app-v0.2.0` | **Salin teks** jawaban (tahan pesan → menu), umpan balik "Disalin". |
| D4 | `app-v0.2.0` | **Posisi baca dipertahankan** saat jawaban baru datang + penanda "Pesan baru ↓". |
| D5 | `app-v0.2.0` | **Pilihan tema tersimpan** (S4): perubahan kecil di Settings; tampilkan bila belum bisa disimpan. |
| D6 | `app-v0.2.1` | **Balas pesan tertentu**: tahan/geser pesan HYERA → "Balas"; kutipan ringkas di atas kotak tulis (bisa dibatalkan); pesan terkirim menampilkan kutipan; balasan ke pesan yang kedaluwarsa/tidak valid dijawab Core (desain cukup menampilkan jawabannya). Menu tahan-pesan menggabungkan D3 dan D6. |
| D7 | `app-v0.2.2` | **Chip sumber** untuk jawaban dokumen RAG: format sitasi teks `[nama file, hlm N]` (format final dikonfirmasi dari Core `v0.3.8`; spesifikasi harus punya fallback: teks tetap terbaca apa adanya bila pola tidak cocok). Ketuk chip → tidak membuka apa pun di v0.2 kecuali ada tautan Drive di jawaban (perilaku tautan `app-v0.1.5` tetap). Tanpa id Drive mentah. |

Di luar tugas ini: pesan Telegram/proaktif di App, notifikasi, lampiran, suara, layar Knowledge terpisah (scope §3).

## 4. Tahapan

1. **Survei**: catat kondisi chat sekarang dari kode + golden (tabel singkat di progres). Cek apakah status D1 bisa diturunkan dari status job yang sudah ada di kontrak; bila tidak, tandai *butuh kontrak*.
2. **Spesifikasi** D1–D7 di file paket (`component-specifications.md`, `screen-specifications.md`, `localization-copy.json`, `visual-qa-checklist.md`, `design-tokens.json` bila perlu). Tambahkan bagian "App v0.2" yang jelas, jangan menulis ulang bagian v1.0.
3. **Prototipe** `prototype-v0.2.html`: layar chat dengan semua state D1–D7 bisa dicoba (tombol demo untuk memicu gagal, kirim ulang, balas, chip sumber), terang/gelap, lebar HP (360–412 dp).
4. **STOP — review owner.** Kirim ringkasan ke owner: daftar layar/state, hal yang *butuh kontrak*, dan path prototipe. Supervisor akan menerbitkan prototipe sebagai halaman pratinjau pribadi agar owner bisa mencoba di HP. Revisi sesuai masukan.
5. **Penutupan**: `docs/app/design/CHANGELOG.md` entri `app-design-v1.1`, `design-backlog.md` diperbarui, `docs/app/app-design-v1.1-progress.md` berisi ringkasan + keputusan owner + daftar *butuh kontrak*. Commit; laporkan hash dan branch.

## 5. Aturan keras

- Tetap pada sistem *Pure Sanctuary* (warna, tipografi, persona, radius, motion). Tidak ada gaya baru yang tidak konsisten.
- Tidak menampilkan teks internal (`[Konteks balasan]`, id konfirmasi, UUID, id Drive).
- Tidak ada klaim fitur yang tidak didukung kontrak; demo prototipe diberi label demo.
- Data sintetis saja. Tidak ada URL server, tailnet, token, chat ID, nama file pribadi.
- Bahasa Indonesia sederhana untuk teks UI dan laporan.

## 6. Kondisi berhenti

- Item D1–D7 tidak bisa dirancang tanpa mengubah kontrak atau scope → tanya.
- Butuh dependensi, font, atau aset persona baru → tanya.
