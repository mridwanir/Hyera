# 🗂️ HYERA — Indeks Dokumentasi

| Atribut | Keterangan |
| :--- | :--- |
| Status | BERJALAN (dokumen hidup) |
| Diperbarui | 20 Desember 2026 |
| Pemilik | Documentation Steward (DOC); keputusan isi tetap pada pemilik area di tabel |

Peta satu halaman untuk semua dokumen di `docs/`. Status rilis per versi **tidak** ditulis di sini; lihat [status.md](status.md) (sumber status tunggal) dan [CHANGELOG.md](../CHANGELOG.md).

## 1. Mulai di sini

| Dokumen | Isi |
| :--- | :--- |
| [status.md](status.md) | Status rilis per komponen, tag → commit, matrix kompatibilitas (kanonis) |
| [aturan-pengembangan.md](aturan-pengembangan.md) | Aturan wajib, alur Git, kepemilikan berkas, konvensi header, checklist rilis |
| [findings.md](findings.md) | Indeks temuan lintas komponen dan nomor ID berikutnya |
| [versioning.md](versioning.md) | Master roadmap dan namespace versi |
| [../CHANGELOG.md](../CHANGELOG.md) | Riwayat rilis |

## 2. Per area

Kolom **Pemilik** mengikuti pembagian bawaan [aturan-pengembangan.md §9.2](aturan-pengembangan.md#92-kepemilikan-file); brief boleh mengubahnya.

| Area | Dokumen induk | Versi aktif / terbaru | Pemilik |
| :--- | :--- | :--- | :--- |
| Core — Alya (`v0.2.x`, historis) | [alya/alya.md](alya/alya.md) | [alya/v0.2.5-regression-025-10.md](alya/v0.2.5-regression-025-10.md) (gate `v0.2.5`) | SUP |
| Core — Alana (`v0.3.x`) | [alana/alana.md](alana/alana.md) | [alana/v0.3.13-design.md](alana/v0.3.13-design.md), [v0.3.13-cluster-ops.md](alana/v0.3.13-cluster-ops.md); rancangan per rilis `alana/v0.3.x-design.md` | SUP |
| Core — Astrid (`v0.4.x`) | [astrid/astrid.md](astrid/astrid.md) | [astrid/v0.4.0-design.md](astrid/v0.4.0-design.md), [rencana-tahap-E-fase0.md](astrid/rencana-tahap-E-fase0.md), [hotfix-76-78.md](astrid/hotfix-76-78.md); draf berikutnya: [weekly-planning-design.md](astrid/weekly-planning-design.md) | SUP |
| Gateway (`gateway-v0.x`) | [../services/gateway/README.md](../services/gateway/README.md); **kontrak berlaku: [app/api-v1.md](app/api-v1.md)** | [app/gateway-v0.4-design.md](app/gateway-v0.4-design.md), [progres](app/gateway-v0.4-progress.md), [runbook deploy](app/gateway-v0.4-deploy.md); [rotasi token](app/gateway-token-rotation.md), [runbook server chat](app/chat-app-server-runbook.md); rancangan per rilis `app/gateway-v0.x-design.md` | SUP |
| App (`app-v0.x`) | [app/README.md](app/README.md) | [app/app-v0.4-progress.md](app/app-v0.4-progress.md); `ADR-APP-001`–`005` ([001](app/ADR-APP-001-flutter-foundation.md)); draf berikutnya: [notification-design.md](app/notification-design.md) | Agen App (dokumen yang disebut brief); selainnya SUP |
| Desain App (`app-design-v*`) | [app/design/README.md](app/design/README.md) | [app/app-design-v2.0-progress.md](app/app-design-v2.0-progress.md), [design/finance-portfolio-extension.md](app/design/finance-portfolio-extension.md), [finance-visualization-extension.md](app/design/finance-visualization-extension.md), [design/CHANGELOG.md](app/design/CHANGELOG.md); draf: [home-finance-card.md](app/design/home-finance-card.md) | SUP (isi dari paket ChatGPT App Design lewat owner) |
| Go-live Core untuk App | [app/golive/app-read-golive.md](app/golive/app-read-golive.md) | — | SUP |
| Roadmap / ADR | [versioning.md](versioning.md) | [roadmap/](roadmap/): [ADR-ROADMAP-001](roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md), [002](roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md), [003](roadmap/ADR-ROADMAP-003-perencanaan-mingguan-lintas-proyek.md), [004](roadmap/ADR-ROADMAP-004-codename-masa-depan.md) (codename), [ADR-LLM-001](roadmap/ADR-LLM-001-konteks-pemakaian-model.md); [era-0](roadmap/era-0.md), [app-track](roadmap/app-track.md) | SUP |
| Proses | [aturan-pengembangan.md](aturan-pengembangan.md) | [proses/panduan-pilot-supervisor.md](proses/panduan-pilot-supervisor.md) (CNO/ACP v1), [proses/audit-dokumen-2026-12-20.md](proses/audit-dokumen-2026-12-20.md) | SUP; DOC untuk dokumen tata kelola |
| Auth | `docs/auth/` — **lokal, di-gitignore**, tidak ada di repo dan tidak ditautkan sebagai bukti | Prosedur yang boleh di repo: [app/gateway-token-rotation.md](app/gateway-token-rotation.md) | Owner |

## 3. Brief agen

Brief (`agent-prompt-*.md`) ada di folder area masing-masing (`alana/`, `astrid/`, `app/`) dan satu di akar `docs/`. Statusnya ditulis di baris *Status brief* di bawah judul ([aturan-pengembangan.md §9.3](aturan-pengembangan.md#93-siklus-brief-agent-prompt-md)). Brief yang sudah dijalankan tetap di tempat sebagai catatan historis.

## 4. Arsip

Dokumen lama **tidak dipindah**. Statusnya diubah menjadi `HISTORIS (digantikan oleh …)` di header, supaya tautan dari CHANGELOG dan status.md tetap utuh. Contoh: [app/api-v1-contract-draft.md](app/api-v1-contract-draft.md).
