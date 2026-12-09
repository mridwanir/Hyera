# Screen & Interaction Specifications

All screen specs use Pure Sanctuary, both themes, bilingual labels, system safe area, accessibility and capability gating. Existing route names remain unchanged. Future surfaces are design targets, not live navigation promises.

## S01 — Startup / Splash `/start`
Brand wordmark + neutral original persona centered, short loading label “Memeriksa sesi…” / “Checking session…”. System splash can use existing launcher art; do not add delay for branding. Session loading → existing router redirect: signedOut pairing, signedIn Home. Configuration invalid uses safe error view, no network client. Reduced motion static. No unauthorized backdoor route.

## S02 — Pairing `/pairing`
Hero small (120–160), title “Terhubung dengan HYERA” / “Connect to HYERA”; instructions for owner-generated QR, primary scan and secondary manual code, device name (1–40 chars). Manual format XXXX-XXXX, preserve normalization and validation in existing code. Loading disables submit; keyboard scroll. Invalid/expired/used code safe message, device limit instructions, rate-limit retry-after, camera denied manual fallback. Never log/persist code. Success only after enrollment/token/session confirmed, then router Home. QR route `/pairing/scan`: camera preview with accessible close/manual fallback, accepts only existing `hyera-pair:v1:<CODE>` format; do not follow embedded URLs or change API origin. Stop camera upon valid scan/dispose; preserve permission behavior. Existing pairing test cases mandatory.

## S03 — Home `/`
Reference: approved B1 and HTML. Header avatar/wordmark, optional notifications; greeting time-local (not an inference of mood), hero mascot centered within 244 dp region (adapt height on compact display), soft clouds and halo. Composer below hero; then optional one insight, up to two actual shortcuts, floating navigation. Normal padding 20, gaps 12–24. At narrow or short screens allow scroll; never squeeze typography. Move API contract and technical metadata to Settings; show concise connection state only. If signed-in health OK but text_chat false, show “Chat belum tersedia” / “Chat not available” and Telegram fallback guidance; do not open a live composer. If capabilities unknown, loading/error + retry; offline show connection advice and no submit. If chat enabled after gates, composer sends one request via chat controller; voice/attachment gated separately. Insight: only backed by actual contract; static copy “Satu hal dalam satu waktu” may be displayed as editorial greeting, not a fetched task/agenda. No planner data, notification badge or shortcuts unless supported. Mock may show explicitly marked sample data.

## S04 — Chat `/chat`
Header HYERA/avatar, optional session/history action when supported. Empty available state uses original persona and prompt; unavailable state clearly distinct from empty history. Clean assistant text on background, user bubble tinted, no decorative clouds behind long reading. Composer sticky above keyboard, safe bottom, optional mic/attachment according to capabilities. Supports text selection, line wrap, long answer scroll, copy if useful. Keep reading position when user scrolled up; new message indicator optional. New chat in prototype clears demo; do not implement destructive history reset or new conversation until backend contract exists (single shared personal session). Do not surface `[Konteks balasan]` or internal memory. Current snapshot only local in-memory entries and mock jobs; server history later.

| State | UI | Action |
|---|---|---|
| me loading | loading view | no send |
| me failure | safe error | retry read |
| capability false | unavailable + Telegram guidance | no submit |
| empty available | persona and suggested prompts | prompt fills/sends per UI contract |
| sending | user bubble + Sending | block duplicate gesture |
| queued/running | generic progress text | no duplicate submit |
| done | actual returned response | no claim write success unless explicit |
| failed before job ack | safe error | resend only when canResend, same ID |
| failed after ack/unknown | status unknown or failed, reference if safe | reconcile/poll when supported, no blind resend |
| signedOut | clear presentation state | router pairing |

Job logic from current controller: poll policy 500ms initial, capped 5s, max 30 attempts; respects retry-after capped by policy; do not change via visual redesign. Future contract may change; check source. No fake streaming or cancel button unless supported.

## S05 — Settings `/settings`
Groups: Appearance (System/Light/Dark, language ID/EN, reduce motion once supported), Device (name, shortened ID, expiry date), About/System (App version, data source, API contract, safe diagnostics), logout destructive secondary with explicit confirmation. Keep actual `me` data authoritative, errors safe. Offline logout clears local session per existing flow and displays existing server revoke guidance; do not claim remote token revoked when unknown. Theme current in-memory; new persistence only approved ADR. Mock scenario selector only in mock/debug; not in production. Hide future preferences or clearly label unsupported without toggling them as if active.

