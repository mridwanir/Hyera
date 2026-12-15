# Prompt Eksekusi — HYERA Core `v0.3.12` Alana: Pintu Berkas dan Voice Note dari App (untuk agen workflow)

> Status brief: DIJALANKAN (dirilis sebagai `v0.3.12`, 15 Desember 2026)

> Dokumen ini adalah **brief** yang dibaca agen workflow. Brief ini sudah memuat persetujuan owner untuk semua langkah di bagian **Wewenang**. Hal di luar itu tetap harus ditanyakan.

> **Status per 13 Desember 2026:** Core `v0.3.11` sudah di-tag (`243f612`). Rancangan [gateway-v0.3-design.md](../app/gateway-v0.3-design.md) disetujui owner (GW21–GW28); spike Fase 1 selesai (§9.1). Agen gateway mengerjakan `gateway-v0.3.0` **paralel** ([brief](../app/agent-prompt-gateway-v0.3.0.md)); endpoint internal gateway **belum ada di server** sampai deploy. Kontrak gateway ↔ n8n ada di brief gateway §3 dan **tidak boleh diubah sepihak**.

## Cara menjalankan

Sesi Claude Code baru dengan worktree sendiri dari `main` terbaru.

| Pesan | Ketik |
| :--- | :--- |
| 1 (mode plan) | `Baca docs/alana/agent-prompt-v0.3.12.md beserta sumber kebenarannya, jalankan Fase 0 (hanya baca), lalu STOP dan laporkan. Jangan mengubah workflow atau file apa pun selain dokumen rancangan.` |
| 2 (inti) | `Lanjutkan v0.3.12 sesuai brief mulai Fase 1. Berhenti di titik STOP dan Kondisi Berhenti.` |

**Fase 0 adalah titik STOP wajib** (pelajaran `F-APP-25`).

---

## 1. Sasaran

Berkas dan voice note dari App diproses **persis seperti di Telegram**, dengan memakai ulang sub-workflow yang ada. Jalur Telegram **tidak berubah perilakunya**.

| Jenis dari App | Diproses oleh |
| :--- | :--- |
| PDF | `Hyera Tool - Extract PDF Document` (`hv0Rj3jkD9HbeDPH`) |
| Gambar (1–5) | `Hyera Tool - Extract Image Document` (`HvJz44IIMJaIPIcI`) |
| Spreadsheet | `Hyera Tool - Extract Spreadsheet Document` (`z87jultbuVLNJhn0`) |
| Audio | Transkripsi seperti jalur voice PA, lalu diperlakukan sebagai teks |

## 2. Pendekatan (keputusan supervisor, dari spike §9.1)

1. **`Hyera App Intake`:** validasi field `attachments` (bentuk, jumlah, `kind`, aturan 1 dokumen / 1–5 gambar / 1 audio) dan teruskan ke PA. Pesan teks tanpa lampiran tidak berubah.
2. **PA: cabang App sendiri sesudah `Normalize App Turn`.** Jangan menyambung App ke 12 node yang membaca trigger Telegram langsung. Audio → unduh internal → node transkripsi → teks masuk ke jalur App. Dokumen/gambar → panggil sub-workflow ekstraksi dengan `file_id = app:<upload_id>`, `file_unique_id = sha256`, `file_name`, `mime_type`, `file_size`, `caption = text`, field chat/sesi dari `Normalize App Turn` → hasil digabung ke jalur App. Gate album Telegram tidak dipakai.
3. **Sub-workflow ekstraksi:** langkah unduh bercabang. `file_id` berawalan `app:` → HTTP Request GET endpoint internal gateway (kredensial Header Auth `Hyera Gateway Internal`, `responseFormat: file`); selain itu → node Telegram seperti sekarang. Node sesudahnya tidak berubah (spike: bentuk biner sama). Setelah selesai (berhasil atau gagal pasti) → DELETE internal. Arsip Drive berkas App ke `Hyera/app` (GW25), Telegram tetap `Hyera/telegram`.
4. **`Drive Save File`:** daftar folder yang boleh dirapikan "simpan file …" ditambah `Hyera/app`.
5. **Guard dokumen 10 menit** dan `has_untrusted_doc` berlaku sama untuk berkas App.
6. **Batas waktu (Revisi 2 R6 gateway):** job berlampiran dibatasi gateway 420 detik. Unduh **semua** lampiran di awal (sebelum OCR/ekstraksi yang lama), lalu proses; ukur durasi terlama (5 foto, PDF scan) di uji dan laporkan. Transkrip voice note ditulis ke `hyera_message_attachments.transcript` dalam penulisan hasil yang sama dengan jawaban (akun Postgres n8n yang ada).
7. **Riwayat eksekusi:** workflow yang memanggil endpoint internal tidak menyimpan header token (kredensial n8n, bukan header manual) dan mengikuti mitigasi `F-ALANA-59` bila perlu.

