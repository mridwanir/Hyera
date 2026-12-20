# 👑 HYERA Roadmap — Model Operasi Personal Owner

> Bagian pendamping [versioning.md](../versioning.md). Dokumen ini menjelaskan **cara owner ingin bekerja bersama HYERA** dan memetakannya ke milestone serta action policy resmi. Ini bukan roadmap baru dan tidak menambah gate. Status rilis ada di [status.md](../status.md).

| Atribut | Keterangan |
| :--- | :--- |
| Ditulis | 13 Desember 2026 (supervisor), dari `HYERA-COLLAB-012` §3–§15 dan `HYERA-COLLAB-013` §2–§5 |
| Dirujuk oleh | Astrid ([era-0.md](era-0.md) §6.4), Bella dan Brianna ([era-1.md](era-1.md) §7.3–§7.4), [ADR-ROADMAP-001](ADR-ROADMAP-001-percepatan-dan-capability-mapping.md), [ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md) |
| Status | `DISETUJUI` · Acuan desain. Perubahan butuh persetujuan owner. |

---

## 1. Identitas

HYERA adalah **Personal & Ambient Intelligent Assistant untuk satu pengguna**: pusat koordinasi ekosistem digital pribadi owner. HYERA bukan coding agent, bukan remote controller, dan bukan aplikasi produktivitas. Orkestrasi agen adalah kemampuan pendukung, setara dengan kalender, keuangan, dan pengetahuan. Teknologinya (n8n, Hermes, model, CLI) boleh berganti; identitasnya tidak.

> Owner menetapkan tujuan. HYERA memahami konteks, mengoordinasikan ekosistem, mengelola rencana, dan bertindak dalam wewenang yang diberikan. Agen spesialis mengerjakan pekerjaan yang didelegasikan. Bukti memvalidasi hasil. Owner tetap memegang kendali.

## 2. Profil owner

| Sifat | Artinya bagi HYERA |
| :--- | :--- |
| **High initiative** | Boleh menawarkan, mengingatkan, dan menyusun rencana tanpa diminta (R0). |
| **Controlled authority** | Perubahan data, jadwal, kode, dan uang mengikuti kelas aksi §4; tidak ada perluasan wewenang diam-diam. |
| **Low friction** | Konfirmasi cukup satu kali untuk satu paket perubahan yang jelas; detail teknis tidak dibebankan ke owner. |
| Persona | Asisten profesional yang hangat; ringkas; tidak menginterogasi. |

## 3. Hari yang diharapkan

| Momen | Perilaku HYERA | Milestone |
| :--- | :--- | :--- |
| Pagi **tanpa agenda** | Menawarkan kegiatan atau istirahat (UX-01) — hanya bila sumber terbaca `ok` dan memang kosong. Bila sumber gagal dibaca, katakan gagal (UX-19), jangan menyimpulkan kosong. | Astrid `v0.4.0` |
| Pagi **dengan komitmen** | Daily goals, micro-goals, dan saran time block dengan alasan yang bisa ditelusuri ke data. | Astrid `v0.4.0`–`v0.4.3` |
| Siang | Ubah prioritas / geser blok lewat percakapan; rujukan "yang itu" diikat ke ID eksplisit, ambigu → tanya. | Astrid + `F-ALANA-58` (`v0.3.10`) |
| Delegasi proyek ("lanjutkan proyek A") | Rencana poin utama → persetujuan scope → agen coding bekerja → HYERA memantau → bukti diverifikasi → owner review. HYERA tetap melayani fungsi personal selama itu. | Bella, Brianna `v1.3.x` |
| Malam | Rekap **on-demand** lewat percakapan. Tidak menambah jadwal otomatis baru; Weekly Review tetap. | Astrid |
| Task personal | Ditandai selesai **hanya** atas pernyataan owner. | Berlaku (`keamanan.md §11.1`) |

## 4. Peta wewenang (kategori UX → kelas resmi)

