# HYERA App Visual Design Blueprint v1.0

| Atribut | Nilai |
|---|---|
| Produk | HYERA — Hybrid Executive & Routine Assistant |
| Filosofi | Warm Personal Intelligence |
| Creative direction | Personal Sanctuary, B1 Pure Sanctuary |
| Baseline | Owner menerima prototype 5 Desember 2026; refinement iteratif |
| Target | Android-first, single-user, multi-interface |
| Snapshot | Core v0.3.4 Alana; Gateway v0.1.0; App v0.1.3 (debug) |
| Status | Approved visual direction; proposed implementation details; bukan release gate PASS |

## 1. Visi
HYERA adalah Personal & Ambient Intelligent Assistant, bukan self-care app, chatbot generik, atau dashboard kedinasan. Satu kecerdasan, banyak antarmuka; native App adalah client, data otoritatif dan action policy di backend. Pengalaman: tenang, hangat, playful, minimalis, premium, terpercaya. Persona merupakan pusat interaksi, bukan dekorasi; fokus pada bantuan nyata dan keputusan pengguna.

## 2. Keputusan owner (14/14)
| Area | Keputusan |
|---|---|
| Direction | Warm Personal Intelligence: soft, cute, premium |
| Warna | Boleh turunan, semantic dan eksplorasi palette UI modern |
| Tema | Light/Dark/System |
| Home | Persona-centric dengan input percakapan |
| Persona | Interaktif, ekspresi sesuai aktivitas |
| Chat | Clean conversation seperti ChatGPT |
| Navigasi | Bottom navigation |
| Density | Minimal |
| Motion | Minimal dan fungsional |
| Font | Rounded heading + clean body |
| Bahasa | Indonesia/English, switch Settings |
| Input | Text dan voice setara ketika tersedia |
| Scope | Master design system jangka panjang, implementasi bertahap |
| Redesign | UI/UX boleh menyeluruh, karakter tidak boleh diganti |

Owner juga mengizinkan aset tambahan jika karakter tetap identik, dan menerima HTML interaktif sebagai baseline tahap awal. Ini tidak berarti semua fitur demo sudah ada atau semua spesifikasi angka bersifat final.

## 3. Governance
**Immutable:** identitas produk, karakter asli (telinga asimetris, pita bintang, wajah, proporsi, outline dan warna asli); master assets tidak ditimpa. **Controlled:** palette UI, typography, tokens, navigation, component/motion contracts; catat perubahan di changelog. **Flexible:** copy, layout, spacing, penempatan insight, detail halaman dan micro-interaction dalam batas aksesibilitas. Perubahan keamanan, kontrak, dependency, persistensi atau versioning memerlukan keputusan owner/ADR yang sesuai. Tidak perlu approval berulang untuk setiap detail kosmetik yang konsisten dengan baseline.

## 4. Signature visual
Daylight: warm cream, white, lavender/periwinkle, pastel orchid, blush. Moonlight: midnight plum, deep orchid, lavender glow. Persona tetap cream/pink asli pada keduanya. Hero menggunakan ambient radial gradient, halo, cloudscape yang dibangun dari shape/gradient Flutter; tanpa menutupi wajah atau kontrol. Glass treatment adalah permukaan lembut, border halus, shadow diffuse; blur opsional dan dibatasi. Heading Nunito, body Plus Jakarta Sans (font lokal bila tersedia). Hindari neon berlebihan, ornamen repetitif, grid dashboard padat, pseudo-3D mascot pengganti, dan kontras rendah. Layar serius seperti Chat/Settings memakai background lebih tenang daripada Home.

## 5. Hierarki Home
Header (avatar/wordmark; notifikasi hanya jika tersedia) → greeting lokal → hero persona → composer teks/voice → maksimal satu contextual card → maksimal dua quick actions yang relevan → floating nav. Jika tidak ada insight, hilangkan kartu atau tampilkan greeting statis tanpa mengklaim data personal. Jika fitur belum siap, tampilkan fallback jujur; jangan membuat tombol palsu. Hero adaptif terhadap tinggi layar dan text scaling; konten scrollable. Home bukan self-care dashboard; slogan demo bukan data Core.

## 6. Architecture & scope
Snapshot source: Material 3 seed Indigo, `AppTheme`, `AppColors/AppSpacing/AppRadius/AppSizes`, `themeModeProvider`, `AppShell`, `ContentWidth`, `StatefulShellRoute.indexedStack`, `LoadingView/EmptyView/ErrorView/AsyncValueView`. Routes `/start`, `/pairing`, `/pairing/scan`, `/`, `/chat`, `/settings`. Existing chat capability false di server v0.1.0; mock mampu simulasi job. Theme in-memory; chat in-memory dan clear pada signedOut. Pertahankan 48 dp targets, wide breakpoint 840, content max 720. Jangan ubah redirect, repository, auth, polling, idempotency atau error sanitization untuk redesign. Detail di [Screens](screen-specifications.md) dan kode `apps/hyera_app/lib/`.

