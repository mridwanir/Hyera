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
| Job `failed` (diterima, hasil pasti gagal) | "Gagal diproses" + kartu merah `safe_message` | **Tulis ulang** → teks masuk kotak tulis; pengguna menekan Kirim sendiri (pesan baru). Bila kotak tulis berisi draf lain: tidak ditimpa diam-diam, lihat D2-B (VD-B22) | Tidak ada kirim ulang key sama setelah `202` (§4.7). |
| `outcome_unknown` / `unknown` | "Hasil belum pasti" + kartu kuning: "Permintaan ini mungkin sudah dijalankan. Cek dulu sebelum mengirim lagi." | **Muat ulang riwayat** saja. Tidak ada Kirim ulang/Tulis ulang. | Mencegah aksi tulis ganda. |

Selama ada pesan aktif, Kirim ulang nonaktif dengan alasan "Tunggu balasan sebelumnya selesai" (satu pesan aktif, §4.7). Pesan gagal tetap di layar sampai riwayat menggantinya atau App ditutup (in-memory, ADR-APP-005; tidak disimpan lokal).

#### D2-B — Tulis ulang saat kotak tulis sudah berisi draf (`app-design-v1.3`, VD-B22)

Berlaku untuk aksi **Tulis ulang** di `MessageProblemCard` (job `failed`). Yang dibandingkan: teks kotak tulis dan teks pesan yang gagal, keduanya dipangkas spasi di tepi. **Tulis ulang tidak boleh menimpa draf diam-diam.** Tetap tanpa kirim otomatis.

| Isi kotak tulis | Perilaku |
|---|---|
| Kosong (atau hanya spasi) | Seperti sebelumnya: kotak tulis diisi teks pesan yang gagal, fokus ke kotak tulis, SnackBar `rewriteHint`. |
| Sama dengan teks pesan yang gagal | Sama seperti baris di atas. Tidak ada sheet (tidak ada yang hilang). |
| Draf lain (tidak kosong dan berbeda) | Draf **tidak diubah**. `SanctuarySheet` lokal terbuka (tabel di bawah). |

Isi sheet, dari atas: judul `rewriteConflictTitle`; satu kalimat `rewriteConflictBody`; dua pratinjau maksimal 2 baris, berlabel `rewriteConflictCurrent` (draf sekarang) dan `rewriteConflictFailed` (pesan yang gagal); dua baris aksi tinggi 56: **Pertahankan draf** (pertama, fokus awal) dan **Ganti draf**. Tidak ada token baru: `SanctuarySheet` dan warna yang sudah ada.

| Aksi pengguna | Hasil |
|---|---|
| **Pertahankan draf**, ketuk di luar sheet, geser ke bawah, tombol back, Escape | Sheet tertutup. Draf utuh, tidak ada yang terkirim, kartu merah tetap dengan "Tulis ulang" aktif. Fokus kembali ke tombol "Tulis ulang". Tidak ada SnackBar. **Menutup sheet sama dengan mempertahankan.** |
| **Ganti draf** | Kotak tulis diisi teks pesan yang gagal, fokus ke kotak tulis, SnackBar `rewriteHint`. Draf lama tidak disimpan dan tidak ada urungkan; itu sebabnya sheet bertanya lebih dulu. |

Aturan: satu ketukan satu aksi (ketuk ganda tidak mengganti dua kali); `ReplyPreviewBar` dan kutipan tidak berubah; `uncertain` tidak punya "Tulis ulang" sehingga tidak terkena aturan ini; TalkBack mengumumkan judul sheet dan fokus pertama ada di "Pertahankan draf". Sheet muat di layar 320 dp dan skala teks 2,0 (isi menggulir, dua aksi tetap terlihat). Implementasi di patch App berikutnya, **bukan** `app-v0.2.1`. Prototipe: tombol demo "Tulis ulang saat ada draf (VD-B22)".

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
> **Diperbarui `app-design-v1.3` (9 Des 2026).** Perbaikan kasus tepi parser dari review `HYERA-COLLAB-005` (T1–T8, terverifikasi supervisor pada kode `app-design-v1.2`; T9 = koreksi contoh P2-06). Prinsipnya: **kalau ragu, tampilkan teks asli apa adanya**. Parser tidak mengubah teks di luar sitasi yang dicabut, kecuali perapian spasi/tanda baca lokal di batas pencabutan (aturan 7). Yang berubah: aturan 1, 4, 7, 8, 9, 12 dan baris D7-C/D7-D; yang lain (dedup, halaman ≠ bagian, urutan pertama, nama mirip id → "Dokumen", Salin = teks asli, keputusan owner D7 opsi A dan R5) **tidak berubah**. Kode acuan di prototipe sama dengan aturan ini; tabel D7-E dijalankan sebagai fixture terhadap kode itu.

**Format Core `v0.3.8` (teramati):** `[<nama sumber>, <locator>]`, satu sitasi per kurung siku. Locator `bagian N` untuk dokumen teks (Docs, `.md`, `.txt`) dan Brain Dump; `hlm. N` untuk PDF berteks. Nama sumber = nama file (Google Doc tanpa ekstensi) atau `Brain Dump`. Yang teramati hanya satu angka per sitasi; rentang belum pernah teramati (didukung bila muncul, aman bila tidak). Bukti: [v0.3.8-design.md §9.7](../../alana/v0.3.8-design.md).

#### D7-A — Kapan parser jalan

| `result.source_status` | Perilaku |
|---|---|
| `ok`, `partial`, `null` (atau item riwayat, yang tidak membawa status) | Parser jalan (D7-B). |
| `error`, `empty_source` | Parser **tidak** jalan: teks tampil apa adanya, tanpa chip. Jawaban Core sudah menjelaskan; sitasi di teks (bila ada) bukan sumber valid. |

#### D7-B — Aturan parser (presentasi saja, tanpa memanggil apa pun)

1. **Daerah yang dilindungi (tidak diurai, tidak diubah).** Tandai dulu, **tanpa peka huruf besar/kecil**: blok kode (dari ```` ``` ```` sampai ```` ``` ```` berikutnya; bila tidak ditutup, sampai akhir teks), code span (`` `…` `` dalam satu baris), **tautan Markdown** `[label](tujuan)` (`](` menempel, tujuan tanpa spasi, sampai `)` pertama), dan URL (`http://` atau `https://`, juga `HTTPS://`, sampai spasi pertama). Regex acuan, flag global + tidak peka huruf besar/kecil (sama di Dart dan JS):
   ````
   ```[\s\S]*?(?:```|$)|`[^`\n]+`|\[[^\[\]\n]*\]\([^()\s]*\)|https?:\/\/[^\s<>"]+
   ````
   Sitasi yang **bersinggungan** dengan daerah ini dibiarkan di teks dan tidak jadi chip, termasuk yang berupa label tautan Markdown (T1) atau yang berada di URL berhuruf besar (T2). **Byte di dalam daerah ini tidak pernah berubah** (T7): spasi di akhir baris kode, backtick, dan isi URL tetap. Ini bukan renderer Markdown; pola lain (`**`, `#`, daftar) tidak dikenali dan App tetap merender teks biasa.
2. **Cari pola** (case-insensitive, global). Regex acuan (sama di Dart dan JS):
   ```
   \[([^\[\]\n]{1,120}?),[ \t]*(hlm\.?|hal\.?|halaman|p\.|bagian)[ \t]*(\d{1,4})(?:[ \t]*[-–][ \t]*(\d{1,4}))?[ \t]*\]
   ```
   Grup 1 = nama, grup 2 = kata locator, grup 3 = angka awal, grup 4 = angka akhir (opsional).
