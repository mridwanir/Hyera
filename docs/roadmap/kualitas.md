# 👑 HYERA Roadmap — Quality Assurance dan Release Management

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 12. Quality assurance dan release management

### 12.1 Acceptance gates (berlaku setiap versi)

| Gate | Pemeriksaan |
| :--- | :--- |
| G0 — Scope & baseline | Goal, version, dependencies, change impact, current export dan fixture tersedia. |
| G1 — Functional | Acceptance criteria micro-goals lulus; source-of-truth konsisten. |
| G2 — Regression | Rutinitas existing, routing, text/voice, task, finance dan fallback tidak mengalami regresi. |
| G3 — Security & failure | Unauthorized, invalid/ambiguous input, prompt injection, timeout, stale data, retry, idempotency, error delivery. |
| G4 — Operational | Backup, rollback, configuration, cost/latency impact, monitoring dan alert. |
| G5 — Documentation & release | Changelog, versioning status, sanitized workflow exports, migration notes, approval pemilik proyek, tag immutable. |

### 12.2 Quality metrics

Berikut usulan indikator, bukan klaim performa aktual. Tetapkan SLO kuantitatif setelah benchmark v0.2.5; jangan memakai angka target lama (misalnya latensi turun 30–50% atau schema token <900) sebagai hasil yang sudah terukur.

| Metric | Definisi / target awal |
| :--- | :--- |
| Critical acceptance pass | 100% skenario kritis yang disepakati pada release. |
| Financial numeric fidelity | 100% kecocokan angka pada fixture deterministik dan cross-check sumber. |
| Unauthorized side effects | 0 pada skenario deny/approval/security wajib. |
| Duplicate action count | 0 pada replay/retry fixture wajib. |
| Task correctness | Task ID dan perubahan status tepat; nol false-completion pada fixture kritis. |
| Data failure integrity | 0 kasus error sumber dilaporkan sebagai nol data/sukses. |
| Schedule reliability | Scheduled dispatch dan missed-run detection; ukur terhadap jadwal, bukan jumlah pesan saja. |
| Tool routing accuracy | Correct tool invocations / skenario yang membutuhkan tool; baseline diukur. |
| Task/job completion | Verified successful outcomes / authorized requested jobs; blocked/failed dicatat terpisah. |
| Latency & cost | p50/p95 per intent, model calls, input/output tokens, estimasi biaya aktual; threshold berdasarkan pengukuran. |
| Notification utility | Acknowledgement, opt-out, repeated unnecessary reminders, feedback pengguna; bukan engagement maximization. |
| Restore reliability | Restore drill sukses; catat RPO (data loss window) dan RTO (time to recovery) aktual. |
| Knowledge provenance | Klaim dengan source evidence yang benar, freshness, permission dan coverage; baseline diukur saat Alana. |

### 12.3 Regression matrix v0.2.5

11 skenario v0.2.4 yang sudah lulus tetap menjadi regression set. Tambahkan matriks berikut agar audit minimal 30 skenario dapat direproduksi. Matriks berikut adalah spesifikasi historis regression Alya, bukan daftar kasus individual yang telah diaudit ulang. Laporan `alya.md` mengonfirmasi gate agregat selesai 30 November (lihat §3.9); pertahankan sebagai regression berikutnya.

