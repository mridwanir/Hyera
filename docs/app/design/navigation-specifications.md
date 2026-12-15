# Navigation & Information Architecture

## Current shell (preserve)
`StatefulShellRoute.indexedStack` with branches Home `/`, Chat `/chat`, Settings `/settings`. Keep `goBranch(index, initialLocation: index == currentIndex)` semantics. `/start` and `/pairing`/`/pairing/scan` outside signed-in shell. `sessionRedirect` remains authoritative; unknown route uses NotFoundScreen. No private data in path/query. On sign-out clear chat and draft state; never allow back navigation to signed-in content.

Mobile: floating capsule with three labeled accessible destinations; icons Home, chat bubble, gear. Selected tint and visible label/indicator, no reliance on color. Radius 32, horizontal inset 20, actual safe area and 48 dp hit targets. May use styled Material NavigationBar wrapped in padded surface; custom widget only if necessary. Avoid overlays blocking content; reserve height and adapt to keyboard. Wide >=840 dp keep NavigationRail, content max 720 dp. Android back closes sheet/keyboard first, then standard router behavior; no surprising exits.

Future Activity/More may replace or augment Settings only when feature readiness and owner review justify fourth tab. Planner, Finance, Knowledge, Projects, Smart Home as secondary modules; do not add disabled blank destinations. Notification bell only if activity endpoint exists; no red dot without actual unread data. Prototype planner/activity sheets are exploration, not official routes. Preserve single-session chat; no unsupported new-chat reset.

## Flows
Startup → session check → pairing or Home. Pairing → scan/manual → enrollment result → Home. Home → Chat (draft in-memory) → submit → job → response; if blocked show explanation. Settings → theme/language change in-place; logout dialog → existing session flow → Pairing. Future confirmation in context of message, not detached arbitrary actions. Future voice modal returns transcript to composer for user review unless contract supports explicit send.

## App v0.2 — Chat layar penuh (R8, permintaan owner 8 Des 2026)

> Sejak `app-design-v2.0`, tombol ← di header Chat diganti keputusan owner 15 Des 2026 (lihat "Header Chat" di bawah). Tabel ini menggambarkan `app-v0.2.x`.

Owner meminta layar Chat seperti WhatsApp/Telegram: **tanpa nav bawah** saat jendela chat terbuka.

| Hal | Aturan |
|---|---|
| Lebar < 840 dp (HP) | Kapsul nav **disembunyikan** selama cabang aktif = Chat (`/chat`), sama seperti saat keyboard terbuka. Tinggi nav dikembalikan ke daftar pesan; kotak tulis duduk di atas safe area bawah. |
| Keluar dari Chat | Header Chat mendapat tombol kembali ← (48 dp, label "Kembali ke Beranda") di kiri avatar. Ketuk → `goBranch(Beranda)`. |
| Back Android / gestur | Urutan: tutup sheet/“Pilih teks” → tutup keyboard → ke Beranda. **Tidak** menutup App dari Chat. Kutipan balasan tidak dibuang oleh back (hanya oleh ✕). |
| Masuk ke Chat | Tetap: tab Chat di nav Beranda/Pengaturan, dan kotak tulis Beranda. |
| State | Cabang tetap `StatefulShellRoute`: posisi gulir, draf, kutipan balasan, dan job berjalan dipertahankan saat keluar-masuk Chat. Polling tidak berhenti karena keluar dari Chat. |
| Lebar ≥ 840 dp | `NavigationRail` **tetap tampil** (ruang cukup; pola dua panel seperti aplikasi chat desktop). |
| Animasi | Nav menghilang/muncul ikut transisi cabang (280 ms, easeOutCubic); reduced motion langsung. |
| Pengaturan dari Chat | Lewat Beranda → Pengaturan (tidak ada menu baru di header v0.2). |

Struktur rute, `goBranch`, dan `sessionRedirect` tidak berubah; ini hanya perubahan tampilan shell. Mengubah baris "Mobile: floating capsule with three labeled destinations" di atas: kapsul tampil di Beranda dan Pengaturan saja.

## Aurora — Intelligence First (`app-design-v2.0` Slice A, revisi owner 13 Des 2026)