## S06 — System states and error routes
Use existing LoadingView, EmptyView, ErrorView, AsyncValueView and NotFoundScreen. Loading text and accessible progress, empty only when successful empty source, unavailable for capability false, error for actual failed request, offline for connectivity, unauthorized redirects, rate limited countdown using server retry-after when provided. Never show stacktrace or raw response. 404 return Home. Partial data label distinct from zero. Retrying health/read does not submit chat/action.

## Future design targets (not part of current live App)
| Screen | Layout / interaction | Prerequisite |
|---|---|---|
| Voice | persona, waveform, listening/stop/cancel, transcript preview, speaking playback | permission, recording/transcription/TTS contract; no microphone until user tap |
| Confirmation | exact preview, before/after, scope, expiry if supplied, approve/reject | backend action ID/reply mapping/policy; no client-inferred confirmation |
| Attachments | file chip, validation, upload progress, parsing/result, explicit partial | upload contract; allowed types/size and Alana policy; no auto write |
| Activity | list of briefing/check-in/review, timestamp, unread/ack state | proactive delivery API, real data; no fake unread |
| Planner | next event/tasks, list/detail, empty/error, confirmation for writes | authorized read/write tools and endpoint |
| Finance | cashflow/portfolio cards, source dates and partial state, accessible chart + table | actual financial data contracts; deterministic calculations backend |
| Knowledge | search, document list, provenance/page references, TTL expired | Drive/RAG API and privacy policy |
| Goals/Projects | progress and next action, minimal cards, no speculative metric | Astrid/appropriate contract |
| Smart Home | room/device list, verified state, manual fallback | Home Assistant readiness; explicit action scope |
| Ambient | voice/interaction settings, device availability, opt-in | permissions and ambient device gate |

Each future screen needs acceptance criteria, capability flag/contract and route decision before implementation. No placeholder route reachable as real feature.

---

## App v0.2 (`app-design-v1.1`, 8 Des 2026)

Tambahan untuk S04 Chat dan S05 Settings. Kontrak: [gateway-v0.2-design.md](../gateway-v0.2-design.md) §4.1–§4.7 (tidak berubah). Komponen: `component-specifications.md` bagian "App v0.2". Copy: `localization-copy.json` blok `appV02`. Prototipe: [references/prototype-v0.2.html](references/prototype-v0.2.html). Rilis: D1–D5 `app-v0.2.0`, D6 `app-v0.2.1`, D7 `app-v0.2.2`.

### S04 Chat — susunan v0.2 (atas → bawah)

Header dengan tombol ← Kembali (R8) → banner riwayat gagal (tetap) → daftar pesan → [NewMessagesPill, mengambang] → [ReplyPreviewBar, bila ada] → kotak tulis (sticky di atas keyboard/safe area). **Tanpa nav kapsul di HP** (R8, lihat `navigation-specifications.md` bagian "Chat layar penuh"); rail tetap di lebar ≥ 840. `SelectionArea` di seluruh daftar **diganti** `MessageActionSheet` + "Pilih teks" (R3), sehingga tahan pesan tidak berebut gestur.

### D1 — Status per pesan (`app-v0.2.0`)

Pemetaan dari status yang sudah ada (tanpa field baru):

| Kondisi kontrak / controller | Status tampil | Ikon | Bubble | Di bawahnya |
|---|---|---|---|---|
| `sending` (belum `202`) | Mengirim… | jam | normal | — |
| `202` diterima, job `queued` | Terkirim | ✓ | normal | — |
| `running` | Diproses… | putar (statis bila reduced motion) | normal | tombol Hentikan + teks jujur (tetap seperti v0.1.5) |
| `cancel_requested` | Menghentikan… | putar | normal | teks jujur |
| `succeeded`/`partial`/`awaiting_confirmation` | **tidak tampil** (R1) | — | normal | jawaban HYERA (+ kartu konfirmasi) |
| gagal sebelum `202` (`canResend`) | Gagal terkirim | ⚠ `error` | tepi `error` | penjelas + Kirim ulang (D2) |
| gagal sebelum `202` tidak `retryable` | Gagal terkirim | ⚠ `error` | tepi `error` | `safe_message`, tanpa tombol |
| job `failed`, `outcome_unknown: false` | Gagal diproses | ⚠ `error` | tepi `error` | `MessageProblemCard` merah + Tulis ulang (R2) |
| `outcome_unknown: true` / status `unknown` / batas polling | Hasil belum pasti | ? `warning` | normal | `MessageProblemCard` kuning + Muat ulang riwayat |
| `cancelled`, `outcome_unknown: false` | Dihentikan | ⊘ | normal | — |
| item dari riwayat | tidak tampil | — | normal | jawaban dari riwayat |