3. **Jenis locator.** `bagian` → `section`. `hlm`, `hlm.`, `hal`, `hal.`, `halaman`, `p.` → `page`. Kata lain (mis. `slide`, `bab`) tidak cocok → tetap di teks.
4. **Validasi kecocokan.** Kecocokan diabaikan (tetap di teks, tidak jadi chip) bila: nama kosong setelah dirapikan; nama memuat `://`; nama sendiri memuat `, <kata locator> <angka>` (tanda dua sitasi dalam satu kurung, mis. `[A, hlm. 1; B, bagian 2]`); angka awal `0`; angka akhir lebih kecil dari angka awal; atau kecocokan itu **tepat didahului `[` atau tepat diikuti `]`** (kurung bersarang/ter-escape, mis. `[[A.pdf, hlm. 2]]`, T3). Yang dibiarkan hanya kecocokan itu; sitasi valid lain di jawaban yang sama tetap diproses.
5. **Normalisasi.**
   - Nama: buang spasi di awal/akhir, spasi berurutan jadi satu. Huruf besar/kecil **tidak** diubah.
   - Angka: tanpa nol di depan (`02` → `2`).
   - Rentang: `N-M` / `N – M` → `N–M` (en dash, tanpa spasi). Bila `N = M` → `N` saja.
6. **Dedup.** Kunci = nama ternormalisasi (nama asli, **sebelum** disamarkan) + jenis locator + nilai locator ternormalisasi. Halaman dan bagian **tidak** disamakan (`hlm. 2` ≠ `bagian 2`). `hlm 5`, `hlm. 5`, `hal 5` = sama. Urutan chip = urutan kemunculan pertama.
7. **Cabut dari badan teks.** Hanya sitasi yang lolos aturan 4 **dan** 7b yang dicabut. Teks lain tidak berubah.
   - **7a. Kelompok (T5).** Sitasi valid yang berurutan dan hanya dipisah spasi/tab/NBSP serta paling banyak **satu** `,` atau `;` dicabut sebagai **satu kelompok**; pemisahnya ikut dibuang. Pemisah lain (`dan`, `/`, kata apa pun) memutus kelompok. Duplikat tetap ikut dicabut (aturan 6 hanya mengatur chip).
   - **7b. Label yatim (T6).** Bila sesudah pencabutan sebuah kelompok barisnya berakhir `:` (mis. `Sumber: [X, hlm. 2]`), kelompok itu **tidak dicabut**: sitasinya tetap di teks dan tidak jadi chip. Aturan ini tidak memakai daftar kata label, jadi tidak menebak.
   - **7c. Spasi hanya di batas pencabutan (T4).** Seluruh rangkaian spasi/tab/NBSP tepat di depan dan di belakang kelompok dibuang, lalu diganti **satu spasi** bila teks berlanjut dengan karakter lain, atau **tanpa spasi** bila yang berikut `. , ; : ! ? ) ] }`, akhir baris, atau akhir teks. Sitasi di awal baris: hanya spasi di belakangnya yang dibuang, indentasi tetap. NBSP **hanya** dihitung sebagai spasi di batas ini; NBSP di tempat lain tidak diubah. `\r\n` dipertahankan.
   - **7d. Pagar tanda baca (T5).** Bila pencabutan membuat dua tanda baca `. , ; : ! ?` bertemu langsung yang tadinya dipisah sitasi (mis. `Biaya naik, [X].` → `Biaya naik,.`), **seluruh jawaban** fallback ke teks asli (aturan 8).
   - **7e. Baris kosong dan pemangkasan.** Baris yang menjadi kosong karena pencabutan ikut dihapus. **Tidak ada** pemangkasan spasi lain di badan teks: tidak ada trim di akhir baris atau akhir teks di luar batas pencabutan (T7).
8. **Fallback ke teks asli (tanpa chip, tanpa perubahan apa pun)** bila: tidak ada sitasi yang dicabut; badan setelah pencabutan tidak berisi satu pun huruf/angka (mis. hanya sitasi, atau sitasi + tanda baca); atau pagar 7d kena.
9. **Nama tampil.** Nama mirip id (≥ 20 karakter `[A-Za-z0-9_-]`, tanpa spasi dan tanpa titik) → "Dokumen" (`sourceUnnamed`). Selain itu dipotong tengah sampai 28 **karakter yang terlihat (grapheme cluster)**, bukan unit kode UTF-16, supaya emoji dan karakter gabungan tidak terbelah; ekstensi (≤ 5 karakter setelah titik terakhir) tetap terlihat. Label pembaca layar memakai nama **utuh** (tetap disamarkan bila mirip id).
10. **Teks chip & label.** `page` → `sourceChipPage` "`<nama> · hlm. <loc>`"; `section` → `sourceChipSection` "`<nama> · bagian <loc>`". Label: `sourceSemanticsPage`/`Section` "Sumber: <nama>, halaman N" / "Sumber: <nama>, bagian N"; rentang → varian `…Range` "halaman N sampai M" / "bagian N sampai M".
11. **Salin** (D3) selalu menyalin teks asli lengkap (`result.text`/teks riwayat) termasuk sitasi; teks **tidak** dirakit ulang dari chip. Cuplikan kutipan (D6) memakai badan setelah pencabutan.
12. **Tidak mengarang.** Chip hanya dari sitasi yang ada di teks. Tidak ada sumber, locator, atau tautan tambahan. Tautan di badan teks tetap dirender `LinkifiedText` seperti `app-v0.1.5` (pola `label (https://…)` tampil sebagai label yang bisa diketuk; tidak berubah). Tautan Markdown `[…](…)` **tidak** dirender sebagai Markdown: tampil apa adanya sebagai teks. Chip tidak bisa diketuk sampai K-4.

#### D7-C — State tampilan

| State | UI |
|---|---|
| 1–3 sumber | "Sumber" + chip. |
| > 3 sumber | 3 chip + "+N lainnya" (target 48 dp; label "Tampilkan N sumber lainnya"; ketuk → semua chip tampil). Status "diperluas" tersimpan **per pesan** selama App berjalan: tetap saat daftar digulir, tab berganti, atau Chat dibuka ulang; hilang saat App ditutup. Setelah "+N" hilang, fokus pembaca layar pindah ke **chip pertama yang baru muncul** (chip ke-4), bukan ke awal daftar. |
| Nama panjang | Potong tengah, ekstensi tetap ("Laporan Kegiat…ntoh 2026.pdf"). |
| `source_status: partial` | Chip seperti biasa + baris kecil di bawahnya "Sebagian sumber tidak terbaca." (menggantikan footer "Sebagian (partial)"). Dibaca pembaca layar **setelah** chip terakhir. |
| `partial` tetapi tanpa chip (fallback atau tanpa sitasi valid) | Catatan "Sebagian sumber tidak terbaca." tetap tampil, tepat di bawah jawaban, **tanpa** label "Sumber" dan tanpa baris chip kosong (T8). Catatan tidak bergantung pada ada atau tidaknya chip. |
| `source_status: empty_source`/`error` | Tanpa chip, teks apa adanya (D7-A). |
| Format tidak dikenal / rusak | Teks apa adanya untuk sitasi itu; sitasi lain yang valid di jawaban yang sama tetap jadi chip. |
| Skala teks 2,0 | Chip tumbuh tinggi (min 32), teks chip (nama + locator) boleh wrap dan tidak melebihi lebar kolom jawaban; `Wrap` pindah baris; tanpa overflow horizontal di 320 dan 360 dp, juga untuk nama 28 karakter + locator panjang (mis. `hlm. 1234–1240`); "+N lainnya" tetap ≥ 48 × 48 dp. |

#### D7-D — Batas yang diketahui (aman lewat fallback)

