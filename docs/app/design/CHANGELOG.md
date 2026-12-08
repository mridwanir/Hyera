# Changelog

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
