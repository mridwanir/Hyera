# HYERA Visual Resource Kit v1.0 — Batch 01
Status: candidate for owner visual review, not implementation authorization. Baseline: Pure Sanctuary / Aurora Hybrid.

## Contents
- 44 unique outline glyphs; 6 tonal selected navigation variants; 8 tonal feature variants; both light and dark exports.
- 8 editable SVG environmental layers (Daylight/Moonlight).
- Original persona and launcher archive copied byte-for-byte from approved design package; reference board is not a runtime sprite sheet.
- catalog.html: open locally after extracting the ZIP. Toggle theme and 24/32px.

## Integration
Copy only required files to Flutter assets, register paths as needed, and use existing icon widgets/renderers. Do not add a dependency solely for this package without approval. SVG exports use explicit colors and simple paths; theme runtime tint is optional for outline only. Selected and feature tiles use tonal containers, not true filled/duotone glyphs. Avoid wrapping them in another tile. Keep 48dp interaction targets, use semantic labels from localization, and never communicate state by color alone. Actual Aurora Hybrid tokens must be reconciled by App Agent; these use Pure Sanctuary baseline. No source code or backend changes.

## Remaining production
Brand wordmark, notification and themed icon, additional approved persona poses, empty-state illustrations, functional motion/Lottie, typography acquisition and audio remain pending. Do not redraw original persona or treat reference-board cropping as approved runtime asset. No font binaries included.

## Review
Check 24dp legibility, optical alignment, contrast on actual surfaces, selected state, dark mode, TalkBack, and Flutter SVG rendering. This package is not device-tested. Environmental layers are optional and must not reduce readability; respect reduced effects.
