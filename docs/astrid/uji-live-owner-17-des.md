# Daftar uji live owner Astrid v0.4.0 — Kamis 17 Desember 2026

Dijalankan owner setelah briefing 07.30 WIB. Tidak ada perubahan workflow selama uji. Versi live yang diuji: Morning Briefing `db1b3b4c`, Personal Assistant `1fee4967`, Astrid Plan `1ba1a2e5`, Project Status `0ddf6085`. Jangan mengubah PA tanpa koordinasi supervisor (sesi v0.3.13 akan mengubah Cluster Finance dan PA); bila PA berubah, catat versi barunya sebelum uji dan ulangi uji 2-3.

Bukti yang dicatat tiap uji: jam kirim (WIB), ringkasan pesan Hyera, hasil (LULUS/GAGAL), ID eksekusi bila ada.

## Uji 1 — Briefing 07.30 WIB (otomatis)

| # | Periksa | Lulus bila |
|---|---|---|
| 1.1 | Pesan tiba 07.30-07.35 WIB, tanpa label UJI | ya |
| 1.2 | Ada sapaan satu kalimat, lalu Agenda, Terlambat, Jatuh tempo hari ini (bila ada), Saran fokus, Ringkasan | ya |
| 1.3 | Saran fokus: maksimal 3 butir, tiap butir ada alasan (terlambat N hari / tenggat hari ini / proyek HYERA prioritas 1) | ya |
| 1.4 | Angka cocok dengan Google Tasks dan Calendar (jumlah tugas terbuka, terlambat) | ya |
| 1.5 | Tidak ada jam atau estimasi karangan; tugas tanpa estimasi tertulis "estimasi belum ada" | ya |
| 1.6 | Tidak ada tugas terblokir di Saran fokus | ya |
| 1.7 | Pesan yang sama muncul di riwayat chat App | ya |
| 1.8 | **Reply ke briefing**: balas pesan briefing dengan "yang nomor 1 sudah selesai" (jangan konfirmasi penulisan bila diminta, cukup lihat bahwa Hyera mengerti tugas nomor 1 dari briefing) | Hyera menyebut tugas yang benar, bukan menebak |
| 1.9 | Eksekusi `HYERA Morning Briefing` 07.30 berstatus sukses; node Record Briefing State tanpa error | ya (supervisor cek) |

## Uji 2 — "tampilkan saran blok waktunya"

Persiapan (chat dengan Hyera, konfirmasi "ya" bila diminta): isi estimasi satu next action registry, contoh "ubah estimasi Rilis app-v0.3.1 jadi 90 menit". Tujuan: ada blok berestimasi.

| # | Langkah | Lulus bila |
|---|---|---|
| 2.1 | Kirim "tampilkan saran blok waktunya" | Muncul bagian "Saran blok waktu (saran, bukan jadwal)" |
| 2.2 | Blok untuk item berestimasi memakai durasi sesuai estimasi (90 mnt), tanpa label "estimasi belum ada" | ya |
| 2.3 | Blok tugas tanpa estimasi berlabel "estimasi belum ada" dan ada catatan "bukan perkiraan durasi" | ya |
| 2.4 | Tidak ada blok sebelum jam sekarang, tidak di 12.00-13.00, tidak lewat 17.00 | ya |
| 2.5 | Ada kalimat "bukan jadwal; belum ditulis ke kalender", dan Calendar tidak berubah | ya |
| 2.6 | Kirim "apa prioritas saya hari ini?" | Jawaban tanpa bagian blok waktu |

## Uji 3 — Acara kalender sungguhan

| # | Langkah | Lulus bila |
|---|---|---|
| 3.1 | Buat acara uji di Google Calendar hari itu, mis. 13.30-14.30, judul "UJI Astrid" (bukan seharian, status sibuk) | - |
| 3.2 | Kirim "tampilkan saran blok waktunya" | Agenda memuat "13:30 UJI Astrid"; tidak ada blok 13.30-14.30; blok tidak mulai kurang dari 10 mnt setelahnya bila berurutan |
| 3.3 | Kapasitas fokus lebih kecil dari uji 2 (waktu acara terpotong) | ya |
| 3.4 | (Opsional) ubah acara jadi "tersedia/transparan" lalu ulangi | Blok boleh melewati jam itu; acara tetap tampil di Agenda |
| 3.5 | **Hapus acara uji** dari kalender | Kalender bersih |

## Setelah uji

- Beri tahu supervisor hasil per nomor (LULUS/GAGAL + catatan). Kegagalan dicatat sebagai temuan (nomor berikutnya F-ALANA-75), tanpa perbaikan sebelum disetujui supervisor.
- Fase 4: pengamatan 7 hari briefing, penilaian owner dicatat harian (isi briefing benar/salah, ada atau tidak yang mengganggu).
- Uji ini juga menutup batas klaim Fase 2-3: acara kalender sungguhan, blok berestimasi, reply ke briefing, dan pengiriman 07.30 sungguhan.
