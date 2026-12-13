# Persona & Asset Governance

## Canonical identity
Master owner: cream-white bunny, satu telinga panjang jatuh dan satu tegak, pita berry dengan bintang, outline plum, mata oval dan pipi pink. Gunakan file asli, `BoxFit.contain`, alpha transparan, no recolor, no mirroring, no stretching, no crop ciri khas. Halo/cloud/shadow merupakan layer eksternal, bukan bagian master. Aset tambahan diizinkan hanya untuk pose/ekspresi/aktivitas/animasi yang menjaga identitas; simpan sebagai file baru dan review visual sebelum production.

## Asset handling
[Manifest](asset-manifest.json) mencatat hash dan status. File WebP RGBA asli disertakan; PNG lossless hasil decode hanya turunan untuk runtime. `res.zip` hanya launcher resources Android; tersedia sebagai reference archive. File SVG/Lottie owner belum tersedia pada lampiran yang diperiksa, sehingga jangan membuat klaim bahwa library animasi lengkap sudah ada. Jangan tracing otomatis yang mengubah bentuk. Tambahkan file SVG/Lottie asli dari owner atau produksi aset tambahan sesuai kebutuhan; periksa renderer, license, file size, animation semantics, fallback. Jangan menambahkan font binary tanpa sumber/lisensi.

| State | Visual target | Trigger yang sah | Fallback sekarang |
|---|---|---|---|
| idle | netral | session/capability state diketahui | PNG netral |
| greeting | menyapa | pembukaan halaman | PNG netral |
| thinking | fokus | queued/running generik | netral + status teks |
| reading | membaca dokumen | stage eksplisit dari backend | netral + status |
| awaitingApproval | menunggu izin | confirmation valid dari backend | netral + card |
| completed | tugas selesai | server mengonfirmasi aksi selesai | netral + check |
| resting | tenang | presentasi greeting/penutup | netral |
| listening | mendengar | recording benar-benar aktif | netral + waveform |
| speaking | berbicara | audio playback aktual | netral + waveform |
| error/offline/reconnecting | ekspresi sesuai | failure/connection/retry aktual | netral + status |

Sticker board memberi referensi tujuh ekspresi, bukan file individual siap runtime. Future financial/planning/knowledge/smart-home assets opsional, dibuat bila ada use case. Never infer per-tool execution stage dari animasi; queued/running cukup generic.

## Technical spec
Hero 160–220 dp (prefer 205), chat avatar 32 dp, header 40 dp dalam target sentuh 48 dp bila actionable. Dekorasi excluded from semantics; persona yang menyampaikan state diberi semantic label terlokalisasi tanpa pengumuman berulang. Animasi stop saat background/offscreen/reduced motion. Static fallback untuk setiap asset gagal load. Lottie loop hanya selama state aktif, tidak menggantikan status teks. Gunakan image cache yang wajar, decode sesuai DPR dan profil memori. Runtime path usulan `assets/persona/png/neutral.png`, `assets/persona/svg/`, `assets/persona/lottie/`; native launcher tetap `android/app/src/main/res/`.

## Aurora (`app-design-v2.0`)
Persona tetap master `neutral.png` di semua state Beranda (Morning, Working, Evening, Resting) dan di header Chat; tidak digambar ulang dari mockup, tidak dipotong, tidak diwarnai ulang. Cahaya dan cincin atmosfer adalah layer di luar gambar. Ekspresi greeting/calm/resting menunggu aset (VD-B09).
