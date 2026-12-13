# Prompt Eksekusi — Desain App `app-design-v2.0` "Aurora Hybrid" (untuk agen desain App)

> Status brief: SIAP DIJALANKAN (ditulis supervisor 13 Desember 2026). Menggantikan brief `app-design-v1.4` yang belum pernah dijalankan; isi v1.4 (lampiran, voice note, berbagi dari aplikasi lain) kini menjadi bagian Slice A dan C di bawah.

> Dokumen ini adalah **brief** yang dibaca agen desain App. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 13 Desember 2026:**
> - Rilis terakhir: `app-v0.2.2`, `app-design-v1.3`. App = Beranda / Chat (layar penuh, R8) / Pengaturan, chat teks saja.
> - **Mandat owner 13 Des 2026:** arah desain **Aurora Hybrid** disetujui (H4 Adaptive Sanctuary, Adaptive Home, Sidebar Drawer, navigasi Intelligence First, Chat layar penuh). Keputusan struktur dan detail desain didelegasikan ke ChatGPT (External Product & Design Agent); hasilnya ada di paket `HYERA-COLLAB-014` (dikirim ChatGPT dengan nomor sementara 008). Owner tidak perlu menyetujui setiap detail visual kecil.
> - **Keputusan owner unggah berkas (13 Des 2026):** gateway menerima unggahan dan menyimpannya sementara; n8n mengambilnya seperti mengunduh dari Telegram; maks **20 MB** per berkas; dihapus segera setelah diproses (paling lama 24 jam bila gagal).
> - Agen workflow sedang menutup Core `v0.3.11`. Brief ini tidak menyentuh `apps/`, `workflows/`, atau `services/`.

## Cara menjalankan

