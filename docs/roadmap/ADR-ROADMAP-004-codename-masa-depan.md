# ADR-ROADMAP-004 — Penggantian Empat Codename Masa Depan

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DISETUJUI` · **Accepted** (keputusan owner 20 Desember 2026) |
| Sumber | Keputusan owner 20 Des 2026, diteruskan supervisor (`CNO-018-SUP-08`, Task DOC-STEW-06) |
| Terkait | [versioning.md §2.1](../versioning.md#21-aturan-penamaan) (aturan penamaan) dan tabel keluarga codename |

## Konteks

Codename HYERA mengikuti namespace abjad per era (A, B, C, D) ([versioning.md §2.1](../versioning.md#21-aturan-penamaan)). Owner ingin codename masa depan memakai nama global yang familiar di Indonesia. Empat codename yang diganti belum pernah dipakai untuk rilis atau tag. §2.1 membolehkan milestone masa depan disusun ulang lewat ADR sebelum dirilis, dan melarang rilis yang sudah terbit dinomori ulang. Karena itu tidak ada tag, nomor versi, atau rilis yang berubah.

## Keputusan

**Prinsip pemilihan:** nama global yang familiar di Indonesia, huruf awal tetap sesuai namespace era, dan tidak sama dengan codename lain.

| Versi | Codename lama | Codename baru | Keluarga (tidak berubah) |
| :--- | :--- | :--- | :--- |
| `v0.7` | Athena | **Angela** | Hybrid agent runtime integration (n8n + Hermes, *conditional*) |
| `v1.6` | Bridget | **Bernadette** | Predictive intelligence & early warning |
| `v1.7` | Brielle | **Beverly** | Smart Home & IoT Intelligence (*conditional*) |
| `v3.2` | Daphne | **Diandra** | Personal strategic decision intelligence |

**Tetap:** Agnes, Alya, Alana, Astrid, Aurel, Amara, Beatrice, Bianca, Bella, Brianna, Brenda, Belvina, Blair, Catrine, Celine, Clara, Chloe, Charlotte, Cassandra, Danielle, Diana. Jumlah codename tetap 25.

## Konsekuensi

- **Hanya dokumen.** Nama diganti di `README.md` dan `docs/**`. Kode (`apps/`, `services/`), `workflows/`, dan skrip tidak memuat nama-nama ini, jadi tidak diubah.
- **Catatan sejarah tidak ditulis ulang.** Entri `CHANGELOG.md` dan baris rekonsiliasi revisi 30 Nov 2026 di `versioning.md` tetap menyebut nama lama, dengan keterangan "(kini …, ADR-ROADMAP-004)".
- **Arsip dan bahan luar tidak diubah:** arsip lokal `backups/` dan paket ChatGPT lama. Supervisor mengabari Creative Consultant.
- **Pengenal turunan:** ADR rencana `ADR-ATHENA-001` menjadi `ADR-ANGELA-001` (berkasnya belum ada). Kode benchmark `ATH-B01`…`B05` tetap, karena itu pengenal benchmark, bukan codename.
- **Label di luar repo:** label API key yang sudah dibuat owner ("PoC Athena", [ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md)) tidak wajib diganti. Dokumen menyebutnya PoC Angela.