Hanya pesan terakhir yang sedang aktif yang menampilkan Mengirim/Terkirim/Diproses; setelah jawaban datang label hilang (fade 180 ms; reduced motion langsung). Label status tidak diumumkan berulang tiap poll.

### D2 — Kirim ulang (`app-v0.2.0`)

| Situasi | Yang dilihat pengguna | Aksi | Aman karena |
|---|---|---|---|
| Mode pesawat / tidak ada koneksi saat kirim | Bubble tetap, "Gagal terkirim", penjelas "Belum sampai ke HYERA. Kirim ulang aman: HYERA tidak akan memprosesnya dua kali." | **Kirim ulang** | `client_message_id`/`Idempotency-Key` sama; replay server mengembalikan job yang sama. |
| Ack hilang (server sebenarnya menerima) | Sama seperti di atas sampai riwayat dimuat; setelah rekonsiliasi (F-APP-15) entri berubah jadi pesan biasa + jawaban | Kirim ulang (bila masih tampil) | Replay → `202` sama. |
| `429 rate_limited` | "Gagal terkirim · terlalu banyak pesan" + tombol nonaktif "Kirim ulang (12)" menghitung mundur dari `Retry-After` | Kirim ulang setelah 0 | Server membatasi; key sama. |
| `409/413/422/503` | "Gagal terkirim" + `safe_message` | — (pengguna bisa Salin teks dari menu) | Tidak `retryable`. |
| `404` pesan yang dibalas tidak ditemukan (D6) | "Gagal terkirim" + "Pesan yang dibalas tidak ditemukan." | **Kirim tanpa kutipan** → pesan baru (key baru), kutipan dibuang | Pesan pertama tidak pernah diterima (`404` sebelum `202`). |
| Job `failed` (diterima, hasil pasti gagal) | "Gagal diproses" + kartu merah `safe_message` | **Tulis ulang** → teks masuk kotak tulis; pengguna menekan Kirim sendiri (pesan baru) | Tidak ada kirim ulang key sama setelah `202` (§4.7). |
| `outcome_unknown` / `unknown` | "Hasil belum pasti" + kartu kuning: "Permintaan ini mungkin sudah dijalankan. Cek dulu sebelum mengirim lagi." | **Muat ulang riwayat** saja. Tidak ada Kirim ulang/Tulis ulang. | Mencegah aksi tulis ganda. |

Selama ada pesan aktif, Kirim ulang nonaktif dengan alasan "Tunggu balasan sebelumnya selesai" (satu pesan aktif, §4.7). Pesan gagal tetap di layar sampai riwayat menggantinya atau App ditutup (in-memory, ADR-APP-005; tidak disimpan lokal).

### D3 — Salin teks (`app-v0.2.0`)

Tahan pesan (user atau HYERA) → `MessageActionSheet` → **Salin teks** → sheet tertutup → SnackBar "Disalin". Yang disalin: teks asli bersih (termasuk sitasi dan URL). **Pilih teks** membuka tampilan teks penuh yang bisa dipilih sebagian (judul "Pilih teks", tombol tutup 48 dp, teks `bodyLarge`). Pesan yang sedang `sending` tidak membuka menu. TalkBack: aksi kustom "Salin teks" pada node pesan.

### D4 — Posisi baca (`app-v0.2.0`)

| Kejadian | Pengguna di dasar (≤ 160 dp) | Pengguna menggulir ke atas (> 160 dp) |
|---|---|---|
| Pengguna menekan Kirim | gulir ke dasar | gulir ke dasar |
| Jawaban HYERA datang / status berubah | ikut ke dasar | **posisi tetap** + NewMessagesPill |
| Riwayat lama dimuat di atas | posisi tetap (sudah ada) | posisi tetap |
| App kembali ke depan + riwayat dimuat ulang | ikut ke dasar bila ada jawaban baru | posisi tetap + pill bila ada jawaban baru |
| Keyboard muncul | konten bawah tetap terlihat | posisi tetap |

