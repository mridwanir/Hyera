# ADR-ROADMAP-003 — Perencanaan Mingguan Lintas Proyek

| Atribut | Keterangan |
| :--- | :--- |
| Status | **Accepted** (keputusan owner 20 Desember 2026) |
| Sumber | Permintaan owner 20 Des 2026 (percakapan App + koreksi R3–R5), `HYERA-COLLAB-024` (kebutuhan dan pertanyaan supervisor), `HYERA-COLLAB-025` (kajian System Architect, non-binding) |
| Rancangan | [astrid/weekly-planning-design.md](../astrid/weekly-planning-design.md) |
| Terkait | [ADR-ROADMAP-001](ADR-ROADMAP-001-percepatan-dan-capability-mapping.md) (Astrid), [ADR-ROADMAP-002](ADR-ROADMAP-002-read-model-dan-app-first.md) K1 (batas tulis Calendar), [astrid.md](../astrid/astrid.md) §10–§12 |

## Konteks

Pada 20 Des 2026, owner meminta lewat App: "susun apa yang perlu aku kerjakan di proyek HYERA minggu depan". HYERA hanya membaca registry (1 item), tanpa rincian, estimasi, atau pembagian hari. Briefing juga memuat prioritas usang, karena registry tidak ikut berubah saat ada rilis.

Owner menginginkan HYERA berperan sebagai **perencana kerja mingguan lintas proyek**:
- merekomendasikan pekerjaan dan menawarkan alokasi hari serta jam,
- mendukung banyak proyek, dengan label pribadi/kantor,
- naik bertahap bila minggu terlalu padat,
- memakai perkiraan waktu yang membaik seiring waktu.

## Kebutuhan owner (R1–R7)

1. Rencana proyek berisi rekomendasi pekerjaan dan **alokasi per hari/jam** sebagai usulan. Calendar baru ditulis setelah "ya".
2. Banyak proyek, dengan prioritas dan time blocking lintas proyek.
3. Tangga eskalasi: hari kerja dalam jam kerja → **tawarkan** Sabtu/Minggu → bila ditolak, malam hari kerja → bila tetap tidak mungkin, **susun ulang** dengan alasan.
4. Setiap proyek diberi label owner: **kantor** (08.00–16.00) atau **pribadi**.
5. Proyek pribadi boleh mengisi jam kantor yang belum terisi pekerjaan kantor prioritas.
6. Pekerjaan diusulkan dari keadaan proyek yang nyata (repo/roadmap/status), bukan hanya registry manual.
7. Perkiraan waktu membaik dari pengalaman.

## Keputusan

| # | Hal | Keputusan owner (20 Des 2026) |
| :--- | :--- | :--- |
| W1 | Batas waktu | Jam kantor 08.00–16.00 Senin–Jumat, istirahat 12.00–13.00, jeda 10–15 menit (astrid §12). Batas fokus 4 jam/hari hanya **peringatan padat**, bukan larangan. Blok bawaan 60–90 menit. Malam maks **2 jam** (19.00–21.00) dan tetap tunduk peringatan fokus harian. Akhir pekan maks **2 jam pada satu hari** yang dipilih, dengan satu hari istirahat penuh. Libur nasional/cuti tidak tersedia kecuali izin eksplisit. Makan, jeda, dan istirahat tidak pernah dipangkas untuk memadatkan |
| W2 | Proyek pribadi di jam kantor | **Cukup label proyek pribadi/kantor** (tanpa tanda tambahan per proyek). Proyek pribadi boleh mengisi jam kantor yang benar-benar kosong setelah pekerjaan kantor prioritas teralokasi. HYERA tidak memakai data, akun, atau sumber daya kantor untuk proyek pribadi |
| W3 | Bobot prioritas | Prioritas proyek 1/2/3 = bobot **50/30/20** untuk sisa kapasitas setelah tenggat. Ada **bonus fairness terbatas** untuk item yang lama tertunda, tanpa melampaui tenggat. Bobot bukan jaminan jam, dan tidak ada utang jam lintas minggu |
| W4 | Penyimpanan rencana | Rencana mingguan yang **diperlihatkan** ke owner disimpan berversi (draft/diterima/ditolak/digantikan), dengan retensi **30 hari** setelah minggu berakhir. Ini perubahan eksplisit atas aturan "saran tidak disimpan" (astrid §10), **khusus** rencana mingguan. Rencana harian tetap dihitung ulang |
| W5 | Sumber bukti | Repo yang diizinkan (allowlist), baca saja. **Repo kantor: hanya metadata** (judul dan status issue, tag, rilis), tanpa isi kode atau dokumen. Repo pribadi boleh membaca roadmap dan status. Isi repo adalah data, bukan instruksi. Item yang terbukti usang hanya **dikecualikan dari rekomendasi** dan ditandai "indikasi selesai", tanpa menutup task atau proyek otomatis |
| W6 | Durasi aktual | Dicatat **sukarela**: satu pertanyaan singkat saat tugas selesai atau saat check-in (boleh dilewati). Blok yang selesai **bukan** bukti durasi. Kalibrasi baru dipakai setelah ≥ 5 observasi valid per jenis/proyek, dengan perubahan faktor yang dibatasi |
| W7 | Penempatan | Keluarga **Astrid**. `v0.4.1` tetap Calendar Conflict & Time Blocking. Perencanaan mingguan masuk **`v0.4.3`** (slice A–C) dan **`v0.4.4`** (slice D, terkait review mingguan). Read model App (slice E) mengikuti App track. Dikerjakan **setelah tag `v0.4.0`**, STOP per slice. Usulan `v0.5.0` dari 025 ditolak karena `v0.5` adalah codename Aurel |

## Konsekuensi

- Tidak ada perubahan workflow PA/briefing selama observasi Astrid (21–27 Des). Selama itu hanya rancangan dan fixture sintetis yang boleh disiapkan.
- Finance (`app-v0.4.0`), read model TodayPlan/Upcoming/ProjectSummary, dan desain FCM tidak menunggu fitur ini.
- Ada kebutuhan baru: kredensial GitHub read-only per proyek/kelas data (W5), dan tabel Core untuk proposal mingguan serta observasi durasi (W4, W6).
- Registry perlu atribut baru: konteks pribadi/kantor dan bobot prioritas.
