# Changelog

## 2.0 — 2026-12-15 (`app-design-v2.0`, "Aurora Hybrid")
- Brief: [agent-prompt-app-design-v2.0.md](../agent-prompt-app-design-v2.0.md) (replaces the never-run v1.4 brief). Input: [aurora-design-spec.md](aurora-design-spec.md) (`HYERA-COLLAB-014`). Choices and open items: [progress](../app-design-v2.0-progress.md). Slices A (`94c13d5`, revised `55c26b1`), B (`6f4169f`) and C (`33bba47`) accepted 15 Dec 2026. **Design only; nothing is implemented in the App.**
- Differences from 1.3:
  - Navigation: five destinations (Home, Planner, HYERA, Activity, More); Settings moves under More; left drawer in Chat; Back from Chat returns to the origin screen; new Back table.
  - **Owner decision, 15 Dec 2026** (replaces the delegated choice of Back on the left and menu on the right): the Chat header has the menu button on the **left** and **no visible Back button**; Chat is left only with system Back (drawer closes first, then the origin screen, or Home). Drawer edge-swipe stays off. Reason given by the owner: a button on the right with a drawer from the left felt inharmonious.
  - Home H4: greeting, persona hero, cards, shared-draft composer. Areas without data show "Segera hadir"; an off-by-default sample mode shows the layout with made-up data and no actions.
  - Planner, Activity, Finance, Knowledge, Goals & Projects, Action History: read-only layouts for when their APIs exist. No Yes/No outside the original confirmation card; confirmations are answered in their own channel (GW12); finance amounts masked by default.
  - Settings: reduce effects, sample data toggle, privacy text.
  - D8 attachments, D9 voice note, D10 share from other apps (shown only when the server capability is on; follows gateway-v0.3 §4–§4.4c).
  - Material: static mesh plus one frosted backdrop group per layer, solid fallback. Tokens added: `auroraMist`, `auroraBloom` and three sizes; existing tokens unchanged.
  - Unchanged: D1–D7, R5, VD-B22, confirmation safety.
- Prototype [references/prototype-v2.0.html](references/prototype-v2.0.html); VQA-60..96 (all NOT RUN in the App); backlog VD-B23..B35.
- Not approved (designed only): "Dengarkan"/TTS (VD-B26, new dependency) and `FLAG_SECURE` on finance screens (VD-B34).
- Open contract needs: table P7 in the progress document.
- Migration: none in code yet. Rollback: revert the v2.0 design commits; 1.3 rules return.

## Perapian dokumen — 2026-12-12 (tanpa versi desain baru)
- Dihapus `implementation-brief.md` (brief awal paket v1.0, sudah digantikan brief `docs/app/agent-prompt-app-design-*.md`) dan `flutter-implementation.md` (snapshot App 0.1.3, usang). Isinya tetap ada di riwayat Git.
- `README.md` dan `visual-qa-checklist.md`: baris status diperbarui (implementasi Flutter sudah ada; hasil VQA dicatat di dokumen progres).
- Tidak ada perubahan token, spesifikasi, aset, atau kontrak.

## 1.3 — 2026-12-12 (`app-design-v1.3`, D7 parser fixes + VD-B22)
- Brief: [agent-prompt-app-design-v1.3.md](../agent-prompt-app-design-v1.3.md). Findings T1–T9 from ChatGPT review `HYERA-COLLAB-005`, re-run by the supervisor on the v1.2 prototype; owner approved the triage (9 Dec 2026) and the decisions below (12 Dec 2026).
- `screen-specifications.md` §D7-B: protected regions now cover Markdown links `[…](…)`, case-insensitive URL schemes and code (T1, T2, T7: bytes inside are never changed); nested/escaped brackets fall back (T3); whitespace tidied only at the removal boundary (T4); consecutive citations separated by one `,`/`;` removed as one group, and stacked punctuation after removal falls back for the whole answer (T5); a line left ending in `:` keeps its citation in the text (T6, no label word list); `partial` note shown with or without chips (T8). §D7-E grows to 51 synthetic examples (P2-19..P2-32: links, `HTTPS://`, nesting, spacing, groups, orphan label, code spaces, partial, comma names, emoji names, CRLF, NBSP, unclosed fence, several per line); P2-06 corrected (T9).
- §D2-B (VD-B22): "Tulis ulang" never silently replaces a different, non-empty draft: local sheet "Ganti draf" / "Pertahankan draf", closing = keep, no auto-send. New `localization-copy.json` keys `rewriteConflict*`.
- `component-specifications.md` `SourceChipRow`: one screen-reader node per chip, focus to the first newly shown chip after "+N", 200% text at 320/360 dp, expanded state per message for the session, `partial` note read after the chips.
- `visual-qa-checklist.md`: VQA-50..59. `design-backlog.md`: VD-B22 designed (not implemented), VD-B10 extended (real-font device screenshots for D1–D4), VD-B21 updated.
- Prototype `references/prototype-v0.2.html`: new `parseSources` (same rules as the spec), all P2 cases in the D7 picker, VD-B22 demo. Supervisor check: parser output vs §D7-E 51/51 (Node), no JS errors and no horizontal overflow at 360/412 dp light/dark.
- No tokens, dependencies, assets or contract changes.
- Migration: the App agent implements D7 (with §D7-E as fixtures) and VD-B22 in `app-v0.2.2`. Rollback: revert this design commit; v1.2 rules return.

