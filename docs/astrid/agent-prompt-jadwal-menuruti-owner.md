# Brief agen workflow — Astrid tahap 1: jadwal menuruti owner

> Status brief: `SIAP` (29 Desember 2026, ditulis supervisor; lingkup disetujui owner 29 Des 2026). Task `WF-JADWAL-01`. Temuan: `F-ALANA-109`, `F-ALANA-110`, `F-ALANA-112`, `F-ALANA-116`. Tahap 2 (`F-ALANA-111`, `113`, `114`) **di luar** brief ini.

## 1. Tujuan

Owner menyebut satu hal, HYERA menjadwalkan **hal itu**, pada **jam itu**, dan memberi tahu bila bentrok. Satu "ya" menjalankan semuanya.

Contoh target (sintetis):

> Owner: "jadwalin Kamis, coba layanan pembayaran, sekitar jam 9"
> HYERA: Aku jadwalkan Kamis, 14 Jan: • 09.00–10.00 Coba layanan pembayaran. Balas ya atau batal.

> Owner: "aku ada rapat evaluasi jam 9 sampai 11" (belum ada di Calendar; ada blok 09.00–10.00)
> HYERA: Aku tambahkan hari ini: • 09.00–11.00 Rapat evaluasi. Aku geser: • Susun laporan: 09.00–10.00 jadi 11.10–12.00 … Balas ya atau batal.

## 2. Akar masalah (diperiksa supervisor 29 Des 2026)

| Temuan | Akar | Bukti |
| :--- | :--- | :--- |
| 109 | `daily_plan` tidak punya input untuk hal baru. Dengan `blok=true` tanpa `urutan`, `buildPlan` mengambil lima tugas teratas (`unsched.slice(0, MAX_OFFERS)`), dan prompt PA mewajibkan **semua** tawaran itu dikirim ke Calendar | Eksekusi PA `5099`: owner menyebut satu hal, model hanya bisa mengirim `{blok, tanggal_jadwal}`, tiga tugas lain ditawarkan. `5115` mengulanginya. Bila judul diisi di `urutan`, hasilnya hanya `order_unmatched` |
| 112 | Tidak ada input jam. `placeQueue` selalu memakai celah pertama sejak `work_start` | Kode; chat 21 Des: "sekitar jam 9" menjadi 08.00 |
| 110 | (a) Penyesuaian acara (`ov_*`) hanya untuk event yang sudah ada di Calendar; acara yang diceritakan tidak punya jalan masuk. (b) Tidak ada input "tata ulang", sehingga permintaan itu jatuh ke `blok=true` dan menambah blok baru | Kode; chat 21 Des |
| 116 | Tabrakan tidak pernah dihitung untuk jadwal yang sudah ada maupun jadwal yang akan dibuat. `Create Calendar Event` hanya mencari judul + jam yang sama | Eksekusi `5118`: pratinjau 08.00–12.00 di atas tiga blok 08.00–11.20 tanpa peringatan |

Pengulangan offline (sintetis) dengan `tests/alana/astrid_core.js` menghasilkan gejala 109 dan 116 yang sama. Eksekusi 21 Des sudah terhapus; bukti hari itu hanya dari chat.

## 3. Perilaku yang diminta

### J1 — Hal yang disebut owner

Input baru `daily_plan` (nama boleh disesuaikan di Fase 0): `judul`, `jam_mulai`, `jam_selesai` (HH:MM), `durasi` (menit), `sekitar` (true/false), `jenis` (`kerja` | `acara`), `lingkup`. Hari tetap memakai `tanggal_jadwal`. Satu hal per pemanggilan.

| Keadaan | Hasil |
| :--- | :--- |
| Judul cocok dengan tepat satu tugas terbuka | Pakai tugas itu (judul dan estimasinya) |
| Judul tidak cocok | Hal baru. **Tidak** membuat Google Task dan tidak menyuruh owner membuatnya |
| Judul cocok dengan beberapa tugas | Tanyakan yang mana |
| `judul` diisi | Hanya hal itu yang ditawarkan. Tugas lain tidak pernah ikut |
| `blok=true` tanpa `judul`, tanpa `urutan`, dan `lingkup` bukan `semua` | **Tidak ada tawaran**; kembalikan status "sebutkan hal yang dijadwalkan". Penjagaan ini di kode, bukan hanya di prompt |
| `lingkup=semua` ("jadwalkan semua tugasku", "kasih saran fokus") | Perilaku lima tugas teratas seperti sekarang |

### J2 — Jam yang disebut owner

- Jam pasti ("jam 9", "jam 19–21"): pakai persis, termasuk di luar jam kantor, jam istirahat, akhir pekan, dan libur. Bila bertabrakan, tetap tampilkan jam itu **beserta** bentroknya (J4); jangan digeser diam-diam.
- "Sekitar jam 9": 09.00 bila kosong. Bila tidak, celah terdekat yang muat dalam ±60 menit, dan sebut alasannya. Bila tidak ada, tanyakan.
- Tanpa jam: celah pertama yang muat, seperti sekarang.
- Durasi: jam selesai → `durasi` → estimasi tugas → 60 menit. Hal dengan jam pasti tidak dipecah menjadi beberapa sesi.
- Jam sudah lewat hari ini, atau selesai sebelum mulai: tanyakan, jangan pindah hari sendiri.