Pill hilang saat diketuk atau saat pengguna mencapai dasar. Ini mengganti perilaku `_followTail` sekarang yang melompat ke bawah setiap jumlah entri bertambah.

### D6 — Balas pesan tertentu (`app-v0.2.1`)

Alur: tahan pesan HYERA → Balas (atau geser kanan ≥ 64 dp) → `ReplyPreviewBar` muncul + fokus kotak tulis → tulis → Kirim → `POST /messages` dengan `reply_to_message_id` = `assistant_message_id` pesan itu → bubble user menampilkan `QuotedReply`.

| State | UI |
|---|---|
| Normal | Kutipan 1 baris di atas kotak tulis, ✕ "Batalkan balasan". |
| Teks panjang di pesan asli | Cuplikan dipotong ellipsis; sitasi dan spasi berlebih dibuang. |
| Layar sempit 320–360 | Cuplikan 1 baris; ✕ tetap 48 dp; label "Membalas HYERA" boleh wrap. |
| Skala teks 2,0 | Bar tumbuh tinggi (maks 2 baris cuplikan), kotak tulis tetap terlihat; daftar mengecil, bukan tertutup. |
| Ada pesan aktif | Bar tetap bisa disiapkan; Kirim nonaktif seperti sekarang ("Menunggu balasan…"). |
| Pesan asli di luar layar | Ketuk kutipan di bubble → gulir ke pesan asli + sorot. |
| Pesan asli belum dimuat (riwayat) | Kutipan "Membalas pesan HYERA sebelumnya" (K-2). |
| Server `404` (pesan dibalas hilang) | D2 baris `404`. |
| Balasan ke pesan lama/kedaluwarsa | Dikirim biasa; jawaban jujur dari Core tampil sebagai jawaban biasa. App tidak memutuskan kedaluwarsa. |
| Pesan HYERA tanpa `assistant_message_id` (lokal) / pesan user / kartu | Tidak ada "Balas" (baris menu tidak tampil, geser tidak aktif). |

Riwayat: item user dengan `reply_to_message_id` menampilkan `QuotedReply` bila pesan asisten itu ada di daftar yang dimuat. Teks yang dikirim adalah teks pengguna saja; `[Konteks balasan]` dirakit Core dan tidak pernah tampil.

### D7 — Chip sumber (`app-v0.2.2`, setelah Core `v0.3.8`)

> **Diperbarui `app-design-v1.2` (9 Des 2026).** Keputusan owner D7 opsi A (8 Des 2026): locator bertipe **halaman** (`hlm.`) atau **bagian**. Aturan di bawah menggantikan aturan D7 `app-design-v1.1` (yang hanya mengenal halaman). Implementasi acuan yang identik ada di prototipe (`parseSources` di [references/prototype-v0.2.html](references/prototype-v0.2.html)); semua contoh di tabel D7-E dapat dicoba lewat panel demo "Contoh sitasi D7".

**Format Core `v0.3.8` (teramati):** `[<nama sumber>, <locator>]`, satu sitasi per kurung siku. Locator `bagian N` untuk dokumen teks (Docs, `.md`, `.txt`) dan Brain Dump; `hlm. N` untuk PDF berteks. Nama sumber = nama file (Google Doc tanpa ekstensi) atau `Brain Dump`. Yang teramati hanya satu angka per sitasi; rentang belum pernah teramati (didukung bila muncul, aman bila tidak). Bukti: [v0.3.8-design.md §9.7](../../alana/v0.3.8-design.md).

#### D7-A — Kapan parser jalan

| `result.source_status` | Perilaku |
|---|---|
| `ok`, `partial`, `null` (atau item riwayat, yang tidak membawa status) | Parser jalan (D7-B). |
| `error`, `empty_source` | Parser **tidak** jalan: teks tampil apa adanya, tanpa chip. Jawaban Core sudah menjelaskan; sitasi di teks (bila ada) bukan sumber valid. |

#### D7-B — Aturan parser (presentasi saja, tanpa memanggil apa pun)

