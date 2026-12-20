# ADR-ROADMAP-001 — Urutan Kerja Pasca-Alana, Gate Wajib, dan Capability Mapping

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Accepted`** — keputusan owner D1–D5 (12 Desember 2026, `HYERA-COLLAB-011` §G) dan G1 (13 Desember 2026); ditulis supervisor 13 Desember 2026 |
| **Acuan** | [versioning.md](../versioning.md), [era-0.md](era-0.md), [era-1.md](era-1.md), [keamanan.md §11](keamanan.md), [operating-model.md](operating-model.md), [ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md) |
| **Mengubah** | Urutan pengerjaan saja. Penomoran milestone, codename, dan acceptance di `era-*.md` **tidak** berubah. |

---

## Konteks

Setelah `v0.3.10` dan `app-v0.2.2` (13 Des 2026), keluarga Alana praktis selesai. Owner ingin HYERA menjadi pusat koordinasi untuk banyak roadmap (Astrid), sambil menyiapkan delegasi kerja engineering secara aman (Brianna). Diskusi strategis `HYERA-COLLAB-009`–`013` bersama ChatGPT menghasilkan lima keputusan owner (D1–D5) dan satu arah desain (G1). ADR ini mencatatnya sebagai urutan resmi.

## Keputusan

1. **Astrid MVP "Executive Morning" adalah pekerjaan produk utama berikutnya (D1).** Executive Morning adalah fondasi planning system dengan model data siap multi-proyek: registry (`v0.4.2`) → daily plan beralasan (`v0.4.0`/`v0.4.3`) → saran time block (`v0.4.1`). MVP read-only + saran; penulisan kalender tidak termasuk.
2. **Angela PoC berjalan paralel sebagai R&D terisolasi (D1).** Track A (runtime) dengan API key khusus PoC dan data sintetis; benchmark wajib ATH-B01, B02, B03, B05. Didahului baseline resource server ≥ 7 hari. Track B tahap awal hanya kajian dokumen ([ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md)).
3. **HYERA proyek pertama di registry (D4).** Perilaku multi-proyek diuji dengan proyek sintetis **hanya di harness**, tidak di registry live.
4. **Laptop bukan worker otomatis sampai prasyarat Brianna `v1.3.2` (D5).** Arah worker masa depan: laptop owner dengan akun Windows terpisah (G1, §Konsekuensi).
5. **Brianna dirumuskan ulang** sebagai *controlled orchestration of existing coding CLIs*. HYERA tidak membangun coding agent; bridge, isolasi, approval, dan pengumpulan bukti tetap dibangun HYERA.
6. **Gate wajib** di bawah tidak boleh dilewati walau urutan dipercepat.

### Gate wajib

| Prasyarat | Status 13 Des 2026 | Sebelum |
| :--- | :--- | :--- |
| `F3` exposure MCP | Didiagnosis; tool tulis dan PA tidak bisa dieksekusi lewat MCP; sisa: token MCP = kunci admin | Agen eksternal (Hermes, Brianna) mendapat akses n8n production |
| `F-ALANA-58` rujukan reply | D1 live (`v0.3.10`), perlu verifikasi dari App | Interaksi planning lewat percakapan ("geser yang itu") |
| `F-ALANA-11` validasi `action_type` Update Task Status | Open | Astrid menulis task otomatis / konfirmasi batch |
| `F-ALANA-06b` pola recovery 4 tool tulis | Open | Tulis oleh agen / Bella |
| `F-ALANA-56` tool tulis menerima `confirmation_id` dari model | Open | Agen lain memicu tulis |
| `F-ALANA-25` teks dokumen di riwayat eksekusi | Open | Hermes membaca dokumen |
| Approval terikat aksi + sandbox + repo allowlist + isolasi kredensial | Belum ada | Brianna `v1.3.2` |
| Isolasi laptop (akun terpisah, tanpa keystore/kredensial) | Belum ada (arah G1) | Laptop jadi worker |

### Urutan (Stage konseptual di atas roadmap resmi)

| Stage | Pekerjaan | Gate keluar |
| :--- | :--- | :--- |
| 0 ✅ | Rilis `v0.3.9`/`v0.3.10`, `app-v0.2.1`/`app-v0.2.2`, `app-design-v1.3`; diagnosis F3 | Tag dan status sinkron (13 Des 2026) |
| 1 | Core `v0.3.11` (`F-ALANA-11`, `F-ALANA-06b`) → Astrid MVP; Angela Track A paralel setelah baseline + API key; Design Lab (daily plan, briefing, rescheduling, registry di App) | Acceptance Astrid MVP (bawah); laporan go/no-go Angela → ADR-ANGELA-001 |
| 2 | Brianna `v1.3.0` read-only + `v1.3.1` pilot di repo dummy (interaktif); `F-ALANA-56` | ADR-BRIANNA-001 |
| 3 | Approval terikat aksi (subset Bella), sandbox, allowlist, isolasi kredensial | Uji escape/secret/timeout lulus |
| 4–5 | Eksekusi terawasi, durable jobs, orkestrasi multi-proyek adaptif | Setelah Stage 3 terbukti |

### Acceptance Astrid MVP

- 7 hari berturut-turut briefing terkirim; owner menilai "berguna" ≥ 5 dari 7 hari.
- Setiap prioritas punya alasan yang bisa ditelusuri ke data.
- 0 time block bertabrakan dengan agenda; 0 item terblokir disarankan dijadwalkan; saran tidak melebihi batas kapasitas harian dan menyisakan buffer.
- 0 konflik status antara registry dan Google Tasks.
- Status proyek HYERA cocok 100% dengan tag Git dan versi live pada 10 pertanyaan uji.
- Uji multi-proyek dengan proyek sintetis di harness.

## Alternatif yang dipertimbangkan

| Alternatif | Alasan ditolak |
| :--- | :--- |
| Angela/Hermes dulu, Astrid sesudahnya | Manfaat langsung untuk owner paling cepat datang dari Astrid di infrastruktur yang sudah ada; Hermes masih kondisional. |
| Membangun runtime coding sendiri | CLI resmi sudah mencakup pemahaman kode, edit, dan test; yang unik bagi HYERA adalah scope, approval, bukti, dan integrasi personal. |
| Tiga blueprint baru di luar roadmap | Roadmap tetap satu sumber; percepatan dicatat di ADR ini tanpa penomoran ulang. |

## Konsekuensi

- Supervisor menulis brief Core `v0.3.11` lalu rancangan Astrid Fase 0 (`docs/astrid/astrid.md` saat Astrid dimulai).
- **G1 (disetujui owner 13 Des 2026):** worker engineering masa depan = laptop owner dengan **akun Windows terpisah**, tanpa akses keystore rilis Android, kredensial pribadi, dan kredensial push; folder kerja allowlist. Tidak ada yang dipasang sebelum prasyarat `v1.3.2`. Detail di [era-1.md §7.4](era-1.md).
- Owner perlu menyiapkan API key terpisah per keperluan dengan batas biaya bulanan sebelum Angela Track A ([ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md)).
- Urutan bisa diubah lewat ADR baru (reversibilitas tinggi).

---

## Lampiran A — Capability mapping

Tujuh kemampuan inti (`HYERA-COLLAB-010` §10) dipetakan ke milestone yang sudah ada. Ini **alat baca kemajuan**, bukan gate baru.

| Kemampuan | Arti | Sudah ada (13 Des 2026) | Milestone pembawa | Indikator acceptance |
| :--- | :--- | :--- | :--- | :--- |
| **Awareness** | Memahami konteks owner dari sumber yang diizinkan | Task, kalender, keuangan, dokumen Drive, Brain Dump, RAG bersitasi, status sumber `ok/partial/empty_source/error` | Alana ✅, Astrid (registry proyek), Bianca `v1.1`, Belvina `v1.5` | Jawaban menyebut sumber; kosong dibedakan dari gagal baca |
| **Planning** | Menyusun tujuan harian, prioritas, dan blok waktu | Morning Briefing, Check-in (isi disusun kode) | Astrid `v0.4.0`–`v0.4.3` | Prioritas beralasan; 0 tabrakan; kapasitas dihormati |
| **Monitoring** | Memantau progres proyek, task, dan sistem | Weekly Review, check-in | Astrid `v0.4.4`–`v0.4.5`, Aurel `v0.5`, Brianna `v1.3.0` | Status proyek cocok dengan bukti (Git, versi live) |
| **Delegation** | Menyerahkan pekerjaan ke agen dengan scope yang disetujui | — | Bella `v1.2`, Brianna `v1.3.1`–`v1.3.2`, Chloe `v2.3` | Job spec + hash disetujui owner; scope berubah = approval baru |
| **Execution** | Agen mengerjakan pekerjaan dalam batas | Tool tulis personal ber-konfirmasi (R1/R2) | Brianna `v1.3.2`–`v1.3.5`, Catrine `v2.0` | Akses di luar scope, secret, dan push diblokir secara teknis |
| **Verification** | Memeriksa bukti sebelum melapor | Praktik supervisor (laporan agen bukan bukti) | Brianna `v1.3.3`, Charlotte `v2.4`, [kualitas.md](kualitas.md) | Diff, log test, dan artifact tersedia; gagal tidak diklaim sukses |
| **Adaptation** | Menyesuaikan rencana saat kondisi berubah | — | Astrid (replanning ber-konfirmasi), Bernadette `v1.6`, Era 2 | Replanning lewat konfirmasi; alasan perubahan tercatat |

## Lampiran B — Catatan rumusan Brianna

Brianna = *controlled orchestration of existing coding CLIs*. Pilot `v1.3.1` membandingkan Claude Code (jalur utama, langganan Pro owner, mode non-`--bare`) dan Codex CLI (cadangan bersyarat) di repo dummy, interaktif dulu. Penegakan commit/push tidak boleh hanya lewat prompt: worker tidak punya kredensial remote, commit dibatasi aturan tool + hook di workspace worker, dan HYERA memverifikasi tidak ada commit baru sebelum review. Rincian runtime di [ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md) §Konteks 3.
