# Navigation & Information Architecture

## Current shell (preserve)
`StatefulShellRoute.indexedStack` with branches Home `/`, Chat `/chat`, Settings `/settings`. Keep `goBranch(index, initialLocation: index == currentIndex)` semantics. `/start` and `/pairing`/`/pairing/scan` outside signed-in shell. `sessionRedirect` remains authoritative; unknown route uses NotFoundScreen. No private data in path/query. On sign-out clear chat and draft state; never allow back navigation to signed-in content.

Mobile: floating capsule with three labeled accessible destinations; icons Home, chat bubble, gear. Selected tint and visible label/indicator, no reliance on color. Radius 32, horizontal inset 20, actual safe area and 48 dp hit targets. May use styled Material NavigationBar wrapped in padded surface; custom widget only if necessary. Avoid overlays blocking content; reserve height and adapt to keyboard. Wide >=840 dp keep NavigationRail, content max 720 dp. Android back closes sheet/keyboard first, then standard router behavior; no surprising exits.

Future Activity/More may replace or augment Settings only when feature readiness and owner review justify fourth tab. Planner, Finance, Knowledge, Projects, Smart Home as secondary modules; do not add disabled blank destinations. Notification bell only if activity endpoint exists; no red dot without actual unread data. Prototype planner/activity sheets are exploration, not official routes. Preserve single-session chat; no unsupported new-chat reset.

## Flows
Startup → session check → pairing or Home. Pairing → scan/manual → enrollment result → Home. Home → Chat (draft in-memory) → submit → job → response; if blocked show explanation. Settings → theme/language change in-place; logout dialog → existing session flow → Pairing. Future confirmation in context of message, not detached arbitrary actions. Future voice modal returns transcript to composer for user review unless contract supports explicit send.

## App v0.2 — Chat layar penuh (R8, permintaan owner 8 Des 2026)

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

## Aurora — Intelligence First (`app-design-v2.0` Slice A, 13 Des 2026)

Bagian ini **menggantikan** tiga tujuan kapsul di "Current shell" dan sebagian R8. Keputusan owner/supervisor 13 Des 2026: Back dari Chat ke layar asal; nav produksi Beranda · HYERA · Pengaturan; Planner dan Activity disembunyikan; "Lainnya" menunggu isi. Belum diimplementasikan.

### Peta layar

```mermaid
flowchart TD
    start["/start"] --> pairing["/pairing, /pairing/scan"]
    start --> shell
    subgraph shell["Root shell (dengan nav)"]
      home["Beranda /"]
      settings["Pengaturan /settings"]
      later["Rencana · Aktivitas · Lainnya (belum ada di produksi)"]
    end
    home -- "tombol HYERA, kotak tulis, mic" --> chat["Chat /chat (di atas shell, tanpa nav)"]
    settings -- "tombol HYERA" --> chat
    chat -- "tombol menu" --> drawer["Drawer kiri"]
    drawer --> home
    drawer --> settings
    share["Menu Bagikan Android"] --> chat
```

### Nav bawah

| Varian | Slot (kiri → kanan) |
|---|---|
| **Produksi sekarang** | Beranda · **HYERA** · Pengaturan |
| Setelah semua modul live (hanya prototipe "Demo") | Beranda · Rencana · **HYERA** · Aktivitas · Lainnya |

- HYERA = tombol tengah menonjol (`navCentral` 64 dp), label "HYERA", bukan tab: tidak pernah berstatus "terpilih". Ketuk → Chat. Tahan lama tidak punya fungsi.
- Slot yang belum live **tidak dibuat** (bukan nonaktif). Modul masuk slot hanya bila kontraknya live; "Lainnya" menggantikan slot Pengaturan saat ada isi kedua.
- Tujuan akar mempertahankan state (`StatefulShellRoute.indexedStack`), semantik `goBranch` tetap. Badge hanya dari data belum-dibaca nyata (sekarang: tidak ada).
- Kapsul tersembunyi saat keyboard terbuka (tetap).

### Rute Chat

