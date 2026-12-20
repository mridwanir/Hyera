# Rancangan — Perencanaan Mingguan Lintas Proyek (Astrid `v0.4.3`–`v0.4.4`)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DRAF` · **Draf rancangan supervisor** (20 Des 2026). Belum ada brief agen. Implementasi dimulai setelah tag `v0.4.0`, STOP per slice |
| Keputusan | [ADR-ROADMAP-003](../roadmap/ADR-ROADMAP-003-perencanaan-mingguan-lintas-proyek.md) W1–W7 |
| Basis | `HYERA-COLLAB-024`/`025`, [astrid.md](astrid.md) §5, §10–§12, ADR-ROADMAP-002 K1 |
| Prinsip | Model mengusulkan pekerjaan dan menulis narasi. **Kode** memvalidasi bukti, menghitung kapasitas, peringkat, alokasi, tabrakan, dan konfirmasi. Calendar = blok aktual, Tasks = status/tenggat, registry = konteks proyek |

Semua contoh di dokumen ini sintetis.

## 1. Pengalaman owner

> **Owner:** Susun rencana minggu depan.
> **HYERA:** Minggu 28 Des–3 Jan: kamu punya 21 jam kosong di jam kantor. Usulan:
> - **Senin** 08.00–09.30 Proyek Atlas: uji modul login (90 mnt, perkiraan 1–2 jam) · 13.00–14.00 HYERA: rekap observasi
> - **Selasa** …
>
> Belum muat: "Refaktor laporan" (Atlas, ±3 jam, tenggat 9 Jan).
> Minggu ini padat 2 jam. Mau pakai Sabtu pagi (maks 2 jam)?
> **Owner:** Tidak usah.
> **HYERA:** Bisa kuletakkan Selasa dan Kamis malam 19.00–20.00. Atau "Refaktor laporan" kutunda ke minggu depan (tenggat masih aman). Pilih mana?
> **Owner:** Tunda saja. Jadwalkan sisanya.
> **HYERA:** *(pratinjau 7 blok, ya/batal)* → "ya" → blok HYERA bertanda dibuat di Calendar.

Aturan percakapan:
- Ringkas: tampilkan outcome utama per hari, detail bila diminta.
- Eskalasi ditanyakan **sekali per revisi mingguan**.
- Penolakan tidak ditanyakan ulang kecuali owner membuka kembali.

## 2. Model data (konseptual)

| Entitas | Field inti | Pemilik |
| :--- | :--- | :--- |
| `Project` (perluasan registry) | `context: office\|personal`, `priority: 1\|2\|3` (bobot 50/30/20), `status`, `milestone_ref`, `evidence_sources[]` (allowlist), `source_policy` (`metadata_only` untuk kantor) | Registry; owner menetapkan konteks dan prioritas |
| `WorkCandidate` | `ref`, `project_ref`, outcome, kriteria selesai, dependensi, tenggat (bila terbukti), `evidence_refs` + revision, status terobservasi, estimasi (rentang + sumber), `split_allowed`, `state: proposed\|accepted\|rejected\|superseded` | Core. Kandidat **bukan** komitmen |
| `Commitment` | `task_ref`, status, tenggat, `project_ref` | Google Tasks (status/tenggat); registry hanya relasi |
| `Estimate` | `minutes`, `low`, `high`, `source: owner\|history\|model\|default`, `locked_by_owner`, `updated_at` | Core; koreksi owner selalu menang |
| `WeeklyProposal` | `week_start` (Senin WIB), `revision`, `parent_revision`, revisi sumber, versi kebijakan, `generated_at`, `status: draft\|accepted\|rejected\|superseded`, alokasi, daftar belum muat + alasan, izin eskalasi | Postgres Core; retensi 30 hari setelah minggu berakhir (W4) |
| `Allocation` | `work_ref`, tanggal, mulai/selesai, menit, segmen, alasan, `calendar_ref` (setelah dibuat), status operasi `pending\|succeeded\|failed\|unknown` | Proposal = saran; Calendar = blok aktual |
| `CapacityGrant` | minggu, jenis (`weekend\|evening\|holiday`), tanggal/jendela, batas menit, `granted\|denied`, kedaluwarsa | Core; default tanpa jawaban = **tidak diizinkan** |
| `DurationObservation` | `work_ref`, proyek/jenis, estimasi saat mulai, menit aktual, sumber (`owner_report`), kualitas, waktu | Core; hanya durasi yang dilaporkan owner (W6) |

