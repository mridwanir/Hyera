# Prompt Eksekusi — HYERA Core `v0.4.0` Astrid: MVP "Executive Morning" (untuk agen workflow)

> Status brief: `BERJALAN` (semula: SIAP DIJALANKAN (ditulis supervisor 15 Desember 2026). Keputusan AS1–AS5 [astrid.md §9](astrid.md) **disetujui owner 15 Desember 2026**; Fase 1 tetap dimulai setelah review supervisor atas Fase 0)

> Dokumen ini adalah **brief** yang dibaca agen workflow. Brief ini sudah memuat persetujuan owner untuk langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 15 Desember 2026:** Core `v0.3.12` dan `gateway-v0.3.0` dirilis dan live. Keluarga Alana selesai. Astrid MVP adalah pekerjaan produk utama berikutnya ([ADR-ROADMAP-001](../roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md) D1).

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/astrid/agent-prompt-v0.4.0.md dan docs/astrid/astrid.md beserta sumber kebenarannya, jalankan Fase 0 (hanya baca), lalu STOP dan laporkan. Jangan mengubah workflow, database, atau file apa pun selain dokumen rancangan.` |
| 2 (setelah keputusan owner) | `Lanjutkan v0.4.0 mulai Fase 1 sesuai brief dan keputusan owner. Berhenti di setiap STOP.` |

**Fase 0 adalah titik STOP wajib** (pelajaran `F-APP-25`).

---

## 1. Sasaran

MVP "Executive Morning" sesuai [astrid.md](astrid.md): **A** registry proyek (HYERA proyek pertama), **B** Morning Briefing versi rekomendasi (3 prioritas beralasan, item terblokir, agenda), **C** saran blok waktu (tanpa menulis kalender), **D** status proyek HYERA berbasis bukti. Semua peringkat dan status dihitung **kode**; model hanya menulis kalimat penghubung.

## 2. Sumber kebenaran

1. [astrid.md](astrid.md) (blueprint, model data usulan, aturan prioritas dan kapasitas, acceptance, keputusan AS1–AS5).
2. Roadmap [era-0.md §6.4](../roadmap/era-0.md), [ADR-ROADMAP-001](../roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md), [ADR-LLM-001](../roadmap/ADR-LLM-001-konteks-pemakaian-model.md), [operating-model.md](../roadmap/operating-model.md).
3. Workflow live: PA `IPG2nNtxD2szLLGq`, workflow Morning Briefing, Check-in (`OABy2x0flwNxIoBs`), Weekly Review (`K5wY2cWnWvUpX9oD`), tool Google Tasks/Calendar yang dipakai PA, pola konfirmasi tulis (`v0.3.7`, `v0.3.11`). Export `workflows/*.json` hanya pembanding.
4. Pesan proaktif yang disusun kode (`F-ALANA-60`, [v0.3.9-design](../alana/v0.3.9-design.md)) dan preferensi owner: ringkas, sapaan satu baris, tanpa header berulang, tanggal konsisten, tanpa kontradiksi, pengingat keuangan lembut.
5. [aturan-pengembangan.md](../aturan-pengembangan.md) §5–§8.

## 3. Wewenang

**Sudah disetujui owner untuk Fase 0:**
- Membaca workflow live, eksekusi, dan skema DB (SELECT/katalog saja).
- Membuat `docs/astrid/v0.4.0-design.md`; commit lokal di branch sendiri.

**Disetujui owner 15 Desember 2026 (AS1–AS5), berlaku mulai Fase 1 setelah review supervisor atas Fase 0:**
- Draft migrasi `db/migrations/core_v0.4.0_001_registry.sql` + rollback (dijalankan **owner**, bukan agen).
- Draft dan publish satu per satu: PA (tool registry, tool rencana harian, tool status proyek), workflow Morning Briefing, sub-workflow baru yang diperlukan; catat versi live sebelum mengubah sebagai rollback.
- Workflow `TEMP` untuk harness; arsipkan sesudahnya.
- Harness yang memanggil model: kredensial `OpenAI - uji agen` (`BWHvFrYRnpuY3ctu`), **satu kasus per jalan Agent**, batas panggilan dari perkiraan Fase 0, berhenti saat "Max iterations".

**Tidak termasuk (wajib tanya):** menulis kalender, mengubah task tanpa konfirmasi, workflow di luar daftar, kontrak gateway, push/merge/tag, menjalankan migrasi.

## 4. Aturan keras

- **Proyek sintetis hanya di harness/skema uji**, tidak pernah di registry live. Registry live awalnya hanya berisi HYERA.
- Registry **tidak menyimpan status task**; hanya `task_ref`. 0 konflik dengan Google Tasks.
- Item `blocked` tidak pernah disarankan dijadwalkan. Saran blok waktu tidak menimpa agenda dan menghormati kapasitas + buffer.
- Alasan prioritas berasal dari field data; tidak ada alasan karangan model.
- Status proyek HYERA dari bukti (tag Git, `docs/status.md`, versi workflow live); bila sumber tidak terbaca, katakan "tidak diketahui", jangan menebak.
- Morning Briefing baru punya rollback ke versi lama yang dicatat.
- Tidak ada id mentah (chat ID, Drive ID, token) di dokumen, fixture, atau log.

## 5. Fase

### Fase 0 — Diagnosis read-only (**STOP**)
Isi `v0.4.0-design.md`:
1. Peta workflow Morning Briefing sekarang (jadwal, node, sumber data, cara pesan disusun kode).
2. Tool Google Tasks/Calendar yang ada: field yang tersedia (tenggat, terlambat, durasi event), batas API, zona waktu.
3. Skema registry final (dari astrid.md §4) + draft SQL migrasi dan rollback (belum dijalankan), hak akses peran n8n, RLS.
4. Rancangan tool PA: `registry_read`, `registry_write` (konfirmasi), `daily_plan`, `project_status`; letak mesin prioritas (Code node / sub-workflow), pseudo-kode aturan §5 astrid.md.
5. Rancangan saran blok waktu: algoritma slot, buffer, kapasitas (pakai default AS1 sebagai parameter).
6. Sumber bukti status HYERA: cara membaca tag dan `docs/status.md` (butuh kredensial GitHub read-only AS3), versi workflow live (API n8n internal atau alternatif yang aman).
7. Kasus uji: harness multi-proyek sintetis, 10 pertanyaan status HYERA, kasus blocked, agenda penuh, hari tanpa task; **perkiraan panggilan model**.
8. Urutan publish dan rollback per workflow.
Lalu **STOP** dan laporkan.

### Fase 1 — Bagian A Registry (**STOP**)
Migrasi dijalankan owner → tool baca/tulis registry di PA → isi awal HYERA (lewat chat ber-konfirmasi atau SQL owner) → uji.

### Fase 2 — Bagian B Rencana harian + Bagian D status proyek (**STOP**)
Mesin prioritas, Morning Briefing versi rekomendasi (Telegram + riwayat App), tool status proyek → harness → publish.

### Fase 3 — Bagian C Saran blok waktu (**STOP**)
Algoritma slot + uji tabrakan/kapasitas → publish.

### Fase 4 — Acceptance 7 hari (owner) dan penutupan
Pantau 7 hari briefing; catat penilaian owner; `v0.4.0-design.md` §bukti, temuan (berikutnya `F-ALANA-72`), commit. Tanpa push/merge/tag.

## 6. Kondisi berhenti

- Tool Tasks/Calendar tidak menyediakan data yang dibutuhkan aturan prioritas.
- Butuh migrasi, kredensial, atau workflow di luar Wewenang.
- Panggilan model melewati perkiraan Fase 0 lebih dari 50%.
- Versi live berbeda dari yang dicatat sebelum perubahan.
- Briefing baru berisi kontradiksi atau angka yang tidak bisa ditelusuri ke data.

## 7. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (ID eksekusi, versi live/rollback per workflow, hasil per kasus, jumlah panggilan model), temuan `F-ALANA-72`+, dan satu pertanyaan bila butuh keputusan.