Sesi Claude Code **baru dengan worktree sendiri** dari `main` terbaru (aturan-pengembangan §9.1).

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/app/agent-prompt-app-design-v2.0.md beserta sumber kebenarannya, jalankan Tahap 0 (rekonsiliasi baseline), lalu STOP dan laporkan. Jangan mengubah apa pun.` |
| 2 (inti) | `Kerjakan app-design-v2.0 Slice A sesuai brief. Berhenti di titik STOP review.` |

**Pesan 1 adalah titik STOP wajib.** Jangan mengubah file sebelum rencana disetujui (pelajaran `F-APP-25`).

---

Kamu adalah agen desain HYERA App. Tugasmu: menjadikan spesifikasi Aurora Hybrid sebagai paket desain resmi repo yang **bisa dibangun**: token/material, peta layar, kontrak navigasi, state, copy, aksesibilitas, VQA, dan prototipe klik terang/gelap. Kamu **tidak** menulis kode Flutter.

## 0. Sumber kebenaran

1. **Mandat dan spesifikasi:** [design/aurora-design-spec.md](design/aurora-design-spec.md) (salinan dari paket `HYERA-COLLAB-014`) dan referensi visual [design/references/aurora/](design/references/aurora/) (`H4-Adaptive-Sanctuary.png`, `H4-Refinement.png`, `Aurora-Visual-Inspiration.webp`). Mockup adalah referensi komposisi, **bukan** aset master atau kontrak data.
2. **Paket desain berlaku:** `docs/app/design/` (token, warna/tipografi, komponen, navigasi, layar D1–D7, motion, persona, copy, VQA, backlog) dan prototipe `references/prototype-v0.2.html`.
3. **Keputusan yang tetap berlaku:** R8 (Chat layar penuh), D1–D7, D6 (pratinjau konfirmasi tidak bisa dibalas; Ya/Batal pada kartu), D7 parser sumber, VD-B22, R5 (Salin = teks asli), D5 (tema tersimpan), ikon `HyeraIcon` (`app-v0.2.2`).
4. **Aset master persona:** `apps/hyera_app/assets/persona/png/` (saat ini hanya `neutral.png`) dan `docs/app/design/asset-manifest.json`. Ekspresi lain belum ada (VD-B09): pakai `neutral` sebagai fallback; usulan ekspresi baru masuk backlog, jangan digambar ulang dari mockup.
5. **Kemampuan backend nyata (13 Des 2026):** App hanya punya chat teks, riwayat, konfirmasi, balas, dan chip sumber lewat gateway `/api/v1`. **Belum ada** API App untuk agenda, task, keuangan, aktivitas, atau berkas. Core (lewat Telegram) bisa membaca PDF/foto/spreadsheet dan mentranskripsi voice note. Rincian: [status.md](../status.md), [app/README.md](README.md).
6. [operating-model.md](../roadmap/operating-model.md) (wewenang, prinsip planning, komunikasi) dan [keamanan.md §11](../roadmap/keamanan.md).

## 1. Kepemilikan file

| Area | Agen desain | Lainnya |
| :--- | :---: | :--- |
| `docs/app/design/**` (termasuk `aurora-design-spec.md` dan prototipe baru `references/prototype-v2.0.html`) | ✏️ | — |
| `docs/app/app-design-v2.0-progress.md` (baru) | ✏️ | — |
| `apps/**`, `services/**`, `workflows/**`, `docs/app/` lainnya, `docs/status.md`, `docs/findings.md`, `README.md`, `CHANGELOG.md` | – | agen App / supervisor |

## 2. Slice dan urutan

Satu versi desain `app-design-v2.0`, dikerjakan per slice dengan STOP review di akhir tiap slice. Review ChatGPT lewat paket berikutnya **bukan** gate, kecuali supervisor menetapkannya.

| Slice | Isi | Catatan kemampuan |
| :--- | :--- | :--- |
| **A — Fondasi + Home + Chat** | Pemetaan material Aurora ke token resmi (uji kontras; token baru hanya bila lulus dan dicatat), fallback solid untuk *reduce transparency*/performa; shell Intelligence First (Home \| Planner \| HYERA \| Activity \| More) dengan HYERA membuka Chat layar penuh; Home H4 empat state × terang/gelap; Chat Aurora + drawer kiri; composer multimodal: **lampiran (D8), voice note (D9), berbagi dari aplikasi lain (D10)** | Home dan drawer wajib punya **varian produksi hari ini**: hanya yang live (persona, sapaan, entri Chat, status koneksi). Kartu Today's Flow/Planner/Finance = varian "setelah API konteks tersedia". |
| **B — Planner + Activity** | Planner (Today/Upcoming, time block, task, saran ≠ terjadwal), Activity (feed, briefing/check-in, approval sebagai deep link ke kartu asli) | Seluruhnya fixture sintetis; slot nav produksi disembunyikan atau dinonaktifkan dengan penjelasan sampai kontrak ada |
| **C — More + kluster** | More, Finance, Knowledge, Goals & Projects, Action History, Settings, Voice (TTS opsional) | Sama: hanya yang live di produksi |
| **D — QA** | VQA baru, aksesibilitas (TalkBack, teks 200%, 320/360/412 dp, layar lebar mengikuti rail yang ada), reduced motion | Jalan bersama setiap slice |

**D8–D10 (multimodal)** wajib mengikuti aturan v1.4 yang digantikan: tidak pernah kirim otomatis; jujur soal jenis yang didukung (PDF, foto ≤ 5 per kirim, JPEG/PNG/WebP/HEIC, XLSX/XLS/CSV, voice note; jenis lain **ditolak** dengan pesan jujur, GW24 disetujui owner 13 Des 2026); maks 20 MB; izin mikrofon/kamera/berkas diminta saat dibutuhkan; menu *Bagikan* Android menyiapkan lampiran/teks di kotak tulis lalu owner menekan Kirim.

## 3. Pekerjaan per slice