| Kelompok | Skenario tambahan |
| :--- | :--- |
| Intake & routing | User tidak diizinkan; voice tanpa file; transkripsi gagal; foto/stiker/lokasi unsupported; pesan multi-intent; session/thread berbeda. |
| Memory & check-in | Reply ke Check-in/Weekly Review lama; window 12 terlewati; session key literal `=` match/mismatch; beberapa task bernama sama; beda chat/thread; weekend; pergantian tanggal WIB. |
| Task actions | Complete eksplisit; belum selesai; reschedule; reopen; task tidak ditemukan; retry update. |
| Cashflow | Alias akun; akun tidak disebut; dua transaksi identik yang sah; duplicate event replay; nominal/tanggal invalid; source unavailable. |
| WoW / review | Dua mode tool; manual vs Sunday 22:00; week/year boundary; dua label baseline nol (teks); empty week vs source error; invalid date/nominal/type; parity total; Tasks limit/pagination; scheduled retry. Net cashflow sign flip hanya untuk kontrak future yang menambahkan metrik itu. |
| Delivery & operations | Telegram parse failure; pesan panjang; provider timeout; alert redaction; backup restore dengan key `=` persis dan lookup lintas reactive/Check-in/Weekly Review; workflow active-state rollback. |
| Policy | External action tanpa konfirmasi; prompt injection pada input/tool output; approval yang tidak sesuai target. |

Gunakan pinned/mock data pada instance nonproduction bila memungkinkan. Jangan menggunakan transaksi aktual sebagai fixture Git; buat data sintetis dan expected output. Unpin data sebelum production smoke test. Uji destructive action hanya pada data uji.

**Athena evaluation gate (future, terpisah dari Alya):** gunakan fixture sintetis dan prompt identik pada n8n-only dan hybrid; bandingkan keberhasilan tugas, ketepatan tool/sumber/angka, p50/p95 latency, token dan biaya per completed task, RAM/CPU, failure recovery, maintenance effort. Wajib uji credential invalid, scope escalation, tool injection, recursion, timeout, cancellation, duplicate callback/cron, session mismatch, memory/skill write tanpa izin, Hermes down dan rollback. Tetapkan threshold performa dari baseline terukur; semua policy-critical tests harus lulus. Jangan menganggap kemampuan upstream otomatis memenuhi gate HYERA.

### 12.4 Severity & release decision

| Severity | Makna | Keputusan |
| :--- | :--- | :--- |
| P0 | Security bypass, data loss, financial corruption, unauthorized write, salah arah action serius | Block release. |
| P1 | Core workflow tidak berjalan, perhitungan salah, task salah status, recovery gagal | Block release. |
| P2 | Fungsi sekunder terganggu atau ada workaround aman | Boleh diterima dengan catatan dan target perbaikan. |
| P3 | Cosmetic atau improvement tanpa dampak inti | Backlog. |

Prioritas micro-goal (P0/P1) di bagian Alya adalah tingkat kepentingan pengerjaan; severity bug pada tabel ini merupakan klasifikasi dampak temuan QA. Keduanya tidak otomatis identik. Tidak ada rilis jika blocker severity P0/P1 terbuka.

### 12.5 Release workflow (n8n-first)

1. Freeze scope dan export workflow sebelum perubahan; catat versi n8n, model, credential scopes tanpa secret, dan status active.
2. Buat development/staging copy atau backup yang dapat dipulihkan. Gunakan UI editor untuk konfigurasi node dan Code node untuk logic deterministik.
3. Implementasikan micro-goals dalam increment kecil; unit test logic dan contract, integration test antar-workflow.
4. Jalankan regression, security/failure test, dan benchmark; simpan bukti hasil, bukan sekadar checklist kosong.
5. Review perubahan konfigurasi, schema migration, credential, dan dampak jadwal; pastikan tidak ada duplicate trigger ketika cutover.
6. Export JSON final secara terkontrol dan sanitasi data/pinData, credential references yang sensitif, execution data, secrets. Jangan menganggap seluruh export otomatis aman.
7. Perbarui `CHANGELOG.md`, `docs/versioning.md`, blueprint codename dan README sesuai peran masing-masing.
8. Commit, tag immutable `vX.Y.Z` setelah persetujuan, catat migration/rollback notes dan artifacts yang benar-benar teruji.
9. Aktifkan production version, smoke test, pantau error dan biaya. Rollback ke snapshot kompatibel jika terjadi blocker; jangan menghapus data baru tanpa rekonsiliasi.
