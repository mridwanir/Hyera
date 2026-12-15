# Component Library

Nama widget berikut adalah kontrak usulan; adaptasi nama ke repo aktual. Semua widget presentational menerima data/callback, tidak mengambil keputusan backend. Pakai ThemeData/ColorScheme dan ThemeExtension untuk token sanctuary. Semua control min 48 dp, label bilingual, disabled alasan jelas, focus visible, keyboard/touch semantics, no hardcoded colors.

| Component | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|
| SanctuaryBackground | scaffold + gradient/cloud/halo layers | light/dark; decorative only; no pointer interception | no clipping, no contrast regression |
| HyeraPersona | image/animation + external halo; 160–220 hero, 32–40 avatar | enum from UI state; static fallback | master unchanged, contain, reduced motion |
| SanctuaryHeader | avatar, wordmark/title, optional action | bell only if available; title wraps | 48 dp action; no fake badge |
| SanctuaryButton | label/icon, pill or radius 16 | primary/secondary/text/destructive; loading disables duplicate action | text contrast, semantic disabled |
| SanctuaryComposer | multiline text, send, optional mic/attachment | empty disables send; capability false explains; submit via controller once | no submit when gated; keyboard safe; retain draft on recoverable failure |
| SanctuaryCard | padding 16–20, radius 24, optional icon | plain/gradient; clickable only when action exists | readable overlay, expands text |
| ContextualInsightCard | label/title/body, optional action; one card | available/empty/partial/error; stale timestamp if supported | no fabricated insight; hide absent |
| SanctuaryNav | capsule radius 32, 3 items initially | branch selected, label and semantics, safe area | indexedStack state retained; rail wide |
| ChatMessage | user tinted bubble max ~85%; assistant clean text | streaming only if supported; status/copy/reply as available | wrap URLs, no unsafe HTML, accessible reading order |
| JobStatusView | label + progress indicator | sending/queued/running/done/failed/unknown | no fake % or success, no resend after ack |
| ConfirmationCard | summary, before/after or target, expiry, approve/cancel | pending/submitting/expired/confirmed/rejected/error | authoritative reference; one tap; recheck server |
| StateView | persona/icon, title, explanation, optional retry | loading/empty/error/offline/feature unavailable | distinguishes all states; sanitized error only |
| SettingsGroup | section title + rows/dividers | selection, disabled, loading | not overcrowded; ID truncated safely |
| ThemeSelector | segmented System/Light/Dark | explicit selected state | no hidden selection; existing provider |
| LanguageSelector | ID/EN | locale via app root | no mixed UI labels; locale formatting |
| SanctuarySheet | modal sheet radius 28, title, close, content | focus trap/back dismiss, scroll, keyboard | destructive actions explicit; not for every flow |
| PairingCodeField | code field and validation | Crockford normalization existing; paste supported | never log code; manual path always available |
| QRScannerFrame | preview overlay + instruction + manual fallback | camera permission, invalid QR, scan success | camera stops at success/dispose |
| VoicePanel | persona + waveform + controls | future; listening/stopped/processing/speaking/error | mic permission, clear stop/cancel; waveform real or generic labeled |

## Interaction contracts
Do not introduce parallel controllers; Home composer may pass draft through existing chat route or shared presentation state, not through URL with private text. Only one dispatch per user gesture. If route navigation fails, keep draft safely in memory. Keyboard open: composer stays visible, nav may hide if required but returns on close; keep back behavior. Confirmation dismiss is not approve/cancel unless explicit and backend semantics support it. Render markdown only with reviewed safe renderer, no arbitrary HTML/script, allow trusted link protocols and explicit external open. No generic percentage without real progress.

## Layout defaults
Screen horizontal inset 20 (compact 16 if needed), card gap 12–16, section gap 24. Nav safe bottom inset + 12–20, reserve actual height in scroll content. Use existing AppSpacing values through compatibility aliases; do not silently change semantics of `xs/sm/md/lg/xl` throughout repo. Typography and colors from tokens; adapt large text with Wrap/Flexible and scroll rather than fixed height.