1. **Daerah yang tidak diurai.** Tandai dulu: blok kode (dari ```` ``` ```` sampai ```` ``` ```` berikutnya; bila tidak ditutup, sampai akhir teks), code span (`` `…` `` dalam satu baris), dan URL (`http://`/`https://` sampai spasi pertama). Sitasi yang **bersinggungan** dengan daerah ini dibiarkan di teks. Backtick tetap tampil apa adanya (App merender teks biasa).
2. **Cari pola** (case-insensitive, global). Regex acuan (sama di Dart dan JS):
   ```
   \[([^\[\]\n]{1,120}?),[ \t]*(hlm\.?|hal\.?|halaman|p\.|bagian)[ \t]*(\d{1,4})(?:[ \t]*[-–][ \t]*(\d{1,4}))?[ \t]*\]
   ```
   Grup 1 = nama, grup 2 = kata locator, grup 3 = angka awal, grup 4 = angka akhir (opsional).
3. **Jenis locator.** `bagian` → `section`. `hlm`, `hlm.`, `hal`, `hal.`, `halaman`, `p.` → `page`. Kata lain (mis. `slide`, `bab`) tidak cocok → tetap di teks.
4. **Validasi kecocokan.** Kecocokan diabaikan (tetap di teks, tidak jadi chip) bila: nama kosong setelah dirapikan; nama memuat `://`; nama sendiri memuat `, <kata locator> <angka>` (tanda dua sitasi dalam satu kurung, mis. `[A, hlm. 1; B, bagian 2]`); angka awal `0`; angka akhir lebih kecil dari angka awal.
5. **Normalisasi.**
   - Nama: buang spasi di awal/akhir, spasi berurutan jadi satu. Huruf besar/kecil **tidak** diubah.
   - Angka: tanpa nol di depan (`02` → `2`).
   - Rentang: `N-M` / `N – M` → `N–M` (en dash, tanpa spasi). Bila `N = M` → `N` saja.
6. **Dedup.** Kunci = nama ternormalisasi (nama asli, **sebelum** disamarkan) + jenis locator + nilai locator ternormalisasi. Halaman dan bagian **tidak** disamakan (`hlm. 2` ≠ `bagian 2`). `hlm 5`, `hlm. 5`, `hal 5` = sama. Urutan chip = urutan kemunculan pertama.
7. **Cabut dari badan teks.** Setiap kecocokan valid (termasuk duplikat) dihapus beserta **satu** spasi/tab tepat di depannya; bila sitasi di awal baris, satu spasi/tab di belakangnya yang dihapus. Baris yang menjadi kosong karena pencabutan ikut dihapus. Spasi di akhir baris dan di akhir teks dirapikan.
8. **Fallback ke teks asli (tanpa chip)** bila: tidak ada kecocokan valid; atau badan setelah pencabutan tidak berisi satu pun huruf/angka (mis. hanya sitasi, atau sitasi + tanda baca).
9. **Nama tampil.** Nama mirip id (≥ 20 karakter `[A-Za-z0-9_-]`, tanpa spasi dan tanpa titik) → "Dokumen" (`sourceUnnamed`). Selain itu dipotong tengah sampai 28 karakter, ekstensi (≤ 5 karakter setelah titik terakhir) tetap terlihat. Label pembaca layar memakai nama **utuh** (tetap disamarkan bila mirip id).
10. **Teks chip & label.** `page` → `sourceChipPage` "`<nama> · hlm. <loc>`"; `section` → `sourceChipSection` "`<nama> · bagian <loc>`". Label: `sourceSemanticsPage`/`Section` "Sumber: <nama>, halaman N" / "Sumber: <nama>, bagian N"; rentang → varian `…Range` "halaman N sampai M" / "bagian N sampai M".
11. **Salin** (D3) selalu menyalin teks asli lengkap (`result.text`/teks riwayat) termasuk sitasi; teks **tidak** dirakit ulang dari chip. Cuplikan kutipan (D6) memakai badan setelah pencabutan.
12. **Tidak mengarang.** Chip hanya dari sitasi yang ada di teks. Tidak ada sumber, locator, atau tautan tambahan. Tautan di badan teks tetap dirender `LinkifiedText` seperti `app-v0.1.5`. Chip tidak bisa diketuk sampai K-4.