- Chat adalah rute di atas shell (bukan cabang). State Chat (draf, lampiran, kutipan, posisi baca, job) hidup di luar layar sehingga bertahan saat Chat ditutup dan dibuka lagi.
- **Layar asal** = tujuan akar yang terlihat saat Chat dibuka. Tanpa asal (deep link, App dibuka dari menu Bagikan saat mati) = Beranda.
- `sessionRedirect` tetap berlaku: tanpa sesi, `/chat` → Pairing. Tidak ada teks pribadi di path/query.

### Header Chat

← (48 dp, label **"Kembali"**) · persona `chatAvatar` + "HYERA" di tengah · tombol menu (48 dp, label "Buka menu") di kanan.

### Drawer

- Dari **kiri**, lebar ≤ `drawerMaxWidth` 320 dp dan selalu menyisakan ≥ 56 dp scrim. Solid `surface`. Bisa digulir.
- Dibuka **hanya** lewat tombol menu: tidak ada geser dari tepi (bentrok dengan back gesture Android dan geser-untuk-balas).
- Fokus tertahan di drawer; tombol tutup di atas; saat ditutup fokus kembali ke tombol menu. Draf, kutipan, lampiran, posisi baca tidak berubah.

| Grup | Semua entri (prototipe) | Produksi sekarang |
|---|---|---|
| Sanctuary | Beranda, Chat, Aktivitas | Beranda, Chat |
| Workspace | Rencana, Keuangan, Pengetahuan, Tujuan & Proyek | grup disembunyikan |
| System | Riwayat Tindakan, Pengaturan | Pengaturan |

| Pilihan di drawer | Hasil |
|---|---|
| Chat (sedang terpilih) | Drawer tertutup; tidak ada percakapan baru |
| Beranda, Pengaturan (tujuan akar) | Drawer tertutup, Chat ditutup, tujuan itu tampil |
| Modul detail (nanti) | Dibuka di atas Chat; Back kembali ke Chat. Shell tidak diduplikasi |

### Tombol Back Android / predictive back

Berurutan; satu tekan satu langkah.

| # | Keadaan | Back melakukan |
|---|---|---|
| 1 | Sheet, dialog, "Pilih teks", pratinjau lampiran | Menutupnya (= batal/pertahankan) |
| 2 | Drawer terbuka | Menutup drawer |
| 3 | Keyboard terbuka | Menutup keyboard |
| 4 | Sedang merekam | **Menghentikan** rekaman ke keadaan dengar ulang (tidak dibuang, tidak dikirim) |
| 5 | Chat | Ke layar asal; tanpa asal → Beranda. Tidak menutup App |
| 6 | Pengaturan (akar) | Seperti App sekarang (tidak diubah desain ini) |
| 7 | Beranda | Keluar App |

Back tidak membuang draf, kutipan, lampiran, atau rekaman selesai; hanya ✕/"Hapus" yang membuang. Predictive back harus diuji di Android 16 untuk baris 1–5 (pelajaran `F-APP-24`).

### Layar lebar (≥ 840 dp)

`NavigationRail` yang ada tetap (Beranda, Chat, Pengaturan; label tidak berubah). Chat tampil **di dalam shell** dengan rail, tanpa tombol ← dan tanpa drawer. Back di Chat lebar → tujuan sebelumnya.

### Menu Bagikan (D10)

Masuk ke Chat dengan teks/lampiran disiapkan; tidak pernah mengirim. Asal = layar yang sedang terlihat bila App sudah hidup, selain itu Beranda. Rincian: `screen-specifications.md` §D10.

### Hubungan dengan keputusan lama

| Lama | Sekarang |
|---|---|
| R8: tanpa nav di Chat HP; rail di lebar | **Tetap** |
| R8: ← dan back → Beranda; label "Kembali ke Beranda" | **Diubah:** ke layar asal; label "Kembali" (VQA-41) |
| R8: tidak ada menu baru di header | **Diubah:** tombol menu (drawer). VD-B20 selesai di desain |
| Kapsul: Beranda, Chat, Pengaturan | Beranda, HYERA, Pengaturan |
| "Quick menu v0.2" di spec Aurora §5 | Tidak ada di paket desain maupun header Chat App; tidak ada yang dipertahankan |