| # | Item | Selesai bila |
| :--- | :--- | :--- |
| P1 | **Peta layar dan kontrak navigasi**: root shell, Chat sebagai rute di atas shell (tanpa nav), drawer (grup Sanctuary/Workspace/System, hanya menu live di produksi), aturan Back/predictive back/keyboard/deep link, layar lebar mengikuti rail yang ada | Diagram + tabel perilaku per tombol Back; konflik dengan VD-B20 dan quick menu v0.2 dijelaskan |
| P2 | **Token & material**: tabel pemetaan kandidat warna Aurora → token semantik resmi, hasil uji kontras, token baru (bila ada) dengan alasan, aturan kapan frosted vs solid | `design-tokens.json` dan `color-typography.md` diperbarui; tidak ada teks di bawah AA |
| P3 | **State matrix** per layar (loading, kosong, sebagian/basi, offline, sesi habis, konfirmasi tertunda, hasil tidak pasti, kemampuan tidak tersedia) + **logika state Home** (eksplisit > aktivitas nyata > ritme waktu; tidak menebak mood/energi) | Tabel di `screen-specifications.md` |
| P4 | **Komponen** baru/berubah (nav bar tengah, drawer, kartu Today's Flow, kartu konteks ringkas, composer multimodal, `AttachmentChip`, `VoiceRecorderBar`, dll.) memakai token | `component-specifications.md` |
| P5 | **Copy ID/EN** untuk semua kunci baru | `localization-copy.json` (EN boleh menyusul bila implementasi lokalisasi belum disetujui; tandai) |
| P6 | **Prototipe klik** `prototype-v2.0.html` terang/gelap, data sintetis, label "Demo" untuk kemampuan yang belum live | Tanpa error console di 360 dan 412 dp |
| P7 | **Kebutuhan kontrak** untuk supervisor: data yang dibutuhkan tiap kartu/layar dari gateway/Core (mis. konteks hari ini, unggah berkas, status transkripsi, feed aktivitas), dengan prioritas | Tabel di `app-design-v2.0-progress.md`; dipakai untuk rancangan `gateway-v0.3` |
| P8 | **VQA + backlog**: baris VQA baru (mulai VQA-60), backlog mulai VD-B23, perbedaan eksplisit dengan desain yang sudah dirilis | `visual-qa-checklist.md`, `design-backlog.md` |

## 4. Tahapan

1. **Tahap 0 — rekonsiliasi baseline** (pesan 1, **STOP**): bandingkan spesifikasi Aurora dengan paket desain dan App saat ini; daftar konflik dan usulan penyelesaian (keputusan resmi menang, laporkan); rencana per file untuk Slice A.
2. **Slice A** → **STOP review** (supervisor menerbitkan prototipe sebagai halaman pratinjau; owner/ChatGPT boleh memberi masukan).
3. **Slice B** → STOP review. **Slice C** → STOP review.
4. **Penutupan:** `docs/app/design/CHANGELOG.md` entri `app-design-v2.0`, `app-design-v2.0-progress.md`. Commit per slice, laporkan hash dan branch. Tanpa push, merge, atau tag.

## 5. Aturan keras

- **Keputusan resmi menang atas mockup.** R8, D1–D7, D6, D7, VD-B22, R5 tidak diubah diam-diam; bila Aurora bertentangan, laporkan dan usulkan.
- **Produksi hanya menampilkan kemampuan yang live.** Tidak ada data karangan, timer palsu, persentase palsu, atau toggle palsu. Yang belum ada diberi label "Demo/Planned" hanya di prototipe.
- **Tidak pernah kirim otomatis**; rekomendasi AI bukan perubahan agenda/task tanpa konfirmasi; kartu approval hanya deep link ke kartu konfirmasi asli.
- **Persona master** dari repo, tanpa menggambar ulang; fallback `neutral`.
- **Privasi:** tidak ada saldo/isi berkas di notifikasi atau layar kunci; opsi masking untuk data keuangan.
- Native Flutter sebagai target; **tidak ada** dependensi web, React/Tailwind, atau UI kit pihak ketiga (No-Go MCP pihak ketiga tetap berlaku).
- Data sintetis dan nama fiktif saja. Tidak ada URL server, token, chat ID, atau isi dokumen owner.
- Bahasa Indonesia sederhana untuk laporan.

## 6. Kondisi berhenti

- Desain butuh perubahan kontrak/backend → tulis di P7, jangan rancang seolah sudah ada.
- Token baru gagal uji kontras, atau material Aurora tidak punya padanan solid yang aman.
- Butuh dependensi, izin Android, atau keputusan engineering baru (mis. lokalisasi ID/EN) → catat dan tanya.
