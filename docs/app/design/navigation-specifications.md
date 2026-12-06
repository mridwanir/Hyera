# Navigation & Information Architecture

## Current shell (preserve)
`StatefulShellRoute.indexedStack` with branches Home `/`, Chat `/chat`, Settings `/settings`. Keep `goBranch(index, initialLocation: index == currentIndex)` semantics. `/start` and `/pairing`/`/pairing/scan` outside signed-in shell. `sessionRedirect` remains authoritative; unknown route uses NotFoundScreen. No private data in path/query. On sign-out clear chat and draft state; never allow back navigation to signed-in content.

Mobile: floating capsule with three labeled accessible destinations; icons Home, chat bubble, gear. Selected tint and visible label/indicator, no reliance on color. Radius 32, horizontal inset 20, actual safe area and 48 dp hit targets. May use styled Material NavigationBar wrapped in padded surface; custom widget only if necessary. Avoid overlays blocking content; reserve height and adapt to keyboard. Wide >=840 dp keep NavigationRail, content max 720 dp. Android back closes sheet/keyboard first, then standard router behavior; no surprising exits.

Future Activity/More may replace or augment Settings only when feature readiness and owner review justify fourth tab. Planner, Finance, Knowledge, Projects, Smart Home as secondary modules; do not add disabled blank destinations. Notification bell only if activity endpoint exists; no red dot without actual unread data. Prototype planner/activity sheets are exploration, not official routes. Preserve single-session chat; no unsupported new-chat reset.

## Flows
Startup → session check → pairing or Home. Pairing → scan/manual → enrollment result → Home. Home → Chat (draft in-memory) → submit → job → response; if blocked show explanation. Settings → theme/language change in-place; logout dialog → existing session flow → Pairing. Future confirmation in context of message, not detached arbitrary actions. Future voice modal returns transcript to composer for user review unless contract supports explicit send.