### J3 — Acara yang diceritakan owner

- Owner menyebut acaranya sendiri dengan **hari dan jam mulai yang jelas**, untuk hari ini atau nanti, dan acara itu belum ada di Calendar → siapkan pratinjau untuk memasukkannya (`jenis=acara`, bukan blok HYERA). Jam selesai yang tidak disebut = 60 menit dan ditulis sebagai perkiraan.
- Tanpa jam: paling banyak satu pertanyaan singkat soal jam. Cerita tentang hal yang sudah lewat, pengandaian, atau acara orang lain: tidak ditawarkan.
- "Rapatnya selesai jam 12", sedangkan acaranya tidak ada di Calendar (`override.status = not_found`): pakai judul dan jam mulai dari percakapan, lalu perlakukan sebagai acara baru dengan jam selesai itu. Bila jam mulainya tidak diketahui, tanyakan sekali.
- Ini pengecualian sempit untuk aturan INISIATIF di prompt PA butir 15. Pertanyaan agenda biasa tetap dijawab linimasa saja.

### J4 — Bentrok dan tata ulang

- `buildPlan` mengeluarkan `conflicts[]` untuk hari yang dibahas: pasangan acara yang bertabrakan, termasuk dengan hal yang akan dibuat. Teks memuat satu baris per bentrok. Event `transparent`, dibatalkan, usang, atau seharian tidak dihitung. Bersentuhan di ujung (10.00 dan 10.00) bukan bentrok.
- Input baru `tata_ulang=true` untuk "atur ulang biar ga bentrok" atau "yang lain geser juga". Hasilnya **hanya** pemindahan acara yang bertabrakan; tidak pernah menambah blok baru.
- Yang boleh diusulkan geser: blok HYERA. Acara owner sendiri yang bukan blok: hanya bila owner menyebutnya atau meminta "agenda lain juga". Acara berpeserta lain: tidak pernah.
- Yang tetap di tempat: hal yang baru disebut owner, lalu acara berpeserta, lalu acara lain, lalu blok HYERA.
- Memakai lagi perhitungan `impactOf`. Bila tidak ada bentrok, katakan tidak ada bentrok dan jangan mengusulkan apa pun.

### J5 — Satu "ya" untuk buat dan geser

Sekarang membuat event dan menggeser event memakai dua jenis konfirmasi yang saling memblokir (`blocked_existing_pending`). Rancangan yang disarankan:

1. `Hyera Tool - Update Calendar Event` mendapat `action=create` (judul, start, end, `blok`), ditahan di konfirmasi `update_calendar_event` yang sama dengan `move`. Selalu ditahan, tidak pernah langsung menulis.
2. `daily_plan` mengeluarkan `calendar_actions[]` (`create`/`move`, jam ISO). PA memanggil `update_calendar_event` sekali per item di giliran yang sama. Hal baru **tidak** lewat cluster Workspace.
3. Saat "ya": jalankan `create` tanpa dobel walau dicoba ulang (mis. id event tetap yang diturunkan dari id konfirmasi dan kunci item), dan `move` dengan pemeriksaan ulang seperti sekarang. Kegagalan satu item dilaporkan per item.
4. `create` dengan `blok=true` memakai penanda, deskripsi, dan pengingat yang sama dengan `Create Calendar Event` (F-ALANA-82, F-ALANA-90).
5. `Compose Preview Reply` menampilkan `create` dan `move` dalam satu pratinjau.

Bila Fase 0 menemukan cara yang lebih sederhana dengan hasil sama, usulkan di STOP 1. Jalur lama untuk `lingkup=semua` dan `urutan` boleh tetap lewat cluster Workspace.

## 4. Keadaan awal dan rollback

| Workflow | ID | Versi live = rollback |
| :--- | :--- | :--- |
| Hyera Personal Assistant | `IPG2nNtxD2szLLGq` | `a8a15d49-4d08-495a-b332-1871eeb6b017` |
| Hyera Tool - Astrid Plan | `luJ0vCTpIoqXiFbC` | `49bb8706-4dac-4b47-85d9-36ef8984c878` |
| Hyera Tool - Update Calendar Event | `21zTStOCBWFoSEgi` | `f7417f7d-8c1f-4c2c-a755-5298447e2059` |

Bila salah satu versi live berbeda saat mulai atau berubah saat bekerja: **STOP** dan lapor. `workflows/hyera_personal_assistant.json` di repo masih versi sebelum perapian (`fd57f183…`); untuk PA, baca dari n8n.

## 5. Batas

