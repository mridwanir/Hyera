# 🔎 HYERA — Daftar Temuan Lintas Komponen

> Satu tempat untuk melihat semua temuan (`F…`) Core, Gateway, dan App beserta statusnya.
> Rincian, kronologi, dan bukti tetap di dokumen asal yang ditautkan; tabel ini hanya indeks.

| Atribut | Keterangan |
| :--- | :--- |
| Dibuat | 8 Desember 2026, disusun dari dokumen di `main` per `4f8e2e7` |
| Diperbarui | 20 Desember 2026 (audit dokumen DOC-STEW-01: cakupan, status Astrid, ringkasan) |
| Cakupan | Alya `F1`–`F18`, `F-ALANA-01`–`108` (+ `06b`; `75` dicadangkan, belum terpakai), `F-GW-01`–`09`, `F-APP-01`–`30` (tanpa `28`) |
| Pemelihara | Siapa pun yang membuat atau menutup temuan memperbarui baris di sini pada commit yang sama dengan dokumen asalnya |

## Cara membaca

- **Status:** `open` (belum ditangani), `resolved` (diperbaiki, atau diterima apa adanya dengan keputusan tercatat), `deferred` (ditunda atas keputusan owner), `perlu verifikasi` (dokumen tidak tegas atau saling bertentangan).
- **resolved (menunggu tag …):** perbaikan sudah live atau sudah di branch, tetapi versinya belum di-tag.
- **Status rinci `v0.3.13`:** `live` (perbaikan live dan diverifikasi), `live-uji-owner` (live dan lulus uji owner), `ditutup` (selesai tanpa perubahan kode), dan `wontfix` (diterima apa adanya atas keputusan owner) dihitung sebagai `resolved` di ringkasan.
- **backlog:** permintaan fitur yang dicatat, bukan cacat.
- **Severity:** sesuai dokumen asal (`P0`–`P3`). `—` berarti dokumen asal tidak mencatat severity. Coretan `~~P1~~` di dokumen asal ditulis apa adanya tanpa coretan.
- **Versi asal:** versi yang sedang dikerjakan saat temuan dicatat. **Versi penutup:** versi tempat temuan ditutup.
- Status App mengikuti istilah `app-v0.1-progress.md`: `accepted` dipetakan ke `resolved (diterima)`.

---

## 1. Core — Alya (`v0.2.x`)

Sumber utama: [alya/v0.2.5-baseline-inventory.md §9](alya/v0.2.5-baseline-inventory.md) dan [alya/v0.2.5-regression-025-10.md §3](alya/v0.2.5-regression-025-10.md).

| ID | Ringkasan | Severity | Status | Versi asal | Versi penutup | Bukti |
| :--- | :--- | :---: | :--- | :--- | :--- | :--- |
| F1 | Domain Router merutekan pesan personal ke agent legacy Bapenda | P1 | resolved | v0.2.4 (inventory) | v0.2.5 | [inventory §9](alya/v0.2.5-baseline-inventory.md), §11.1 |
| F2 | Key forum topic ber-`threadId` tidak cocok dengan pesan proaktif | P2 | resolved (dimitigasi: reply di topic lain `binding=none`) | v0.2.4 | v0.2.5 | [025-02-03 §5.3](alya/v0.2.5-design-025-02-03.md) |
| F3 | `availableInMCP: true` di semua workflow, termasuk TEMP penulis data | — (risiko akses eksternal) | open, risiko diturunkan (12 Des 2026: 34 workflow `true`. Uji langsung: lewat MCP hanya trigger Schedule/Webhook/Form/Chat yang bisa dijalankan; semua tool tulis (sub-workflow) dan PA **tidak bisa** dieksekusi lewat MCP. Sisa risiko: pemegang token MCP bisa mengedit workflow, jadi token MCP diperlakukan seperti kunci admin. Toggle `availableInMCP` hanya bisa diubah di UI n8n. TEMP terakhir diarsipkan; header App Intake di riwayat eksekusi: `F-ALANA-59`) | v0.2.4 | — | [025-04 G3](alya/v0.2.5-design-025-04.md), [alya.md](alya/alya.md), [v0.3.9-design §8.3](alana/v0.3.9-design.md) |
| F4 | Cluster tanpa `errorWorkflow`/retry | — | resolved | v0.2.4 | v0.2.5 | [inventory §9](alya/v0.2.5-baseline-inventory.md) (025-07 E1) |
| F5 | Image n8n tidak di-pin | — | resolved | v0.2.4 | v0.2.5 | [025-09](alya/v0.2.5-design-025-09.md), commit `da11fba` |
| F6 | Backup hanya SQLite n8n | — | resolved | v0.2.4 | v0.2.5 | [025-09](alya/v0.2.5-design-025-09.md), commit `26b4d06` |
| F7 | Port `5678` publik, `N8N_SECURE_COOKIE=false` | — | resolved | v0.2.4 | v0.2.5 | [025-09](alya/v0.2.5-design-025-09.md), commit `da11fba` |
| F8 | Model hardcode, `OPENAI_MODEL` tidak berlaku global | — | resolved | v0.2.4 | v0.2.5 | [025-08](alya/v0.2.5-design-025-08.md) |
| F9 | Deskripsi Weekly Review masih "Draft" | — (kosmetik) | resolved (diverifikasi 8 Des 2026 dari ekspor: deskripsi tanpa "Draft"; daftar backlog 025-10 §3 usang) | v0.2.4 | v0.2.5 | [inventory](alya/v0.2.5-baseline-inventory.md), [regression 025-10](alya/v0.2.5-regression-025-10.md) |
| F10 | Dua tool update task, risiko salah tool | — (false-completion) | resolved | v0.2.4 | v0.2.5 | [025-04](alya/v0.2.5-design-025-04.md), [025-06](alya/v0.2.5-design-025-06.md) (exec `727`/`744`) |
| F11 | Tidak peka kontradiksi data (user bilang 0 pengeluaran) | P2 | resolved | v0.2.4 | v0.2.5 | [025-05 §9.5](alya/v0.2.5-design-025-05.md) |
| F12 | Gmail API belum aktif (403) | P1 | resolved | v0.2.4 | v0.2.5 | [inventory §9](alya/v0.2.5-baseline-inventory.md) (exec `465`) |
| F13 | Draft email berisi placeholder/salam tebakan | P3 | deferred (keputusan owner 28 Nov 2026) | v0.2.4 | — | [025-04 §9.7](alya/v0.2.5-design-025-04.md) |
| F14 | Sisa teks "Get many tasks" di prompt/pesan | P3 | open | v0.2.5 (025-05) | — | [025-05 §9.6](alya/v0.2.5-design-025-05.md) |
| F15 | "Selesai minggu ini" dihitung dari tenggat | P1 | resolved | v0.2.5 (025-05) | v0.2.5 | [025-05 §9.8](alya/v0.2.5-design-025-05.md) (exec `611`) |
| F16 | Morning Briefing membaca task tanpa `returnAll` | P3 | resolved | v0.2.5 | v0.2.5 | [025-06](alya/v0.2.5-design-025-06.md) |
| F17 | Node Telegram tanpa `parse_mode` memakai Markdown legacy | P1 | resolved | v0.2.5 (025-06) | v0.2.5 | [025-06 §8](alya/v0.2.5-design-025-06.md), [alya.md](alya/alya.md) |
| F18 | "ya" tanpa reply dengan >1 konfirmasi aktif | P1 | resolved | v0.2.5 | v0.2.5 | [025-04](alya/v0.2.5-design-025-04.md), [regression 025-10](alya/v0.2.5-regression-025-10.md) (exec `748`–`750`) |

