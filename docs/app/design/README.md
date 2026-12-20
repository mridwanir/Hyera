# HYERA App Design — Aurora Hybrid `app-design-v2.0` (dasar: Pure Sanctuary v1.0)

**Baseline:** *Pure Sanctuary*, diterima owner 5 Desember 2026; diimplementasikan di App sampai `app-v0.2.2`. **Terbaru:** `app-design-v2.0` *Aurora Hybrid* (Slice A–C diterima 15 Des 2026), **dirilis 15 Des 2026** (tag `app-design-v2.0` → `7793327`); implementasi awal di `app-v0.3.0`. Status rilis desain ada di [docs/status.md](../../status.md). Versi desain independen dari Core, Gateway dan App.

## Mulai di sini
1. [Blueprint](visual-design-blueprint.md) — keputusan dan batasan master.
2. [Tokens](design-tokens.json), [Color & typography](color-typography.md), [Persona](persona-guidelines.md), [Asset manifest](asset-manifest.json).
3. [Components](component-specifications.md), [Screens](screen-specifications.md), [Navigation](navigation-specifications.md), [Motion](motion-guidelines.md).
4. [QA](visual-qa-checklist.md), [Backlog](design-backlog.md). Catatan: [localization-copy.json](localization-copy.json) hanya salinan awal (*seed*). Teks Finance `app-v0.4.0` yang berlaku ada di [finance-portfolio-extension](finance-portfolio-extension.md) §8 dan §13 U4 (diimplementasikan di `finance_copy.dart`). Brief agen ada di `docs/app/agent-prompt-app-design-*.md` dan `agent-prompt-app-v*.md`.
5. [Prototype](references/prototype.html), [Prototype App v0.2](references/prototype-v0.2.html) (desain 1.1, disetujui owner 8 Des 2026), [reference index](references/README.md), [changelog](CHANGELOG.md).
6. Aurora: [spesifikasi masukan](aurora-design-spec.md), [Prototipe v2.0](references/prototype-v2.0.html), [progres](../app-design-v2.0-progress.md).
7. Visual Resource Kit (master resource, kandidat): [resource-kit/README.md](resource-kit/README.md).

## Install ke repository
Ekstrak ZIP dari root repo sehingga `docs/app/design/` terbentuk. Jangan overwrite file yang sudah ada tanpa review diff. Folder references adalah referensi desain, bukan runtime assets; ikuti manifest untuk copy aset ke `apps/hyera_app/assets/`. Jangan mengubah tag rilis atau menambahkan dependency tanpa approval. Jalankan preflight brief sebelum membuat perubahan. Paket ini tidak mengandung secret, APK, source backend, atau font binaries.

## Hierarki sumber kebenaran
Keamanan, kontrak API, ADR dan roadmap yang telah disetujui mengungguli mockup. Untuk visual: keputusan owner > blueprint dan tokens versi ini > spesifikasi komponen/screen > prototype > mockup eksplorasi. Bila konflik, catat dan minta keputusan hanya untuk perubahan scope/risiko yang material. Prototype adalah demo, bukan kontrak API. Gunakan source terbaru repository saat implementasi.
