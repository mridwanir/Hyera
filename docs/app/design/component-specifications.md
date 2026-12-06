# Component Library

Nama widget berikut adalah kontrak usulan; adaptasi nama ke repo aktual. Semua widget presentational menerima data/callback, tidak mengambil keputusan backend. Pakai ThemeData/ColorScheme dan ThemeExtension untuk token sanctuary. Semua control min 48 dp, label bilingual, disabled alasan jelas, focus visible, keyboard/touch semantics, no hardcoded colors.

| Component | Anatomy & sizing | State / behavior | Acceptance |
|---|---|---|---|
| SanctuaryBackground | scaffold + gradient/cloud/halo layers | light/dark; decorative only; no pointer interception | no clipping, no contrast regression |
| HyeraPersona | image/animation + external halo; 160–220 hero, 32–40 avatar | enum from UI state; static fallback | master unchanged, contain, reduced motion |
| SanctuaryHeader | avatar, wordmark/title, optional action | bell only if available; title wraps | 48 dp action; no fake badge |
| SanctuaryButton | label/icon, pill or radius 16 | primary/secondary/text/destructive; loading disables duplicate action | text contrast, semantic disabled |
| SanctuaryComposer | multiline text, send, optional mic/attachment | empty disables send; capability false explains; submit via controller once | no submit when gated; keyboard safe; retain draft on recoverable failure |
| SanctuaryCard | padding 16–20, radius 24, optional icon | plain/gradient; clickable only when action exists | readable overlay, expands text |
| ContextualInsightCard | label/title/body, optional action; one card | available/empty/partial/error; stale timestamp if supported | no fabricated insight; hide absent |
| SanctuaryNav | capsule radius 32, 3 items initially | branch selected, label and semantics, safe area | indexedStack state retained; rail wide |
| ChatMessage | user tinted bubble max ~85%; assistant clean text | streaming only if supported; status/copy/reply as available | wrap URLs, no unsafe HTML, accessible reading order |
| JobStatusView | label + progress indicator | sending/queued/running/done/failed/unknown | no fake % or success, no resend after ack |
| ConfirmationCard | summary, before/after or target, expiry, approve/cancel | pending/submitting/expired/confirmed/rejected/error | authoritative reference; one tap; recheck server |
| StateView | persona/icon, title, explanation, optional retry | loading/empty/error/offline/feature unavailable | distinguishes all states; sanitized error only |
| SettingsGroup | section title + rows/dividers | selection, disabled, loading | not overcrowded; ID truncated safely |
| ThemeSelector | segmented System/Light/Dark | explicit selected state | no hidden selection; existing provider |
| LanguageSelector | ID/EN | locale via app root | no mixed UI labels; locale formatting |
| SanctuarySheet | modal sheet radius 28, title, close, content | focus trap/back dismiss, scroll, keyboard | destructive actions explicit; not for every flow |
| PairingCodeField | code field and validation | Crockford normalization existing; paste supported | never log code; manual path always available |
| QRScannerFrame | preview overlay + instruction + manual fallback | camera permission, invalid QR, scan success | camera stops at success/dispose |
| VoicePanel | persona + waveform + controls | future; listening/stopped/processing/speaking/error | mic permission, clear stop/cancel; waveform real or generic labeled |

## Interaction contracts
Do not introduce parallel controllers; Home composer may pass draft through existing chat route or shared presentation state, not through URL with private text. Only one dispatch per user gesture. If route navigation fails, keep draft safely in memory. Keyboard open: composer stays visible, nav may hide if required but returns on close; keep back behavior. Confirmation dismiss is not approve/cancel unless explicit and backend semantics support it. Render markdown only with reviewed safe renderer, no arbitrary HTML/script, allow trusted link protocols and explicit external open. No generic percentage without real progress.

## Layout defaults
Screen horizontal inset 20 (compact 16 if needed), card gap 12–16, section gap 24. Nav safe bottom inset + 12–20, reserve actual height in scroll content. Use existing AppSpacing values through compatibility aliases; do not silently change semantics of `xs/sm/md/lg/xl` throughout repo. Typography and colors from tokens; adapt large text with Wrap/Flexible and scroll rather than fixed height.