## 7. Trust UX
Gateway sehat tidak berarti Core siap. UI membaca health, session, capabilities, job state dari sumber masing-masing. `text_chat`, `attachments`, `push_notifications` adalah capabilities terdokumentasi; voice, planner, activity dan confirmation UI menunggu kontrak/gate yang tepat. Tidak menebak state model dari timer, tidak mengirim ulang setelah job diterima, tidak menampilkan data demo sebagai real. Confirmation backend menentukan preview, target, expiry, reply mapping; tap UI bukan izin untuk bypass guard. Satu memori dengan Telegram adalah keputusan owner, implementasi gateway v0.2.0 masih perlu diverifikasi. Legacy key berawalan literal `=` tidak disentuh client. Tidak ada token, raw system context, stacktrace atau data pribadi di log/diagnostics UI.

## 8. Roadmap desain
VD-01 foundation (tokens/theme); VD-02 persona/splash; VD-03 shell/state views; VD-04 Home/Chat/Settings/Pairing; VD-05 interaction gated; VD-06 localization/accessibility; VD-07 QA. Work package bukan nomor rilis. App v0.1.4/Gateway v0.2.0 berfokus adapter dan staging, v0.1.5 foundation gate, App v0.2 chat production sesuai readiness. Future: voice/attachment, proactive inbox, planner/finance/knowledge/dashboard, goals/project, smart home dan ambient. Tidak boleh membuka fitur sebelum capability/contract dan APP-G01–G08 sesuai roadmap.

## 9. Quality principles
Visual hierarchy, consistent tokens, one primary action, readable at 200% text, no clipping, 48 dp touch, semantic labels, contrast WCAG AA target 4.5:1 normal text dan 3:1 large text/non-text controls, reduced motion, offline clarity, keyboard/safe area, accessible focus. Uji solid token pairs disediakan tetapi gradient dan transparansi wajib diuji pada rendering aktual. Performance: no continuous decorative animations, decode image sesuai ukuran, avoid full-screen BackdropFilter, no new network requests for visuals. Target awal 60 fps pada perangkat 60 Hz atau mengikuti refresh rate perangkat, ukur release/profile build.

## 10. Acceptance & evolution
Owner acceptance atas prototype tercatat. Implementasi lulus bila QA checklist dan regression existing lulus, perangkat target diverifikasi, screenshots kedua tema disimpan, scope dan blockers dicatat. Perubahan minor desain dicatat tanpa memaksa Core version bump. Gunakan design version terpisah; perubahan breaking token/component memerlukan migration notes. Jangan mengklaim aset Lottie tersedia sebelum ditemukan. Lihat [Backlog](design-backlog.md).

## 11. Aurora Hybrid (`app-design-v2.0`, 13 Desember 2026)
Owner menyetujui arah Aurora Hybrid (evolusi Pure Sanctuary, bukan brand baru). Yang diganti: "Navigasi: bottom navigation" tiga tujuan (§2) menjadi Intelligence First dengan HYERA di tengah; "Hierarki Home" (§5) menjadi H4 Adaptive Sanctuary; visual menambah atmosfer mesh dan permukaan frosted selektif. Yang tetap: persona, tipografi, token semantik, Trust UX (§7), prinsip kualitas (§9). Sumber: [aurora-design-spec.md](aurora-design-spec.md) (masukan) dan bagian "Aurora" di navigation/screen/component/color. Mockup H4 hanya referensi komposisi.

## 11. Aurora Hybrid (`app-design-v2.0`, 13 Desember 2026)
Owner menyetujui arah Aurora Hybrid (evolusi Pure Sanctuary, bukan brand baru). Yang diganti: "Navigasi: bottom navigation" tiga tujuan (§2) menjadi Intelligence First dengan HYERA di tengah; "Hierarki Home" (§5) menjadi H4 Adaptive Sanctuary; visual menambah atmosfer mesh dan permukaan frosted selektif. Yang tetap: persona, tipografi, token semantik, Trust UX (§7), prinsip kualitas (§9). Sumber: [aurora-design-spec.md](aurora-design-spec.md) (masukan) dan bagian "Aurora" di navigation/screen/component/color. Mockup H4 hanya referensi komposisi.