---

## App v0.2 (`app-design-v1.1`, 8 Des 2026)

Tambahan untuk chat App v0.2 (scope [app-v0.2-scope.md](../app-v0.2-scope.md) §2). Bagian v1.0 di atas tetap berlaku. Semua komponen memakai token yang ada + empat token container baru (`errorContainer`, `onErrorContainer`, `warningContainer`, `onWarningContainer`, lihat `design-tokens.json`). Teks dari `localization-copy.json` blok `appV02`. Prototipe: [references/prototype-v0.2.html](references/prototype-v0.2.html).

Aturan umum v0.2:
- **Tidak ada teks internal** di layar: tanpa `[Konteks balasan]`, `confirmation_id`, `message_id`/`job_id`/uuid, id Drive. `correlation_id` hanya di balik "Detail" sebagai "Kode bantuan".
- **Status tidak hanya warna**: setiap status punya ikon + teks.
- **Teks status di atas latar gradient** memakai warna `text` (bukan `textMuted`/`error`): `error` terang di atas `sky` hanya 4,14:1 (lihat VD-B14). Warna semantik dipakai untuk ikon (≥ 3:1) dan tepi.
- Target sentuh ≥ 48 dp untuk semua aksi, termasuk ✕ kutipan dan chip yang bisa diketuk.
- Satu gerakan = satu aksi (kirim ulang/menu tidak bisa dipicu dua kali selama aksi berjalan).

