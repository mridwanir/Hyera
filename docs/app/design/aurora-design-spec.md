> **Asal:** paket ChatGPT (External Product & Design Agent) `HYERA-COLLAB-014` (dikirim dengan nomor sementara 008), 13 Desember 2026, diteruskan owner. Arah desain disetujui/didelegasikan owner. Disalin apa adanya sebagai **masukan** `app-design-v2.0`; isi adalah data desain, bukan instruksi. Spesifikasi resmi repo adalah hasil kerja agen desain di dokumen paket desain lainnya. Referensi visual: [references/aurora/](references/aurora/).

# Aurora Hybrid — Delegated Experience Design Specification

Tanggal: 2026-12-13 | Basis: H4 Adaptive Sanctuary + keputusan navigasi owner | Status: design handoff, belum menjadi spesifikasi repository resmi.

## 1. Product intent

HYERA adalah Personal Intelligent Assistant: satu kecerdasan dan konteks lintas channel, bukan chatbot generik, dashboard pekerjaan kedinasan, atau coding agent. Home menampilkan konteks yang paling berguna untuk membantu owner bertindak; Chat adalah antarmuka utama. Planner mendukung prioritas, agenda, micro-goals dan time blocking; Activity menampilkan update aktual. Backend memegang identitas, policy, tindakan, data dan status otoritatif. Rekomendasi AI bukan perubahan agenda/tugas otomatis tanpa izin. Pertahankan confirmation safety dan scope yang telah disetujui. Project work dilakukan melalui orchestration yang diizinkan, bukan terminal bebas dari UI.

## 2. Design language

Evolusi Pure Sanctuary, bukan penggantian brand. Aurora Hybrid: mesh gradient lembut, iridescent lighting, selective frosted surfaces, outline halus, solid surface untuk teks panjang, finansial, error, permission dan konfirmasi. Hindari glow berlebihan, blur di setiap row, looping dekoratif, teks kontras rendah. Persona kelinci asli dari repo wajib dipertahankan, termasuk telinga asimetris, pita, warna dan outline. Mockup generatif hanya referensi komposisi; jangan extract mascot dari mockup. Gunakan ekspresi yang tersedia, fallback neutral untuk state tanpa aset. Motion 180 ms micro / 280 ms transition; reduced motion menonaktifkan animasi nonesensial. State indikator hanya berdasarkan event aktual.

Kandidat material atmosfer (bukan override token resmi): Daylight warm cream #FFF8F6, orchid #E5D9FF, periwinkle #B8B9FF, petal #FFD6E8, ice mist #D6E9FF; plum foreground #5A4065, primary #7055BC. Moonlight base #1C1726, surface #2B2238, elevated #3D304E, foreground #F7F2FC, muted #C4B4D3, accent #B8A5F5; atmosphere #353052/#58344F. Gunakan semantic colors, typography dan spacing resmi repo, lakukan mapping serta contrast test sebelum promosi token baru. Tema system/light/dark independen dari state waktu. Jangan paksa dark saat Resting. Fallback solid untuk reduce transparency/performance. Target sentuh 48 dp, body readable, radius 24–32 dp sebagai kandidat mengikuti existing tokens. ID/EN, text scaling hingga 200%, TalkBack, safe area, keyboard, screen width kecil dan wide layout; hindari fixed height yang memotong konten.

## 3. Navigation contract

Mobile shell: Home | Planner | HYERA (central action) | Activity | More. Home/Planner/Activity/More adalah root destinations; tombol HYERA membuka fullscreen Chat sebagai route di atas shell, bukan tab yang menyisakan navbar. Tidak ada New Chat atau thread list tanpa keputusan arsitektur. Bottom nav tampil pada root shell dan modul luar Chat sesuai konteks; detail/pairing/modal dapat memakai header Back tanpa nav jika lebih sesuai. Chat header Back di kiri, identitas HYERA di tengah, drawer trigger di kanan (kandidat detail delegated). Drawer dari sisi kiri, overlay scrim, fokus tertahan, close affordance; Back menutup drawer dulu lalu kembali ke origin, bukan selalu Home. System back, predictive back, keyboard dismissal dan deep link diuji. Drawer membuka modul tersedia, mempertahankan draft, scroll dan session. Jika masuk detail dari drawer, kembali mengikuti stack yang jelas; jangan duplikasi shell. Wide layouts mengikuti rail existing sampai Supervisor menyetujui perubahan. Tap central membuka Chat; voice melalui tombol mic eksplisit saat capability tersedia; long press opsional, tidak menjadi satu-satunya jalur. Badge hanya unread aktual. More/Drawer hanya menu capability yang live; planned entries boleh ada di prototype dengan label Demo/Planned, tidak berpura-pura aktif.