Bagian ini **menggantikan** tiga tujuan kapsul di "Current shell" dan sebagian R8. Ini spesifikasi **perilaku**; cara implementasinya ditentukan brief App (lihat kajian kelayakan `app-aurora-feasibility.md`, branch `claude/aurora-feasibility-study-c62740`). Belum diimplementasikan.

### Peta layar

```mermaid
flowchart TD
    start["/start"] --> pairing["Pairing"]
    start --> roots
    subgraph roots["Tujuan akar (dengan nav)"]
      home["Home"]
      planner["Planner"]
      activity["Activity"]
      more["More"]
    end
    more --> fin["Finance"]
    more --> know["Knowledge"]
    more --> goals["Goals & Projects"]
    more --> hist["Action History"]
    more --> settings["Pengaturan"]
    roots -- "tombol HYERA" --> chat["Chat layar penuh (tanpa nav)"]
    home -- "kotak tulis, mic" --> chat
    chat -- "tombol menu" --> drawer["Drawer kiri"]
    share["Menu Bagikan Android"] --> chat
```

### Nav bawah

**Home · Planner · HYERA · Activity · More** (label mengikuti spesifikasi Aurora, tidak diterjemahkan).

- Lima slot selalu ada. Tujuan yang datanya belum ada menampilkan placeholder "Segera hadir" (bukan slot nonaktif).
- HYERA = tombol tengah menonjol (`navCentral` 64 dp), label "HYERA". Ia membuka Chat; tidak pernah berstatus "terpilih". Tahan lama tidak punya fungsi.
- Pengaturan ada di dalam More.
- Label satu baris, tidak dipatah: bila tidak muat (320 dp, teks besar) label diperkecil agar muat; TalkBack membaca nama penuh. Di bawah 360 dp inset kapsul boleh 12 dp.
- Tiap tujuan akar mempertahankan posisi gulirnya. Tidak ada badge tanpa data belum-dibaca nyata (sekarang: tidak ada, termasuk di mode contoh).
- Kapsul tersembunyi saat keyboard terbuka.

### Chat

- Layar penuh **tanpa nav**.
- Keluar dari Chat lewat **Back sistem** (gestur atau tombol navigasi); tujuannya **layar asal** (layar yang terlihat saat Chat dibuka). Tanpa asal (deep link, App dibuka dari menu Bagikan saat mati) → Home.
- Keluar-masuk Chat **tidak mengubah** draf, lampiran yang disiapkan, rekaman yang belum dikirim, kutipan balasan, posisi baca, pill "Pesan baru", job yang berjalan, atau sesi. Tidak ada percakapan baru.
- Tanpa sesi → Pairing. Tidak ada teks pribadi di path/query.

### Header Chat

Tombol menu (48 dp, "Buka menu") di **kiri** · persona `chatAvatar` + "HYERA" di tengah · sisi kanan kosong (penyeimbang 48 dp agar judul tetap di tengah).

**Keputusan owner 15 Des 2026** (menggantikan "← di kiri, menu di kanan"): **tidak ada tombol Kembali yang terlihat** di header Chat. Keluar dari Chat hanya lewat Back sistem; urutannya di tabel Back di bawah. Alasan: tombol di kanan dengan drawer dari kiri dinilai tidak harmonis. Entri drawer tetap berfungsi sebagai navigasi.

### Drawer

- Dari **kiri**, lebar ≤ `drawerMaxWidth` 320 dp, selalu menyisakan ≥ 56 dp scrim. Solid. Bisa digulir.
- Dibuka **hanya** lewat tombol menu (tanpa geser dari tepi: bentrok dengan back gesture dan geser-untuk-balas). Membukanya menutup keyboard; menutupnya tidak memunculkan keyboard lagi.
- Fokus tertahan; saat ditutup fokus kembali ke tombol menu.

| Grup | Entri |
|---|---|
| Sanctuary | Home, Chat, Activity |
| Workspace | Planner, Finance, Knowledge, Goals & Projects |
| System | Action History, Pengaturan |

