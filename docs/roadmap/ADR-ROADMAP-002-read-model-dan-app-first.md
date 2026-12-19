# ADR-ROADMAP-002 — Pola Baca Terpadu, Batas Tulis Kalender, dan App-first

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Accepted`**: keputusan owner K1–K4 (19 Desember 2026); ditulis supervisor 19 Desember 2026 |
| **Sumber** | `HYERA-COLLAB-020`, `020A`, `021` (ChatGPT System Architect, non-binding); `APP-DESIGN-COLLAB-002` (D1–D3) |
| **Mengubah** | Aturan "MVP = baca + saran, tidak menulis kalender" di [astrid.md](../astrid/astrid.md) §1 (sudah digeser oleh §12 "sekretaris"; ADR ini mengesahkannya). Urutan kerja setelah Astrid di [ADR-ROADMAP-001](ADR-ROADMAP-001-percepatan-dan-capability-mapping.md) |

## Keputusan

**K1 — Batas tulis kalender (disetujui).**
- Google Calendar adalah sumber kebenaran untuk **blok waktu yang sudah disetujui**. Saran yang belum diterima tidak ditulis. Tidak ada tabel rencana harian kedua yang otoritatif.
- Registry, estimasi, dan Google Tasks tetap pada pemilik masing-masing.
- HYERA hanya menata ulang atau menghapus **blok miliknya** (bertanda), dan hanya setelah pratinjau lalu "ya".
- Jam event owner hanya diubah dengan izin eksplisit lewat konfirmasi yang sudah ada.
- Event dengan peserta lain tidak disentuh.
- Blok usang (task selesai, waktu lewat, konflik) ditandai dan diusulkan, tidak dihapus otomatis.
- Sumber dibaca ulang sebelum menulis. Bila sumber berubah sejak pratinjau, persetujuan lama gugur.

**K2 — App-first tahap A (disetujui).**
- App menjadi kanal utama dan prioritas UX. Fitur baru khusus Telegram dibekukan.
- Pemeliharaan keamanan dan keandalan Telegram tetap berjalan. Core tidak dikunci ke App, dan adapter Telegram tetap ada.
- Pengiriman proaktif yang berlaku tidak diubah selama observasi Astrid.
- Tahap B (audit dependensi Telegram), C (mematikan kiriman rutin Telegram setelah 7 hari App-first berhasil), dan D (menghapus adapter) masing-masing butuh keputusan owner terpisah.

**K3 — Push notification FCM (disetujui sebagai workstream).**
- Push hanya sinyal: isinya generik, tanpa agenda atau angka.
- Gateway menjadi pemilik transport (outbox, dedup per event/perangkat, retry terbatas, jam tenang WIB).
- App mengambil inbox saat resume. Push tidak dipakai untuk otorisasi.
- Dirancang setelah Finance rilis. Dependensi Firebase di App tetap minta OK owner saat brief App.

**K4 — VD-B34 `FLAG_SECURE` (ditolak).** Tangkapan layar layar keuangan tetap diizinkan. Perlindungan tampilan cukup lewat penyamaran D1–D3.

**K5 — Penyamaran (digantikan D1–D3 dari `APP-DESIGN-COLLAB-002`, disetujui owner).** Semua angka finansial disamarkan secara bawaan, termasuk persen, lot, koin, harga, dan kurs. Tidak ada bocoran lewat tanda, warna, proporsi, atau TalkBack. Status kembali tersembunyi saat App ke background, pada sesi baru, dan setelah logout.

**Pola baca terpadu (keputusan supervisor, mengikuti 021 §2/F1).**
- Semua layar baca App memakai pola App → Gateway → query deterministik Core (tanpa LLM) → sumber, dengan amplop umum (`schema_version`, `generated_at`, `source_as_of`, `freshness`, `status`, `safe_error`, `revision`, `payload`).
- Dimulai secara sinkron dengan timeout. Snapshot ditambahkan hanya bila terbukti perlu.
- Core adalah pemilik angka dan pembulatan.
- Rincian di [gateway-v0.4-design.md](../app/gateway-v0.4-design.md).

## Urutan kerja (memperbarui ADR-ROADMAP-001 Stage 1)

1. Selama observasi Astrid (21–27 Des): rancangan dan pembangunan **Finance baca-saja** (Core App Read, `gateway-v0.4.0`, lalu App S08/S08b). PA dan briefing tidak disentuh.
2. Setelah tag Astrid `v0.4.0`: read model Home/Planner (TodayPlan, Upcoming, ProjectSummary) dengan pola yang sama, lalu Activity.
3. FCM minimum sebagai workstream paralel bila kapasitas ada. Bila serial, FCM didahulukan sebelum tahap B App-first dan sebelum Astrid lanjutan.
4. Ditunda: catatan durasi aktual (DurationObservation, opt-in), dossier pra-meeting, ekstraksi komitmen.

## Konsekuensi

- Astrid tidak lagi "read-only MVP" secara formal. Uji acceptance Astrid ditambah: blok HYERA tidak pernah menimpa event owner tanpa konfirmasi, dan event dengan peserta lain tidak berubah.
- Telegram tidak mendapat fitur baru. Fitur yang hanya ada di Telegram, seperti pesan proaktif, harus punya padanan App sebelum tahap C.
- Kontrak baca menjadi aset bersama. Perubahan amplop memerlukan kenaikan `schema_version`.
