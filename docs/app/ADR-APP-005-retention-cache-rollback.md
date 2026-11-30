# ADR-APP-005 — Retensi Data, Kebijakan Cache Client, Backup & Rollback

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Proposed`** *(menunggu finalisasi daftar tabel gateway & kebijakan retensi bersama owner sebelum `app-v0.1.5`)* |
| **Tanggal** | 1 Desember 2026 |
| **Acuan** | [versioning.md §11.2](../versioning.md#112-privacy--security-baseline), [§15.2](../versioning.md#152-minimal-stack-progressive-adoption), [§15.8](../versioning.md#158-qa-infrastructure-release-dan-rollback) |

---

## Konteks
Penambahan gateway App akan menambah state baru di PostgreSQL (`hyera_users`, `hyera_channel_accounts`, `hyera_devices`, `hyera_conversations`, `hyera_messages`, `hyera_jobs`, `hyera_notification_outbox`) di samping tabel `v0.2.5` dan `v0.3.0`. Data finansial, tugas, dan isi chat bersifat pribadi dan tunduk pada prinsip minimalisme retensi serta kemampuan pemulihan.

## Keputusan yang Diusulkan
1. **Tanpa Database Lokal / Cache Persisten di Client pada `App v0.1–v0.2`:**
   * State percakapan di client bersifat *in-memory* + paginasi server (`cursor`).
   * `Drift`/SQLite lokal tidak dipasang di `App v0.1–v0.2`; hanya dipertimbangkan pada `App v0.5+` jika kebutuhan offline terukur dan dilengkapi klasifikasi cache + mekanisme purge saat logout.
2. **Redaksi Log & Keamanan Client:**
   * Access/refresh token hanya disimpan di `Flutter Secure Storage`, dilarang dicatat pada log aplikasi, crash report, maupun error payload HTTP.
   * Error response API ke client hanya memuat `{ code, safe_message, correlation_id, retryable }` tanpa stacktrace node n8n atau raw SQL.
3. **Retensi & Siklus Backup Server:**
   * `hyera_jobs` dan `hyera_notification_outbox` memiliki kebijakan TTL/pembersihan terjadwal agar pertumbuhan tabel tetap terkendali.
   * Seluruh tabel App masuk ke cakupan `pg_dump` terenkripsi pada [backup_db.sh](../../backup_db.sh); saat restore drill, job berstatus `running`/`queued` lama **tidak boleh** di-replay otomatis tanpa verifikasi agar tidak menimbulkan duplicate write (`APP-Q13`).
4. **Rollback Bertahap Tanpa Mematikan Telegram:**
   * Gateway App memiliki feature flag / service switch terpisah: menonaktifkan gateway App langsung mengembalikan operasi 100% ke jalur Telegram existing tanpa mengubah ledger, Tasks, maupun `hyera_chat_histories`.
   * Migrasi skema DB untuk App wajib bersifat *additive* dan memiliki skrip rollback terpisah.
