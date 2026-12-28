# Rancangan — Kartu Keuangan di Home (VD-B37)

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 20 Des 2026 (tag `app-v0.4.1` → `39e4ad0`) · semula `DISETUJUI` · Rancangan supervisor 20 Des 2026, direvisi setelah tinjauan System Architect (`HYERA-COLLAB-027`, §7). **Keputusan owner H1'–H3' disetujui 20 Des 2026**; §7 menggantikan §2–§4 bila bertentangan |
| Target | `app-v0.4.1` (App saja). Tidak ada perubahan Gateway maupun Core |
| Basis | [screen-specifications.md](screen-specifications.md) S03 Home (dua kartu ringkas "Planner" dan "Keuangan", saat ini "Segera hadir"), [finance-portfolio-extension.md](finance-portfolio-extension.md) §12–§14, `gateway-v0.4.0` `GET /api/v1/finance/summary` dan `/portfolio` |
| Pemicu | Catatan owner 20 Des 2026: Finance baru bisa dibuka lewat More dan drawer Chat, belum ada di Home |

## 1. Tujuan

Kartu ringkas "Keuangan" di Home diisi data nyata. Owner bisa melihat keadaan bulan ini sekilas, lalu membuka Finance dengan satu ketukan. Kartu "Planner" tetap "Segera hadir" sampai read model TodayPlan tersedia setelah tag Astrid.

## 2. Isi kartu

```
┌───────────────────────────┐
│ Keuangan              👁  │
│ Selisih bulan ini         │
│ Rp ••••                   │  ← tersamar bawaan
│ Portofolio  Rp ••••       │  ← hanya bila portofolio tersedia
│                         › │
└───────────────────────────┘
```

| Elemen | Sumber | Aturan |
| :--- | :--- | :--- |
| Selisih bulan ini | `finance/summary?period=this_month` → nilai selisih dari server | App tidak menghitung. Bila `null`, tampil "Belum tersedia". Pemasukan dan pengeluaran tidak ditampilkan di Home |
| Portofolio | `finance/portfolio` → nilai total (headline) | Opsional (keputusan H2). Coverage tidak ditampilkan di Home. Status `partial` ditandai cukup dengan ikon info kecil |
| Ikon mata | Status privasi global yang sama dengan S08/S08b | Satu ketukan berlaku di Home, Finance, dan Detail. Status tetap direset saat App ke latar belakang (D3) |
| Ketuk kartu | — | Membuka Finance (S08) dengan periode "Bulan ini" |

## 3. Keadaan

| Keadaan | Tampilan |
| :--- | :--- |
| Memuat | Kerangka (skeleton) setinggi kartu. Home tidak diblokir |
| Gagal / 503 / 504 | "Keuangan belum bisa dimuat" + ketuk untuk membuka Finance. Home tidak menampilkan galat besar |
| Kosong (belum ada transaksi bulan ini) | "Belum ada catatan bulan ini" |
| Mode contoh | Angka fiktif seperti S08 Mode contoh |
| Capability `finance_read` (`GET /api/v1/me`) bernilai `false` | Kartu kembali ke "Segera hadir" |

## 4. Aturan teknis (mengikat brief App)

- **Tanpa endpoint baru.** Kartu memakai endpoint `gateway-v0.4.0` yang sudah ada dan cache 5 menit di Gateway.
- **Kapan memuat:**
  - saat Home tampil pertama kali dalam satu sesi,
  - saat App kembali dari latar belakang dan Home terlihat,
  - saat tarik-untuk-memuat-ulang di Home.
- **Kapan tidak memuat:** tidak ada polling berkala, dan tidak memuat ulang hanya karena owner berpindah tab.
- **Berbagi data dengan S08 tanpa request ganda:** controller Finance yang sama dipakai bersama, dalam memori saja. Membuka Finance setelah Home tidak memicu request kedua dalam rentang cache yang sama.
- **Privasi:**
  - Tidak ada angka di disk, log, maupun notifikasi.
  - Saat tersamar, tanda +/− dan warnanya juga disembunyikan (U2/D2).
  - TalkBack membaca "Nilai disembunyikan".
  - Tangkapan layar tetap diizinkan (K4).
- **Tetap App-only:** App tidak menghitung apa pun dan tidak menambah dependensi.

## 5. Keputusan owner

| # | Pertanyaan | Usulan supervisor |
| :--- | :--- | :--- |
| H1 | Angka di Home tersamar (dengan ikon mata) atau hanya judul tanpa angka? | **Tersamar + ikon mata**, karena konsisten dengan Finance |
| H2 | Tampilkan nilai portofolio di kartu Home? | **Ya**, satu baris di bawah selisih. Request kedua memakai cache Gateway |
| H3 | Posisi kartu | Kartu ringkas kedua (kanan) sesuai S03. Kartu Planner tetap "Segera hadir" |

## 6. Uji (ringkas)

- Golden kartu: tersamar, terlihat, kosong, gagal, terang/gelap, teks 200%.
- Status ikon mata sinkron antara Home dan S08.
- Satu request per sesi Home, dan request tidak berulang saat berpindah tab.
- Kembali dari latar belakang membuat angka tersamar.
- `no_leak` (log/disk) diperluas ke Home.


## 7. Revisi setelah tinjauan System Architect (`HYERA-COLLAB-027`, 20 Des 2026)

Masukan 027: penyamaran tidak sama dengan minimisasi data. Kalau data diambil otomatis setiap kali Home tampil, data posisi lengkap ikut termuat di layar yang paling sering dibuka. Status mata global yang terbawa dari Finance juga bisa membuat angka tampil tanpa sengaja di Home.

| Hal | Usulan 026 (awal) | Rekomendasi 027 | Usulan supervisor |
| :--- | :--- | :--- | :--- |
| Kapan memuat | Otomatis saat Home tampil | **Saat owner menampilkan angka** (ketuk mata di kartu). Muat otomatis hanya jika owner memilihnya di pengaturan | **Ikuti 027:** kartu menampilkan "Rp ••••" tanpa request. Ketuk mata → muat → tampil |
| Status mata | Global (Home = Finance) | **Per layar:** angka disamarkan lagi saat keluar dari layar, saat App ke background, dan saat logout | **Ikuti 027 untuk Home:** mata Home terpisah. Finance ↔ Detail tetap berbagi status seperti `app-v0.4.0` |
| Endpoint | Dua endpoint yang sudah ada | Dua endpoint dulu bila ukuran, latensi, dan privasinya diterima. Jangka panjang: `finance/glance` (dua nilai saja) | Dua endpoint dulu (paralel, status parsial per metrik). `finance/glance` masuk backlog Gateway/Core |
| Cache | Bersama S08 | Repository bersama, single-flight per query, TTL dihitung dari waktu ambil asli, respons lama diabaikan saat sesi berganti | Ya |

Status tetap: tanpa disk/polling, tidak memblokir sapaan/Chat, `null` ≠ 0, tanda dan warna hanya muncul saat angka ditampilkan, tangkapan layar diizinkan (K4).

### Keputusan owner (pengganti H1–H3)
| # | Keputusan | Usulan supervisor |
| :--- | :--- | :--- |
| H1' | Memuat saat ditampilkan (bukan otomatis) | Ya |
| H2' | Mata Home per layar (tidak ikut Finance) | Ya |
| H3' | Nilai portofolio ikut tampil di kartu | Ya (request kedua hanya setelah ketuk mata) |


**Disetujui owner 20 Des 2026:** H1' (muat saat angka ditampilkan), H2' (mata Home per layar), H3' (nilai portofolio di kartu).