- Sitasi yang menempel langsung ke URL tanpa spasi (`https://contoh.test/x[Panduan Contoh.pdf, hlm. 2]`) dianggap bagian URL → tetap di teks.
- Dua id berbeda yang sama-sama disamarkan bisa menghasilkan dua chip "Dokumen · hlm. 3" (dedup memakai nama asli, sesuai keputusan owner).
- Dua sitasi dalam satu kurung tetap di teks (VD-B21). Dua sitasi **terpisah** yang berurutan dengan `,`/`;` ditangani (7a).
- Kata penghubung di antara sitasi tidak dikenali, jadi bisa tersisa menggantung: `Biaya naik [A, hlm. 1] dan [B, hlm. 2].` → badan `Biaya naik dan.` Teks lain tidak rusak dan Salin tetap teks asli; tidak ada daftar kata penghubung karena itu menebak.
- Tautan Markdown ditandai hanya bila `](` menempel; `[X, hlm. 2] (https://…)` (ada spasi) bukan tautan Markdown, sitasinya tetap dicabut dan URL-nya tetap utuh karena URL dilindungi sendiri.

#### D7-E — Contoh sintetis (input → tampilan)

Semua nama fiktif. "Badan tampil" = teks di bubble setelah sitasi dicabut. "Disalin" = isi papan klip lewat Salin teks. `⏎` = ganti baris, `␍⏎` = CRLF, `␣` = spasi (hanya ditulis bila beberapa atau di ujung baris), `⍽` = NBSP. Hasil dicek dengan implementasi acuan prototipe: 51 input dijalankan sebagai fixture (Node, kode `parseSources` yang sama dengan prototipe), semuanya cocok dengan kolom chip dan badan. Baris P2-19 s.d. P2-32 baru di `app-design-v1.3` (T1–T8, nama berkoma, unicode, CRLF, NBSP, fence tak ditutup, banyak sitasi); P2-06 dikoreksi (T9).

| # | Kasus | Input persis (`result.text`) | Chip yang tampil (urutan) | Badan tampil | Disalin |
|---|---|---|---|---|---|
| P2-01 | Halaman tunggal | `Masa garansi produk 24 bulan [Panduan Contoh.pdf, hlm. 2].` | `Panduan Contoh.pdf · hlm. 2` (label "Sumber: Panduan Contoh.pdf, halaman 2") | `Masa garansi produk 24 bulan.` | input persis |
| P2-02 | Bagian tunggal | `Rapat berikutnya hari Kamis pukul 10.00 [Catatan Rapat Contoh.md, bagian 3].` | `Catatan Rapat Contoh.md · bagian 3` (label "…, bagian 3") | `Rapat berikutnya hari Kamis pukul 10.00.` | input persis |
| P2-03 | Brain Dump | `Ide akhir pekan: jalan pagi di taman kota [Brain Dump, bagian 4].` | `Brain Dump · bagian 4` | `Ide akhir pekan: jalan pagi di taman kota.` | input persis |
| P2-04 | Campuran halaman + bagian | `Biaya pendaftaran Rp150.000 [Panduan Contoh.pdf, hlm. 4]. Jadwal bayar dibahas di rapat [Catatan Rapat Contoh.md, bagian 2].` | `Panduan Contoh.pdf · hlm. 4`, `Catatan Rapat Contoh.md · bagian 2` | `Biaya pendaftaran Rp150.000. Jadwal bayar dibahas di rapat.` | input persis |
| P2-05 | Duplikat persis | `Pengajuan paling lambat 7 hari [Panduan Contoh.pdf, hlm. 5]. Formulir diserahkan ke resepsionis [Panduan Contoh.pdf, hlm. 5].` | `Panduan Contoh.pdf · hlm. 5` (satu chip) | `Pengajuan paling lambat 7 hari. Formulir diserahkan ke resepsionis.` | input persis (dua sitasi tetap ada) |
| P2-06 | Duplikat, ejaan locator beda | `Pengajuan paling lambat 7 hari [Panduan Contoh.pdf, hlm. 5]. Formulir ada di halaman yang sama [Panduan Contoh.pdf, hal 5].` | `Panduan Contoh.pdf · hlm. 5` (satu chip; `hal 5` = `hlm. 5`) | `Pengajuan paling lambat 7 hari. Formulir ada di halaman yang sama.` | input persis |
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
| P2-19a | T1 tautan Markdown | `Baca [Panduan.pdf, hlm. 2](https://contoh.test/file).` | — | sama dengan input | input persis |
| P2-19b | T1 tautan Markdown + sitasi lain | `Baca [Panduan.pdf, hlm. 2](https://contoh.test/file) dulu. Biaya Rp50.000 [Panduan Contoh.pdf, hlm. 3].` | `Panduan Contoh.pdf · hlm. 3` | `Baca [Panduan.pdf, hlm. 2](https://contoh.test/file) dulu. Biaya Rp50.000.` | input persis |
| P2-20 | T2 skema URL huruf besar | `Lihat HTTPS://contoh.test/q=[A.pdf,hlm.2] dan lanjut.` | — | sama dengan input | input persis |
| P2-21a | T3 kurung bersarang | `Contoh [[Panduan.pdf, hlm. 2]].` | — | sama dengan input | input persis |
| P2-21b | T3 + sitasi valid lain | `Contoh [[Panduan.pdf, hlm. 2]] dan biaya Rp50.000 [Catatan Rapat Contoh.md, bagian 1].` | `Catatan Rapat Contoh.md · bagian 1` | `Contoh [[Panduan.pdf, hlm. 2]] dan biaya Rp50.000.` | input persis |
| P2-22a | T4 dua spasi di depan | `Iuran Rp50.000␣␣[Panduan Contoh.pdf, hlm. 2].` | `Panduan Contoh.pdf · hlm. 2` | `Iuran Rp50.000.` | input persis |
| P2-22b | T4 spasi di tengah kalimat | `Iuran␣␣[Panduan Contoh.pdf, hlm. 2]␣␣␣dibayar tiap bulan.` | `Panduan Contoh.pdf · hlm. 2` | `Iuran dibayar tiap bulan.` | input persis |
| P2-23a | T5 kelompok dipisah koma | `Biaya naik [Panduan Contoh.pdf, hlm. 1], [Catatan Rapat Contoh.md, bagian 2].` | `Panduan Contoh.pdf · hlm. 1`, `Catatan Rapat Contoh.md · bagian 2` | `Biaya naik.` | input persis |
| P2-23b | T5 kelompok campur ; dan , | `Aturan baru [Panduan Contoh.pdf, hlm. 1]; [Catatan Rapat Contoh.md, bagian 2], [Brain Dump, bagian 3] berlaku.` | `Panduan Contoh.pdf · hlm. 1`, `Catatan Rapat Contoh.md · bagian 2`, `Brain Dump · bagian 3` | `Aturan baru berlaku.` | input persis |
| P2-23c | T5 pagar: tanda baca bertumpuk | `Biaya naik, [Panduan Contoh.pdf, hlm. 1].` | — | sama dengan input | input persis |
| P2-24a | T6 label yatim | `Sumber: [Panduan Contoh.pdf, hlm. 2]` | — | sama dengan input | input persis |
| P2-24b | T6 label yatim + sitasi lain | `Iuran Rp50.000 [Panduan Contoh.pdf, hlm. 3].⏎Sumber: [Catatan Rapat Contoh.md, bagian 1]` | `Panduan Contoh.pdf · hlm. 3` | `Iuran Rp50.000.⏎Sumber: [Catatan Rapat Contoh.md, bagian 1]` | input persis |
| P2-25 | T7 spasi di blok kode | `` Contoh:⏎```⏎x = 1␣␣␣⏎```⏎Biaya Rp50.000 [Panduan Contoh.pdf, hlm. 3]. `` | `Panduan Contoh.pdf · hlm. 3` | `` Contoh:⏎```⏎x = 1␣␣␣⏎```⏎Biaya Rp50.000. `` | input persis |
| P2-26a | T8 partial tanpa sitasi valid | `Iuran bulanan Rp50.000 [Panduan Contoh.pdf, hlm. ].` | — + catatan "Sebagian sumber tidak terbaca." | sama dengan input | input persis |
| P2-26b | T8 partial, hanya sitasi | `[Panduan Contoh.pdf, hlm. 2]` | — + catatan "Sebagian sumber tidak terbaca." | sama dengan input | input persis |
| P2-27 | Nama berkoma | `Data [Laporan, Desember.pdf, hlm. 3].` | `Laporan, Desember.pdf · hlm. 3` | `Data.` | input persis |
| P2-28 | Nama unicode/emoji panjang | `Ringkasan [Laporan 👨‍👩‍👧👨‍👩‍👧👨‍👩‍👧👨‍👩‍👧 Tahunan Yayasan Contoh 2026.pdf, hlm. 5].` | `Laporan 👨‍👩‍👧👨‍👩‍👧👨‍👩‍👧👨‍👩‍👧 T…ntoh 2026.pdf · hlm. 5` | `Ringkasan.` | input persis |
| P2-29 | CRLF | `Iuran Rp50.000 [Panduan Contoh.pdf, hlm. 3].␍⏎[Catatan Rapat Contoh.md, bagian 1]␍⏎Selesai.` | `Panduan Contoh.pdf · hlm. 3`, `Catatan Rapat Contoh.md · bagian 1` | `Iuran Rp50.000.␍⏎Selesai.` | input persis |
| P2-30a | NBSP di depan sitasi | `Iuran Rp50.000⍽[Panduan Contoh.pdf, hlm. 3].` | `Panduan Contoh.pdf · hlm. 3` | `Iuran Rp50.000.` | input persis |
| P2-30b | NBSP di tengah teks tetap | `Harga Rp 50.000⍽per bulan [Panduan Contoh.pdf, hlm. 3].` | `Panduan Contoh.pdf · hlm. 3` | `Harga Rp 50.000⍽per bulan.` | input persis |
| P2-31 | Fence belum ditutup | `` Biaya Rp50.000 [Panduan Contoh.pdf, hlm. 3].⏎```⏎[Catatan Rapat Contoh.md, bagian 1]⏎belum ditutup `` | `Panduan Contoh.pdf · hlm. 3` | `` Biaya Rp50.000.⏎```⏎[Catatan Rapat Contoh.md, bagian 1]⏎belum ditutup `` | input persis |
| P2-32 | Beberapa sitasi satu baris | `Hasil: A [Panduan Contoh.pdf, hlm. 1] dan B [Catatan Rapat Contoh.md, bagian 2] serta C [Panduan Contoh.pdf, hlm. 1].` | `Panduan Contoh.pdf · hlm. 1`, `Catatan Rapat Contoh.md · bagian 2` | `Hasil: A dan B serta C.` | input persis |

