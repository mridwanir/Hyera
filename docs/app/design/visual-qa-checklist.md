# Visual QA & Acceptance Gate

Status: NOT RUN against Flutter implementation. Owner accepted HTML concept only. Each row requires actual evidence, result PASS/FAIL/SKIP with reason, build/commit, device, date, theme and locale. P0/P1 failures block design release in affected scope; P2/P3 backlog with owner decision. Do not substitute screenshots for security tests.

| ID | Priority | Test | Expected |
|---|---|---|---|
| VQA-01 | P1 | Home both themes | persona master intact, hero/gradient/halo, minimal layout |
| VQA-02 | P1 | 320/360/390/430 logical widths, short screen | no overflow, scroll, composer reachable |
| VQA-03 | P1 | wide >=840 / landscape | rail, max content width 720, correct branch |
| VQA-04 | P1 | text scale 1.0/1.3/2.0 | no truncation of critical text, no overlap |
| VQA-05 | P1 | TalkBack & touch | labels, logical order, 48dp targets, focus visible |
| VQA-06 | P1 | color contrast solid + actual gradients | 4.5 normal, 3 large/control; status not color-only |
| VQA-07 | P1 | System/Light/Dark switch | correct tokens, OS follows, no restart required |
| VQA-08 | P1 | ID/EN | all UI strings translated, no broken format, long labels wrap |
| VQA-09 | P2 | reduced motion/background | loops stopped, static fallback, no forced delay |
| VQA-10 | P1 | Home/Chat/Settings navigation/back | branch state preserved; no obscured content |
| VQA-11 | P0 | signedOut/start/401/revoke | pairing redirect; protected routes inaccessible |
| VQA-12 | P0 | valid/invalid/expired QR, manual, camera denial | existing security validator; camera stops |
| VQA-13 | P0 | chat capability false/unknown | no submit or fake ready; loading/error distinct |
| VQA-14 | P1 | offline/Tailscale fail | safe message, read retry, no data leak |
| VQA-15 | P0 | submit double tap, lost ack, same ID retry | no duplicate write; preserve canResend |
| VQA-16 | P0 | queued/running/job failure/unknown | no fake progress/success; no blind resend after ack |
| VQA-17 | P0 | logout online/offline | local clear and correct remote-status wording |
| VQA-18 | P0 | confirmation future | exact preview, expired/mismatch blocked, no bypass |
| VQA-19 | P0 | attachment/voice absent | no unsupported upload or microphone access |
| VQA-20 | P1 | keyboard & multiline chat | composer visible, content wraps, scroll appropriate |
| VQA-21 | P1 | asset missing / SVG/Lottie fail | static original fallback; no crash |
| VQA-22 | P1 | profile device performance | measure frame timings, no sustained jank in normal interactions |
| VQA-23 | P0 | sanitized logging and mock separation | no tokens, raw errors, user data or demo in real mode |
| VQA-24 | P1 | golden screenshots | stable light/dark Home, Chat, Settings, Pairing, error states |
| VQA-25 | P0 | existing regression + gates | tests retain assertions; APP-G scope and Telegram regression preserved |
| VQA-26 | P2 | launcher icon | correct adaptive/round display on Android |

Evidence template: `ID | build/commit | device/dp | theme | locale | result | screenshot/test log | issue | owner decision`. Capture synthetic content only, redact sensitive data. Widget tests use fake repositories, deterministic time, reduced motion; golden tests run fixed font and DPR; don't regenerate goldens to hide regression. Manual test on Tecno Camon 40 Pro with both themes, keyboard, permissions, offline and real gateway only within approved scope. Require analyze clean, full test results, build evidence, no unresolved P0/P1, rollback path and owner review. Conditional future rows marked N/A with reason, not PASS.