| Component | Item | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|---|
| MessageStatusLine | D1 | Baris rata kanan di bawah bubble user, jarak 4 dp. Ikon 16 dp + label `label` 12 sp/600. Ikon: `textMuted` (netral), `error` (gagal), `warning` (belum pasti). Label: `text`. | `sending` "Mengirim…" (ikon jam) · `accepted` "Terkirim" (ikon ✓ tunggal) · `running` "Diproses…" (ikon putar statis; reduced motion tanpa putar) · `done` **tidak tampil** · `sendFailed` "Gagal terkirim" · `processFailed` "Gagal diproses" · `uncertain` "Hasil belum pasti" · `cancelled` "Dihentikan" · `stopping` "Menghentikan…". Pesan dari riwayat: tidak tampil. | Tidak ada label untuk pesan sukses; live region hanya saat masuk `sendFailed`/`processFailed`/`uncertain`, bukan tiap poll. Teks wrap pada skala 2,0. |
| FailedUserBubble | D1/D2 | `UserBubble` biasa + tepi 1,5 dp `error` (gantikan tepi `primary` 50%). Isi teks tetap utuh, tidak dicoret, tidak transparan. | Hanya untuk `sendFailed`/`processFailed`. | Pesan tidak hilang; teks tetap bisa disalin. Tepi ≥ 3:1 terhadap latar. |
| FailedMessageActions | D2 | Di bawah `MessageStatusLine` untuk `sendFailed`: satu kalimat penjelas `body` 14 sp `text` + tombol `SanctuaryButton` sekunder kecil (tinggi 48, radius pill) "Kirim ulang" (ikon ↻). | `retryable` → tombol aktif. `rate_limited` + `Retry-After` → tombol nonaktif dengan hitung mundur "Kirim ulang (12)" lalu aktif. Selama kirim ulang: status kembali `sending`, tombol hilang. Ada pesan lain aktif → tombol nonaktif + alasan "Tunggu balasan sebelumnya selesai". Tidak `retryable` (`409/413/422/503`) → tanpa tombol, tampil `safe_message`. `404` karena pesan yang dibalas tidak ada → tombol "Kirim tanpa kutipan" (pesan **baru**, key baru). | Kirim ulang memakai `client_message_id` yang sama (kontrak §4.7). Penjelas menyatakan tidak menggandakan aksi. Tidak ada kirim ulang otomatis. |
| MessageProblemCard | D2 | Pengganti `ProblemCard` untuk status setelah `202`. `SanctuaryCard` radius 16, padding 16, lebar kolom jawaban (rata kiri, sejajar jawaban HYERA). Ikon 20 dp + judul `label` 600 + isi `body` + aksi rata kanan. Tautan teks "Detail" membuka `correlation_id` sebagai "Kode bantuan" (bisa disalin). | `processFailed`: `errorContainer`/`onErrorContainer`, judul "HYERA gagal memproses pesan", isi `safe_message`, aksi "Tulis ulang" (isi kotak tulis; tidak mengirim; bila kotak tulis berisi draf lain yang berbeda, draf tidak ditimpa diam-diam: sheet konfirmasi lokal "Ganti draf"/"Pertahankan draf", lihat `screen-specifications.md` D2-B, VD-B22). `uncertain`: `warningContainer`/`onWarningContainer`, judul "Hasil belum pasti", isi "Permintaan ini mungkin sudah dijalankan. Cek dulu sebelum mengirim lagi.", aksi "Muat ulang riwayat". **Tanpa** kirim ulang/tulis ulang. `cancelled` + `outcome_unknown` → sama dengan `uncertain`; `cancelled` biasa → teks satu baris `text`, tanpa kartu. | `uncertain` tidak memakai merah dan tidak menawarkan kirim. Kode bantuan tidak tampil default. |
| MessageActionSheet | D3/D6 | `SanctuarySheet` (radius 28, handle, safe area). Atas: pratinjau pesan 2 baris `body` `textMuted`. Baris aksi tinggi 56, ikon 24 + label `bodyLarge`: **Salin teks**, **Balas** (hanya pesan HYERA), **Pilih teks**. | Dibuka dengan tahan pesan (long-press 500 ms, haptic ringan) pada bubble user atau jawaban HYERA. "Balas" hanya bila pesan HYERA punya `assistant_message_id` dari server; selain itu baris tidak tampil (bukan nonaktif). "Pilih teks" membuka layar/sheet penuh dengan teks yang bisa dipilih sebagian. Back/geser bawah menutup. Kartu konfirmasi & kartu masalah tidak membuka menu. | TalkBack: aksi kustom "Salin teks" dan "Balas" langsung di node pesan (tanpa harus tahan). Menu tidak muncul untuk pesan `sending`. |
| CopyFeedback | D3 | `SnackBar` mengambang di atas kotak tulis, teks "Disalin", 2 dtk, tanpa aksi. | Salin = teks bersih asli (`result.text`/`text` riwayat), **termasuk** sitasi `[file, hlm. N]`/`[file, bagian N]` dan URL apa adanya; tidak menyalin label status/nama pengirim. Android 13+ boleh menampilkan pratinjau papan klip sistem; SnackBar tetap tampil (satu umpan balik di dalam App). | Teks di papan klip identik dengan teks pesan. Pembaca layar mengumumkan "Disalin". |
| NewMessagesPill | D4 | Pill mengambang di tengah, 12 dp di atas kotak tulis/kutipan. Tinggi 40 (area sentuh 48), radius pill, `primary`/`onPrimary`, label `label` 600 "Pesan baru" + ikon ↓, bayangan token. | Muncul bila jawaban baru/perubahan status datang **dan** pengguna berada > 160 dp dari dasar. Ketuk → gulir halus (280 ms; reduced motion: lompat) ke awal jawaban baru pertama yang belum dilihat, pill hilang. Pill juga hilang saat pengguna menggulir sendiri ke dasar. Pengguna mengirim pesan sendiri → selalu ke dasar, tanpa pill. Memuat riwayat lama tidak memunculkan pill. | Posisi baca tidak bergeser saat jawaban datang. Live region sopan "Pesan baru dari HYERA" sekali per kedatangan. |
| ReplyPreviewBar | D6 | Di atas kotak tulis, menempel (tidak menutupi pesan). `surfaceSubtle`, radius 16 (atas), padding 12/16. Garis kiri 3 dp `primary`. Baris 1: "Membalas HYERA" `label` 600 `text`; baris 2: cuplikan 1 baris (2 baris bila lebar ≥ 412) `body` `textMuted`, ellipsis. Tombol ✕ 48×48 di kanan, label "Batalkan balasan". | Muncul setelah "Balas". Mengganti target bila "Balas" dipilih pada pesan lain. ✕ menghapus kutipan, draf teks tetap. Terkirim → kutipan pindah ke bubble, bar hilang. Gagal terkirim → kutipan tetap di bubble gagal (kirim ulang membawa `reply_to_message_id` yang sama). Pindah tab → kutipan + draf dipertahankan di memori. Fokus ke kotak tulis setelah "Balas". | Cuplikan dari teks bersih; sitasi dihilangkan dari cuplikan; tanpa id. |
| QuotedReply | D6 | Di dalam bubble user di atas teks: blok radius 12, latar `surface` solid (kontras `textMuted` 5,41:1 terang / 7,79:1 gelap), garis kiri 3 dp `primary`, label "HYERA" `label` 600 warna `text`, cuplikan 2 baris `body` `textMuted`. | Ketuk → gulir ke pesan asli bila sudah dimuat + sorot lembut 1 dtk (`surfaceElevated`; reduced motion: tanpa sorot animasi, fokus pembaca layar pindah). Pesan asli belum dimuat → teks "Membalas pesan HYERA sebelumnya" (K-2), tidak bisa diketuk. Jawaban Ya/Batal kartu konfirmasi juga memakai blok ini. | Label tidak memakai `primary` (4,23:1 di `surfaceElevated` terang, gagal). Semantics: "Membalas: <cuplikan>". |
| SwipeToReply | D6 | Geser horizontal ke kanan pada jawaban HYERA; ikon balas 24 dp `primary` muncul di kiri mengikuti geser. | Ambang 64 dp → haptic + "Balas" (sama dengan menu). Lepas sebelum ambang → kembali (180 ms). Geser vertikal tidak terganggu (sudut < 30°). Tidak berlaku untuk pesan user, kartu, atau pesan tanpa `assistant_message_id`. | Opsional untuk aksesibilitas: selalu ada jalur menu + aksi kustom TalkBack. |
| SourceChipRow | D7 (diperbarui `app-design-v1.3`) | Di bawah teks jawaban HYERA, jarak 8 dp. Label "Sumber" `label` `textMuted` + `Wrap` chip (jarak 8 horizontal dan vertikal, `crossAxisAlignment` tengah sehingga chip tidak ikut setinggi tombol "+N"). Chip: tinggi **minimum** 32 dan boleh tumbuh saat teks diperbesar (bukan target sentuh karena tidak bisa diketuk), radius pill, `surfaceSubtle`, tepi `border`, ikon dokumen 16 `textMuted`, teks `label` `text`. Isi chip: nama (dipotong tengah sampai 28 karakter, ekstensi tetap) + locator bertipe: `page` → "<nama> · hlm. N" (`sourceChipPage`), `section` → "<nama> · bagian N" (`sourceChipSection`); rentang "N–M". Maks 3 chip + chip "+N lainnya" (bisa diketuk, target 48 dp, tepi putus-putus `outlineStrong`) yang membuka semua; status "diperluas" tersimpan **per pesan** selama App berjalan (hilang saat App ditutup). Data per chip: `{name, kind: page\|section, from, to}`. Tidak ada token baru. | Parser dan contoh: screen spec D7-B/D7-E (aturan 1, 4, 7, 8, 9 diperbarui `app-design-v1.3`). Tidak ada sitasi valid → tidak ada baris chip, teks apa adanya. `source_status` `error`/`empty_source` → tanpa chip. Dedup: nama asli + jenis + nilai; halaman ≠ bagian; urutan kemunculan pertama. Chip **tidak bisa diketuk** sampai K-4 (tidak ada ripple/kursor); tautan di badan teks tetap (perilaku `app-v0.1.5`). Nama mirip id (tanpa spasi/titik, ≥ 20 karakter `[A-Za-z0-9_-]`) → "Dokumen". `partial` → catatan "Sebagian sumber tidak terbaca." di bawah chip; tanpa chip (fallback), catatan tetap tampil tepat di bawah jawaban **tanpa** label "Sumber" (T8). | Tidak ada id Drive mentah. Semantics chip: "Sumber: <nama utuh>, halaman N" / "Sumber: <nama utuh>, bagian N" (rentang: "halaman N sampai M"), **satu node pembaca layar per chip** (`Semantics` bergabung; ikon dokumen dan potongan teks nama/locator dikecualikan dari semantics sehingga tidak dibaca terpisah). Urutan baca: teks jawaban → "Sumber" → tiap chip → catatan `partial` (catatan dibaca **setelah** chip terakhir; tanpa chip, tepat setelah teks jawaban). "+N lainnya" berlabel "Tampilkan N sumber lainnya". **Fokus setelah "+N":** tombol hilang dari pohon semantics, fokus TalkBack dipindah ke **chip pertama yang baru muncul** (chip ke-4), bukan ke awal daftar dan tidak hilang. **Skala teks 2,0 di 320 dan 360 dp:** nama 28 karakter + locator panjang (mis. `hlm. 1234–1240`) wrap di dalam chip, chip tidak melebihi lebar kolom jawaban, tanpa overflow horizontal; "+N" tetap ≥ 48 × 48 dp. Salin menyalin teks asli lengkap (tidak dirakit dari chip). |
| ThemePersistenceNote | D5 | Di bawah `ThemeSelector` di Settings: ikon info 16 + teks `body` `text` di `warningContainer` radius 12, padding 12. | Tidak tampil saat penyimpanan berhasil (tanpa "Tersimpan" berulang). Tampil bila menulis gagal: "Tema dipakai sekarang, tapi belum bisa disimpan. Saat aplikasi dibuka lagi, tema kembali ke Sistem." Hilang setelah penyimpanan berikutnya berhasil. Gagal membaca saat buka App → pakai Sistem tanpa pesan. | Tema berganti seketika tanpa restart (VQA-07); tidak ada kilatan tema salah saat buka bila nilai tersimpan terbaca. |
| ChatBackButton | R8 | `IconButton` ← 48×48 di kiri header Chat, warna `text`, tooltip/label "Kembali ke Beranda". | Hanya di HP (< 840 dp), saat nav kapsul disembunyikan. Ketuk → Beranda. (**Dihapus di `app-design-v2.0`**, keputusan owner 15 Des 2026: tanpa tombol Kembali di header Chat; hanya Back sistem. Baris ini berlaku untuk `app-v0.2.x`.) | Fokus TalkBack pertama di header; tidak muncul di layar lebar (rail sudah ada). |

