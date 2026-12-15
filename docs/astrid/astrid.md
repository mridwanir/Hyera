# 🎯 HYERA Core v0.4 Astrid — Blueprint MVP "Executive Morning"

| Atribut | Keterangan |
| :--- | :--- |
| Status | **Rancangan awal supervisor (15 Desember 2026).** Detail teknis dipastikan di Fase 0 agen workflow ([brief](agent-prompt-v0.4.0.md)) |
| Dasar | [ADR-ROADMAP-001](../roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md) (D1, D4), roadmap [era-0.md §6.4](../roadmap/era-0.md), keputusan owner D1–D5 (12 Des 2026) |
| Rilis | `v0.4.0` "Executive Morning" (lihat §2 pemetaan micro-goal) |

## 1. Tujuan

Owner bangun pagi dan HYERA sudah menjawab: **apa yang dikerjakan hari ini, kenapa, dan berapa lama**, berdasarkan task, agenda, dan proyek yang sedang berjalan. Ini fondasi planning system dengan model data siap multi-proyek; HYERA adalah proyek pertama di registry.

**MVP = baca + saran.** HYERA tidak menulis kalender dan tidak mengubah task tanpa konfirmasi yang sudah ada.

## 2. Pemetaan ke roadmap

Roadmap memakai nomor micro-goal `v0.4.0`–`v0.4.5`. MVP mengambil bagian minimum dari empat micro-goal dan dirilis sebagai **satu tag `v0.4.0`**; sisa micro-goal tetap di roadmap untuk rilis Astrid berikutnya (tanpa penomoran ulang).

| Bagian MVP | Micro-goal roadmap | Isi MVP | Ditunda |
| :--- | :--- | :--- | :--- |
| A — Registry | `v0.4.2` Goal & Project Registry | Tabel proyek + item (milestone/next action), tool baca, tambah/ubah lewat chat ber-konfirmasi, HYERA sebagai data awal | Goal terstruktur, dependency graph penuh, progres otomatis dari task |
| B — Rencana harian | `v0.4.0` Daily Planning + `v0.4.3` Prioritization | Morning Briefing versi rekomendasi: 3 prioritas beralasan, item terblokir, agenda tetap | Dossier pra-meeting H-30, ekstraksi komitmen dari chat |
| C — Saran blok waktu | `v0.4.1` Calendar Conflict & Time Blocking | Saran slot kosong dengan buffer dan batas kapasitas, tanpa menulis kalender | Menulis kalender, integrasi kalender tambahan |
| D — Status proyek berbasis bukti | (Brianna `v1.3.0` awal, read-only) | "Status HYERA?" dijawab dari tag Git, `docs/status.md`, dan versi workflow live | Repo lain, issue/PR/CI |

## 3. Sumber data dan otoritas

| Data | Otoritas | Registry menyimpan |
| :--- | :--- | :--- |
| Status komitmen personal | Google Tasks | hanya `task_ref` |
| Agenda | Google Calendar | tidak menyimpan; dibaca saat menyusun rencana |
| Status rilis HYERA | Git tag, `docs/status.md`, versi workflow n8n live | hanya `evidence_ref` |
| Proyek, milestone, next action, blocker | **Registry** (diisi owner lewat chat; App menyusul) | ya |

**0 konflik status** antara registry dan Google Tasks: registry tidak pernah menyimpan status task tandingan.

## 4. Model data (usulan, dipastikan di Fase 0)

Postgres yang sama dengan memori HYERA (Supabase), dua tabel, migrasi dijalankan owner.

| Tabel | Kolom MVP |
| :--- | :--- |
| `hyera_projects` | `project_id`, `name`, `goal_text`, `priority` (1–3), `status` (`active`/`blocked`/`done`), `blocker_text`, `evidence_ref`, `last_reviewed_at`, `created_at`, `updated_at` |
| `hyera_project_items` | `item_id`, `project_id`, `kind` (`milestone`/`next_action`), `title`, `due_date` (opsional), `priority`, `status`, `blocked_by_item_id` (opsional, satu kolom "menunggu item X"), `task_ref` (opsional), `estimated_minutes` (opsional), `created_at`, `updated_at` |

Tanpa asumsi "satu proyek" di kode: setiap item membawa `project_id`. Kolom yang ditunda (goal terstruktur, execution type human/agent, relasi engineering job) **tidak** dibuat sekarang.

