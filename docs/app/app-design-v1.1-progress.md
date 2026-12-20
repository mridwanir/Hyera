# Progres — Desain App v0.2 (`app-design-v1.1`)

| Atribut | Keterangan |
| :--- | :--- |
| Brief | [agent-prompt-app-design-v0.2.md](agent-prompt-app-design-v0.2.md) |
| Scope | [app-v0.2-scope.md](app-v0.2-scope.md) §2 (S1–S5 disetujui 8 Des 2026) |
| Branch | `claude/app-v0-2-design-ac0fb9` (worktree `.claude/worktrees/app-v0-2-design-ac0fb9`) |
| Status | `DIRILIS` 8 Des 2026 (tag `app-design-v1.1`) · **Dirilis 8 Desember 2026 (tag `app-design-v1.1`).** Selesai (8 Des 2026): owner menyetujui R1–R7 dan meminta R8 (Chat tanpa nav bawah); R8 sudah dirancang. Siap untuk brief agen App. |
| Baseline | `main` @ `37df7da`; App `app-v0.1.5`; desain `app-design-v1.0` |

## 1. Survei kondisi chat sekarang (tahap 1, hanya baca)

Sumber: `apps/hyera_app/lib/features/chat/presentation/*.dart`, `domain/chat_entry.dart`, golden `test/goldens/chat_*.png`.

| Hal | Kondisi di kode/golden | Dampak ke desain v0.2 |
| :--- | :--- | :--- |
| Status per pesan | `JobStatusView` di bawah bubble user, **selalu** tampil: `Mengirim…`, `Antre`, `Diproses`, `Selesai`, `Gagal`, `Belum diketahui`, `Dibatalkan`, `Menghentikan…`. Ikon 14 + `labelSmall` warna `textMuted` (`onSurfaceVariant`). | D1: pesan sukses tidak perlu label "Selesai" (berisik); `textMuted` di atas gradient `sky` < 4,5:1 (VD-B14). |
| Kirim ulang | Sudah ada: `ChatController.resend()` memakai `client_message_id` sama, hanya bila `canResend` (gagal sebelum `202` + `retryable`). Tombol "Kirim ulang" ada di `ProblemCard` (kartu merah di bawah bubble). | D2: logika aman sudah ada; yang kurang adalah tampilan (bubble gagal tidak dibedakan, tidak ada penjelasan "tidak menggandakan", tidak ada hitung mundur `Retry-After`). |
| Gagal setelah `202` | `ProblemCard` "HYERA gagal memproses pesan." tanpa aksi. | D2: bedakan dari "gagal terkirim". |
| `outcome_unknown` | `ProblemCard` warna error + teks `outcomeUnknownText` + "Muat ulang riwayat" (golden `chat_outcome_unknown_*`). | D2: pakai warna peringatan (bukan error), tanpa kirim ulang. |
| ID di kartu | `ProblemCard` menampilkan `ID: <correlation_id>` langsung. | Dipindah ke "Detail" (kode bantuan), tidak tampil default. |
| Salin teks | Seluruh daftar dibungkus `SelectionArea` (tahan → seleksi teks sistem). Tidak ada menu atau umpan balik "Disalin". | D3: tahan pesan berbenturan dengan seleksi sistem → diganti menu pesan + "Pilih teks". |
| Posisi baca | `_followTail`: lompat ke bawah bila jumlah entri bertambah **walau pengguna sedang menggulir ke atas**; hanya perubahan status yang menghormati jarak < 160 dp. Muat riwayat lama mempertahankan posisi. Tidak ada penanda pesan baru. | D4: jangan lompat bila pengguna di atas; tambah pill "Pesan baru ↓". |
| Tema | `ThemeModeNotifier` in-memory (`ThemeMode.system` tiap buka). Settings: `SegmentedButton` Sistem/Terang/Gelap. Dependensi yang ada: `flutter_secure_storage` (tanpa `shared_preferences`). | D5: tidak butuh dependensi baru bila agen App memakai `flutter_secure_storage` (keputusan implementasi, lihat §3). |
| Balas pesan | `replyToMessageId` sudah ada di `ChatEntry` dan request; dipakai hanya oleh tombol Ya/Batal kartu konfirmasi. Riwayat memuat `reply_to_message_id`. | D6: kontrak cukup; UI baru. |
| Tautan | `LinkifiedText`: hanya `https`, pola `label (https://…)` menampilkan label (F-APP-21), buka eksternal. | D7: chip sumber tidak mengubah perilaku tautan. |
| Konfirmasi | `ConfirmationCard` Ya/Batal, kedaluwarsa (golden `chat_confirmation*`). | Kartu tidak diubah. Jawaban Ya/Batal ikut menampilkan kutipan kecil (mekanisme D6 yang sama). |

### Apakah status D1 bisa diturunkan dari kontrak?

**Ya, untuk pesan yang dikirim dari sesi App ini.** `Mengirim` = sebelum `202`; `Terkirim` = `202` diterima / job `queued`; `Diproses` = `running`/`cancel_requested`; `Gagal terkirim` = `POST /messages` gagal sebelum `202`; `Gagal diproses` = job `failed` dengan `outcome_unknown: false`; `Hasil belum pasti` = `outcome_unknown: true` atau status `unknown` (batas polling/status asing); `Dihentikan` = `cancelled`. Semua ada di gateway-v0.2-design §4.1–§4.7.