Keterangan baris baru: P2-19/20 = T1/T2 (tautan Markdown, skema URL huruf besar); P2-21 = T3; P2-22 = T4; P2-23 = T5 (kelompok dan pagar fallback); P2-24 = T6; P2-25 = T7; P2-26 = T8; P2-27 s.d. P2-32 = nama berkoma, unicode, CRLF, NBSP, fence tak ditutup, banyak sitasi.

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

---

## Aurora Hybrid — `app-design-v2.0` Slice A (13 Des 2026)

Menggantikan susunan visual S03 dan menambah S04. D1–D7, R5, D6 konfirmasi, dan VD-B22 **tetap berlaku**. Navigasi: `navigation-specifications.md` §Aurora. Material: `color-typography.md` §Aurora. Komponen: `component-specifications.md` §Aurora. Copy: `localization-copy.json` blok `aurora`. Prototipe: [references/prototype-v2.0.html](references/prototype-v2.0.html). Belum diimplementasikan.

### S03 Home

Susunan atas → bawah: [spanduk Mode contoh] → header ✦ "HYERA" → sapaan menurut jam (+ nama dari `me`) → satu kalimat → persona hero → kartu utama → dua kartu ringkas → kotak tulis → status koneksi ringkas. Padding 20; konten bergulir; kapsul nav tidak menutupi konten; di ≥ 840 rail + konten maks 720. Di layar pendek persona boleh turun ke `heroMin`; teks tidak dikecilkan. Tidak ada lonceng. Kartu "Mode demo" (repository mock) tetap seperti sekarang; itu berbeda dari Mode contoh.

| Bagian | Data belum ada (bawaan) | Mode contoh | Setelah API konteks (nanti) |
|---|---|---|---|
| Kalimat di bawah sapaan | "Satu hal dalam satu waktu." | sesuai state | sesuai state |
| Kartu utama | "Alur hari ini" · Segera hadir | contoh sesuai state | data nyata |
| Dua kartu ringkas | "Planner" dan "Keuangan" · Segera hadir | contoh sesuai state | data nyata |

**Kotak tulis Home.** Menulis di draf yang **sama** dengan Chat, sehingga tidak ada draf yang tertimpa. Tombol → "Lanjutkan di Chat" hanya membuka Chat; **tidak mengirim**. Mic hanya bila `voice_notes`: ketuk → buka Chat dan mulai merekam (D9). Tidak ada tombol lampiran di Home. Bila di Chat ada lampiran atau kutipan yang menunggu, tampil satu baris "Ada lampiran/balasan yang belum dikirim di Chat". `text_chat: false` → kartu "Chat belum tersedia" seperti sekarang. Kotak tulis selalu **nyata**, juga saat Mode contoh.

#### Logika state Home

Prioritas: **mode yang dipilih owner > aktivitas nyata (blok fokus aktif dari server) > ritme waktu lokal**. Tidak pernah menebak mood, lelah, atau energi. Tema tidak ikut state. Tanpa data nyata, state hanya memengaruhi sapaan (jam App 04/11/15/18); Mode contoh mengikuti ritme di bawah supaya empat susunan bisa dilihat.

| State | Ritme cadangan | Kartu utama | Kartu ringkas (maks 2) | Persona |
|---|---|---|---|---|
| Morning | 05–11 | Today's Flow / briefing | prioritas, acara berikutnya | `neutral` |
| Working | 11–17 | Fokus sekarang + waktu **hanya bila ada**; tanpa fokus aktif: "Prioritas hari ini" tanpa timer | progres tugas, jeda/acara berikutnya | `neutral` |
| Evening | 17–22 | Refleksi harian | selesai, besok | `neutral` |
| Resting | 22–05 | Gambaran besok | belum selesai, agenda pertama | `neutral` |

- Pemilihan kartu ringkas (data nyata): agenda mendesak, prioritas, konfirmasi tertunda, insight yang tersedia. Konfirmasi tertunda hanya **membuka kartu asli di Chat**.
- State tidak berganti saat owner sedang mengetik.
- Kartu keuangan nyata: angka tertutup ("Rp ••••") sampai diketuk; tidak pernah di notifikasi.
- Data ada tetapi kosong (nanti): "Apa yang ingin kamu fokuskan hari ini?" + Buka Chat.

### Placeholder "Segera hadir"

Untuk setiap area yang belum punya sumber data. Jujur: tidak ada angka, daftar kerangka, skeleton, atau progres.

Anatomi (`SoonCard`): ikon · judul · label "Segera hadir" · satu–dua kalimat isi nanti · opsional **Buka Chat** (hanya bila Core sudah bisa menjawabnya; tanpa teks isian, tanpa kirim). Di bawah daftar kartu satu baris: "Ingin melihat susunannya? Nyalakan data contoh di Pengaturan." yang membuka Pengaturan.