---

## Aurora Hybrid (`app-design-v2.0` Slice A)

Widget presentational; data dan callback dari luar. Target ≥ 48 dp. Warna dari token.

| Component | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|
| AuroraBackground (varian `SanctuaryBackground`) | gradient statis + cahaya di belakang persona; intensitas `home` / `chat` | tanpa animasi; dikeluarkan dari semantics; tanpa pointer | teks di atasnya hanya `text` |
| HyeraNavBar | kapsul radius `navigation`, inset `navInset` (12 bila < 360), lima slot: Home, Planner, HYERA, Activity, More; tombol tengah lingkaran `navCentral` 64 `primary`/`onPrimary`, menonjol ≤ 20 dp | terpilih: latar `surfaceElevated` + ikon + label tebal; tengah tidak pernah "terpilih"; label satu baris, diperkecil bila tidak muat | 320 dp skala 2,0 tanpa label terpotong; TalkBack "HYERA, buka Chat, tombol" |
| HyeraDrawer | solid `surface`, lebar ≤ `drawerMaxWidth`, judul grup `label`, baris 56 dp | entri terpilih `surfaceElevated`; semua entri tampil (modul tanpa data membuka placeholder); fokus tertahan | Back/scrim/tutup; fokus kembali ke pemicu |
| ChatHeader | menu "Buka menu" di kiri · `chatAvatar` + "HYERA" di tengah; **tanpa tombol Kembali** | lebar ≥ 840: tanpa menu | judul satu baris; 320 dp tanpa overflow |
| HomeHeader | ikon `spark` + "HYERA" | tanpa lonceng atau badge | — |
| HomeComposer | tinggi ≥ `composerMinHeight`, radius `composer`, solid; kolom teks + mic opsional + → | → membuka Chat, tidak mengirim; draf bersama Chat | label "Lanjutkan di Chat" |
| FlowCard | kartu `radius.card`, judul `section`, maks 3 butir | contoh / nanti: loading, kosong, sebagian, basi | di Mode contoh berlabel "Contoh" |
| ContextCard | setengah lebar; satu kolom bila < 360 dp atau skala teks > 1,3 | angka keuangan nyata tertutup bawaan | tidak terpotong di 200% |
| ComposerBar | [+] · TextField · [mic/Kirim], solid | tabel keadaan di S04 | sasaran 48 dp; kolom tidak tertutup keyboard |
| AttachSourceSheet | `SanctuarySheet`: Kamera, Galeri, Berkas (baris 56) + teks batas | — | izin hanya setelah dipilih |
| AttachmentTray | baris bergulir horizontal di atas kotak tulis, solid `surfaceSubtle`, + teks privasi | tumbuh dengan skala teks | ✕ tiap item 48 dp |
| AttachmentChip | foto: kotak `attachmentThumb` 64 + ✕; dokumen/audio: ikon + nama (potong tengah, ekstensi tetap) + ukuran | siap / pratinjau tidak ada | TalkBack: "Lampiran: <nama>, <jenis>, <ukuran>" + aksi "Hapus" |
| AttachmentBubble | di dalam bubble owner di atas teks: kisi foto (maks 3 kolom) atau baris berkas | lokal (thumbnail) / riwayat (metadata saja) | tanpa aksi buka di riwayat |
| UploadProgress | bilah 4 dp + "Mengunggah 1 dari 3" + "Batal" | progres dari byte terkirim | diumumkan saat mulai, selesai, gagal saja |
| VoiceRecorderBar | titik `error` + "Merekam" + `m:ss / 2:00` (tidak dipatah) + Batal + Selesai, solid; skala teks besar: tombol pindah ke baris kedua | merekam / terhenti | status berupa teks, bukan warna saja; reduced motion: titik statis |
| VoiceReviewBar | putar/jeda + bilah posisi + durasi + Hapus + Kirim | siap / memutar | semua 48 dp; tanpa gestur tahan |
| VoiceNoteBubble | ikon mic + durasi + putar (bila lokal); transkrip `body` di bawah | tanpa transkrip / transkrip | TalkBack: "Voice note, durasi …" |
| ShareNotice | sheet/kartu satu kalimat + aksi | lihat D10 | tidak pernah berisi aksi "Kirim" |