#### D7-C — State tampilan

| State | UI |
|---|---|
| 1–3 sumber | "Sumber" + chip. |
| > 3 sumber | 3 chip + "+N lainnya" (target 48 dp; label "Tampilkan N sumber lainnya"; ketuk → semua chip tampil, tidak dilipat lagi sampai layar dibuka ulang). |
| Nama panjang | Potong tengah, ekstensi tetap ("Laporan Kegiat…ntoh 2026.pdf"). |
| `source_status: partial` | Chip seperti biasa + baris kecil di bawahnya "Sebagian sumber tidak terbaca." (menggantikan footer "Sebagian (partial)"). |
| `source_status: empty_source`/`error` | Tanpa chip, teks apa adanya (D7-A). |
| Format tidak dikenal / rusak | Teks apa adanya untuk sitasi itu; sitasi lain yang valid di jawaban yang sama tetap jadi chip. |
| Skala teks 2,0 | Chip tumbuh tinggi (min 32), teks chip boleh wrap; `Wrap` pindah baris; tanpa overflow horizontal. |

#### D7-D — Batas yang diketahui (aman lewat fallback)

- Sitasi yang menempel langsung ke URL tanpa spasi (`https://contoh.test/x[Panduan Contoh.pdf, hlm. 2]`) dianggap bagian URL → tetap di teks.
- Dua id berbeda yang sama-sama disamarkan bisa menghasilkan dua chip "Dokumen · hlm. 3" (dedup memakai nama asli, sesuai keputusan owner).
- Lebih dari satu sitasi dalam satu kurung belum teramati dari Core; bila muncul, tetap di teks (VD-B21).

#### D7-E — Contoh sintetis (input → tampilan)

Semua nama fiktif. "Badan tampil" = teks di bubble setelah sitasi dicabut. "Disalin" = isi papan klip lewat Salin teks. `⏎` = ganti baris. Hasil dicek dengan implementasi acuan prototipe.