| Layar | Judul kartu | Isi penjelasan | Buka Chat |
|---|---|---|---|
| Home | Alur hari ini | "Ringkasan prioritas dan agenda hari ini akan muncul di sini." | ya |
| Home | Planner / Keuangan | "Tugas dan agenda." / "Ringkasan bulan ini." | — |
| Planner | Agenda & time block · Tugas · Proyek | "Jadwal, blok fokus, dan saran waktu." · "Daftar tugas dan statusnya." · "Langkah berikutnya tiap proyek." | ya untuk agenda dan tugas |
| Activity | Aktivitas | "Briefing, check-in, dan persetujuan akan muncul di sini. Untuk sekarang pesan itu datang lewat Telegram." | — |
| More | daftar: Finance, Knowledge, Goals & Projects, Action History (subjudul "Segera hadir"), Pengaturan | — | — |
| Finance | Keuangan | "Pemasukan, pengeluaran, dan transaksi." | ya |
| Knowledge | Pengetahuan | "Cari dan lihat dokumenmu." | ya |
| Goals & Projects | Tujuan & proyek | "Target, milestone, dan hambatan." | — |
| Action History | Riwayat tindakan | "Apa yang sudah HYERA lakukan, beserta statusnya." | — |

Layar placeholder **tidak memanggil endpoint apa pun**, sehingga tidak punya state loading, error, atau offline.

### Mode contoh

**Sakelar** "Tampilkan data contoh" di Pengaturan, **mati** secara bawaan, disimpan di HP seperti tema. Teks bantuan: "Data karangan untuk melihat susunan layar. Chat tidak terpengaruh."

| Aturan | Rincian |
|---|---|
| Spanduk | `SampleBanner` "Mode contoh — kartu di layar ini karangan." + **Matikan**; menempel di atas (tidak ikut bergulir) di Home, Planner, Activity, More, Finance, Knowledge, Goals & Projects, Action History |
| Label | setiap kartu dan setiap kelompok daftar berlabel **"Contoh"**; TalkBack membaca "Contoh" sebelum isi |
| Nilai | jelas fiktif: "Rapat Contoh", "Proyek Contoh A", rupiah berpola ("Rp 1.111.000") |
| Tanpa aksi | tidak ada Ya/Batal, centang, atau kirim. Ketuk kartu atau tombol → "Ini contoh. Tidak ada yang berubah." (baris daftar di More tetap membuka layar modulnya: itu navigasi nyata) Tidak pernah membuka Chat, menulis draf, atau memanggil server |
| Tidak dicampur | satu area berisi data nyata **atau** contoh, tidak keduanya |
| Tidak terpengaruh | Chat, drawer, Pengaturan, kotak tulis, status koneksi, badge (tetap tidak ada), notifikasi |

Isi contoh per layar (susunan yang kelak diisi data nyata; rinciannya Slice B/C): **Home** kartu sesuai state. **Planner** Hari ini/Mendatang, prioritas, blok waktu berlabel Kalender / Tugas / **Saran (belum terjadwal)**, daftar tugas. **Activity** Hari ini/Sebelumnya: briefing, check-in, persetujuan. **More** subjudul contoh per modul. **Finance** pemasukan, pengeluaran, selisih, transaksi. **Knowledge** daftar dokumen fiktif. **Goals & Projects** proyek dengan langkah berikutnya dan hambatan. **Action History** tindakan dengan status.

### S04 Chat — Aurora

Atas → bawah: header (menu di kiri · persona + "HYERA" di tengah; tanpa tombol Kembali, keputusan owner 15 Des 2026) → banner riwayat gagal → daftar pesan → [NewMessagesPill] → [ReplyPreviewBar] → [AttachmentTray] → baris kotak tulis. Latar atmosfer tipis hanya di bagian atas. Bubble owner tetap `surfaceElevated`; jawaban HYERA di `background` solid; kartu konfirmasi, kartu masalah, chip sumber, status per pesan **tidak berubah**. Pemisah tanggal hanya bila riwayat membawa waktu.

**Baris kotak tulis:** [+ lampiran] · kolom teks (1–4 baris, maks 4000) · [mic **atau** Kirim].

| Keadaan | Tombol kanan | Tombol + |
|---|---|---|
| Kosong, `voice_notes: true` | mic | tampil bila `attachments: true` |
| Ada teks atau lampiran | Kirim | sama |
| Ada pesan aktif | Kirim nonaktif, "Menunggu balasan…" (teks dan lampiran tetap bisa disiapkan); mic nonaktif | aktif |
| `voice_notes: false` | Kirim (nonaktif bila kosong) | sama |
| `attachments: false` (**produksi sekarang**) | Kirim | **tidak ada** |

Kapabilitas dibaca dari `GET /api/v1/me`; App tidak menebak. Capability tidak ada = tidak ditampilkan (bukan nonaktif).

### D8 — Lampiran

> Kontrak: [gateway-v0.3-design.md §4 dan §4.4a](../gateway-v0.3-design.md); GW21–GW28 **disetujui owner 13 Des 2026**. Angka diambil dari `me.limits` bila ada.

Job berlampiran boleh berjalan sampai **420 detik** (§4.4b R6): App terus memantau selama itu, bukan batas ±200 detik pesan teks.

**Satu pesan = 1 dokumen, ATAU 1–5 foto, ATAU 1 audio.** Maks 20 MB per berkas. Dokumen = PDF, XLSX, XLS, CSV. Foto = JPEG, PNG, WebP, HEIC. Audio (dipilih lewat Berkas) = m4a, ogg, mp3, webm. Jenis lain **ditolak dengan jujur** (GW24).

Alur: + → sheet **Kamera · Galeri · Berkas** (izin diminta saat itu) → baki lampiran di atas kotak tulis → owner boleh menambah teks → **Kirim** → unggah → `POST /messages`. **Tidak ada byte yang keluar dari HP sebelum Kirim.**

| State | Tampilan | Aksi |
|---|---|---|
| Memilih | picker sistem | batal = tidak ada perubahan |
| Izin ditolak | SnackBar penjelasan; ditolak permanen → sheet dengan "Buka Pengaturan HP" | teks tetap |
| Siap kirim | chip/thumbnail: ikon jenis atau gambar, nama (potong tengah), ukuran, ✕ | hapus per item; ketuk foto → pratinjau |
| HEIC tanpa pratinjau | ikon gambar + nama | tetap bisa dikirim |
| Terlalu besar | tidak masuk baki; pesan "… lebih dari 20 MB" | — |
| Jenis tidak didukung | tidak masuk baki; "HYERA App belum bisa mengirim jenis ini" | — |
| Lebih dari 5 foto | tidak ada yang dibuang diam-diam: sheet "Ambil 5 pertama" / "Batal" | — |
| Campuran jenis | yang sudah ada dipertahankan; sheet "Satu pesan hanya satu jenis": **Pertahankan** / **Ganti lampiran** | — |
| Baki penuh (1 dokumen, 1 audio, atau 5 foto) | tombol + membuka alasan "Sudah penuh" | — |
| Mengunggah | bubble owner dengan lampiran + progres **byte nyata** (bilah + "2 dari 3"), tombol Batal | Batal → tidak terkirim, lampiran dan teks kembali ke kotak tulis; titipan yang sudah sampai dibuang (`DELETE /uploads/{id}`) |
| Gagal unggah (jaringan) | "Gagal terkirim" + "Kirim ulang" (D2, key unggah dan pesan sama) | salinan lokal masih ada selama App hidup |
| Ditolak server (besar, jenis palsu, campuran, kuota) | "Gagal terkirim" + `safe_message`, tanpa Kirim ulang | "Kembalikan ke kotak tulis" |
| `410 upload_expired` / salinan lokal hilang | "Gagal terkirim" + "Lampiran sudah tidak ada. Pilih lagi.", tanpa Kirim ulang | teks kembali ke kotak tulis; pilih ulang (pesan baru, `Idempotency-Key` unggah **baru**, §4.4c R15) |
| Owner membuang lampiran pesan yang gagal | — | titipan dibuang (`DELETE`); `409` (sudah terpakai) → muat ulang riwayat |
| Terkirim / Diproses | status D1; progres unggah hilang; **tanpa** persentase pemrosesan | Hentikan seperti D1 |
| Core gagal membaca | jawaban HYERA biasa yang menjelaskan (bukan kartu merah) | — |
| Riwayat (App dibuka ulang) | bubble berisi nama, jenis, ukuran; **tanpa** thumbnail dan tanpa buka/unduh | — |