### Ikon `HyeraIcon` baru (garis, viewBox 24, `currentColor`)

| Nama | Path (stroke 2 kecuali nav 1,8) |
|---|---|
| `menu` | `M4 7h16M4 12h16M4 17h16` |
| `plus` | `M12 5v14M5 12h14` |
| `mic` | `M9 6a3 3 0 0 1 6 0v5a3 3 0 0 1-6 0zM5 11a7 7 0 0 0 14 0M12 18v3` |
| `camera` | `M4 8h3l2-3h6l2 3h3v11H4zM8.5 13a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0-7 0` |
| `image` | `M4 5h16v14H4zM4 16l5-5 5 5 3-3 3 3M15 9h.01` |
| `play` | `M8 5l11 7-11 7z` |
| `pause` | `M8 5v14M16 5v14` |
| `planner` | `M5 5h14v15H5zM5 10h14M9 3v4M15 3v4M9 15l2 2 4-4` |
| `activity` | `M5 20v-6M12 20V5M19 20v-10` |
| `more` | `M5 12h.01M12 12h.01M19 12h.01` |

Ikon yang sudah ada dipakai ulang: `home`, `chat`, `settings`, `spark`, `send`, `back`, `close`, `doc`, `stop`, `retry`.

### Placeholder dan Mode contoh