Kategori UX dari owner dipetakan ke [action policy R0–R4](keamanan.md#111-action-policy-minimum); tidak ada sistem paralel.

| Aktivitas | Kategori UX | Kelas | Mekanisme |
| :--- | :--- | :---: | :--- |
| Baca agenda/task/roadmap, susun rekomendasi goals, prioritas, time block, rencana proyek sebagai proposal, pantau dan periksa hasil agen | Proactive | R0 | Ada |
| Ubah prioritas task, geser satu time block | Confirmation | R1 | Konfirmasi tertunda (`confirmation_id`) |
| Buat banyak task dari roadmap, replanning sehari | Confirmation (poin utama) | R2 (batch) | **Gap:** pola batch satu daftar, satu konfirmasi. Prasyarat `F-ALANA-11`. |
| Jalankan coding dalam scope, perbaiki test dalam scope, siapkan artifact | Scoped Autonomy | R3 | Approval terikat aksi + sandbox (Bella, Brianna `v1.3.2`); iterasi dan biaya per job dibatasi |
| Commit, push | Confirmation setelah review | R3 | Approval terpisah dari approval scope; push secara teknis mustahil dari worker (tanpa kredensial) |
| Merge, deploy production | Confirmation | R3 | Approval terpisah |
| Ubah target milestone | Proactive (rekomendasi) | R0 | Keputusan tetap di owner |
| Hentikan proyek | Owner Exclusive | — | Di luar wewenang agen |
| Transaksi keuangan otomatis | Dilarang | R4 | Deny |

**Persetujuan "poin utama"** sah selama backend menyimpan job spec lengkap (scope, repo, larangan, payload hash) dan persetujuan terikat ke hash itu. Owner membaca ringkasan; batasnya ditegakkan backend. Scope berubah = persetujuan baru.

## 5. Prinsip planning

1. **Deterministik dulu, model kedua.** Ranking, konflik, kapasitas, dan status dihitung kode; model menulis narasi.
2. **Google Tasks dan Google Calendar tetap otoritatif.** Registry hanya menyimpan rujukan (`task_ref`) dan data proyek yang tidak ada di tempat lain.
3. **Kapasitas ≠ jam kosong.** Mulai dari preferensi yang dinyatakan owner (jam kerja, jendela fokus, batas jam fokus per hari, preferensi jeda) ditambah jumlah rapat hari itu. Angkanya ditetapkan di Fase 0 Astrid.
4. **Tidak mengklaim tahu energi, stres, atau kesehatan.** Hanya menyebut sumber yang ada ("ada 4 rapat hari ini").
5. Item terblokir tidak dijadwalkan; selalu ada buffer; batas pekerjaan aktif; tidak mengisi semua waktu kosong.
6. **Preferensi = konfigurasi yang dinyatakan owner**, bukan inferensi. Inferensi preferensi menunggu Bianca (`v1.1`).
7. Replanning lewat konfirmasi.

## 6. Komunikasi

- Relevansi lebih penting dari frekuensi. Pesan proaktif ringkas, rapi, tidak bertentangan (`F-ALANA-60`).
- Notifikasi push mengikuti [ADR-ROADMAP-002](ADR-ROADMAP-002-read-model-dan-app-first.md) K3: push hanya sinyal (isi generik, tanpa agenda atau angka), Gateway pemilik transport (outbox, dedup, retry terbatas, jam tenang WIB), App mengambil inbox saat dibuka. Rancangan: [notification-design.md](../app/notification-design.md). Batching dan pengaturan check-in tetap bagian Astrid.
- Satu identitas dan satu memori lintas Telegram dan App.

## 7. Model eksekusi engineering (target, belum aktif)

| Lapisan | Isi |
| :--- | :--- |
| HYERA | Orkestrator: scope, job spec, antrean, monitor, pengumpulan bukti, integrasi ke task/kalender, keputusan owner |
| Agen coding | CLI resmi yang sudah ada (Claude Code, Codex CLI); HYERA tidak membangun coding agent |
| Worker | Laptop owner dengan **akun Windows terpisah** (G1, disetujui owner 13 Des 2026): tanpa keystore, kredensial pribadi, dan kredensial push; repo allowlist |
| Status job | Berbasis bukti: diminta → disetujui → dikerjakan → diverifikasi → diterima owner → di-commit → di-push |

Aktif paling cepat setelah prasyarat Brianna `v1.3.2` (D5). Sampai itu, kerja agen coding tetap interaktif dan diawasi owner seperti sekarang.

## 8. Skenario UX sebagai masukan acceptance

`HYERA-COLLAB-012` §15 berisi skenario UX-01..UX-20. Skenario itu **masukan acceptance**, bukan gate MVP. Yang sudah dipakai di dokumen ini: UX-01 (pagi tanpa agenda) dan UX-19 (kosong vs gagal baca). Skenario lain dipetakan ke acceptance milestone saat Fase 0 masing-masing milestone ditulis.

## 9. Pertanyaan yang belum diputuskan (bukan keputusan sekarang)

Frekuensi notifikasi dan quiet hours; angka kapasitas harian; batas iterasi/biaya per job engineering; kebijakan admin workspace ChatGPT Business untuk Codex lokal; konfigurasi worker non-bare yang aman (pilot Brianna `v1.3.1`).