Interaksi: **D6** balas + lampiran diperbolehkan (§4.4a R2); kutipan tampil di bubble berlampiran. **D2** kirim ulang hanya sebelum `202`; sesudah `202` berlaku aturan hasil belum pasti (tanpa kirim ulang). **D2-B** "Tulis ulang" untuk pesan berlampiran hanya mengisi teks; lampiran harus dipilih lagi (ditulis di bawah tombol). **D3** Salin menyalin teks saja. **Konfirmasi:** lampiran tidak pernah dihitung sebagai "ya". Berkas tidak disimpan permanen di HP; salinan sementara dihapus setelah `202`, saat dihapus owner, atau saat Keluar.

Privasi: di baki tampil "Berkas dikirim ke server HYERA-mu setelah kamu menekan Kirim. Salinannya disimpan di Drive Hyera." (GW25).

### D9 — Voice note

Pola: **ketuk mulai, ketuk berhenti** (tidak perlu menahan; bisa dipakai dengan TalkBack dan satu jari). Maks **2 menit**. Format m4a (`audio/mp4`; cadangan ogg/opus bila transkripsi gagal di uji Core). App mengirim durasi lewat `X-Audio-Duration-Ms` (1–120000).

| State | Tampilan | Aksi |
|---|---|---|
| Izin pertama | penjelasan singkat → dialog sistem | tolak → kembali ke kotak tulis |
| Ditolak | SnackBar "Izin mikrofon diperlukan untuk merekam" | coba lagi lewat mic |
| Ditolak permanen | sheet "Buka Pengaturan HP" | — |
| Merekam | `VoiceRecorderBar` menggantikan baris kotak tulis: titik merah + "Merekam" + waktu `m:ss / 2:00`; ✕ Batal; ■ Selesai | gelombang hanya bila amplitudo nyata |
| 1:50 | pengumuman "10 detik lagi" | — |
| 2:00 | berhenti otomatis → Dengar ulang. **Tidak terkirim** | — |
| Terputus (telepon, App ke belakang, mic direbut) | berhenti, bagian yang terekam disimpan → Dengar ulang + "Rekaman terhenti" | — |
| Dengar ulang | `VoiceReviewBar`: putar/jeda, durasi, Hapus, **Kirim** | Back tidak membuang |
| < 1 detik | dibuang, "Rekaman terlalu singkat" | — |
| Mengunggah / gagal | seperti D8 | — |
| Terkirim | `VoiceNoteBubble`: ikon mic + durasi; putar hanya selama salinan lokal ada | — |
| Transkrip | "Transkrip: …" di bawah bubble **bila server mengembalikannya** | bisa Salin |
| Gagal transkripsi | jawaban HYERA yang menjelaskan | rekam lagi |
| Riwayat | "Voice note · m:ss" dari `duration_ms` (tanpa durasi: "Voice note"), tanpa putar | — |

Voice note dikirim sendiri: tanpa teks dan tanpa lampiran lain. Draf teks tidak disentuh dan kembali setelah rekaman dikirim atau dihapus. Kalau baki lampiran terisi, mic tidak tampil. Tidak ada mic yang selalu menyala; suara tidak bisa menjawab konfirmasi tanpa kartu asli (teks transkrip "ya" tidak mengikat kartu tanpa balasan ke kartu itu).

### D10 — Berbagi dari aplikasi lain

HYERA muncul di menu Bagikan Android untuk berkas/gambar yang didukung, teks, dan tautan (`SEND`, `SEND_MULTIPLE`). Hanya aktif untuk berkas bila `attachments: true`.

```mermaid
flowchart TD
  A[Bagikan ke HYERA] --> B{Sudah pairing dan sesi aktif?}
  B -- tidak --> C["Layar Pairing + 'Hubungkan HP dulu, lalu bagikan lagi.' Isi tidak disimpan"]
  B -- ya --> D{Jenis, jumlah, ukuran sesuai D8?}
  D -- tidak --> E["Chat + penjelasan; tidak ada yang ditambahkan"]
  D -- ya --> F{Kotak tulis / baki sudah berisi?}
  F -- tidak --> G["Chat: teks/lampiran disiapkan, fokus kotak tulis"]
  F -- ya --> H["Sheet: Pertahankan / Tambahkan atau Ganti"]
  G --> I["Owner menekan Kirim"]
  H --> I
```

| Kasus | Perilaku |
|---|---|
| Belum pairing / sesi habis | Ditolak jelas; **tidak** disimpan sementara (menghindari berkas pribadi tertinggal dan terkirim dari sesi lain) |
| App sedang menunggu balasan | Disiapkan; Kirim nonaktif sampai selesai |
| Draf teks ada, yang dibagikan teks/tautan | Sheet: **Pertahankan draf** (bawaan) / **Tambahkan di bawah draf**. Menutup = pertahankan |
| Baki berisi, yang dibagikan sejenis (foto, total ≤ 5) | Ditambahkan |
| Baki berisi, jenis lain atau penuh | Sheet: **Pertahankan** (bawaan) / **Ganti lampiran** |
| Berkas + teks sekaligus | teks mengikuti aturan draf, berkas mengikuti aturan baki |
| `attachments: false` | Teks/tautan tetap disiapkan; berkas: "Server belum menerima berkas. Gunakan Telegram." |
| Offline | Tetap disiapkan; Kirim gagal → D2 |
| Sedang merekam | Rekaman dihentikan ke Dengar ulang; isi yang dibagikan disiapkan sesudahnya |

**Tidak pernah kirim otomatis.** Isi berkas atau tautan adalah data, bukan perintah.

### State matrix Slice A

| Keadaan | Home | Planner / Activity / More | Chat | Lampiran / voice |
|---|---|---|---|---|
| Belum ada sumber data (bawaan) | kartu "Segera hadir" | kartu "Segera hadir" | — | — |
| Mode contoh | spanduk + kartu "Contoh" | spanduk + isi "Contoh" | tidak terpengaruh | tidak terpengaruh |
| Loading | kotak tulis menunggu `me` | tidak ada (tanpa panggilan) | LoadingView riwayat | +/mic belum tampil sampai kapabilitas diketahui |
| Offline | status + Coba lagi; draf tetap | tampilan statis yang sama | banner riwayat; D2 saat kirim | pilih/rekam bisa; kirim gagal → Kirim ulang |
| Sesi habis | Pairing | Pairing | draf, baki, rekaman dibersihkan | salinan sementara dihapus |
| Konfirmasi tertunda | tidak ada kartu (belum ada sumber) | tidak ada | `ConfirmationCard` solid | lampiran bukan jawaban |
| Hasil tidak pasti | — | — | kartu kuning (D2) | tidak ada unggah ulang otomatis |
| Kemampuan tidak tersedia | tanpa mic | — | tanpa +/mic; `text_chat:false` → "Chat belum tersedia" | disembunyikan |

State data nyata Planner dan Activity ada di bagian Slice B di bawah; More di Slice C.

## Aurora Hybrid Slice B — Planner dan Activity (`app-design-v2.0`)

