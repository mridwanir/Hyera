# Flutter Implementation Guide

## Verified snapshot inventory
`pubspec.yaml` 0.1.3+4, Dart ^3.11.4; Flutter 3.41.6 per progress report. Dependencies Dio, Riverpod, secure storage, GoRouter, mobile_scanner; no asset/font registrations or SVG/Lottie/localization packages listed. `lib.zip` contains existing theme/shell/screens/controllers and repository. Source snapshot not a guarantee of current main; fetch and compare before edits. Target Tecno Camon 40 Pro Android 16, minSdk 26, target SDK 36 per report. Existing tests reported 146 pass at v0.1.3; not rerun for this package.

## Mapping (extend, don't replace)
| Existing path under `apps/hyera_app/lib/` | Work |
|---|---|
| `core/theme/app_tokens.dart` | preserve current spacing aliases; add sanctuary palette/roles, sizes |
| `core/theme/app_theme.dart` | explicit light/dark ColorScheme mapping, TextTheme and component themes, ThemeExtension for decorative tokens |
| `core/theme/theme_mode_provider.dart` | preserve current behavior; no storage migration by default |
| `app/app.dart` | theme wiring; locale/localizations only approved change; keep session/provider wiring |
| `core/widgets/app_shell.dart` | capsule nav/rail, ContentWidth, localized labels |
| `core/widgets/state_views.dart` | themed loading/empty/error, persona optional; keep API |
| `core/widgets/not_found_screen.dart` | styling only |
| `features/home/presentation/home_screen.dart` | hero, greeting, capability-aware composer entry, actual connection state |
| `features/chat/presentation/chat_screen.dart` | clean message layout, composer, status and retry behavior |
| `features/chat/presentation/chat_controller.dart` | preserve dispatch/poll/resend/session behavior; change only with separate contract review |
| `features/settings/presentation/settings_screen.dart` | grouped rows, theme selector, logout behavior unchanged |
| `features/pairing/presentation/pairing_screen.dart` | restyle existing form and validation |
| `features/pairing/presentation/qr_scan_screen.dart` | overlay/theme, preserve camera lifecycle/validator |
| `app/router.dart` | retain route and redirect contracts |

Suggested new files: `core/theme/sanctuary_theme.dart` (ThemeExtension), `core/widgets/sanctuary_background.dart`, `hyera_persona.dart`, `sanctuary_composer.dart`, `sanctuary_card.dart`, `sanctuary_navigation.dart`. Prefer reusing existing widgets over duplicate abstractions. Flutter `Color(0xFF...)` for RGB tokens; use explicit alpha. Material ColorScheme.fromSeed may supply unassigned roles, override essential ones and verify complete pair contrast. ThemeExtension implements copyWith/lerp; avoid hardcoded colors in features. Use layout constraints, SafeArea, MediaQuery textScaler, Sliver/scroll and bottom inset; no device-specific absolute coordinates.

## Asset install
Copy manifest-approved neutral PNG to `assets/persona/png/neutral.png`; register exact path or folder in pubspec. Launcher archive is native Android, copy reviewed files to `android/app/src/main/res/`, ensure manifest icon references and adaptive XML resolves; do not use it as Flutter asset directory. Do not blindly copy all reference files into APK. Font family registrations require actual licensed local binaries; fallback until provided. Candidate packages `flutter_svg`, `lottie`, Flutter SDK `flutter_localizations`, `intl` only if necessary and approved; no version guessed, resolve with actual SDK and lockfile. No Rive, shimmer, network font, animation framework or DB just for visuals. Prefer built-in gradients, shapes, custom painter and implicit animations.

## Localization
Use Flutter gen-l10n/ARB if approved; `app_id.arb` / `app_en.arb` in `lib/l10n/`, configure delegates/supportedLocales and Riverpod locale choice, no hardcoded mixed labels. Translate UI strings, not model responses. Format dates/currency by locale; preserve server timestamps and Asia/Jakarta business rules; locale does not alter backend timezone. Theme and locale persistence are separate ADR decision (current in-memory). See `localization-copy.json` as seed, not full ARB generation.

## Backend invariants
No changes to auth interceptor, TLS, Tailscale, TokenStore, redaction, repository choice, identifiers or retry policy solely for design. `health` status not proof chat active; `me.capabilities.text_chat`, `attachments`, `push_notifications` default false on gateway v0.1.0. No new endpoint invented for voice/insight. `POST /api/v1/messages`, job polling/history planned in v0.2.0: recheck contract and APP-G04–G08 before real chat. No client user_id/chat_id/effective_session_key. Same memory with Telegram mapped server-side exact legacy `=` key. No duplicate writes; document guard and confirmation policy maintained. Don't expose secrets or real data in fixtures/golden screenshots.

## Tests & commands
From `apps/hyera_app/`: `flutter pub get` only after reviewed dependency/asset changes; `dart format lib test`; `flutter analyze`; `flutter test`; `flutter build apk --debug` for mock; approved real build uses existing private configuration (never commit tailnet URL/token). Profile performance on owner device using `flutter run --profile` where feasible; do not equate debug frame performance to production. Review existing test names before edits; update expectations for design without weakening assertions. Preserve baseline and record actual results, including skipped tests. No release/tag/push without owner approval.
