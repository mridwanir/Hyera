# HYERA App v0.2 — Ruang Lingkup (rekonsiliasi roadmap)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 9–13 Des 2026 (tag `app-v0.2.0`–`app-v0.2.2`) · **Disetujui owner 8 Desember 2026 (S1–S5).** Tabel App v0.2 lama di [roadmap/app-track.md](../roadmap/app-track.md) §15.5 sudah diganti tautan ke dokumen ini. Desain: [agent-prompt-app-design-v0.2.md](agent-prompt-app-design-v0.2.md). |
| Baseline | `app-v0.1.5` + `gateway-v0.2.0` + Core `v0.3.7` |
| Pelaksana | Agen desain App (rancangan layar, `docs/app/design/`) → agen App (Flutter). Perubahan gateway/Core oleh supervisor atau agen workflow. |

## 1. Kenapa perlu direkonsiliasi

Roadmap App v0.2 (dulu `versioning.md` §15.5, kini [roadmap/app-track.md](../roadmap/app-track.md)) ditulis 30 November 2026, sebelum chat App ada. Sebagian besar isinya sudah dikerjakan lebih awal di `app-v0.1.4`/`v0.1.5` karena gate keamanan membutuhkannya.

| Rencana lama | Isi | Kondisi sekarang |
| :--- | :--- | :--- |
| `app-v0.2.0` | Chat teks ke gateway, job `202`, polling, error/timeout | ✅ Sudah (`app-v0.1.4`) |
| `app-v0.2.1` | Riwayat berhalaman, urutan pesan, reconnect tanpa kirim ulang | ✅ Sebagian besar (`app-v0.1.4`, G05/G08). Status kirim per pesan dan "kirim ulang" belum. |
| `app-v0.2.2` | Satu identitas & satu memori dengan Telegram | ✅ Sudah (GW4, ADR-APP-003) |
| `app-v0.2.3` | Tool tulis lewat policy, konfirmasi, idempotensi lintas channel | ✅ Sudah (kartu Ya/Batal, rute langsung `F-ALANA-46`, S2 0 duplikat) |
| `app-v0.2.4` | Balas pesan tertentu, referensi global, kedaluwarsa/ambigu | ⚠️ Kontrak ada (`reply_to_message_id`), dipakai hanya oleh tombol konfirmasi. Belum ada UI "balas pesan ini". |
| `app-v0.2.5` | Gate lintas channel, audit performa, rollback | ⏳ Belum |

Yang **belum ada** di App hari ini: status kirim per pesan dan kirim ulang yang aman, salin teks, balas pesan tertentu, tampilan sumber (sitasi) untuk jawaban dokumen, pengaturan tema yang tersimpan, APK bertanda tangan rilis. Pesan Telegram dan pesan proaktif (briefing, check-in) **tidak** tampil di App, karena riwayat App hanya memuat percakapan dari App.

## 2. Usulan App v0.2 baru

| Rilis | Isi | Selesai bila |
| :--- | :--- | :--- |
| `app-v0.2.0` — Chat yang andal | Status per pesan (terkirim / diproses / gagal), **kirim ulang** dengan `Idempotency-Key` yang sama (tidak membuat aksi ganda), pesan gagal tidak hilang dari layar, salin teks jawaban, posisi baca dipertahankan + penanda "pesan baru". APK ditandatangani kunci rilis (`F-APP-04`), izin `ACCESS_NETWORK_STATE` ditelusuri (`F-APP-11`). | Uji HP: mode pesawat saat kirim → gagal tampil → kirim ulang → satu jawaban, satu aksi. 0 duplikat di `hyera_action_log`. |
| `app-v0.2.1` — Balas pesan tertentu | Geser/tahan pesan HYERA → "Balas"; kutipan kecil di atas kotak tulis; dikirim sebagai `reply_to_message_id`. Core menerima konteks balasan seperti di Telegram (`[Konteks balasan]`), termasuk "ubah yang tadi" untuk transaksi/tugas. | "Pindahkan yang ini ke besok" sebagai balasan ke pesan tugas mengubah tugas yang benar; balasan ke pesan lama/kedaluwarsa dijawab jujur. Kontrak gateway tidak berubah (field sudah ada); perubahan Core bila konteks balasan App belum diteruskan. |
| `app-v0.2.2` — Jawaban dengan sumber | Setelah Core `v0.3.8` dirilis: sitasi `[nama file, hlm]` di jawaban tampil sebagai chip sumber yang rapi (teks biasa tetap terbaca bila format tidak dikenali). Tautan Drive tetap seperti `app-v0.1.5`. | Jawaban RAG di App menampilkan sumber yang sama dengan Telegram; tidak ada id Drive mentah. |
| `app-v0.2.3` — Gate App v0.2 | Regresi Telegram 11 baseline + App, audit performa (waktu buka, waktu jawab), rollback tertulis, matrix kompatibilitas. | 0 P0/P1; APK rilis bertanda tangan terpasang di HP owner. |

## 3. Di luar App v0.2 (dipindah)

| Fitur | Ke mana | Alasan |
| :--- | :--- | :--- |
| Pesan Telegram & pesan proaktif tampil di App, notifikasi | App v0.4 (`notification_outbox`, FCM); kini `app-v0.5.0` (keputusan owner 20 Des 2026, [app-track §15.5](../roadmap/app-track.md#155-detailed-app-roadmap-v01v05)) | Butuh outbox dan push; ADR-APP-005 sudah menundanya. |
| Lampiran file/foto, suara | App v0.3 | Butuh kontrak upload dan izin baru. |
| Layar Knowledge terpisah (daftar dokumen, cari) | Ditinjau setelah `v0.3.8` dipakai | Di v0.2 cukup lewat chat + chip sumber. |
| Bahasa Inggris (lokalisasi, VD-B03) | Backlog | Owner memakai Bahasa Indonesia. |

## 4. Keputusan owner (disetujui 8 Desember 2026)

| # | Keputusan | Disetujui |
| :--- | :--- | :--- |
| S1 | Urutan rilis §2 | Setuju: andal → balas pesan → sumber → gate. |
| S2 | Pesan Telegram/proaktif di App | Tunda ke App v0.4 (§3). |
| S3 | Kunci tanda tangan rilis (`F-APP-04`) | Owner membuat keystore sekali dan menyimpannya di luar repo (panduan ditulis di brief `app-v0.2.0`). Masuk `app-v0.2.0`. |
| S4 | Simpan pilihan tema (VD-B04) | Masuk `app-v0.2.0` bila tidak butuh dependensi baru; bila butuh, ditanyakan saat brief. |
| S5 | Agen desain App | Mulai dari §2: status pesan & kirim ulang, salin, "balas" + kutipan, chip sumber. Hasil di `docs/app/design/` + prototipe HTML; tanpa kode Flutter. |