Belum ada API App untuk agenda, tugas, atau aktivitas. **Produksi hari ini** tetap placeholder "Segera hadir" (+ Mode contoh, lihat Slice A). Bagian ini merancang susunan yang dipakai Mode contoh sekarang dan data nyata nanti. Keduanya satu susunan; bedanya Mode contoh berlabel "Contoh" dan tanpa aksi (tanpa filter belum-dibaca). Begitu API suatu layar ada, layar itu menampilkan data nyata dan Mode contoh tidak berlaku lagi di sana. Kebutuhan data: P7 di [app-design-v2.0-progress.md](../app-design-v2.0-progress.md).

### S05 Planner

Atas → bawah: [spanduk] → judul "Planner" → segmen **Hari ini | Mendatang** → baris tanggal (+ "Diperbarui HH.mm") → Prioritas (maks 3) → Jadwal → Tugas → baris "Proyek" → tombol utama **Tambah lewat Chat**.

| Bagian | Isi dan perilaku |
|---|---|
| Segmen | Hari ini (bawaan) / Mendatang = 7 hari sesudah hari ini, dikelompokkan per tanggal; hari tanpa isi tidak ditampilkan. Pilihan bertahan selama App hidup. Tidak ada pemilih tanggal di versi pertama |
| Prioritas | daftar bernomor, hanya dari server; App tidak mengurutkan atau memilih sendiri |
| Jadwal | `ScheduleRow` urut waktu; acara sepanjang hari di atas. Tiga jenis, dibedakan **teks + ikon + tepi** (bukan warna saja): **Kalender**, **Tugas**, **Saran · belum terjadwal** (tepi putus-putus) |
| Saran | tidak ikut dihitung sebagai jadwal; aksi hanya "Bahas di Chat". Tidak ada "Terima" sampai ada kontrak tulis dengan konfirmasi |
| Tugas | `TaskRow`: judul, status teks (**Belum / Terlambat / Selesai**), tenggat. **Tanpa kotak centang** (belum ada kontrak selesai-tugas); ketuk → detail tugas |
| Proyek | satu baris → layar Goals & Projects |
| Tambah lewat Chat | membuka Chat dengan kotak tulis fokus; tanpa teks isian, tanpa kirim, draf tidak disentuh |

Waktu memakai zona dan format HP. Nama zona (mis. "WIB") ditulis di baris tanggal; bila zona data server berbeda, jam tetap zona HP. Tidak ada jam kerja atau istirahat baku, tidak ada timer atau persentase.

#### S05a Detail tugas

Layar detail (← , tanpa nav): judul, status, tenggat, sumber ("Dicatat lewat Telegram/App"; tanpa info: baris tidak tampil), proyek (bila ada). Tombol "Bahas di Chat" (aturan sama dengan Tambah lewat Chat). Tugas yang sudah dihapus: "Tugas ini sudah tidak ada." + Kembali. Menjadwal ulang, mengubah prioritas, atau menyelesaikan tugas dilakukan di Chat dengan konfirmasi yang berlaku.

### S06 Activity

Atas → bawah: [spanduk] → judul "Activity" → [Semua | Belum dibaca] → **Hari ini** → **Sebelumnya** → [Muat lebih lama].

- Filter dan titik belum-dibaca di nav **hanya** bila server memberi status baca. Tanpa itu keduanya tidak ada.
- Terbaru di atas. Satu peristiwa = satu kartu (dedup `event_id`); pembaruan job mengganti kartu yang sama, tidak menambah.
- `ActivityCard`: ikon jenis · judul · waktu · ringkasan maks 2 baris · label status. Seluruh kartu = satu tombol → detail.
- Membuka kartu **tidak pernah** menjalankan, menyetujui, atau mengulang apa pun.
- Activity bukan log audit; Action History tetap terpisah.

| Jenis | Status yang boleh tampil |
|---|---|
| Briefing, Check-in, Pengingat, Tinjauan mingguan | — |
| Saran | "Saran" (bukan tindakan) |
| Proses | Menunggu giliran · Diproses · Selesai · Gagal · Hasil belum pasti · Dihentikan. **Tanpa persentase** |
| Persetujuan | Menunggu · Disetujui · Dibatalkan · Kedaluwarsa |

#### S06a Detail aktivitas

Layar detail: judul, waktu, teks penuh (solid, bisa Salin), status. Tombol "Buka di Chat" hanya bila item menunjuk pesan di riwayat App. Nominal keuangan di ringkasan feed ditutup ("Rp ••••"); angka hanya di detail.

#### Persetujuan (deep link)

Konfirmasi berlaku **per kanal** (GW12, gateway-v0.2). Activity tidak punya tombol Ya/Batal.

| Asal konfirmasi | Di detail aktivitas |
|---|---|
| App, menunggu | **Buka kartu di Chat** → Chat digulir ke kartu konfirmasi asli dan fokus ke kartu; Back kembali ke detail aktivitas |
| App, kartu tidak ada di riwayat yang termuat | Muat riwayat; tetap tidak ketemu → "Kartu konfirmasi tidak ditemukan. Minta lagi lewat Chat." |
| Telegram, menunggu | "Jawab di Telegram. Persetujuan ini dibuat di sana." Tanpa tombol |
| Sudah dijawab atau kedaluwarsa | status saja |

### State matrix Slice B (berlaku setelah API ada)

| Keadaan | Planner | Activity |
|---|---|---|
| Kemampuan belum ada (**sekarang**) | placeholder | placeholder |
| Mode contoh | spanduk + susunan berlabel "Contoh", tanpa aksi | sama |
| Loading pertama | indikator berlabel "Memuat…"; tanpa isi karangan | sama |
| Kosong | "Belum ada agenda atau tugas hari ini." + Tambah lewat Chat | "Belum ada aktivitas." |
| Sebagian gagal | bagian yang berhasil tetap tampil; bagian gagal: "Tidak bisa dimuat" + Coba lagi (hanya membaca) | halaman lama gagal: baris "Coba lagi" di bawah |
| Basi (muat ulang gagal) | data terakhir + "Terakhir diperbarui HH.mm" | sama |
| Offline tanpa data di memori | "Koneksi tidak tersedia" + Coba lagi | sama |
| Sesi habis | Pairing; data di memori dibuang | sama |
| Konfirmasi tertunda | — | kartu Persetujuan "Menunggu" |
| Hasil tidak pasti | — | "Hasil belum pasti" + penjelasan "Cek dulu sebelum meminta lagi."; tanpa ulang |

Muat ulang: saat layar dibuka dan tarik-untuk-segarkan (tersedia juga sebagai aksi TalkBack). Data hanya di memori (ADR-APP-005: tanpa cache di disk). "Kosong" dan "gagal" tidak pernah disamakan.

## Aurora Hybrid Slice C — More dan kluster (`app-design-v2.0`)

Aturan yang sama dengan Slice B: **produksi hari ini** hanya placeholder "Segera hadir" (+ Mode contoh); susunan di bawah dipakai Mode contoh sekarang dan data nyata per layar begitu API-nya ada. Semua kluster **hanya baca**; perubahan lewat Chat dengan konfirmasi yang berlaku. "Bahas di Chat" / "Catat lewat Chat" membuka Chat dengan kotak tulis fokus, tanpa teks isian dan tanpa kirim. Pengaturan selalu nyata.

### S07 More

Judul "More" → daftar `MoreList`: Finance, Knowledge, Goals & Projects, Action History, Pengaturan. Tanpa pencarian. **More tidak memanggil server** dan tidak menampilkan angka.

| Keadaan baris | Subjudul |
|---|---|
| Belum ada API | "Segera hadir" |
| Mode contoh | label "Contoh" + isi contoh singkat |
| API ada | keterangan tetap ("Pemasukan, pengeluaran, dan portofolio.", "Dokumen dan catatan", "Proyek dan target", "Tindakan HYERA") |
| Pengaturan | "Akun, perangkat, dan tampilan." |

