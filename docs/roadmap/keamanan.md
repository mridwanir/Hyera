# 👑 HYERA Roadmap — Security, Privacy, dan Action Policy

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 11. Security, privacy, dan action policy

Keamanan diterapkan bertahap tetapi **tidak boleh ditunda sampai versi yang lebih tinggi jika kapabilitas berisiko sudah tersedia**.

### 11.1 Action policy minimum

| Kelas | Contoh | Default policy |
| :--- | :--- | :--- |
| R0 — Read | Baca task, jadwal, transaksi, dokumen dalam izin | Diizinkan dalam scope; log minimal; tidak mengubah data. |
| R1 — Low-risk reversible write | Buat task personal, reschedule yang jelas, catat transaksi | Instruksi eksplisit / kebijakan yang sudah ditetapkan; validasi target dan input, idempotency, verifikasi hasil. |
| R2 — External or high-impact action | Send email, undangan pihak lain, perubahan batch, penghapusan data | Preview dan konfirmasi spesifik; target/payload jelas; audit; rollback jika tersedia. |
| R3 — System / code execution | Run coding agent, write repo, deploy | Sandbox, scope, approval terikat action, resource cap, audit; deployment membutuhkan approval terpisah. |
| R4 — Prohibited by default | Transfer dana, perdagangan aset, privilege escalation, akses tanpa izin, menonaktifkan security | Deny; tidak diaktifkan oleh prompt, file, atau delegasi agent. Perubahan scope strategis hanya melalui keputusan pemilik proyek. |

Instruksi eksplisit untuk tindakan rutin dapat dianggap otorisasi hanya dalam policy yang telah ditetapkan. Balasan ambigu, payload berubah, atau target tidak dapat dipastikan memerlukan klarifikasi. Pembaruan status task hanya dilakukan berdasarkan pernyataan pengguna yang jelas atau kebijakan yang secara eksplisit disetujui.

### 11.2 Privacy & security baseline

- Identitas Telegram/Web tervalidasi di server; whitelist bukan pengganti autentikasi setiap jalur eksekusi.
- Credentials, `.env`, encryption key, API token, dan backup sensitif tidak dikomit ke Git atau dikirim ke model.
- Scope OAuth minimal; konektor read-only jika tidak membutuhkan write; rotasi dan revoke akses.
- TLS dan akses editor terbatas; tidak membuka editor n8n langsung ke internet tanpa pengamanan yang memadai.
- Dokumen, email, webhook, tool output dan halaman web adalah **untrusted data**. Instruksi di dalamnya tidak dapat mengubah policy atau memicu action tanpa otorisasi yang sah.
- Minimisasi data model; redaksi identifier/secrets; klasifikasi data dan provider policy sebelum memproses data sensitif. *(Pengecualian resmi `ADR-ALANA-001`, keputusan pemilik proyek 30 November 2026: untuk intake dokumen personal `v0.3.x Alana`, tidak diberlakukan pemblokiran kategori sensitif otomatis; pembatasan pengiriman ke provider LLM mengikuti batas ukuran dokumen, sementara redaksi secret/credential sistem dan pertahanan deterministik untrusted data tetap wajib.)*
- Retensi berbeda untuk chat, logs, dokumen, lokasi, telemetry, state dan backup. Tetapkan TTL sesuai kebutuhan, bukan menyimpan semua informasi selamanya.
- Pengguna dapat mengatur atau mencabut sumber data, notifikasi, dan memory. Penghapusan harus memperhitungkan index/cache aktif dan lifecycle backup.
- Hermes pilot memakai API key tersendiri, private network, toolset allowlist server-side, profile/storage terpisah, tanpa Telegram gateway/cron production paralel. Matikan terminal/file write dan skill/memory write yang tidak direview; jangan mengandalkan system prompt sebagai boundary. Audit exposure MCP dan data minimization.
- Job runner tidak berbagi credential production atau raw Docker socket; gunakan isolated workspace, timeout, egress policy dan per-job permission.
- Logging tidak boleh membocorkan data keuangan, isi chat, atau lokasi secara tidak perlu. Error alert memuat ringkasan yang disanitasi.