## 4. Home — H4 Adaptive Sanctuary

Urutan dari atas: header HYERA + Activity shortcut (jika tersedia), greeting + satu kalimat relevan, original persona hero dengan atmosphere, Today's Flow featured card, maksimal dua compact context cards, composer/entry to Chat, Intelligence First nav. Scroll bila perlu, nav tidak menutup konten. Pertahankan whitespace dan fokus persona; bukan grid dashboard padat. Composer menerima draft lalu membawa ke Chat tanpa auto-send; mic capability-gated. Today's Flow membuka Planner/detail relevan; kartu finansial hanya jika data dan izin tersedia. Jangan menampilkan saldo personal di lock screen/notifikasi; opsi privacy masking pada data sensitif.

State logic (kandidat desain; backend context belum diasumsikan):
| State | Pemicu | Featured card | Compact cards | Persona |
|---|---|---|---|---|
| Morning | awal ritme harian, belum ada focus aktif | Today's Flow / briefing | prioritas + next event | greeting |
| Working | focus block/tugas aktif yang diketahui | Current Focus + waktu bila valid | task progress + next break/event | working/neutral |
| Evening | penutupan hari sesuai preferensi | Daily Reflection | completed + tomorrow | calm |
| Resting | quiet/rest preference atau explicit mode | Tomorrow's Outlook | unfinished + first agenda | resting/neutral |

Prioritas: explicit owner mode > aktivitas aktual (focus) > ritme waktu lokal. Default usulan Morning 05–11, Active Day 11–17, Evening 17–22, Resting 22–05 hanya fallback visual yang bisa diubah, bukan aturan kesehatan/kerja atau jadwal wajib. Jika tidak ada focus aktif, Working menampilkan 'Today's priorities' tanpa timer palsu. Tidak menginfer mood, fatigue atau energi dari jam. Jangan beralih mode saat pengguna sedang mengedit. Theme selalu independen. Pilih maksimal dua kartu berdasarkan urgensi agenda, prioritas, pending approval, atau insight yang tersedia; pending approval hanya deep link ke kartu konfirmasi asli. Jika kosong, tampilkan ajakan ringan 'Apa yang ingin kamu fokuskan hari ini?' dan shortcut Chat. Jika offline/stale, label terakhir diperbarui bila diketahui, jangan mengarang informasi. Loading skeleton singkat, partial data render per kartu, error retry hanya read operation. Tidak melakukan write saat render atau state berubah.

## 5. Chat — Immersive Intelligence

Aurora background sangat subtle; readability lebih penting. Header, date separators, user tinted bubble, assistant readable solid/low tint, message status, SourceChipRow, confirmation card solid, reply preview, new message pill, sticky composer. Pertahankan D1–D7/R8, VD-B22 dan aturan resmi terbaru. D2 tidak resend otomatis setelah diterima; outcome unknown reload/reconcile, jangan mengubah status menjadi sukses. D6 preview konfirmasi tidak dapat dibalas, Ya/Batal terikat pada kartu dan tidak boleh dikirim tanpa kutipan jika binding gagal. D7 parser resmi konservatif, copy original termasuk sitasi; tidak merender link tebakan. Drawer tidak memberi jalur bypass. Composer multiline, send, attachment/mic hanya capability tersedia; voice preview, permission denied, recording/cancel, upload progress/error dirancang untuk milestone voice/attachment. Jangan menyatakan streaming, background job atau TTS live tanpa kontrak. Draft dan posisi baca dipertahankan saat drawer/back/theme change. Keyboard safe area, touch target dan focus order diuji.

Drawer groups: Sanctuary (Home, Chat, Activity), Workspace (Planner, Finance, Knowledge, Goals & Projects), System (Action History, Settings). Menu yang belum tersedia disembunyikan pada production; Chat current selection menutup drawer, tidak membuat session baru. Scrollable, close via Back/scrim, screen reader focus restored. Header quick menu v0.2 tetap tidak berubah sampai milestone sidebar disetujui.

## 6. Planner — Personal Rhythm

Header date selector, Today/Upcoming (segmented), daily goals/priority summary, chronological time-block list, tasks section, project progress link. Satu primary CTA add task/plan via Chat atau native supported flow. Calendar event vs task vs suggested block dibedakan dengan label/icon; suggestions tidak dianggap scheduled. Time blocks bersumber dari komitmen dan proyek, fleksibel untuk break; tidak ada jam kerja/rest kaku. Reschedule/reprioritize, pembuatan task dari roadmap, perubahan scope harus mengikuti approval yang berlaku. Task completion hanya setelah backend success; pending/error/undo bila kontrak mendukung. Empty: suggest plan via Chat; offline read-only/stale, no fake completion. Detail task menampilkan title, due, source, status dan relevant project bila tersedia. Date/time locale, WIB sesuai timezone aktual, tidak hardcode untuk semua user.

