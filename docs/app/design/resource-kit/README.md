# HYERA Visual Resource Kit: registri

Folder ini menyimpan **master resource** dari ChatGPT Desain App. Isinya bukan aset runtime. Aset baru masuk `apps/hyera_app/assets/` setelah dipilih per fitur, disetujui owner, lalu diintegrasikan agen App.

| Batch | Folder | Sumber | Status | Catatan |
| :--- | :--- | :--- | :--- | :--- |
| 01 | [v1.0-batch01/](v1.0-batch01/) | `APP-DESIGN-COLLAB-005` (20 Des 2026) | **Kandidat**: menunggu review visual owner + validasi render Flutter. Belum boleh dipakai di produksi | 134 berkas, ~0,7 MB. Isinya 44 ikon outline (light/dark), 6 selected, 8 feature tile, 8 SVG lingkungan Daylight/Moonlight, katalog `catalog.html`, dan pedoman |

## Aturan

- Isi batch disimpan **apa adanya** supaya `resource-manifest.json` (SHA-256) tetap bisa diverifikasi. Batch 01 sudah diverifikasi supervisor pada 20 Des 2026: 134/134 cocok. Tidak ada URL eksternal atau skrip di SVG. `catalog.html` memuat satu skrip lokal untuk pratinjau.
- `persona/originals`, `persona/references`, dan `brand/launcher` di batch 01 **identik byte** dengan [../references/persona/](../references/persona/) dan [../references/android-launcher-res.zip](../references/android-launcher-res.zip). Persona kanonik tetap di `references/` dan tidak boleh ditimpa atau diwarnai ulang.
- Belum diuji: render `flutter_svg` atau setara (App saat ini **belum** punya dependensi SVG; menambahkannya perlu izin owner), perangkat Android, kontras token Aurora aktual, TalkBack.
- Integrasi bertahap per fitur. Resource kit bukan prasyarat Finance (`app-v0.4.0`) maupun Astrid.