> Teks Finance dan Pengaturan: keputusan SUP 20 Des 2026 (K-6 audit isi), menggantikan "Pemasukan dan pengeluaran" dan "Tampilan, perangkat, dan privasi". Kode `app-v0.4.0` belum mengikuti: [F-APP-31](../../findings.md).

### S08 Finance

> **Revisi 19 Des 2026:** bagian Portofolio, layar S08b, penyamaran diperluas (D1–D3), dan keputusan VD-B34 (tangkapan layar diizinkan) diatur di [finance-portfolio-extension.md](finance-portfolio-extension.md). Bila bertentangan, dokumen itu yang berlaku.

← "Finance" → [Bulan ini | Bulan lalu] → Ringkasan (pemasukan, pengeluaran, selisih) + **Tampilkan angka** → Per kategori → Portofolio (hanya bila server memberikannya) → Transaksi → **Catat lewat Chat**.

- **Penyamaran:** semua nominal "Rp ••••" secara bawaan, termasuk kategori, portofolio, transaksi, dan detail; batang perbandingan ikut disembunyikan. "Tampilkan angka" / "Sembunyikan angka" berlaku sampai owner keluar dari Finance atau App ke belakang. TalkBack membaca "disembunyikan". Pencegahan tangkapan layar (`FLAG_SECURE`): **belum disetujui** (VD-B34). Mode contoh menampilkan nominal fiktif tanpa penyamaran (tujuannya melihat susunan).
  *Digantikan (20 Des 2026):* lama tampilan angka dan kontrol privasi diatur [finance-portfolio-extension §1 D1–D3 dan §13 U1](finance-portfolio-extension.md#13-revisi-owner-20-des-2026-setelah-uji-hp) (satu status global, tersamar lagi saat App ke belakang, ikon mata). VD-B34 **ditolak** owner ([ADR-ROADMAP-002](../../roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md) K4).
- Total berasal dari server (deterministik); App tidak menjumlah ulang atau memperkirakan. Format IDR `id-ID`.
- Kategori: nama + nominal sebagai teks; batang hanya hiasan pembanding. Tanpa grafik yang bergantung pada warna.
- Portofolio: nilai + "harga per <waktu>". Tanpa data: bagian tidak ada (bukan Rp 0).
- **Sumber tidak lengkap** (`partial`): "Sebagian sumber belum terbaca. Angka mungkin belum lengkap." **Sumber gagal**: SectionError, tidak pernah Rp 0. Tanpa transaksi: "Belum ada transaksi di periode ini."
- **S08a Detail transaksi:** nominal (tersamar mengikuti pilihan), jenis (Pemasukan/Pengeluaran sebagai teks), kategori, tanggal, keterangan, kanal pencatat, diperbarui. Aksi: Bahas di Chat. Tanpa ubah atau hapus.

### S09 Knowledge

← "Knowledge" → kotak cari → Dokumen terbaru → Catatan (Brain Dump).

- Cari mengirim kueri saat owner menekan Cari (bukan tiap ketikan). Kueri tidak disimpan di HP. Kosong: "Tidak ada yang cocok." Hapus kueri → kembali ke daftar.
- Baris: ikon jenis, nama, jenis, tanggal. Tanpa thumbnail, tanpa tautan, tanpa unduh.
- **S09a Detail dokumen/catatan:** nama, jenis, tanggal masuk, sumber (Drive Hyera / Brain Dump), ringkasan **hanya bila server menyediakan**; tanpa ringkasan: baris tidak tampil. Aksi: Bahas di Chat. Jawaban bersumber tetap di Chat (D7); App tidak membuat URL.
- Menambah berkas tetap lewat lampiran Chat (D8), bukan di sini.
- Mode contoh: kotak cari diganti tombol contoh (tanpa aksi).

### S10 Goals & Projects

← judul → Proyek aktif (nama, "n dari m milestone", langkah berikutnya, hambatan bila ada) → Target.

- **S10a Detail proyek:** tujuan, milestone (tiap baris status teks: Belum / Berjalan / Selesai), langkah berikutnya, hambatan, bukti kemajuan (teks + tanggal), diperbarui. Aksi: Bahas di Chat.
- Angka milestone hanya dari server; tanpa persentase hitungan App. Saran ubah prioritas tampil berlabel "Saran"; tidak ada perubahan otomatis.
- Pekerjaan coding tidak dijalankan dari sini (tanpa terminal; persetujuan mengikuti tata kelola).

### S11 Action History

← "Action History" → daftar per tanggal → [Muat lebih lama].

- Baris: nama tindakan, waktu, status: **Diminta · Menunggu konfirmasi · Dikonfirmasi · Selesai · Gagal · Hasil belum pasti · Dibatalkan**.
- **S11a Detail:** ID tindakan (bisa Salin), jenis, waktu, status, kanal asal, rincian yang sudah disamarkan server.
- Catatan tidak bisa diubah: **tanpa** ulang, batalkan, hapus, atau Ya/Batal. Tindakan dari App: "Lihat di Chat" (deep link ke kartu/pesan asli). Dari Telegram: "Dibuat di Telegram." (GW12).

### S05 Pengaturan — Aurora

Layar detail (←). Urutan:

| Grup | Isi |
|---|---|
| Tampilan | Tema Sistem/Terang/Gelap (D5, teks bantuan tetap); "Kurangi efek" |
| Data contoh | "Tampilkan data contoh" (hilang bila semua area sudah punya API) |
| Perangkat | nama, ID singkat, berlaku sampai (tetap) |
| Privasi dan data | teks, bukan sakelar: "Di HP: sesi dan pilihan tampilan. Riwayat chat App disimpan di server sampai 90 hari." |
| Tentang dan sistem | versi, sumber data, kontrak API (tetap; tanpa URL server, token, atau id chat) |
| Logout | tombol + dialog yang sudah ada (tidak diubah) |

Tidak ditampilkan sampai kemampuannya ada: bahasa (VD-B03), notifikasi dan jam tenang. Animasi mengikuti setelan Android; tidak ada sakelar sendiri. "Simulasi mock" tetap hanya di mode demo.

### Suara: "Dengarkan" jawaban (opsional, VD-B26)

**Belum disetujui untuk dibangun** (ditunda 15 Des): butuh dependensi TTS baru (brief §6). Rancangan bila disetujui:

- Aksi **Dengarkan** pada jawaban HYERA (bersama Balas/Salin). Tidak pernah memutar otomatis.
- Selama memutar: `ListenBar` di atas kotak tulis: "Membacakan jawaban" + Jeda/Lanjut + Hentikan. Hanya satu jawaban sekaligus.
- Berhenti saat: keluar dari Chat, App ke belakang, mulai merekam, telepon masuk, atau pesan itu hilang dari daftar.
- Teks yang dibacakan = isi jawaban tanpa sitasi dan chip sumber. Kartu konfirmasi bisa dibacakan, tetapi suara tidak menjawab konfirmasi.
- Suara di perangkat (offline). Tidak ada suara offline Bahasa Indonesia → "Suara belum tersedia di HP ini."; teks tidak dikirim ke layanan lain.
- Percakapan suara bolak-balik (dengar–berpikir–bicara) tidak dirancang: belum ada kontrak. Mic tetap D9.

### State matrix Slice C (setelah API ada)

Loading, kosong, sebagian gagal, basi, offline, dan sesi habis mengikuti matriks Slice B. Tambahan:

| Keadaan | Perilaku |
|---|---|
| Kosong | Finance "Belum ada transaksi di periode ini." · Knowledge "Belum ada dokumen atau catatan." · Goals "Belum ada proyek aktif." · History "Belum ada tindakan." |
| Item sudah tidak ada | "Data ini sudah tidak ada." + Kembali |
| Cari gagal | SectionError; kueri tetap di kotak |
| Hasil tindakan tidak pasti | status "Hasil belum pasti" + "Cek dulu sebelum meminta lagi." |