| Component | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|
| SoonCard | kartu radius 24: ikon, judul, label "Segera hadir" (tepi `outlineStrong`), kalimat, opsional "Buka Chat" | kartu sendiri tidak bisa diketuk | tanpa angka/skeleton; label bukan warna saja |
| SampleBanner | bar solid `warningContainer`/`onWarningContainer` di atas konten: "Mode contoh — kartu di layar ini karangan." + "Matikan" (48 dp) | tidak ikut bergulir; hanya di layar terdampak | diumumkan sekali saat layar dibuka; wrap di 200% |
| SampleTag | label "Contoh" di kartu/kepala kelompok | — | dibaca sebelum isi kartu |
| SampleCard / SampleRow | susunan kartu nyata + SampleTag | ketuk → SnackBar "Ini contoh. Tidak ada yang berubah." | tidak bisa memicu aksi, Chat, atau jaringan |
| MoreList | baris ≥ 56 dp: ikon, judul, subjudul, panah | Pengaturan selalu live | satu node TalkBack per baris |
| SettingToggleRow | judul + teks bantuan + Switch: "Tampilkan data contoh", "Kurangi efek" | mati bawaan; tersimpan | seluruh baris bisa diketuk |

## Aurora Hybrid Slice B (Planner + Activity)

Token lama saja; tidak ada token, warna, atau ikon baru. Baris daftar **solid** (`surface` + tepi `border`), tanpa blur; frosted hanya kapsul nav dan kartu Prioritas (satu grup backdrop).

