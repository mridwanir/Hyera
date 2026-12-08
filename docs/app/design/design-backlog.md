# Design Backlog & Decisions

| ID | Priority | Item | Status / gate |
|---|---|---|---|
| VD-B01 | P1 | Original SVG/Lottie inventory | Missing in supplied res.zip; owner assets or approved new variants needed |
| VD-B02 | P1 | Local Nunito / Plus Jakarta Sans fonts | Proposed; licensed binaries + registration |
| VD-B03 | P1 | Bilingual localization implementation | Approved direction; dependency/ADR review |
| VD-B04 | P2 | Persist theme/language/reduced motion | **Tema: dirancang (`app-design-v1.1`, D5, R6/R7 disetujui owner 8 Des 2026)**, implementasi `app-v0.2.0`. Bahasa/reduced motion: tetap backlog |
| VD-B05 | P1 | Real native chat | Gateway v0.2.0 and security gate; not unlocked by UI |
| VD-B06 | P2 | Contextual insight/Planner/Activity | Contract not in snapshot; demo only |
| VD-B07 | P2 | Voice/attachments | Future capability and permission gates |
| VD-B08 | P1 | Confirmation cards | Backend exact preview/reference/expiry contract |
| VD-B09 | P2 | Additional persona states | Owner permission granted; create individually and review |
| VD-B10 | P1 | Device visual QA and goldens | Not run; implementation needed |
| VD-B11 | P2 | Dark/light parity | Mockups differ in shortcut labels and greeting alignment; normalize to single layout with actual features |
| VD-B12 | P2 | Prototype limitations | Demo reset/pairing/voice/confirmation not production contracts; font system-ui; no live data |
| VD-B13 | P2 | Token `errorContainer`/`onErrorContainer`/`scrim` belum ada di `design-tokens.json` | **Sebagian selesai (`app-design-v1.1`, 8 Des 2026):** `errorContainer`/`onErrorContainer` (+ `warningContainer`/`onWarningContainer`) ditetapkan dengan nilai yang dipakai App; `scrim` masih terbuka |
| VD-B14 | P2 | `textMuted` di atas bagian atas gradient (`sky`) hanya 4,24:1 | proposed: teks di atas gradient memakai `text`; `textMuted` hanya di atas surface solid |
| VD-B15 | P3 | Judul Pairing "Terhubung dengan HYERA" vs "Hubungkan HP" | proposed: implementasi mempertahankan "Hubungkan HP" (dipakai test; tidak ada alasan kontrak) |
| VD-B16 | P2 | Status job di item riwayat (K-1) | Butuh kontrak (opsional); tanpa itu riwayat tanpa label status |
| VD-B17 | P2 | Cuplikan pesan yang dibalas di riwayat (K-2) | Butuh kontrak (opsional); fallback teks generik |
| VD-B18 | P1 | Format sitasi final Core `v0.3.8` (K-3) | **Wajib sebelum `app-v0.2.2`**; parser D7 disesuaikan, fallback tetap |
| VD-B19 | P3 | Chip sumber bisa diketuk → tautan (K-4) | v0.3+; butuh referensi aman dari Core |
| VD-B20 | P3 | Menu header Chat (mis. Pengaturan) setelah R8 | Tidak di v0.2; tinjau bila owner butuh akses cepat |

Design choices made in this package: use prototype #7055BC for light action, separate dark onPrimary pair, propose outline and semantic tokens, preserve three existing tabs, retain responsive rail, add static fallback. These are implementation defaults subject to QA, not separate owner decisions. Current screenshots have generic Material 3 theme; full redesign accepted but security/flow unchanged. Future mockups/asset refinements can be iterative without reopening B1 direction.