**Catatan (bukan penghalang):** item riwayat (§4.4) tidak membawa status job. Pesan dari riwayat ditampilkan tanpa label status (dianggap selesai). Pesan user di riwayat yang belum punya jawaban tetap tanpa label — lihat *butuh kontrak* K-1 (opsional).

## 2. Hasil tahap 2–3

| Berkas | Isi |
| :--- | :--- |
| `design/component-specifications.md` | Bagian baru "App v0.2": `MessageStatusLine`, `FailedMessageActions`, `MessageProblemCard`, `MessageActionSheet`, `CopyFeedback`, `NewMessagesPill`, `ReplyPreviewBar`, `QuotedReply`, `SwipeToReply`, `SourceChipRow`, `ThemePersistenceNote`. |
| `design/screen-specifications.md` | Bagian baru "S04 Chat — App v0.2" (D1–D7, tabel state) dan "S05 Settings — App v0.2" (D5). |
| `design/localization-copy.json` | Blok `appV02` (ID + EN). |
| `design/design-tokens.json` | Token baru `errorContainer`, `onErrorContainer`, `warningContainer`, `onWarningContainer` (menutup VD-B13) + bukti kontras. |
| `design/color-typography.md` | Tabel kontras pasangan baru. |
| `design/motion-guidelines.md` | Motion D3/D4/D6. |
| `design/visual-qa-checklist.md` | Baris VQA-27 s/d VQA-41. |
| `design/navigation-specifications.md` | Bagian "Chat layar penuh" (R8). |
| `design/CHANGELOG.md`, `design/design-backlog.md` | Entri 1.1; VD-B04 diperbarui, VD-B16–B20 baru. |
| `design/references/prototype-v0.2.html` | Prototipe mandiri (data sintetis, label demo). |

## 3. Keputusan owner (8 Des 2026)

| # | Usulan desain | Keputusan |
| :--- | :--- | :--- |
| R1 | Pesan sukses **tanpa** label status (jawaban HYERA sudah jadi tanda). | **Disetujui** |
| R2 | Gagal **setelah** diterima server (`Gagal diproses`, hasil pasti tidak terjadi): tombol "Tulis ulang" mengisi kotak tulis dengan teks yang sama, dikirim sebagai **pesan baru** hanya bila pengguna menekan Kirim. Tidak ada kirim otomatis. | **Disetujui** |
| R3 | Tahan pesan membuka **menu** (Salin / Balas / Pilih teks) dan menggantikan seleksi teks langsung di daftar. Seleksi sebagian tetap bisa lewat "Pilih teks". | **Disetujui** |
| R4 | Geser kanan pada pesan HYERA = Balas (selain lewat menu). | **Disetujui** |
| R5 | Chip sumber: kutipan `[file, hlm N]` dipindah dari badan teks ke baris chip "Sumber" di bawah jawaban; Salin tetap menyalin teks asli lengkap. | **Disetujui** |
| R6 | Pilihan tema tetap tersimpan setelah Keluar (bukan data pribadi). | **Disetujui** |
| R7 | Penyimpanan tema memakai `flutter_secure_storage` yang sudah ada (tanpa dependensi baru, sesuai S4). Keputusan teknis final di brief agen App. | **Disetujui** |
| R8 | **Permintaan owner:** layar Chat seperti WhatsApp/Telegram, tanpa nav bawah. Desain: HP < 840 dp nav kapsul disembunyikan di Chat; ← di header dan back Android → Beranda (bukan keluar App); state Chat (draf, kutipan, posisi, job) tetap; ≥ 840 dp rail tetap. Lihat `navigation-specifications.md` "Chat layar penuh", VQA-41. | **Diminta owner**; detail ← → Beranda dan rail di layar lebar = default desain (boleh dikoreksi) |

## 4. Butuh kontrak (tidak dikarang di desain)

| ID | Kebutuhan | Wajib? | Tanpa kontrak, desain melakukan |
| :--- | :--- | :---: | :--- |
| K-1 | Status job di item riwayat §4.4 (mis. `job_status`) | Opsional | Pesan dari riwayat tanpa label status. |
| K-2 | Cuplikan teks pesan yang dibalas di item riwayat (mis. `reply_to_excerpt`) bila pesan aslinya belum dimuat | Opsional | Kutipan generik "Membalas pesan HYERA sebelumnya". |
| K-3 | Format sitasi final Core `v0.3.8` (pola, rentang halaman, penanda dokumen) | **Wajib sebelum `app-v0.2.2`** | Parser toleran + fallback teks apa adanya. |
| K-4 | Pemetaan chip sumber → tautan Drive (sitasi membawa tautan/ref yang aman) | Opsional (v0.3+) | Chip tidak bisa diketuk; tautan Drive tetap di badan teks seperti `app-v0.1.5`. |

## 5. Log

- 8 Des 2026 — Survei, spesifikasi D1–D7, token, copy, QA, prototipe. STOP review owner (commit `a6a6dfd`).
- 8 Des 2026 — Owner: R1–R7 disetujui; minta Chat tanpa nav bawah (R8). R8 dirancang (navigasi, layar, komponen `ChatBackButton`, copy `backToHome`, VQA-41, prototipe). Penutupan: `CHANGELOG.md` 1.1, backlog VD-B04 diperbarui + VD-B16–B20.
