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