## 2. Core — Alana (`v0.3.x`)

| ID | Ringkasan | Severity | Status | Versi asal | Versi penutup | Bukti |
| :--- | :--- | :---: | :--- | :--- | :--- | :--- |
| F-ALANA-01 | Draft PA berbeda dari versi aktif (node Drive yatim) | P2 | resolved | v0.3.0 | v0.3.0 | [preflight-spike](alana/v0.3.0-preflight-spike.md), [fase2-6](alana/v0.3.0-implementation-fase2-6.md) |
| F-ALANA-02 | Pruning eksekusi/binary mode belum aktif; backup sebelum cleanup | P1 | resolved | v0.3.0 | v0.3.0 | [fase2-6 §5](alana/v0.3.0-implementation-fase2-6.md) (exec `952`) |
| F-ALANA-03 | Ambang deteksi PDF scan memberi false positive | P2 | resolved (ambang final `totalNonWs < 10`) | v0.3.0 | v0.3.0 | [alana.md §8](alana/alana.md) (SPIKE-03, exec `862`) |
| F-ALANA-04 | Sesi agen terpotong karena base64 fixture di konteks (proses) | P3 | resolved (diverifikasi 8 Des 2026: tidak terulang di v0.3.1–v0.3.7; pelajaran jadi aturan [aturan-pengembangan §8.1](aturan-pengembangan.md) butir 5) | v0.3.0 | v0.3.0 | [preflight-spike](alana/v0.3.0-preflight-spike.md), [agent-prompt-v0.3.0](alana/agent-prompt-v0.3.0.md) |
| F-ALANA-05 | `Check Doc Guard` membuang `encoded`; tulis gagal | P0 | resolved | v0.3.0 | v0.3.0 | [fase2-6](alana/v0.3.0-implementation-fase2-6.md) |
| F-ALANA-06 | Konfirmasi hangus bila tulis gagal sesudah "ya" | P2 | resolved (tool Finance) | v0.3.0 | v0.3.1 | [v0.3.1-design](alana/v0.3.1-design.md) |
| F-ALANA-06b | Pola `F-ALANA-06` untuk 4 write tool non-Finance | P2 | resolved (uji owner diterima 13 Des 2026) | v0.3.1 | v0.3.11 | [v0.3.11-design](alana/v0.3.11-design.md) |
| F-ALANA-07 | Uji pra-publish tidak mencakup semua jalur tulis | P2 | resolved | v0.3.0 | v0.3.0 | [fase2-6](alana/v0.3.0-implementation-fase2-6.md) (exec `1051`) |
| F-ALANA-08 | Guard dokumen hanya cek pesan saat ini | P1 | resolved | v0.3.0 | v0.3.0 | [fase2-6](alana/v0.3.0-implementation-fase2-6.md) |
| F-ALANA-09 | Model memanggil Brain Dump / konfirmasi sendiri saat konteks dokumen | P3 | resolved | v0.3.0 | v0.3.0 | [fase2-6](alana/v0.3.0-implementation-fase2-6.md) |
| F-ALANA-10 | Quick Brain Dump gagal `$2` (`queryReplacement`) | P1 | resolved | v0.3.0 | v0.3.0 | [fase2-6](alana/v0.3.0-implementation-fase2-6.md) |
| F-ALANA-11 | Update Task Status belum memvalidasi `action_type` konfirmasi | P2 | resolved (uji owner diterima 13 Des 2026) | v0.3.0 | v0.3.11 | [v0.3.11-design](alana/v0.3.11-design.md) |
| F-ALANA-12 | Pola `queryReplacement` `,=` di 18 node Postgres | P3 | open (backlog) | v0.3.0 | — | [fase2-6](alana/v0.3.0-implementation-fase2-6.md) |
| F-ALANA-13 | Pesan `empty_or_scanned` menyebut OCR `v0.3.2` | P3 | resolved | v0.3.0 | v0.3.3 | [v0.3.3-design §12](alana/v0.3.3-design.md) |
| F-ALANA-14 | `effective_session_key` tanpa `session:personal:` | P3 | resolved | v0.3.0 | v0.3.4 | [v0.3.4-design §13](alana/v0.3.4-design.md) |
| F-ALANA-15 | Hardening minor `Read Document Pages` | P3 | open (backlog) | v0.3.0 | — | [fase2-6](alana/v0.3.0-implementation-fase2-6.md), [alana.md §6](alana/alana.md) |
| F-ALANA-16 | `alwaysOutputData`/`retryOnFail` minor di Postgres | P3 | open (backlog) | v0.3.0 | — | [fase2-6](alana/v0.3.0-implementation-fase2-6.md), [alana.md §6](alana/alana.md) |
| F-ALANA-17 | Sel error `.xlsx` terbaca kosong | P3 | open | v0.3.2 | — | [v0.3.2-design §12](alana/v0.3.2-design.md) |
| F-ALANA-18 | Workbook `inlineStr` terbaca keliru | P2 | open | v0.3.2 | — | [v0.3.2-design §12](alana/v0.3.2-design.md) |
| F-ALANA-19 | Teks `Reply Unsupported Message` usang | P3 | resolved | v0.3.3 | v0.3.3 | [v0.3.3-design](alana/v0.3.3-design.md) |
| F-ALANA-20 | PDF scan diunduh dua kali | P3 | open (dibawa di v0.3.4) | v0.3.3 | — | [v0.3.3-design §12](alana/v0.3.3-design.md) |
| F-ALANA-21 | `ocr_confidence` per halaman dibiarkan `NULL` | P3 | open | v0.3.3 | — | [v0.3.3-design §12](alana/v0.3.3-design.md) |
| F-ALANA-22 | OCR PDF scan dibatasi 5 halaman, >20 tidak di-OCR | P3 | open (sesuai keputusan D1; evaluasi biaya) | v0.3.3 | — | [v0.3.3-design §12](alana/v0.3.3-design.md) |
| F-ALANA-23 | Agen memakai `confirmation_id` lama dari memori | P2 | resolved | v0.3.3 (bawaan lebih lama) | v0.3.4 | [v0.3.4-design §13](alana/v0.3.4-design.md) |
| F-ALANA-24 | Tawaran "Mau aku catat?" hilang saat caption berupa pertanyaan | P3 | open (dibawa di v0.3.4) | v0.3.3 | — | [v0.3.3-design §12](alana/v0.3.3-design.md) |
| F-ALANA-25 | Eksekusi sukses PA menyimpan teks dokumen/OCR di riwayat eksekusi | P3 | open | v0.3.3 (ada sejak v0.3.0) | — | [v0.3.3-design §12](alana/v0.3.3-design.md) |
| F-ALANA-26 | Google Slides API belum aktif; presentasi uji kosong | P3 | open (dibawa di v0.3.4) | v0.3.4 | — | [v0.3.4-design](alana/v0.3.4-design.md) |
| F-ALANA-27 | `webViewLink` Drive membawa `ouid` | P2 | resolved | v0.3.4 | v0.3.4 | [v0.3.4-design](alana/v0.3.4-design.md) |
| F-ALANA-28 | Album paralel membuat sesi chat macet | P1 | resolved | v0.3.4 | v0.3.4 | [v0.3.4-design](alana/v0.3.4-design.md) |
| F-ALANA-29 | Kategori tebakan invoice di bawah ambang → `Lainnya` | P3 | open | v0.3.4 | — | [v0.3.4-design](alana/v0.3.4-design.md) |
| F-ALANA-30 | Nama file berawalan ganda saat dipindah | P3 | resolved | v0.3.4 | v0.3.4 | [v0.3.4-design](alana/v0.3.4-design.md) |
| F-ALANA-31 | Ekspor workflow memuat metadata `shared` dan workflow TEMP | P3 | resolved | v0.3.4 | v0.3.4 (sesudah tag) | [v0.3.4-design](alana/v0.3.4-design.md), [CHANGELOG v0.3.4](../CHANGELOG.md) |
| F-ALANA-32 | Model Finance tidak diberi daftar kategori resmi | P1 | resolved | v0.3.5 | v0.3.5 | [v0.3.5-design](alana/v0.3.5-design.md) |
| F-ALANA-33 | Daftar kategori dijawab dari transaksi, bukan kamus | P1 | resolved | v0.3.5 | v0.3.5 | [v0.3.5-design](alana/v0.3.5-design.md) |
| F-ALANA-34 | Chat Memory memuat seluruh riwayat (1,6–1,8 dtk) | P1 | resolved (arsip riwayat lama) | v0.3.5 | v0.3.5 | [v0.3.5-design](alana/v0.3.5-design.md) |
| F-ALANA-34 (lanjutan) | Muat memori masih 0,85–0,94 dtk, target < 0,5 dtk | P2 | open (dibawa dari v0.3.5; tidak disebut lagi sesudahnya) | v0.3.5 | — | [v0.3.5-design](alana/v0.3.5-design.md) |
| F-ALANA-35 | Jam di awal prompt mencegah prompt cache | P3 | resolved | v0.3.5 | v0.3.5 | [v0.3.5-design](alana/v0.3.5-design.md) |
| F-ALANA-36 | Model memilih `Lainnya` sendiri | P2 | resolved | v0.3.5 | v0.3.5 | [v0.3.5-design](alana/v0.3.5-design.md), [CHANGELOG v0.3.5](../CHANGELOG.md) |
| F-ALANA-37 | Cluster Finance dipanggil dua kali per giliran | P3→P2 | resolved | v0.3.5 | v0.3.6 | [v0.3.6-design §A](alana/v0.3.6-design.md) |
| F-ALANA-38 | `Update Cashflow` dipanggil dengan argumen kosong | P2 | resolved | v0.3.5 | v0.3.6 | [v0.3.6-design §A](alana/v0.3.6-design.md) |
| F-ALANA-39 | Jawaban kategori tidak diadopsi sebagai konfirmasi | P2 | resolved | v0.3.5 | v0.3.6 | [v0.3.6-design §A](alana/v0.3.6-design.md) |
| F-ALANA-40 | Bentuk `source_ref` App (`tg:<chat>:app-<id>`) — keputusan | — | resolved (keputusan supervisor) | v0.3.6 | v0.3.6 | [v0.3.6-design §B](alana/v0.3.6-design.md), [ADR-APP-003](app/ADR-APP-003-identity-session-mapping.md) |
| F-ALANA-41 | Reply ke "berhasil dicatat" tidak membawa identitas baris | — | open | v0.3.6 | — | [v0.3.6-design](alana/v0.3.6-design.md) |
| F-ALANA-42 | Satu kata beraksara Gujarat di jawaban model | — (kosmetik, dipantau) | open | v0.3.6 | — | [v0.3.6-design](alana/v0.3.6-design.md) |
| F-ALANA-43 | `queryReplacement` memecah teks di koma | — | resolved | v0.3.6 | v0.3.6 | [v0.3.6-design §B](alana/v0.3.6-design.md) |
| F-ALANA-44 | Pratinjau konfirmasi App dianggap belum terkirim | — | resolved | v0.3.6 | v0.3.6 | [v0.3.6-design §B](alana/v0.3.6-design.md) |
| F-ALANA-45 | "ya" lewat reply App memicu pratinjau berulang | — | resolved | v0.3.6 | v0.3.6 | [v0.3.6-design §B](alana/v0.3.6-design.md) |
| F-ALANA-46 | Model utama tidak meneruskan "ya" yang sudah terikat | — (gagal-aman) | resolved | v0.3.6 | v0.3.7 | [v0.3.7-design §A](alana/v0.3.7-design.md) |
| F-ALANA-47 | Rekap angka keuangan keluar sebagai ringkasan teks model | — | resolved | v0.3.7 | v0.3.7 | [v0.3.7-design §B.8](alana/v0.3.7-design.md) |
| F-ALANA-48 | Balasan rute langsung diawali kata status mentah | — | resolved | v0.3.7 | v0.3.7 | [v0.3.7-design §A.6](alana/v0.3.7-design.md) |
| F-ALANA-49 | Kalimat pratinjau model menyesatkan walau kartu benar | — | resolved | v0.3.7 | v0.3.7 | [v0.3.7-design §A.6](alana/v0.3.7-design.md) |
| F-ALANA-50 | PDF scan tanpa lapisan teks, Google Slides, dan gambar belum diindeks pengetahuan | — (sedang, backlog) | open | v0.3.8 | — | [v0.3.8-design §9.3, §9.8](alana/v0.3.8-design.md) |
| F-ALANA-51 | Fakta dokumen lama dari riwayat chat ikut dipakai setelah dokumen berubah/dipindah | — (sedang) | resolved (aturan 12 prompt PA, PA `7288a74e`) | v0.3.8 | v0.3.8 | [v0.3.8-design §9.7, §9.9](alana/v0.3.8-design.md) (eks `2644`, `2667`, `2675`, `2684`, `2687`) |
| F-ALANA-52 | "Semua catatan tentang X" di Brain Dump hanya sebagian (batas 3 potongan per dokumen) | — (rendah) | open | v0.3.8 | — | [v0.3.8-design §9.8](alana/v0.3.8-design.md) (eks `2618`, `2621`) |
| F-ALANA-53 | Id dokumen Brain Dump literal di workflow yang diekspor (sejak v0.2.2, kini juga Indexer) | — (rendah) | open | v0.3.8 | — | [v0.3.8-design §9.8](alana/v0.3.8-design.md) |
| F-ALANA-54 | Telegram mengubah ".md" di label sitasi menjadi tautan | — (rendah, kosmetik) | open | v0.3.8 | — | [v0.3.8-design §9.8](alana/v0.3.8-design.md) (eks `2650`) |
| F-ALANA-55 | Fallback `recent` mengikat konfirmasi aktif walau user me-reply pesan lain ("ya" ke pesan biasa bisa mengeksekusi konfirmasi) | P1 | resolved (PA `2bea2212`) | v0.3.9 | v0.3.9 | [v0.3.9-design §1.2, §6.1](alana/v0.3.9-design.md) (eks `2722`, `2723`, live `2769`/`2771`) |
| F-ALANA-56 | Tool tulis menerima `confirmation_id` dari model bila tidak ada ikatan giliran ini (pertahanan berlapis butuh 7 workflow tool) | — (sedang, backlog) | open | v0.3.9 | — | [v0.3.9-design §6.3](alana/v0.3.9-design.md) |
| F-ALANA-57 | Reply dari App ikut mengikat check-in `recent`, menambah konteks yang bersaing | — | resolved (PA `e21a68be`) | v0.3.9 | v0.3.9 | [v0.3.9-design §7.2–7.3](alana/v0.3.9-design.md) |
| F-ALANA-58 | Rujukan "ini/itu" pada reply dijawab dengan topik terakhir di memori, bukan pesan yang dibalas (known issue) | — (sedang) | perlu verifikasi (D1 live di `v0.3.10`, PA `bb419083`; L1–L4 Telegram lulus; kegagalan lama tidak tereproduksi, pintu App belum diuji) | v0.3.9 | — | [v0.3.9-design §8.1](alana/v0.3.9-design.md) (eks `2812`, `2813`, `2776`), [v0.3.10-design §10](alana/v0.3.10-design.md) |
| F-ALANA-59 | Eksekusi sukses `Hyera App Intake` menyimpan header permintaan (token gateway, HMAC) di riwayat eksekusi n8n | — (keamanan) | resolved (12 Des 2026 `saveDataSuccessExecution: none`; 13 Des 2026 token gateway dirotasi owner, [langkah](app/gateway-token-rotation.md); PA eks `2941` dari App sukses, 0 eksekusi App Intake gagal) | v0.3.9 | v0.3.9 | [v0.3.9-design §8.3](alana/v0.3.9-design.md) |
| F-ALANA-60 | Pesan proaktif (Check-in, Morning Briefing, Weekly Review) berantakan dan saling bertentangan; pengingat cashflow terasa menginterogasi | — (sedang, UX) | resolved (isi disusun kode, model hanya sapaan) | v0.3.9 uji owner | v0.3.9 | [v0.3.9-design §8.4](alana/v0.3.9-design.md) |
| F-ALANA-61 | Input Agent PA dan memori berawalan `=` literal (`text: "=={{ … }}"`) | — (rendah) | open | v0.3.10 | — | [v0.3.10-design](alana/v0.3.10-design.md) |
| F-ALANA-62 | "ya" sebagai balasan ke tawaran biasa, saat konfirmasi lain aktif, tidak menindaklanjuti tawaran itu (aman, user harus meminta ulang) | — (rendah) | open | v0.3.10 | — | [v0.3.10-design](alana/v0.3.10-design.md) (R5, 3/3) |
| F-ALANA-63 | Balasan menyebut pemberitahuan berhasil yang dibalas sebagai "pesan konfirmasi" (tanpa aksi) | — (rendah) | open | v0.3.10 uji owner | — | [v0.3.10-design §10](alana/v0.3.10-design.md) (eks `2906`) |
| F-ALANA-64 | Sitasi dokumen memakai jenis berkas sebagai nama (`[PDF, hal. 1]`), sehingga chip sumber App tidak menyebut judul dokumen (kandidat agen App `F-APP-28`) | — (rendah) | open | app-v0.2.2 uji owner | — | [app-v0.2-progress](app/app-v0.2-progress.md) (eks `2923`) |
| F-ALANA-65 | Log/Update Cashflow membuka ulang konfirmasi untuk error apa pun (termasuk hasil tidak pasti) dan "ya" kedua memakai kunci baru, sehingga bisa dobel | P2 | resolved (jalur "ya" Update Cashflow terbukti di produksi, eks `3091`) | v0.3.11 | v0.3.11 | [v0.3.11-design](alana/v0.3.11-design.md) |
| F-ALANA-67 | Kategori cashflow dari model mengalahkan alias kamus ("bensin" tercatat "Perawatan Kendaraan", padahal alias "Transportasi") | — (rendah) | open | v0.3.11 uji owner | — | [v0.3.11-design §12.1](alana/v0.3.11-design.md) (eks `3069`, `3091`) |
| F-ALANA-66 | Konfirmasi kategori baru cashflow yang dibuka ulang tidak bisa dijawab "ya" karena kategori sudah terbuat (gagal tertutup) | — (rendah) | open | v0.3.11 | — | [v0.3.11-design §13](alana/v0.3.11-design.md) |
| F-ALANA-68 | Berkas App akan diarsipkan ke `Hyera/telegram` tanpa perubahan `Archive To Drive` | — | resolved | v0.3.12 | v0.3.12 | [v0.3.12-design §2.1](alana/v0.3.12-design.md) |
| F-ALANA-69 | Audio uji buatan TTS tertranskripsi ngawur (eks `3205`, `3222`, `3242`); voice note suara asli di Telegram benar (eks `3289`, 15 Des 2026). Voice note suara asli dari App benar (uji owner 17 Des 2026) | — | resolved (audio TTS tetap tidak dipakai sebagai bukti) | v0.3.12 | app-v0.3.2 | [v0.3.12-design §8](alana/v0.3.12-design.md) |
| F-ALANA-70 | Pesan ekstraktor menyebut "Telegram" untuk berkas App; sudah diganti di PA, tetapi `error_message` di log masih menyebut Telegram | — (rendah) | open | v0.3.12 | — | [v0.3.12-design §8](alana/v0.3.12-design.md) |
| F-ALANA-71 | `Save Transcript` memakai peran Postgres n8n; tanpa hak, transkrip tidak tersimpan tanpa error. Dicek saat deploy 15 Des 2026: `bisa = true`, `bypass_rls = true` (eks `3306`) | — | resolved | v0.3.12 | v0.3.12 | [v0.3.12-design §8](alana/v0.3.12-design.md), [gateway-v0.3-deploy §2](app/gateway-v0.3-deploy.md) |
| F-ALANA-72 | Pesan proaktif (Morning Briefing, Check-in, Weekly Review) tersimpan ke memori chat dan Telegram tetapi tidak ke riwayat App (`hyera_messages`); balasan App tidak terikat task-ref. Dibuka lagi bagian App (briefing eks `3708`, 18 Des 2026) | sedang | resolved (menunggu tag `v0.4.0`; tahap C, 18 Des 2026; menunggu uji live owner) | v0.4.0 | tahap-C | [rencana-temuan-live-18-des §1, §9](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-73 | Morning Briefing tanpa retry/`onError` pada Calendar dan Tasks: kegagalan sumber berakhir tanpa pesan ke owner (hanya alert error), melanggar prinsip degrade-not-drop; Tasks tidak mendeteksi `partial` | sedang | resolved (menunggu tag `v0.4.0`; briefing baru Fase 2: `Call Plan` retry 2×, `onError` lanjut, kopi "Data hari ini belum berhasil dimuat…") | v0.4.0 | fase-2 | [v0.4.0-design §9, §14.2](astrid/v0.4.0-design.md) |
| F-ALANA-74 | `docs/status.md` baris Core `v0.4.0` masih menulis "menunggu keputusan owner AS1–AS5", padahal sudah disetujui 15 Des 2026 | rendah | resolved (dokumen, diperbaiki supervisor `3d1a08d`) | v0.4.0 | fase-0 | [v0.4.0-design §9](astrid/v0.4.0-design.md) |
| F-ALANA-79 | Estimasi hanya didukung untuk item registry; "estimasi tugas 2 dan 3 sekitar 90 menit" untuk Google Tasks tidak tersimpan dan model menebak "gabungan" | P2 | resolved (menunggu tag `v0.4.0`; tahap C, 18 Des 2026; menunggu uji live owner) | v0.4.0 | tahap-C | [rencana-temuan-live-18-des §2, §9](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-80 | Hari penuh (Bimtek 08–16, kapasitas 45 menit): saran blok hanya satu blok + "belum dapat alokasi", tanpa opsi slot malam atau hari berikutnya | P2 | resolved (menunggu tag `v0.4.0`; tahap A, 18 Des 2026) | v0.4.0 | tahap-A | [rencana-temuan-live-18-des §3, §7](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-81 | Owner menyebut perubahan agenda ("Bimtek hari ini selesai jam 14.00, jadwalkan ulang"); PA tetap memakai Calendar (Bimtek s/d 16.00) sehingga kapasitas tetap 45 menit mulai 16.00 (eks `3746`) | P1 | resolved (menunggu tag `v0.4.0`; live tahap D 81a+81b, menunggu uji live owner) | v0.4.0 | — | [rencana-temuan-live-18-des §11](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-82 | Event blok tugas buatan HYERA dihitung sebagai agenda sibuk sehingga "atur ulang agar empat tugas dapat alokasi" menjawab "malam penuh" (eks `3749`, `3750`) | P2 | resolved (menunggu tag `v0.4.0`; live tahap D 82, menunggu uji live owner) | v0.4.0 | — | [rencana-temuan-live-18-des §11](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-83 | PA menyatakan "kapasitas tidak tersedia" untuk Rabu–Jumat 23–25 Des padahal tool tidak menghitungnya (karangan); opsi (b) hanya dua hari kerja + Sabtu; libur nasional tidak dikenal | P2 | resolved (menunggu tag `v0.4.0`; live tahap D 83, menunggu uji live owner) | v0.4.0 | — | [rencana-temuan-live-18-des §11](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-84 | Sabtu tidak konsisten: pertanyaan "jam kosong Sabtu" dan tawaran "opsi tambahan Sabtu" dihitung dengan dua cara berbeda | P2 | resolved (menunggu tag `v0.4.0`; live tahap E kelompok 1, menunggu uji live owner) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §13–14](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-85 | Blok HYERA lama (tanpa penanda) dan blok tugas yang sudah selesai dihitung sibuk; sumber pengenal dari `hyera_action_log` ternyata kosong karena aksi kalender tidak dicatat di log | P2 | resolved (menunggu tag `v0.4.0`; live kelompok 2, 18 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §13–14](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-86 | PA terlalu proaktif: pertanyaan agenda langsung membuat pratinjau 5 event | P1 | resolved (menunggu tag `v0.4.0`; tahap E, 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §16](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-87 | Tidak bisa menjadwalkan di hari pilihan owner (Sabtu/Minggu) dan urutan prioritas owner | P1 | resolved (menunggu tag `v0.4.0`; tahap E, 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §16](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-88 | Briefing memuat Belum dijadwalkan, slot, dan ajakan Balas ya | P2 | resolved (menunggu tag `v0.4.0`; tahap E, 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §16](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-89 | Teks pratinjau konfirmasi masih mentah (ISO, label teknis) | P2 | resolved (menunggu tag `v0.4.0`; 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §17](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-90 | Blok HYERA memuat [ref:uuid] di deskripsi Calendar dan pengingat bawaan berbunyi serentak | P2 | resolved (menunggu tag `v0.4.0`; 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §17](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-91 | PA dan briefing berulang menyebut Sabtu/di luar hari kerja | P3 | resolved (menunggu tag `v0.4.0`; 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §17](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-92 | Create Task menulis [ref:action_id] ke notes task (tampil di Calendar); notifikasi serentak kemungkinan tenggat Google Tasks | P2 | resolved (menunggu tag `v0.4.0`; 19 Des) | v0.4.0 | tahap-E | [rencana-temuan-live-18-des §18](astrid/rencana-temuan-live-18-des.md) |
| F-ALANA-93 | Brief v0.3.13 menyebut daftar `action_type` pending sudah memuat `registry_write` saja; live juga memuat `update_calendar_event` (12 nilai) | P3 | ditutup (dokumen: daftar `action_type` dikoreksi di rancangan; tanpa perubahan kode) | v0.3.13 | v0.3.13 (fase-1) | [v0.3.13-design §2, §8](alana/v0.3.13-design.md) |
| F-ALANA-94 | `Turn Gate` Cluster Finance tidak mencakup kata kerja jual/beli/dividen, sehingga pemblokiran panggilan tulis ganda di giliran yang sama tidak berlaku untuk investasi | P2 | live (Cluster Finance, Turn Gate mencakup jual/beli/dividen) | v0.3.13 | v0.3.13 (fase-1) | [v0.3.13-design §2](alana/v0.3.13-design.md) |
| F-ALANA-95 | Tool baca investasi lama (node Sheets mentah) tidak punya status sumber `ok/partial/error`; model membaca baris sendiri | P2 | live (`Investment Query` menggantikan tool baca lama; tool lama dibuang di Fase 2H) | v0.3.13 | v0.3.13 (fase-1) | [v0.3.13-design §2, §3](alana/v0.3.13-design.md) |
| F-ALANA-96 | `market_price` memuat harga PAXG sebagai angka tetap (bukan rumus), sehingga nilai portofolio PAXG tidak mengikuti pasar | P3 | open (sheet `market_price` milik owner; tidak diubah workflow) | v0.3.13 | fase-1 | [v0.3.13-design §12.1](alana/v0.3.13-design.md) |
| F-ALANA-97 | Dividen dari screenshot ditolak I2 (`blocked_untrusted_doc`), lalu model mengalihkannya ke `Log Cashflow` Income kategori "Gaji & Freelance" (pending; owner membatalkan). Investasi tidak boleh dialihkan ke cashflow | P1 | live-uji-owner | v0.3.13 | v0.3.13 (fase-2) | [v0.3.13-design §15](alana/v0.3.13-design.md) |
| F-ALANA-98 | Tukar antar-koin (screenshot ETH_BTC "Jual", harga ETH ± USD dari owner) belum didukung; hanya beli, dividen dan baca yang ada | P2 | live-uji-owner | v0.3.13 | v0.3.13 (fase-2) | [v0.3.13-design §15](alana/v0.3.13-design.md) |
| F-ALANA-99 | Ringkasan portofolio menampilkan rupiah dengan 3 desimal (contoh bentuk "Rp<angka>,053") karena angka mentah sheet diteruskan; format belum dipaksa. Muncul lagi di uji owner 19 Des (eks. 4369, rupiah berpecahan 2 desimal); draf perbaikan Fase 2H: pembulatan di Investment Query (summary) + kalimat prompt; uji node asli di n8n (4474) dan harness 4479 | P3 | live (go-live 19 Des 2026, CNO-013; regresi baca eks. 4498/4500/4502; jalur tulis pasca-Fase 2H belum diuji manual owner, keputusan owner, diamati saat tulis berikutnya) | v0.3.13 | v0.3.13 (fase-2h) | [§15](alana/v0.3.13-design.md), [v0.3.13-design §16.12](alana/v0.3.13-design.md) |
| F-ALANA-100 | Dividen yang sudah tercatat (SDIV-011) dijawab "belum tercatat": instruksi PA berbunyi "pemasukan dividen" sehingga model memanggil Log Cashflow (ditolak guard), lalu menebak status dan menyebut "sistem meminta konfirmasi" tanpa hasil tool | P1 | live-uji-owner | v0.3.13 | v0.3.13 (fase-2e) | [v0.3.13-design §16.9](alana/v0.3.13-design.md) |
| F-ALANA-101 | Dividen dari screenshot: Alana bertanya lot lalu menulis SDIV-011 tanpa "ya" | P3 | wontfix | v0.3.13 | v0.3.13 (fase-2e) | Keputusan owner 19 Des: diterima apa adanya, tidak diubah ([§16.9](alana/v0.3.13-design.md)) |
| F-ALANA-102 | "beli btc pake eth" + screenshot pasangan ETH_BTC tidak masuk alur swap: jual ETH dikonfirmasi lalu beli BTC ditulis tanpa konfirmasi, biaya BTC tidak tercatat; kosmetik: balasan beli/dividen tanpa ID dan baris, "Ref: ``" kosong tampil di balasan cashflow | P2 | live-uji-owner | v0.3.13 | v0.3.13 (fase-2e) | [v0.3.13-design §16.9](alana/v0.3.13-design.md) |
| F-ALANA-103 | Kalimat hapus/koreksi ("bbri harusnya 22 lot, 1 lot yang dicatat kemarin itu hapus aja ya") dipetakan ke JUAL: pratinjau "Jual 1 lot BBRI (FIFO)" dikonfirmasi owner dan SJUAL-008 tertulis dengan rugi palsu; tidak ada aksi hapus/koreksi jurnal | P1 | live-uji-owner | v0.3.13 | v0.3.13 (fase-2f) | [v0.3.13-design §16.10](alana/v0.3.13-design.md) |
| F-ALANA-104 | Pada pertanyaan BACA (posisi, dividen, ringkasan) model memanggil Log Investment dengan argumen kosong lebih dulu (eks. 4385, 4352, 4359, 4355); aman karena validasi menolak, tetapi boros dan berisiko. Akar masalah: edit prompt 2E/2F ("panggil Investment Query atau Log Investment dulu"); tidak terjadi pada Cluster a42e7972 (regresi 4164–4174). Draf: edit prompt + awal deskripsi tool; uji harness 4475, 4477–4480 | P2 | live (go-live 19 Des 2026, CNO-013; regresi baca eks. 4498/4500/4502; jalur tulis pasca-Fase 2H belum diuji manual owner, keputusan owner, diamati saat tulis berikutnya) | v0.3.13 | v0.3.13 (fase-2h) | [v0.3.13-design §16.12](alana/v0.3.13-design.md) |
| F-ALANA-105 | Balasan swap (eks. 4423) menulis ringkas "BELI-023/BELI-024 di sheet Crypto Jual": baris Jual memuat ID_Jual dan ID_Beli (rujukan lot) dan kode Respond Recorded memilih ID_Beli lebih dulu; berlaku juga untuk jual biasa. Draf: urutan ID_Jual, ID_Dividen, ID_Beli; uji unit + node asli di n8n (4473) | P2 | live (go-live 19 Des 2026, CNO-013; regresi baca eks. 4498/4500/4502; jalur tulis pasca-Fase 2H belum diuji manual owner, keputusan owner, diamati saat tulis berikutnya) | v0.3.13 | v0.3.13 (fase-2h) | [v0.3.13-design §16.12](alana/v0.3.13-design.md) |
| F-ALANA-106 | Instruksi konfirmasi PA memuat label `action_type=investment_sell` untuk konfirmasi HAPUS/KOREKSI/TUKAR (tipe pending dipinjam tanpa migrasi); kosmetik, model bisa mengira ini penjualan. Draf: kalimat prompt Cluster (tanpa PA); opsi rancangan PA hanya dokumen; uji harness 4483–4484 | P3 | live (go-live 19 Des 2026, CNO-013; regresi baca eks. 4498/4500/4502; jalur tulis pasca-Fase 2H belum diuji manual owner, keputusan owner, diamati saat tulis berikutnya) | v0.3.13 | v0.3.13 (fase-2h) | [v0.3.13-design §16.12](alana/v0.3.13-design.md) |
| F-ALANA-107 | Kandidat: PA menjawab permintaan hapus transaksi dari ingatan obrolan tanpa memanggil tool (eks. 4399), sehingga status hapus bisa tidak sesuai sheet. Hanya dicatat; tidak diperbaiki di Fase 2H | P3 | open | v0.3.13 | — | [v0.3.13-design §16.12](alana/v0.3.13-design.md) |
| F-ALANA-108 | Permintaan fitur owner (App, 20 Des 2026, eks. 4766): "bikinin pdf dari portofolio aset aku". HYERA menjawab jujur bahwa tool ekspor hanya mendukung laporan cashflow (cakupan `v0.3.7` E1: "portofolio menyusul"). Backlog: `kind` baru `portfolio_report` di `Hyera Tool - Export Document` (PDF lewat Google Docs, angka dari proyeksi deterministik Hyera App Read/Investment Query, validasi angka identik dengan sumber, file di `Hyera/Ekspor/`, tanpa angka di log). Dikerjakan setelah observasi Astrid | P2 | backlog | — | — | [v0.3.7-design](alana/v0.3.7-design.md) E1 |
| F-ALANA-109 | Permintaan menjadwalkan hal yang belum punya task tidak dilayani: diminta membuat task dulu (21 Des 06.50), atau diganti task lain yang sudah ada (22 Des, tiga task HYERA terjadwal; hal yang diminta tidak pernah masuk kalender). Akar (terverifikasi 29 Des, eksekusi 5099): `daily_plan` tidak punya input untuk hal baru; `blok=true` mengambil lima tugas teratas | P1 | open | v0.4.0 | — | [brief](astrid/agent-prompt-jadwal-menuruti-owner.md) |
| F-ALANA-110 | Acara yang hanya diceritakan owner di chat tidak ditawarkan masuk Calendar, sehingga laporan "selesai jam 12" tidak bisa diterapkan; "atur ulang biar ga bentrok" malah membuat tiga blok baru dan bentrok tetap ada (21 Des) | P1 | open | v0.4.0 | — | [brief](astrid/agent-prompt-jadwal-menuruti-owner.md) |
| F-ALANA-111 | Pertanyaan tentang hari/minggu lampau ("Selasa minggu kemarin aku ngapain aja?") tidak bisa dijawab; HYERA menyatakan alat jadwal tidak melihat tanggal lampau (22 Des) | P2 | backlog | v0.4.0 | — | [astrid §13](astrid/astrid.md) |
| F-ALANA-112 | "Atur di sekitar jam 9" dijadwalkan 08.00-09.00 (21 Des); jam yang disebut owner tidak dipakai. Akar: `daily_plan` tidak punya input jam, selalu celah pertama sejak jam kantor | P2 | open | v0.4.0 | — | [brief](astrid/agent-prompt-jadwal-menuruti-owner.md) |
| F-ALANA-113 | "Tugas apa aja yang masih terbuka?" dijawab jam kosong + 3 prioritas dengan ringkasan "2 tugas terbuka" (23 Des); item registry dan Google Tasks tercampur, bukan daftar tugas | P2 | backlog | v0.4.0 | — | [astrid §13](astrid/astrid.md) |
| F-ALANA-114 | Briefing pagi mengulang item yang sama tiap hari tanpa hal baru; owner menilai belum berguna (observasi 21-27 Des, target 5 dari 7 tidak tercapai). Usulan: satu baris bila tidak ada yang baru, item sama tidak diulang tiap hari | P2 | backlog | v0.4.0 | — | [astrid §13](astrid/astrid.md) |
| F-ALANA-115 | Kanvas Personal Assistant sulit dibaca: 34 pasangan node bertumpuk, 3 node agen Bapenda lama tidak pernah jalan (`isBapenda` selalu `false`) beserta `If1`, dan 4 workflow lama nonaktif belum diarsipkan. Tidak memengaruhi jawaban atau kecepatan. 29 Des: PA dirapikan dan live (`a8a15d49…`, 95 node, 0 bertumpuk), belum teruji pemakaian nyata; sisa: arsip 4 workflow | P3 | open | v0.2.5 | — | [brief](astrid/agent-prompt-rapikan-workflow.md) |
| F-ALANA-116 | Jadwal yang bertabrakan tidak pernah diperingatkan: pratinjau 08.00-12.00 dibuat di atas tiga blok 08.00-11.20 tanpa pemberitahuan (22 Des, eksekusi 5118), dan jawaban agenda tidak menandai acara yang bertumpuk | P2 | open | v0.4.0 | — | [brief](astrid/agent-prompt-jadwal-menuruti-owner.md) |
| F-ALANA-76 | Tool Google Calendar (getAll) di cluster Workspace memakai `$fromAI('Fields')`; model mengisi nama field tak valid, Google 400 "Invalid field selection" berulang (eks `3643`/`3644`) | P1 | resolved (menunggu tag `v0.4.0`; hotfix 17 Des 2026) | hotfix-76-78 | hotfix-76-78 | [hotfix-76-78](astrid/hotfix-76-78.md) |
| F-ALANA-77 | Pertanyaan pengetahuan umum yang mirip judul agenda ("keamanan informasi itu apa?") memicu baca Calendar, bukan jawaban langsung | P2 | resolved (menunggu tag `v0.4.0`; hotfix 17 Des 2026) | hotfix-76-78 | hotfix-76-78 | [hotfix-76-78](astrid/hotfix-76-78.md) |
| F-ALANA-78 | Event multi-hari yang dipecah dua: hanya event pertama masuk konfirmasi, kedua hilang setelah "ya" | P2 | resolved (menunggu tag `v0.4.0`; hotfix 17 Des 2026) | hotfix-76-78 | hotfix-76-78 | [hotfix-76-78](astrid/hotfix-76-78.md) |

## 3. Gateway (`gateway-v0.x`)

Sumber utama: [app/gateway-v0.2-progress.md § Temuan](app/gateway-v0.2-progress.md). Dokumen asal tidak mencatat severity.

| ID | Ringkasan | Severity | Status | Versi asal | Versi penutup | Bukti |
| :--- | :--- | :---: | :--- | :--- | :--- | :--- |
| F-GW-01 | Klaim dispatch Postgres tidak serial | — | resolved (`pg_advisory_xact_lock`) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md) |
| F-GW-02 | Kolom `request_id`/`correlation_id` di luar desain | — | resolved (diterima supervisor, dicatat di desain §8.1) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-design](app/gateway-v0.2-design.md) |
| F-GW-03 | `purge()` gagal bila migrasi v0.2 belum jalan | — | resolved (urutan migrasi di runbook) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md), [gateway-v0.2-deploy](app/gateway-v0.2-deploy.md) |
| F-GW-04 | Batas antre `queued` 60 dtk dihitung dari `created_at` | — | resolved (diputuskan dan diimplementasikan supervisor) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md), [CHANGELOG](../CHANGELOG.md) |
| F-GW-05 | `cancel_requested` tidak dihitung ke batas aktif | — | resolved (diterima, sesuai desain) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md) |
| F-GW-06 | `retry_after_ms` di memori, reset saat restart | — | resolved (diterima) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md) |
| F-GW-07 | `docker-compose.yml` tidak meneruskan env chat | — | resolved (blok `hyera-gateway` diperbarui) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md) |
| F-GW-08 | Prepared statement ditolak pooler Supabase (`DuplicatePreparedStatement`); diperbaiki `prepare_threshold=None` (`3dfb312`). ID ini yang dirujuk kode, CHANGELOG, dan v0.3.6-design. | P1 | resolved | gateway-v0.2.0 | gateway-v0.2.0 | [v0.3.6-design §B.2](alana/v0.3.6-design.md), `services/gateway/gateway/db.py` |
| F-GW-09 | Bila `GATEWAY_N8N_URL` salah, job gagal `core_unavailable` ±2 dtk sesudah dikirim; catatan operasional (sebelumnya tercatat ganda sebagai `F-GW-08` di progres gateway, dipisah 8 Des 2026) | — | resolved (catatan, tanpa perubahan kode) | gateway-v0.2.0 | gateway-v0.2.0 | [gateway-v0.2-progress](app/gateway-v0.2-progress.md) |
| F-GW-10 | `docker logs --since …` pada `hyera-gateway` tidak menampilkan baris apa pun sesudah 20 Des 2026 22.20 UTC, padahal `--tail` menampilkan baris terbaru dan layanan sehat. Dugaan (belum dibuktikan): berkas log rusak di titik itu sehingga pembacaan dari awal berhenti. Pakai `--tail N`. Tanpa dampak ke App | P3 | open | gateway-v0.4.0 | — | [app-v0.4-progress](app/app-v0.4-progress.md) |

## 4. App (`app-v0.1.x`)

Sumber utama: [app/app-v0.1-progress.md](app/app-v0.1-progress.md) (bagian Temuan per sub-rilis). Dokumen asal tidak mencatat severity.

| ID | Ringkasan | Severity | Status | Versi asal | Versi penutup | Bukti |
| :--- | :--- | :---: | :--- | :--- | :--- | :--- |
| F-APP-01 | Cara deteksi versi kontrak belum ditetapkan | — | resolved | app-v0.1.2 | app-v0.1.3 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-02 | Uji mode pesawat tidak berlaku untuk mock | — | resolved (deviasi dicatat) | app-v0.1.2 | app-v0.1.2 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-03 | `namespace`/package Kotlin `id.my.hyera.hyera_app` ≠ `applicationId` | — | deferred (opsional dirapikan kelak) | app-v0.1.0 | — | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-04 | Build `release` masih ditandatangani debug key | — | resolved (keystore owner via `key.properties`) | app-v0.1.2 | app-v0.2.0 | [app-v0.2-progress](app/app-v0.2-progress.md) Fase 4 |
| F-APP-05 | Izin `INTERNET` belum di manifest utama | — | resolved | app-v0.1.2 | app-v0.1.3 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-06 | Riverpod 3 mengulang provider gagal otomatis | — | resolved | app-v0.1.2 | app-v0.1.2 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-07 | Branch worktree tanpa upstream (proses) | — | resolved | app-v0.1.2 | app-v0.1.2 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-08 | Pairing kode teks → QR | — | resolved | app-v0.1.3 | app-v0.1.3 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-09 | Normalisasi kode pairing | — | resolved | app-v0.1.3 | app-v0.1.3 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-10 | Model HP tidak terbaca, nama default "HP Android" | — | resolved (diterima) | app-v0.1.3 | app-v0.1.3 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-11 | `ACCESS_NETWORK_STATE` dari dependensi transitif | — | resolved (diterima: dari ML Kit via `mobile_scanner`, izin normal; manifest tidak diubah) | app-v0.1.3 | app-v0.2.0 | [app-v0.2-progress](app/app-v0.2-progress.md) Fase 4 |
| F-APP-12 | Fase 1–3 dikerjakan ganda di branch lain (proses) | — | resolved | app-v0.1.3 | app-v0.1.3 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-13 | Dua test lama mengharap `conflict`, kini `idempotency_conflict` | — | resolved | app-v0.1.4 | app-v0.1.4 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-14 | Nama array riwayat tidak disebut kontrak (`items`) | — | resolved | app-v0.1.4 | app-v0.1.4 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-15 | Kirim ulang sesudah ack hilang tampil ganda | — | resolved | app-v0.1.4 | app-v0.1.4 | [app-v0.1-progress](app/app-v0.1-progress.md), [CHANGELOG](../CHANGELOG.md) |
| F-APP-16 | Rekonsiliasi hanya 2 job riwayat terbaru | — | resolved (diterima) | app-v0.1.4 | app-v0.1.4 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-17 | Penyimpangan wewenang `session_aware_repository.dart` | — | resolved (diterima supervisor) | app-v0.1.4 | app-v0.1.4 | [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-18 | Batas visual pesan owner vs Hyera kurang jelas (UX) | — | resolved | app-v0.1.4 | app-v0.1.5 | [app-v0.1-progress](app/app-v0.1-progress.md), [brief app-v0.1.5](app/agent-prompt-app-v0.1.5.md) |
| F-APP-19 | Enter di keyboard HP menambah baris, bukan kirim (UX) | — | resolved | app-v0.1.4 | app-v0.1.5 | [app-v0.1-progress](app/app-v0.1-progress.md), [brief app-v0.1.5](app/agent-prompt-app-v0.1.5.md) |
| F-APP-20 | Tautan `https` di balasan tidak bisa diketuk | — | resolved | v0.3.7 uji owner | app-v0.1.5 | [v0.3.7-design §B.8](alana/v0.3.7-design.md), [app-v0.1-progress](app/app-v0.1-progress.md) |
| F-APP-21 | Pola `label (https://…)` menampilkan URL mentah | — | resolved | app-v0.1.5 | app-v0.1.5 | [app-v0.1-progress](app/app-v0.1-progress.md), [checklist gate](app/app-v0.1.5-gate-checklist.md) |
| F-APP-22 | `AppConfig.appVersion` masih `app-v0.1.3` | — | resolved | app-v0.1.5 | app-v0.1.5 | [app-v0.1-progress](app/app-v0.1-progress.md), [checklist gate](app/app-v0.1.5-gate-checklist.md) |
| F-APP-23 | "Kirim tanpa kutipan" untuk `404` balasan milik alur Balas (D6) | P3 | resolved | app-v0.2.0 | app-v0.2.1 | [app-v0.2-progress](app/app-v0.2-progress.md) |
| F-APP-24 | Back Android dari Chat menutup App (predictive back Android 16) | P2 | resolved | app-v0.2.0 | app-v0.2.0 | [app-v0.2-progress](app/app-v0.2-progress.md) |
| F-APP-25 | Proses: agen App melewati titik STOP Fase 0 (rencana tidak ditinjau sebelum kode diubah) | P3 | resolved (hasil ditinjau supervisor sebelum merge; brief berikutnya menegaskan STOP Fase 0) | app-v0.2.0 | app-v0.2.0 | laporan supervisor 9 Des 2026 |
| F-APP-26 | `AnimatedSize` kartu status Beranda melempar assertion saat reduced motion (durasi 0; mode debug/test) | P3 | resolved | app-v0.2.1 | app-v0.2.2 | [app-v0.2-progress](app/app-v0.2-progress.md) |
| F-APP-27 | Item riwayat tidak membawa `source_status`: setelah App dibuka ulang, catatan `partial` hilang dan jawaban `error`/`empty_source` ikut diurai | P3 | open (butuh perubahan kontrak) | app-v0.2.2 | — | [app-v0.2-progress](app/app-v0.2-progress.md) |
| F-APP-29 | Proses: APK uji Fase 4 dibangun tanpa `.env.device` sehingga App jalan dalam mode contoh (mock); owner diminta pairing ulang dan kode asli ditolak | P2 | resolved (build ulang fase4b; checklist build: `.env.device` wajib untuk APK owner) | app-v0.3.2 | app-v0.3.2 | [app-v0.3-progress](app/app-v0.3-progress.md) |
| F-APP-30 | Setelah keyboard ditutup dengan Back, tombol kanan tetap Kirim (mic tidak kembali) karena kolom tetap fokus | P2 | resolved | app-v0.3.2 | app-v0.3.2 | [app-v0.3-progress](app/app-v0.3-progress.md) |
| F-APP-31 | More: modul live (Finance) bersubjudul "Segera hadir" karena subjudul hanya membedakan Mode contoh, bukan API ada (S07). Teks keputusan SUP: Finance "Pemasukan, pengeluaran, dan portofolio.", Pengaturan "Akun, perangkat, dan tampilan." Perbaikan oleh agen App di `app-v0.4.1` bersama VD-B37 | P2 | resolved | app-v0.4.0 | app-v0.4.1 | [audit-isi ISI-13/14](proses/audit-isi-2026-12-20.md#32-b--desain-app-vs-app-nyata), [app-v0.4-progress](app/app-v0.4-progress.md), [CHANGELOG](../CHANGELOG.md) |
| F-APP-32 | S08 mengirim 3 baca Finance paralel; gateway membatasi 2 baca bersamaan per perangkat, sehingga baca ketiga dijawab `503` `read_unavailable` + `Retry-After` dan bagian itu gagal dimuat (tanpa ulangan). Perbaikan: App membatasi 2 baca Finance bersamaan (antrean FIFO) dan mengulang satu kali setelah `503` `read_unavailable` dengan `Retry-After` (jeda dari header, bawaan 1 dtk, maks 3 dtk); `503` lain dan `504` tidak diulang | — | resolved | app-v0.4.1 | app-v0.4.1 | [app-v0.4-progress](app/app-v0.4-progress.md), [CHANGELOG](../CHANGELOG.md) |
| F-APP-33 | Test `repository_busy_test.dart` ("3 baca paralel: paling banyak 2 bersamaan") kadang gagal saat suite penuh dijalankan dengan konkurensi bawaan; lulus sendiri dan dengan `-j 2`. Dugaan: jeda waktu nyata 20 ms terlalu pendek. Hanya test, bukan perilaku App | P3 | open | app-v0.4.1 | — | [app-v0.4-progress](app/app-v0.4-progress.md) |

---

## Ringkasan per 29 Desember 2026

Dihitung dari kolom *Status* tabel di atas (kata pertama; `live`, `live-uji-owner`, `ditutup`, `wontfix` dihitung `resolved`).

| Komponen | open | resolved | resolved (menunggu tag) | deferred | perlu verifikasi | backlog | Total |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Alya | 2 | 15 | 0 | 1 | 0 | 0 | 18 |
| Alana | 33 | 59 | 19 | 0 | 1 | 4 | 116 |
| Gateway | 1 | 9 | 0 | 0 | 0 | 0 | 10 |
| App | 2 | 29 | 0 | 1 | 0 | 0 | 32 |

Catatan penomoran: ID terakhir yang terpakai `F-ALANA-116`, `F-GW-10`, `F-APP-33`. **ID berikutnya: `F-ALANA-117`, `F-GW-11`, `F-APP-34`.** `F-ALANA-75` dicadangkan di [uji-live-owner-17-des](astrid/uji-live-owner-17-des.md) dan belum terpakai; `F-APP-28` hanya kandidat, didaftarkan sebagai `F-ALANA-64`. Bila sebuah temuan lintas komponen, pakai ID komponen yang memperbaikinya dan sebut ID terkait.
