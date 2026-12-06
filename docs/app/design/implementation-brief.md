# Claude Code — Implementation Brief (Pure Sanctuary v1.0)

## Mission
Implement approved Pure Sanctuary UI incrementally in existing HYERA Flutter App without changing Core/Gateway business rules. Read README, Blueprint, tokens, screen/component/nav/persona specs, QA, backlog and current repository docs/ADRs before edits. Owner approved prototype baseline, not every implementation detail or dependency. Work in separate branch, not main; never push/tag without approval. Do not claim full completion from generated code alone.

## Phase 0 — Preflight and report
Inspect git status, current branch/version, latest docs/versioning and App/Gateway ADRs, pubspec/lock, lib/test/android assets, actual capability/contract, and design package paths. Compare to supplied snapshot v0.1.3; if already v0.1.4+ preserve newer behavior. Run baseline analyze/test if feasible, record failures. Identify pending core/gateway work and avoid collisions. Report planned scope/files, dependencies (approval required), asset gaps, migration/rollback, and test plan. STOP only for material security/scope conflicts, dependency changes, missing required files or owner release decision. For ordinary visual choices follow baseline and record assumptions.

## VD-01 — Foundation
Implement tokens, explicit ColorScheme, ThemeExtension, typography fallback, component theme; keep compatibility aliases for current token names. Register neutral PNG only after checking file hash and alpha; font/localization additions only with approval. Maintain current theme provider. Unit tests mapping light/dark and contrast, theme switch; no backend changes. Acceptance VQA-06/07.

## VD-02 — Persona & brand
Copy approved canonical asset as manifest; create `HyeraPersona`, static fallback, background painter/gradient, startup view without artificial delay. Native launcher resources review optional; preserve existing manifest security. No generated replacement character. New pose/animation backlog if unavailable. Acceptance VQA-01/09/21/26.

## VD-03 — Shell & state views
Restyle AppShell to floating capsule (three routes), keep rail wide and branch preservation; update state views and safe labels. No route expansion for future demo. Tests VQA-02/03/04/05/10/11/20.

## VD-04 — Essential screens
Home persona-centric, actual connection/capability state, no unsupported insights; Chat clean reading with existing controller; Settings grouped, logout behavior preserved; Pairing and QR visual redesign only. Build mock and exercise server baseline without opening chat. VQA-12–17/24. Preserve `sessionRedirect`, `canResend`, correlation IDs, and safe errors.

## VD-05 — Interactive experience (conditional)
Only after corresponding Gateway/Core contract ready: Home-to-Chat draft dispatch, shared history, confirmation cards, attachments/voice/activity. Real chat gate according to roadmap. If not ready, use mock fixtures or hide, never connect demo action to real endpoint. No new storage or API contract invented. Acceptance VQA-15–19/23/25 and applicable APP-G.

## VD-06 — Localization & accessibility
Implement bilingual UI via approved gen-l10n strategy, format labels, OS theme/reduced motion, TalkBack and text scaling. Persist preferences only ADR accepted. VQA-04–09.

## VD-07 — QA and handoff
Run format/analyze/tests/build; golden and device captures; record QA results, actual dependency changes, asset manifest updates, remaining P2/P3, and rollback plan. Do not mark APP-G PASS unless tested within scope. Owner decides merge/tag and version number; design version independent. Report in Markdown: summary, files changed, before/after screenshots, command outputs, tests count, regression/security impact, blockers, next actions.

## Anti-scope
No refactor of Core/n8n, gateway auth, Telegram memory, arbitrary tool execution, migration to new state management, new backend data sources, automatic confirmation, native voice or local DB ahead of readiness. No secret/logging or raw chat data in screenshots. No direct `main` changes. No full rewrite of existing architecture. Revert isolated commits if visual regression; preserve baseline app and existing tests. If dependency rejected, implement static Flutter fallback.