| # | Kasus | Input persis (`result.text`) | Chip yang tampil (urutan) | Badan tampil | Disalin |
|---|---|---|---|---|---|
| P2-01 | Halaman tunggal | `Masa garansi produk 24 bulan [Panduan Contoh.pdf, hlm. 2].` | `Panduan Contoh.pdf · hlm. 2` (label "Sumber: Panduan Contoh.pdf, halaman 2") | `Masa garansi produk 24 bulan.` | input persis |
| P2-02 | Bagian tunggal | `Rapat berikutnya hari Kamis pukul 10.00 [Catatan Rapat Contoh.md, bagian 3].` | `Catatan Rapat Contoh.md · bagian 3` (label "…, bagian 3") | `Rapat berikutnya hari Kamis pukul 10.00.` | input persis |
| P2-03 | Brain Dump | `Ide akhir pekan: jalan pagi di taman kota [Brain Dump, bagian 4].` | `Brain Dump · bagian 4` | `Ide akhir pekan: jalan pagi di taman kota.` | input persis |
| P2-04 | Campuran halaman + bagian | `Biaya pendaftaran Rp150.000 [Panduan Contoh.pdf, hlm. 4]. Jadwal bayar dibahas di rapat [Catatan Rapat Contoh.md, bagian 2].` | `Panduan Contoh.pdf · hlm. 4`, `Catatan Rapat Contoh.md · bagian 2` | `Biaya pendaftaran Rp150.000. Jadwal bayar dibahas di rapat.` | input persis |
| P2-05 | Duplikat persis | `Pengajuan paling lambat 7 hari [Panduan Contoh.pdf, hlm. 5]. Formulir diserahkan ke resepsionis [Panduan Contoh.pdf, hlm. 5].` | `Panduan Contoh.pdf · hlm. 5` (satu chip) | `Pengajuan paling lambat 7 hari. Formulir diserahkan ke resepsionis.` | input persis (dua sitasi tetap ada) |
| P2-06 | Duplikat, ejaan locator beda | `… 7 hari [Panduan Contoh.pdf, hlm. 5]. Formulir ada di halaman yang sama [Panduan Contoh.pdf, hal 5].` | `Panduan Contoh.pdf · hlm. 5` (satu chip; `hal 5` = `hlm. 5`) | `Pengajuan paling lambat 7 hari. Formulir ada di halaman yang sama.` | input persis |
| P2-07 | Nama sama, locator beda | `Jam buka 08.00 [Panduan Contoh.pdf, hlm. 2]. Libur nasional tutup [Panduan Contoh.pdf, hlm. 7]. Kontak darurat ada di bagian awal [Panduan Contoh.pdf, bagian 2].` | `Panduan Contoh.pdf · hlm. 2`, `Panduan Contoh.pdf · hlm. 7`, `Panduan Contoh.pdf · bagian 2` | `Jam buka 08.00. Libur nasional tutup. Kontak darurat ada di bagian awal.` | input persis |
| P2-08 | Lebih dari 3 sumber | `Ringkasan: A [Panduan Contoh.pdf, hlm. 1], B [Catatan Rapat Contoh.md, bagian 1], C [Brain Dump, bagian 2], D [Jadwal Kelas Contoh.pdf, hlm. 3], E [Memo Contoh.txt, bagian 1].` | `Panduan Contoh.pdf · hlm. 1`, `Catatan Rapat Contoh.md · bagian 1`, `Brain Dump · bagian 2`, **`+2 lainnya`** → ketuk: + `Jadwal Kelas Contoh.pdf · hlm. 3`, `Memo Contoh.txt · bagian 1` | `Ringkasan: A, B, C, D, E.` | input persis |
| P2-09 | Nama panjang | `Target tahun ini 120 kegiatan [Laporan Kegiatan Tahunan Yayasan Contoh 2026.pdf, hlm. 12].` | `Laporan Kegiat…ntoh 2026.pdf · hlm. 12` (label memakai nama utuh) | `Target tahun ini 120 kegiatan.` | input persis |
| P2-10 | Nama mirip id | `Catatan arsip menyebut tenggat 30 Juni [1AbCdEfGhIjKlMnOpQrStUv, hlm. 3].` | `Dokumen · hlm. 3` (label "Sumber: Dokumen, halaman 3") | `Catatan arsip menyebut tenggat 30 Juni.` | input persis (id tetap di papan klip, tidak di layar) |
| P2-11a | URL sebagai nama | `Lihat ringkasan [https://contoh.test/panduan, hlm. 2].` | — | sama dengan input | input persis |
| P2-11b | Sitasi di dalam URL | `Tautan: https://contoh.test/cari?q=[Panduan,hlm.2] dan biaya Rp50.000 [Panduan Contoh.pdf, hlm. 3].` | `Panduan Contoh.pdf · hlm. 3` (yang di URL tidak) | `Tautan: https://contoh.test/cari?q=[Panduan,hlm.2] dan biaya Rp50.000.` | input persis |
| P2-11c | Sitasi di code span | ``Format sitasi: `[Panduan Contoh.pdf, hlm. 2]`. Biaya Rp50.000 [Panduan Contoh.pdf, hlm. 3].`` | `Panduan Contoh.pdf · hlm. 3` | ``Format sitasi: `[Panduan Contoh.pdf, hlm. 2]`. Biaya Rp50.000.`` | input persis |
| P2-11d | Sitasi di blok kode | `` Contoh:⏎```⏎[Panduan Contoh.pdf, hlm. 2]⏎```⏎Selesai. `` | — | sama dengan input | input persis |
| P2-12a | Format asing | `Lampiran membahas target [lihat lampiran 3] dan [Notulen Contoh.pdf; halaman tiga].` | — | sama dengan input | input persis |
| P2-12b | Locator asing | `Lihat slide pembuka [Presentasi Contoh.pdf, slide 4].` | — | sama dengan input | input persis |
| P2-12c | Tanpa angka / kurung tak ditutup | `Data ada di [Panduan Contoh.pdf, hlm. ] dan [Panduan Contoh.pdf, hlm. 2` | — | sama dengan input | input persis |
| P2-12d | Dua sitasi dalam satu kurung | `Dua sumber [Panduan Contoh.pdf, hlm. 1; Catatan Rapat Contoh.md, bagian 2].` | — | sama dengan input | input persis |
| P2-12e | Angka 0 | `Sampul [Panduan Contoh.pdf, hlm. 0].` | — | sama dengan input | input persis |
| P2-13a | Isinya hanya sitasi | `[Panduan Contoh.pdf, hlm. 2]` | — (fallback) | sama dengan input | input persis |
| P2-13b | Hanya sitasi + tanda baca | `[Panduan Contoh.pdf, hlm. 2] [Catatan Rapat Contoh.md, bagian 1].` | — (fallback; sisa hanya `.`) | sama dengan input | input persis |
| P2-14 | `source_status: partial` | `Iuran bulanan Rp50.000 [Panduan Contoh.pdf, hlm. 3].` | `Panduan Contoh.pdf · hlm. 3` + catatan "Sebagian sumber tidak terbaca." | `Iuran bulanan Rp50.000.` | input persis |
| P2-15 | `source_status: error` / `empty_source` | `Iuran bulanan Rp50.000 [Panduan Contoh.pdf, hlm. 3].` | — (parser tidak jalan) | sama dengan input | input persis |
| P2-16a | Rentang halaman (belum teramati) | `Prosedur lengkap [Panduan Contoh.pdf, hlm. 8-10].` | `Panduan Contoh.pdf · hlm. 8–10` (label "…, halaman 8 sampai 10") | `Prosedur lengkap.` | input persis (tanda `-` asli) |
| P2-16b | Rentang bagian (belum teramati) | `Keputusan rapat [Catatan Rapat Contoh.md, bagian 2–3].` | `Catatan Rapat Contoh.md · bagian 2–3` (label "…, bagian 2 sampai 3") | `Keputusan rapat.` | input persis |
| P2-16c | Rentang sama | `Aturan parkir [Panduan Contoh.pdf, hlm. 3–3].` | `Panduan Contoh.pdf · hlm. 3` | `Aturan parkir.` | input persis |
| P2-16d | Rentang terbalik | `Aturan parkir [Panduan Contoh.pdf, hlm. 10–8].` | — | sama dengan input | input persis |
| P2-17 | Sitasi di baris sendiri | `Poin penting:⏎• Iuran Rp50.000⏎[Panduan Contoh.pdf, hlm. 3]⏎• Rapat Kamis [Catatan Rapat Contoh.md, bagian 1]` | `Panduan Contoh.pdf · hlm. 3`, `Catatan Rapat Contoh.md · bagian 1` | `Poin penting:⏎• Iuran Rp50.000⏎• Rapat Kamis` | input persis |
| P2-18 | Tanpa sitasi | `Sama-sama, semoga membantu!` | — (tanpa baris "Sumber") | sama dengan input | input persis |

