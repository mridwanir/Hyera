# Hotfix F-ALANA-76/77/78 (17 Des 2026)

Hotfix terpisah dari Astrid v0.4.0. Bukti dari log live 16-17 Des (PA `3643`, cluster `3644`).

## Perubahan (live)

| Workflow | ID | Live baru | Rollback (live sebelumnya) |
|---|---|---|---|
| Personal Assistant | `IPG2nNtxD2szLLGq` | `654f5492-f6df-45e1-93aa-05d2275053b0` | `1fee4967-6b99-4f98-9769-59ae0cfcd248` |
| Cluster Workspace & Notes | `PiCWVw3z5MIp16I4` | `c4fd1deb-6373-43e0-b1b7-599a7565acbc` | `ddae80d7-3a29-4481-bd7e-ab1d7bc72c52` |
| Create Calendar Event | `MlVMlbwrzDIhqbjp` | `d322f1ba-f218-4455-b4fd-8ae81e182df7` | `d765dca7-2e25-440f-8d97-e32a47dca810` |
| Create Task | `YpVred64ZojqxRpx` | `7640df1d-2eeb-4f42-a398-7dcff9b28272` | `fb1edc3a-4bf1-4af6-901d-4bd67160864c` |
| Create Email Draft | `lW0Y8fTPckGonHmO` | `64997876-01fe-4e57-b75f-ec291129cc86` | `0f362c06-7328-4e15-a2a1-91231c4acae5` |
| Quick Brain Dump | `bOQpwC300NA91aFk` | `ae50827c-6c4d-42e7-b7f1-5feb4f23a41d` | `8f6a74fe-c1d7-4bd2-a3fc-17f458600904` |
| Log Cashflow | `pxBpQ3rQHNvgmzHH` | `dcf85fdc-c591-4d17-8056-3d70acec0b8c` | `1e67c6c3-56ed-46fc-8c36-63f649a3c66a` |

Rollback: `restore_workflow_version` ke versi di kolom terakhir, lalu publish.

## Perbaikan

- **F-ALANA-76:** opsi `fields` dihapus dari node Google Calendar (getAll) di cluster; hanya `timeMin`/`timeMax`. Tidak ada node Calendar lain dengan `$fromAI` fields.
- **F-ALANA-77:** PA prompt bagian 14: pertanyaan definisi/pengetahuan umum dijawab langsung tanpa tool; bila mirip judul agenda, tawarkan cek detail dalam satu kalimat.
- **F-ALANA-78:** semua event pecahan masuk SATU konfirmasi (`Hold Pending` menggabung item, dedupe per judul+waktu). Saat "ya", `Advance After Create/Duplicate` menggeser item berikutnya; tool mengembalikan `created_next_pending` dan agen memanggil ulang sampai habis (maks 6).
- **Minor:** teks penahan "dokumen PDF" menjadi "dokumen/gambar" di lima sub-workflow tulis.

## Bukti uji (kredensial "OpenAI - uji agen", satu kasus per run)

- SQL: `3655` lulus (hold A/B, dedupe, claim, advance, hash valid, cleanup).
- Pin data pada draft Create Calendar Event: `3656` (tidak diblokir pending sejenis, `jumlah_ditahan` 2), `3657` (`created_next_pending`), `3658` (duplikat, `already_created`).
- (a) `3659`: agenda + detail event via Calendar asli tanpa `fields`, tanpa 400.
- (c1) `3660`: dua event, 2 panggilan tool, satu konfirmasi, `jumlah_ditahan` 2.
- (c2) `3670` (DB nyata, fixture): satu "ya" memanggil ulang `CID-A`, kedua event dilaporkan. Percobaan awal `3663` gagal karena fixture tidak stateful (artefak uji, bukan bug); fixture diperbaiki ke tabel nyata.
- (b) `3673`: "keamanan informasi itu apa?" dengan konteks briefing Bimtek: nol tool call, jawaban langsung + satu kalimat tawaran.
- Regresi: cashflow `3674` (hanya cluster Finance), task `3676` (hanya cluster Workspace).
- Panggilan model hotfix: sekitar 18 (6 run agen).

## Batasan

E2E konfirmasi nyata (gateway mengisi `telegram_message_id` dan hash) hanya tercakup SQL `3655` + loop agen berfixture; E2E sebenarnya terjadi di uji live owner.

## Tindak lanjut owner

PA berubah: **ulangi uji Astrid 2-3** di [uji-live-owner-17-des.md](uji-live-owner-17-des.md). Tambahan uji: minta buat acara 2 hari dari gambar/dokumen, balas "ya" sekali, pastikan kedua event terbuat.