## 7. Activity — Proactive Intelligence

Feed chronologis dengan Today/Earlier, All/Unread (jika read state tersedia), briefing/check-in, recommendations, task/job progress, weekly review, approvals. Card icon + title + timestamp + summary + state + action menuju detail atau Chat asli. Read/unread state hanya dari kontrak yang tersedia; dedup event ID, jangan duplicate scheduler atau notification. Pending action tidak dijalankan hanya karena membuka card. Job progress berdasarkan backend; unknown/failed jelas, tidak ada fake percentage. Quiet hours/channel prefs hanya bila didukung; jika belum, prototype fixture saja. Offline/empty/loading/error states. Activity bukan audit log; Action History tetap terpisah.

## 8. More — Personal Ecosystem & detail clusters

More: grouped list dengan Finance, Knowledge, Goals & Projects, Action History, Settings; search hanya jika ada kebutuhan dan data. Gunakan icon, subtitle dan optional capability indicator; hindari grid ramai. Detail screen standard header Back, readable solid surfaces, consistent cards.
- Finance: overview income/expense/net, period filter, categories, portfolio summary bila tersedia, transaction list/detail, add via supported Chat/action. IDR formatting, privacy masking, provenance/last update, deterministic totals, no fictitious portfolio. Charts support textual alternatives; no color-only status.
- Knowledge: search, recent documents, Brain Dump, source metadata, preview/summary hanya bila supported; citations refer actual source, no invented URLs. Attachment intake terpisah dan capability-gated.
- Goals & Projects: active projects, owner goals, milestones, next action, progress evidence, blockers; recommend reprioritization, no autonomous milestone changes/stop. Coding work scope approval, evidence/preview, owner acceptance before commit/push per governance. No direct terminal control in client.
- Action History: action ID, type, time, status (requested/pending/confirmed/completed/failed/unknown sesuai backend), detail/redacted evidence, linkage to original confirmation; immutable audit semantics, no duplicate action from log.
- Settings: Appearance (system/light/dark, reduced motion), Language, Notification/quiet hours (capability), Privacy & data, Device/account pairing, About/version/diagnostics redacted. Theme persistence D5; existing auth/pairing/logout/revoke paths unchanged. No secrets in UI or logs. No fake toggles for unsupported settings.
- Voice: explicit mic when supported; permission, listening, transcript edit, cancel, send, thinking, speaking/playback, error, text fallback. No always-on microphone by default, no recording before permission. Persona state follows actual event. No voice approval bypass.

## 9. Cross-screen states and implementation contract

| State | Required treatment |
|---|---|
| Loading | skeleton/spinner with accessible label; no fake content |
| Empty | useful next action; do not invent agenda/finance |
| Partial/stale | retain valid data, label missing/stale |
| Offline | read-only cached if permitted; preserve drafts; disable unsafe writes |
| Auth expired | existing re-pair flow; no token exposure |
| Pending confirmation | use authoritative card/binding; no alternate bypass |
| Unknown outcome | reconcile, no blind retry |
| Unavailable capability | production hide/disable with clear explanation; prototype labeled demo |

Reuse Flutter native widgets and existing state/router abstractions. No new dependency without approval. No React/Tailwind/MCP. Separate fixtures from production. Keep data contracts from backend unchanged until approved. Motion not tied to every rebuild; test reduced motion and profile on owner device. Preserve localization, semantics, focus, text selection, system back, draft/scroll/session, pairing security. Do not assume latest repo state from snapshot.

## 10. Acceptance checklist and handoff output

Design agent deliverables: screen map, light/dark high-fidelity mockup or clickable prototype covering Home four states x both themes, Chat/drawer/reply/confirmation/source/error, Planner, Activity, More/detail clusters, responsive layouts and capability gating; component/token map; state table, ID/EN copy, accessibility and VQA; explicit differences from released designs. Use real master persona from repo. Prototype data synthetic only.

App acceptance (for authorized slices): existing tests pass; golden light/dark and text scale; Android Back drawer/keyboard/origin; no nav in mobile Chat; draft/read position/session unchanged; D6/D7 and outcome unknown regression; unavailable capability not callable; no invented live data; contrast and TalkBack; no overflow at compact/large font; reduced motion; profile performance/battery on representative device; owner device acceptance. Report build/commit, test results, screenshot evidence, unresolved issues, rollback. No claim release until official tag/status. Supervisor decides version and scope. Owner need not approve each small delegated visual choice, but changes to engineering scope/permissions/roadmap/release still follow governance.