- Hanya tiga workflow di §4, `tests/alana/astrid_core.js`, `tests/alana/compose_preview.js`, dan tesnya. Bila `Create Calendar Event` atau cluster Workspace ternyata harus diubah: jelaskan di STOP 1 dulu.
- **Morning Briefing memakai Astrid Plan yang sama.** Keluaran untuk `mode:briefing` dan untuk panggilan tanpa input baru harus identik dengan sekarang, kecuali tambahan field `conflicts`. Baris bentrok di teks boleh muncul di jawaban agenda, tidak di briefing (itu tahap 2).
- Tidak ada penulisan Calendar tanpa "ya". Acara berpeserta lain tidak pernah diubah. Tidak ada migrasi; bila ternyata perlu, STOP.
- Kode di repo adalah sumber; kode di node disalin dari sana. Perbedaan yang sudah ada (komentar, `BUL`/`EN`) boleh.
- `update_workflow` lewat MCP: jangan `addNode` untuk memindahkan node; periksa pengaturan node sesudah setiap perubahan. Node baru di PA masuk ke kotak labelnya dan tidak bertumpuk.
- Jangan mengubah `workflows/*.json` di laptop. Commit lokal di branch `fix/astrid-jadwal` dari `origin/main`; tidak push, merge, atau tag.
- Isi chat owner tidak dimasukkan ke tes, dokumen, atau commit. Semua fixture sintetis.
- Masalah lain yang ditemukan: catat di laporan, jangan diperbaiki.

## 6. Uji

**Offline (0 panggilan model), tambahkan ke tes yang ada; semua tes lama tetap lulus:**

1. Hal baru + hari, tanpa jam; hal baru + jam pasti; "sekitar" kosong, terisi, dan tanpa celah; jam malam; Sabtu dan libur.
2. `judul` diisi saat ada banyak tugas terbuka → hanya satu tawaran. `blok=true` saja → nol tawaran. `lingkup=semua` → sama dengan keluaran sekarang.
3. Judul cocok satu tugas, cocok beberapa, tidak cocok.
4. Bentrok: dua acara, acara dengan blok, bersentuhan di ujung, `transparent`, seharian, tiga acara bertumpuk.
5. Tata ulang: blok digeser tanpa tabrakan baru; acara berpeserta tidak bergerak; tidak muat hari itu; tidak ada bentrok → nol aksi. Uji acak minimal 300 skenario: tidak ada `create` tambahan dan tidak ada tabrakan baru.
6. Acara baru + blok tertabrak → `calendar_actions` berisi satu `create` dan `move` yang benar.
7. Paritas briefing dan panggilan lama: bandingkan keluaran sebelum dan sesudah pada fixture yang sama.
8. Pratinjau: hanya `create`, hanya `move`, campuran, dan campuran beda hari.

**Harness `OpenAI - uji agen`, satu kasus per jalan, maksimal 12 panggilan model:** (1) hal baru + hari; (2) "sekitar jam 9"; (3) jam pasti yang bertabrakan; (4) "aku ada rapat jam 9 sampai 11"; (5) "atur ulang biar ga bentrok"; (6) "agenda aku hari ini apa?" → linimasa, tanpa pratinjau; (7) cerita acara yang sudah lewat → tanpa pratinjau. Bila batas habis sebelum semua lulus: STOP, jangan menambah sendiri.

**Calendar nyata:** hanya event uji berawalan `UJI-JADWAL` di tanggal yang kosong. Uji `create` + `move` + "ya", "batal", dan "ya" dua kali (tidak dobel). Hapus hanya event uji itu dan buktikan sudah hilang.

## 7. Alur dan STOP

1. **Fase 0 (baca saja):** periksa §2 dan §4, tulis rencana singkat: input final, aliran J5, node yang disentuh, urutan publish, risiko. → **STOP 1**, supervisor memeriksa.
2. **Fase 1:** `astrid_core.js`, `compose_preview.js`, dan tes offline. Commit lokal. → **STOP 2**, supervisor menjalankan ulang tes.
3. **Fase 2:** draf ketiga workflow, lalu harness. PA tidak dipublish dulu. → **STOP 3**, supervisor memeriksa diff dan hasil harness.
4. **Fase 3:** setelah supervisor menyatakan lulus dan izin owner ada di sesi: publish berurutan **Astrid Plan → Update Calendar Event → PA**, lalu uji Calendar nyata. Bila satu gagal, kembalikan ketiganya dengan urutan terbalik. → **STOP 4**, laporan akhir dan daftar uji owner.

## 8. Selesai bila

- Semua tes offline lulus dan diulang supervisor; tujuh kasus harness lulus.
- Pada pemakaian nyata owner: hal yang disebut masuk pada jam yang disebut, dan bentrok disebutkan. Owner tidak wajib menjalankan daftar uji; supervisor memeriksa log pemakaian.
- Laporan memuat versi lama dan baru, cara rollback, dan jumlah panggilan model. Status temuan diperbarui supervisor.