## 3. Sumber kebenaran

1. [gateway-v0.3-design.md](../app/gateway-v0.3-design.md) §2–§4, §6–§8, **§9.1**; [brief gateway §3](../app/agent-prompt-gateway-v0.3.0.md) (kontrak n8n).
2. Workflow live: PA `IPG2nNtxD2szLLGq` (`bb419083`), App Intake `FZmxcPVmtcZuzWYk`, tiga sub-workflow ekstraksi, `Drive Save File`. Export `workflows/*.json` hanya pembanding.
3. Rancangan Core [v0.3.0](v0.3.0-implementation-fase2-6.md), [v0.3.2](v0.3.2-design.md), [v0.3.3](v0.3.3-design.md), [v0.3.4](v0.3.4-design.md), [v0.3.6](v0.3.6-design.md) (pintu App).
4. [aturan-pengembangan.md](../aturan-pengembangan.md) §5–§8.

## 4. Wewenang (sudah disetujui owner)

- Membuat `docs/alana/v0.3.12-design.md`; commit lokal di branch sendiri; unit test JS baru di `tests/alana/` bila ada logika (mis. validasi `attachments`).
- Draft dan publish: App Intake, PA, tiga sub-workflow ekstraksi, `Drive Save File` — **satu per satu**, catat versi live sebelum mengubah sebagai rollback.
- **Membuat workflow `TEMP`** untuk uji, termasuk **mock endpoint internal** (webhook yang melayani biner sintetis) selama gateway belum di-deploy; arsipkan sesudahnya.
- **Membuat kredensial n8n** Header Auth `Hyera Gateway Internal` dengan nilai **placeholder** untuk uji mock; nilai sebenarnya diisi owner saat deploy.
- Harness yang memanggil model memakai kredensial `OpenAI - uji agen`; satu kasus per jalan; perkiraan panggilan model dilaporkan di Fase 0; berhenti saat "Max iterations".
- **Tidak termasuk (wajib tanya):** migrasi DB Core; perubahan kontrak gateway; gateway, compose, server; workflow lain (pesan proaktif, tool tulis); push, merge, tag.

## 5. Aturan keras

- **Jalur Telegram tidak berubah.** Regresi wajib: dokumen PDF, foto, album, spreadsheet, voice note, teks biasa dari Telegram.
- **Pesan teks App tidak berubah** (tanpa `attachments`).
- **Publish bertahap dengan fitur tetap mati di gateway** (`GATEWAY_UPLOADS_ENABLED=0`): cabang App boleh live sebelum gateway di-deploy karena tidak ada lampiran yang bisa datang. Urutan publish dan alasannya ditulis di Fase 0.
- Isi berkas = data tidak tepercaya. Tidak ada id mentah (Drive, chat ID) di dokumen atau fixture. Data uji sintetis.

## 6. Fase

### Fase 0 — Diagnosis read-only (**STOP**)
Peta titik sisip di PA (node, koneksi, field yang dibutuhkan tiap sub-workflow), bentuk keluaran ekstraksi dan cara menggabungkannya ke jalur App, cara transkripsi audio App (pakai ulang node atau sub-workflow kecil), cabang unduh di tiga sub-workflow, perubahan App Intake dan `Drive Save File`, rencana mock endpoint, daftar kasus uji, perkiraan panggilan model, urutan publish, rencana rollback. Lalu **STOP**.

### Fase 1 — Implementasi dan uji pra-publish (dengan mock)
Per workflow: draft → uji `TEMP` → publish → catat versi.

### Fase 2 — Verifikasi supervisor
Versi live, 0 error baru, regresi Telegram lulus, `TEMP` diarsipkan.

### Fase 3 — Uji gabungan setelah deploy gateway (**STOP**)
Daftar uji owner dari App (PDF, 1 dan 5 foto, spreadsheet, voice note m4a rekaman HP, jenis ditolak) dan Telegram (regresi). Dijalankan setelah owner deploy `gateway-v0.3.0`.

### Fase 4 — Penutupan
`v0.3.12-design.md` §bukti, kandidat temuan (berikutnya `F-ALANA-68`), commit. Tanpa push/merge/tag.

## 7. Kondisi berhenti

- Jalur Telegram berubah perilakunya atau regresi gagal.
- Kontrak gateway §3 tidak cukup → laporkan kebutuhan, jangan mengubah sepihak.
- Butuh migrasi Core atau workflow di luar Wewenang.
- Panggilan model melewati perkiraan Fase 0 lebih dari 50%.
- Versi live berbeda dari yang dicatat sebelum perubahan.

## 8. Gaya laporan

Bahasa Indonesia ringkas: apa yang dikerjakan, bukti (ID eksekusi, versi live/rollback per workflow, hasil per kasus, jumlah panggilan model), temuan `F-ALANA-68`+, dan satu pertanyaan bila butuh keputusan.