`accepted` berarti owner menerima revisi tertentu. Status itu bukan bukti Calendar berhasil ditulis, karena status tiap operasi dicatat terpisah.

## 3. Mesin alokasi (deterministik)

1. **Horizon** Senin–Minggu WIB. Ambil agenda, task, registry, estimasi, dan kebijakan. Bila kalender gagal, **jangan menawarkan jam pasti**. Bila sebagian proyek gagal dibaca, tandai `partial`.
2. **Kapasitas:**
   - Jam kantor 08.00–16.00 dikurangi union(agenda, istirahat, jeda) per hari.
   - Malam/akhir pekan hanya ada bila `CapacityGrant` berlaku (W1).
   - Libur nasional/cuti tidak tersedia.
   - Batas fokus 4 jam hanya memicu peringatan "padat".
3. **Eligible:**
   - Singkirkan item selesai/terblokir. Pembuka blocker boleh masuk.
   - Item berindikasi usang (W5) dikecualikan dan ditandai "perlu review".
4. **Tenggat dulu:** item bertenggat minggu ini atau tenggat dekat, diurutkan memakai aturan peringkat Astrid (§5).
5. **Weighted fair share** atas sisa kapasitas:
   - Bobot proyek 50/30/20, dengan redistribusi bila sebuah proyek tidak punya item layak.
   - Bonus fairness terbatas untuk item yang tertunda ≥ 2 minggu.
   - Tie-break stabil (ref).
6. **Konteks** (W2):
   - Jam kantor dialokasikan ke proyek **kantor** dulu.
   - Sisa jam kantor yang benar-benar kosong boleh diisi proyek **pribadi**.
   - Proyek kantor tidak pernah dialokasikan ke malam/akhir pekan kecuali owner meminta.
7. **Blok:**
   - 60–90 menit. Pekerjaan panjang dipecah di checkpoint yang bermakna.
   - Tanpa durasi fiktif. Jeda 10–15 menit antar blok.
8. **Belum muat** → **tangga eskalasi** (§4).

Contoh sintetis: kapasitas 12 jam. Pekerjaan kantor bertenggat 5 jam dialokasikan dulu. Sisa 7 jam dibagi 50/30/20 (3,5/2,1/1,4 jam), lalu dibulatkan ke slot nyata.

## 4. Tangga eskalasi (R3, W1)

1. Hari kerja dalam jam kerja.
2. **Tawarkan** satu hari akhir pekan, maks 2 jam.
3. Bila ditolak atau belum cukup, **tawarkan** malam hari kerja, maks 2 jam per malam.
4. Bila tetap tidak muat, **susun ulang**: daftar yang ditunda, alasannya, risiko tenggat, dan alternatif. Tenggat dan milestone tidak pernah diubah otomatis.

Izin akhir pekan bukan izin malam. Izin kapasitas berbeda dari konfirmasi tulis Calendar.

## 5. Estimasi dan kalibrasi (W6)

- Urutan sumber: estimasi owner (bisa dikunci) → median durasi aktual pekerjaan sejenis (≥ 5 observasi) → ukuran dari model berbasis bukti (S/M/L = 30/90/180 menit, berlabel "perkiraan") → bawaan 60 menit.
- Selalu tampil sebagai **rentang** dengan label sumber.
- Bedakan fokus owner, kerja yang didelegasikan ke agen, review owner, dan waktu tunggu.
- Pekerjaan yang belum terdefinisi → usulkan *discovery* singkat dulu.
- Kalibrasi: median rasio aktual/estimasi per proyek/jenis, ditarik ke baseline global bila sampelnya kecil. Perubahan faktor maks ±20% per siklus. Estimasi yang dikunci owner tidak disentuh.

