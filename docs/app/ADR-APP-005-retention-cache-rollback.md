# ADR-APP-005 — Retensi Data, Kebijakan Cache Client, Backup & Rollback

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Accepted`** — disahkan owner 8 Desember 2026 (tinjauan supervisor S5, `app-v0.1.5`) |
| **Tanggal** | 1 Desember 2026 |
| **Acuan** | [versioning.md §11.2](../roadmap/keamanan.md#112-privacy--security-baseline), [§15.2](../roadmap/app-track.md#152-minimal-stack-progressive-adoption), [§15.8](../roadmap/app-track.md#158-qa-infrastructure-release-dan-rollback) |

---

## Konteks
Penambahan gateway App akan menambah state baru di PostgreSQL (`hyera_users`, `hyera_channel_accounts`, `hyera_devices`, `hyera_conversations`, `hyera_messages`, `hyera_jobs`, `hyera_notification_outbox`) di samping tabel `v0.2.5` dan `v0.3.0`. Data finansial, tugas, dan isi chat bersifat pribadi dan tunduk pada prinsip minimalisme retensi serta kemampuan pemulihan.

## Keputusan yang Diusulkan
1. **Tanpa Database Lokal / Cache Persisten di Client pada `App v0.1–v0.2`:**
   * State percakapan di client bersifat *in-memory* + paginasi server (`cursor`).
   * `Drift`/SQLite lokal tidak dipasang di `App v0.1–v0.2`; hanya dipertimbangkan pada `App v0.5+` jika kebutuhan offline terukur dan dilengkapi klasifikasi cache + mekanisme purge saat logout.
2. **Redaksi Log & Keamanan Client:**
   * Access/refresh token (*catatan 20 Des 2026: refresh token tidak dipakai; satu token opaque per perangkat, ADR-APP-002 GW3 dan [api-v1.md](api-v1.md)*) hanya disimpan di `Flutter Secure Storage`, dilarang dicatat pada log aplikasi, crash report, maupun error payload HTTP.
   * Error response API ke client hanya memuat `{ code, safe_message, correlation_id, retryable }` tanpa stacktrace node n8n atau raw SQL.
3. **Retensi & Siklus Backup Server:**
   * `hyera_jobs` dan `hyera_notification_outbox` memiliki kebijakan TTL/pembersihan terjadwal agar pertumbuhan tabel tetap terkendali.
   * Seluruh tabel App masuk ke cakupan `pg_dump` terenkripsi pada [backup_db.sh](../../backup_db.sh); saat restore drill, job berstatus `running`/`queued` lama **tidak boleh** di-replay otomatis tanpa verifikasi agar tidak menimbulkan duplicate write (`APP-Q13`).
4. **Rollback Bertahap Tanpa Mematikan Telegram:**
   * Gateway App memiliki feature flag / service switch terpisah: menonaktifkan gateway App langsung mengembalikan operasi 100% ke jalur Telegram existing tanpa mengubah ledger, Tasks, maupun `hyera_chat_histories`.
   * Migrasi skema DB untuk App wajib bersifat *additive* dan memiliki skrip rollback terpisah.

## Pengesahan (8 Desember 2026)
Disahkan owner atas tinjauan supervisor (S5).
- **Berlaku:** tanpa database lokal di client; token hanya di Secure Storage; error teredaksi; rollback chat App lewat `GATEWAY_CHAT_ENABLED=0` tanpa menyentuh Telegram; migrasi gateway additive + rollback.
- **Retensi (disetujui owner):** gateway menghapus otomatis `hyera_jobs` > 30 hari, `hyera_messages` (riwayat tampilan App) > 90 hari, dan audit gateway > 90 hari (`services/gateway/gateway/db.py` `purge`). Memori percakapan Hyera tetap mengikuti arsip Core (`v0.3.5`), bukan retensi ini.
- **Ditunda:** `hyera_notification_outbox` (belum ada notifikasi push) → App v0.2+.
- **Tindak lanjut sebelum App v0.2:** restore drill backup yang mencakup tabel gateway dan memastikan job `queued`/`running` hasil restore tidak di-replay otomatis (`APP-Q13`).