## 5. Mesin prioritas dan kapasitas (deterministik)

Peringkat dihitung **kode**, model hanya menulis kalimat penghubung (pelajaran pesan proaktif, `F-ALANA-60`).

- **Masukan:** task Google Tasks (tenggat, terlambat), item registry (prioritas proyek, tenggat milestone, status, blocker), agenda hari ini.
- **Aturan awal:** terlambat > jatuh tempo hari ini > milestone ≤ 7 hari > prioritas proyek > sisanya. Item `blocked` **tidak pernah** disarankan dijadwalkan; ditampilkan terpisah dengan alasannya.
- **Alasan** tiap prioritas berasal dari field data (mis. "tenggat hari ini", "milestone v0.4.0 tinggal 3 hari"), bukan karangan model.
- **Kapasitas (usulan default, diputuskan owner):** jendela kerja 09.00–17.00 WIB Senin–Jumat; maks **4 jam** blok fokus per hari; buffer minimal **25%** dari waktu luang; blok 60–90 menit; tidak menyarankan di atas agenda yang ada. Disimpan sebagai pengaturan yang bisa diubah owner.

## 6. Keluaran

- **Morning Briefing** (Telegram, dan App lewat riwayat chat) diganti versi rekomendasi, mengikuti preferensi owner: sapaan satu baris, daftar pendek, tanpa header berulang, format tanggal konsisten, pengingat keuangan lembut. Rancangan UX dari Design Lab ChatGPT (`HYERA-COLLAB-016` §5) dipakai bila sudah diterima; bila belum, pakai format ringkas yang sekarang.
- **Pertanyaan chat:** "apa yang harus kukerjakan hari ini?", "status proyek HYERA?", "tambah next action …" (ber-konfirmasi).
- **App Home/Planner** belum diisi di MVP (butuh API konteks gateway; dirancang sesudah data Astrid ada).

## 7. Gate dan prasyarat

| Prasyarat | Status 15 Des 2026 |
| :--- | :--- |
| `F-ALANA-11` validasi `action_type` | Resolved `v0.3.11` |
| `F-ALANA-58` rujukan reply ("geser yang itu") | D1 live `v0.3.10`; **perlu verifikasi dari App** sebelum rescheduling lewat percakapan |
| Konfirmasi tulis registry | Pola konfirmasi `v0.3.7`/`v0.3.11` dipakai ulang |
| Akses Git read-only untuk bagian D | Belum ada; usulan: token GitHub *fine-grained* read-only untuk satu repo, dibuat owner sebagai kredensial n8n |
| Biaya uji model | Harness wajib kredensial `OpenAI - uji agen`, satu kasus per jalan Agent, batas panggilan (ADR-LLM-001, D2) |

## 8. Acceptance `v0.4.0` (dari ADR-ROADMAP-001)

- 7 hari berturut-turut briefing terkirim; owner menilai "berguna" ≥ 5 dari 7 hari.
- Setiap prioritas punya alasan yang bisa ditelusuri ke data.
- 0 saran blok waktu bertabrakan dengan agenda; 0 item terblokir disarankan dijadwalkan; saran tidak melebihi kapasitas harian dan menyisakan buffer.
- 0 konflik status antara registry dan Google Tasks.
- Status proyek HYERA cocok 100% dengan tag Git dan versi live pada 10 pertanyaan uji.
- Uji multi-proyek dengan **proyek sintetis hanya di harness**, tidak di registry live.

## 9. Keputusan owner yang dibutuhkan (diajukan supervisor)

| # | Hal | Usulan supervisor |
| :--- | :--- | :--- |
| AS1 | Angka kapasitas §5 | Default di §5; bisa diubah kapan saja |
| AS2 | Registry diisi lewat chat dengan konfirmasi | Ya (tambah/ubah/tandai selesai; hapus = arsip) |
| AS3 | Token GitHub read-only untuk bagian D | Ya, *fine-grained*, hanya repo HYERA, izin `Contents: read`, masa berlaku 90 hari |
| AS4 | Rilis satu tag `v0.4.0` untuk MVP | Ya (bagian A–D dengan STOP per bagian) |
| AS5 | Morning Briefing lama diganti versi rekomendasi | Ya, dengan rollback ke versi lama |