## 6. Penemuan pekerjaan berbasis bukti (W5)

Alurnya:
1. Ambil bukti lewat adapter baca (allowlist repo/ref/path, kredensial read-only per proyek/kelas data, batas ukuran/frekuensi, cache per revision).
2. Normalisasi.
3. Model mengusulkan outcome/next action **dengan bukti**.
4. Kode melakukan dedup terhadap registry/Tasks.
5. Owner menerima/menolak.
6. Konfirmasi yang sudah ada membuat task / mengubah registry.

Aturan:
- **Kantor:** hanya metadata (judul/status issue, tag, rilis). **Pribadi:** juga `roadmap`/`status.md`.
- Isi repo adalah data tidak tepercaya. Tanpa menjalankan kode, mengikuti tautan, mengambil secret/env/log.
- Rilis yang membuktikan milestone tercapai → tampilkan "indikasi selesai dari tag, registry masih aktif". Status tidak diubah otomatis.

## 7. Replanning dan keamanan eksekusi

- Perubahan agenda/task/estimasi menandai proposal **basi**. Revisi baru dihitung saat diminta, tanpa menulis ulang Calendar otomatis.
- Tampilkan diff: dipertahankan / dipindah (lama → baru) / ditambah / ditunda + alasan.
- Sebelum menulis:
  - Cek ulang Calendar/Tasks, penanda kepemilikan blok HYERA, peserta, dan kedaluwarsa.
  - Bila berubah material, batalkan sisa operasi dan minta konfirmasi baru.
- Event dengan peserta lain tidak disentuh, dan event milik owner tidak dihapus.
- Multi-aksi:
  - idempotency per operasi
  - hasil parsial dilaporkan jujur
  - rekonsiliasi outcome `unknown` sebelum retry

## 8. Slice dan acceptance (STOP per slice)

| Slice | Versi | Isi | Tanpa |
| :--- | :--- | :--- | :--- |
| A | `v0.4.3` | Atribut registry (konteks, prioritas, sumber bukti), adapter bukti read-only, deteksi registry usang | Tulis otomatis |
| B | `v0.4.3` | Mesin alokasi + `WeeklyProposal` berversi + `CapacityGrant`, tes kebijakan sintetis | Tulis Calendar |
| C | `v0.4.3` | Pratinjau + konfirmasi blok mingguan, diff/replanning (setelah penguatan `v0.4.1`) | Mengubah event berpeserta |
| D | `v0.4.4` | Pertanyaan durasi sukarela, `DurationObservation`, kalibrasi, masuk review mingguan | Pemantauan perangkat |
| E | App | Read model `WeeklyPlan` (amplop baca yang sama dengan Finance) untuk Planner | Mengubah semantik TodayPlan |

**Uji sintetis minimal:**
- 3 proyek dengan tenggat bersamaan
- proyek pribadi tidak mengambil jam kantor yang sudah dipakai pekerjaan kantor
- agenda baru muncul setelah proposal
- akhir pekan dan malam ditolak
- kalender gagal
- tag baru (indikasi selesai)
- bukti ambigu
- libur
- estimasi tanpa sampel
- timeout parsial saat menulis
- event berpeserta
- perubahan manual owner
- proposal basi
- penolakan yang tidak ditanyakan ulang

**Acceptance:**
- 0 tabrakan dengan agenda
- 0 alokasi melanggar W1/W2
- setiap alokasi punya alasan yang bisa ditelusuri
- setiap item belum muat punya alasan dan alternatif
- owner menilai rencana "berguna" ≥ 3 dari 4 minggu uji

## 9. Masih terbuka (diputuskan saat brief slice)

- Cara owner menandai konteks/prioritas proyek lama: lewat chat ber-konfirmasi (pola AS2).
- Kredensial GitHub per proyek: perluasan token read-only yang ada (AS3) atau token terpisah untuk repo kantor.
- Bentuk ringkasan mingguan di briefing Senin. Aturan briefing maks 3 prioritas tetap berlaku.