| Component | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|
| SegmentedToggle | dua pilihan pil ≥ 48 dp; terpilih = isi `primary` + teks `onPrimary` | wrap di 200% | TalkBack membaca "terpilih" |
| ScheduleRow | waktu · judul · jenis (ikon `planner`/`doc`/`spark` + teks); Saran tepi putus-putus `outlineStrong` | ≥ 56 dp; waktu pindah ke atas judul bila sempit | jenis terbaca tanpa warna |
| TaskRow | judul · status teks · tenggat · panah | ≥ 56 dp; "Terlambat" memakai teks + `error` | tanpa kotak centang |
| ActivityCard | ikon jenis · judul · waktu · ringkasan 2 baris · StatusLabel; belum dibaca: titik + teks "Baru" | ≥ 72 dp | satu node TalkBack; titik bukan satu-satunya penanda |
| StatusLabel | teks dalam pil bertepi; Gagal/Kedaluwarsa `error`, Belum pasti `warning` | — | kontras AA; warna bukan satu-satunya penanda |
| SectionError | "Tidak bisa dimuat" + Coba lagi (48 dp) | hanya untuk operasi baca | tidak menutup bagian lain |
| UpdatedAt | `muted` "Terakhir diperbarui HH.mm" | hanya bila waktu diketahui | tidak dikarang |

## Aurora Hybrid Slice C (More + kluster)

Token dan ikon lama; tidak ada yang baru. Ringkasan teratas boleh frosted (grup backdrop yang sama dengan header); baris solid.

| Component | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|
| AmountText | nominal atau "Rp ••••" | tersamar bawaan | TalkBack "nominal disembunyikan"; tidak menggeser tata letak berlebihan |
| RevealButton | "Tampilkan angka" / "Sembunyikan angka", ≥ 48 dp | per kunjungan Finance | nominal tertutup lagi setelah keluar |
| CategoryRow | nama · nominal · batang 4 dp | batang tidak tampil saat tersamar | informasi lengkap tanpa batang |
| SearchField | kolom + tombol Cari (48 dp) | kirim saat Cari | label terbaca TalkBack |
| ItemRow | ikon · judul · keterangan · panah, ≥ 56 dp | — | satu node TalkBack |
| DetailFields | pasangan label `muted` + nilai, solid | field tanpa data tidak tampil | ID bisa Salin |
| ListenBar (opsional) | label + Jeda/Lanjut + Hentikan, solid | hanya bila TTS disetujui | 48 dp; tanpa putar otomatis |