Format final Core sudah diketahui (K-3 selesai di sisi desain, `app-design-v1.2`). Pemetaan chip → tautan (chip bisa diketuk) di luar v0.2 (K-4).

### Tabel state S04 (tambahan v0.2)

| State | Layar | Catatan |
|---|---|---|
| Memuat riwayat pertama | LoadingView "Memuat riwayat…" (tetap) | Menu/geser tidak aktif. |
| Riwayat gagal | Banner + Coba lagi (tetap) | Pesan lokal (termasuk gagal) tetap tampil di bawah banner. |
| Kosong | EmptyView (tetap) | Tidak ada pill/kutipan. |
| Offline saat kirim | D2 baris pertama | Tidak ada banner offline global (tidak ada dependensi konektivitas; F-APP-11). |
| Teks panjang (4000 karakter) | Bubble tumbuh, menu "Pilih teks" untuk seleksi sebagian | Cuplikan kutipan dipotong. |
| Lebar 360–412 | Lihat prototipe; aksi gagal wrap ke baris baru | Tidak ada overflow horizontal. |
| Terang/gelap | Semua komponen memakai token; kontras di `color-typography.md` | |

### S05 Settings — D5 tema tersimpan (`app-v0.2.0`)

`ThemeSelector` tetap (Sistem/Terang/Gelap). Memilih → tema berganti seketika → disimpan di perangkat. Tidak ada pesan saat berhasil. Gagal menyimpan → `ThemePersistenceNote` di bawah selector. Saat App dibuka: nilai tersimpan dibaca sebelum frame pertama; gagal/kosong → Sistem tanpa pesan. Nilai tetap setelah Keluar (R6; bukan data pribadi, bukan riwayat chat — ADR-APP-005 tetap: tanpa database lokal, hanya satu preferensi). Teks bantuan di bawah judul grup Tampilan: "Pilihan tema disimpan di HP ini."