## 1.2 — 2026-12-09 (`app-design-v1.2`, D7 typed source chips + backlog cleanup)
- Brief: [agent-prompt-app-design-v1.2.md](../agent-prompt-app-design-v1.2.md). Owner decision D7 option A (8 Dec 2026, with ChatGPT `HYERA-COLLAB-002/003`): typed locator `hlm.` (page) / `bagian` (section), matching Core `v0.3.8` citations ([v0.3.8-design.md §9.7](../../alana/v0.3.8-design.md)). Owner reviewed the P2 examples, backlog changes and prototype on 9 Dec 2026 and approved closing.
- `screen-specifications.md` §D7 rewritten (replaces the v1.1 page-only rules): D7-A when the parser runs (`error`/`empty_source` → no chips), D7-B parser rules + reference regex (code blocks, code spans and URLs not parsed; dedup by original name + locator kind + normalized value, page ≠ section, first-occurrence order; fallback keeps unknown formats in text; answer that is only citations → original text), D7-C states, D7-D known limits, D7-E 29 synthetic examples (input → chips → body → copied text).
- `component-specifications.md` `SourceChipRow`: typed locator, min height 32 that grows with text scale, center-aligned `Wrap` so chips don't stretch next to the 48 dp "+N" button, semantics per kind and range.
- `localization-copy.json` `appV02`: new keys `sourceChipPage`, `sourceChipSection`, `sourceSemanticsPage`, `sourceSemanticsPageRange`, `sourceSemanticsSection`, `sourceSemanticsSectionRange`, `sourceMoreSemantics`. `sourceChip` and `sourceSemantics` kept and marked `deprecated`.
- `visual-qa-checklist.md`: VQA-38 extended; new VQA-42..49 (every P2 case, light/dark, text scale 2.0, TalkBack, "+N" 48 dp, copy = original text).
- `design-backlog.md`: VD-B05 done; VD-B08, VD-B10, VD-B14 partial with what's left; VD-B18 (K-3) done on the design side; new VD-B21 (several sources in one bracket, ranges). Each status change links its evidence.
- Prototype `references/prototype-v0.2.html`: `parseSources`/`CITE` updated (same code as the spec), demo buttons for section and mixed citations, "Contoh sitasi D7" picker with all P2 cases. Checked at 360/412 dp, light/dark: no JS errors, no horizontal overflow.
- No tokens, dependencies, assets or contract changes. D1–D6 and R8 untouched.
- Migration: the App agent implements D7 in `app-v0.2.2` using §D7-E as parser fixtures. Rollback: revert this design commit; v1.1 D7 rules return (page-only, still safe through fallback).

## 1.1 — 2026-12-08 (`app-design-v1.1`, App v0.2)
- Scope: [app-v0.2-scope.md](../app-v0.2-scope.md) §2, brief [agent-prompt-app-design-v0.2.md](../agent-prompt-app-design-v0.2.md). Owner reviewed prototype v0.2 and approved R1–R7 (8 Des 2026); owner requested R8 (Chat without bottom navigation on phones).
- Added "App v0.2" sections (v1.0 text untouched) in components, screens, navigation, motion, color/typography, QA (VQA-27..41) and copy block `appV02`: D1 message status, D2 safe resend vs. uncertain result, D3 copy menu, D4 reading position + "Pesan baru", D5 saved theme, D6 reply with quote, D7 source chips with fallback, R8 full-screen Chat.
- Tokens added: `errorContainer`, `onErrorContainer`, `warningContainer`, `onWarningContainer` (light/dark, WCAG AA evidence). No existing token changed. Closes VD-B13 except `scrim`.
- Prototype `references/prototype-v0.2.html` (standalone, synthetic data, demo-labelled).
- Contract needs recorded, not invented: K-1..K-4 in [app-design-v1.1-progress.md](../app-design-v1.1-progress.md) §4 (K-3 citation format required before `app-v0.2.2`).
- Migration: App agent implements per release (D1–D5 + R8 → `app-v0.2.0`, D6 → `app-v0.2.1`, D7 → `app-v0.2.2`). Rollback: revert this design commit; v1.0 sections remain valid.

## 1.0 — 2026-12-05
- Owner accepted Pure Sanctuary B1 direction and HTML prototype as initial baseline, iterative refinement allowed.
- Documented 14 discovery decisions, original persona protection plus additional asset permission, light/dark/system, bilingual UI and text/voice parity when ready.
- Established implementation defaults, semantic tokens, contrast checks, screen/component/nav/motion specs, QA gates and Claude Code phased brief.
- Included original persona source and lossless PNG derivative, approved prototype reference, exploratory mockups and launcher archive. No claim of Flutter implementation or animation library completion.

Future changes: record date, design version, owner decision if required, affected tokens/components, migration, evidence and rollback. Never rewrite release history.