| Pilihan | Hasil |
|---|---|
| Chat (terpilih) | Drawer tertutup |
| Home, Planner, Activity (tujuan akar) | Drawer tertutup, Chat ditutup, tujuan tampil |
| Finance, Knowledge, Goals & Projects, Action History, Pengaturan (layar detail) | Layar detail tampil; Back kembali ke Chat |

### Layar detail

Finance, Knowledge, Goals & Projects, Action History, Pengaturan: header ← + judul, **tanpa nav**. Back kembali ke layar pembukanya (More, atau Chat lewat drawer).

### Tombol Back Android / predictive back

Berurutan; satu tekan satu langkah.

| # | Keadaan | Back melakukan |
|---|---|---|
| 1 | Sheet, dialog, "Pilih teks", pratinjau lampiran | Menutupnya (= batal/pertahankan) |
| 2 | Drawer terbuka | Menutup drawer |
| 3 | Keyboard terbuka | Menutup keyboard |
| 4 | Sedang merekam | **Menghentikan** rekaman ke keadaan dengar ulang (tidak dibuang, tidak dikirim) |
| 5 | Chat | Ke layar asal; tanpa asal → Home |
| 6 | Layar detail | Ke layar pembukanya |
| 7 | Planner, Activity, More | Ke Home (baru; sebelumnya Back di Pengaturan menutup App) |
| 8 | Home | Keluar App |

Back tidak membuang draf, kutipan, lampiran, atau rekaman selesai. Predictive back diuji di Android 16 untuk baris 1–7 (pelajaran `F-APP-24`).

### Layar lebar (≥ 840 dp)

`NavigationRail`: Home, Planner, HYERA, Activity, More. Di Chat rail tetap tampil (HYERA tersorot), tanpa tombol menu dan tanpa drawer. Layar detail tampil di samping rail.

### Menu Bagikan (D10)

Masuk ke Chat dengan teks/lampiran disiapkan; tidak pernah mengirim. Asal = layar yang terlihat bila App sudah hidup, selain itu Home. Rincian: `screen-specifications.md` §D10.

### Hubungan dengan keputusan lama

| Lama | Sekarang |
|---|---|
| R8: tanpa nav di Chat HP; rail di lebar | **Tetap** |
| R8: ← dan back → Beranda; label "Kembali ke Beranda" | **Diubah:** tanpa tombol ← (owner 15 Des 2026); Back sistem → layar asal (VQA-41) |
| R8: tidak ada menu baru di header | **Diubah:** tombol menu (drawer) di kiri. VD-B20 selesai di desain |
| Kapsul: Beranda, Chat, Pengaturan | Home, Planner, HYERA, Activity, More; Pengaturan di More |
| "Quick menu v0.2" di spec Aurora §5 | Tidak ada di paket desain maupun header Chat App; tidak ada yang dipertahankan |

### Planner dan Activity (Slice B)

| Dari | Aksi | Tujuan | Back |
|---|---|---|---|
| Planner | ketuk tugas | S05a Detail tugas (tanpa nav) | ke Planner, segmen dan posisi gulir tetap |
| Planner | Proyek | Goals & Projects | ke Planner |
| Planner, detail tugas | Tambah/Bahas di Chat | Chat, fokus kotak tulis | ke layar asal |
| Activity | ketuk kartu | S06a Detail aktivitas | ke Activity, filter dan posisi tetap |
| S06a | Buka (kartu) di Chat | Chat digulir ke pesan atau kartu itu | ke S06a |

Catatan: "posisi baca" Chat tidak diubah oleh navigasi biasa; hanya deep link "Buka di Chat" yang menggulir ke pesan tujuan.

### Kluster (Slice C)

| Dari | Aksi | Tujuan | Back |
|---|---|---|---|
| More | ketuk modul | S08–S11 atau Pengaturan (tanpa nav) | ke More |
| S08 / S09 / S10 / S11 | ketuk baris | detail item (S08a–S11a) | ke daftar modul; periode, kueri, dan posisi tetap |
| detail item | Bahas di Chat / Lihat di Chat | Chat | ke detail item |
| Planner | Proyek | S10 | ke Planner |

Keluar dari Finance menutup kembali nominal. Detail item dan Chat di atasnya tidak dihitung "keluar".
