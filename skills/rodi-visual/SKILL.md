---
name: rodi-visual
description: >
  Rodi Motor Services visual identity and UI kit (tokens, components, animations)
  for the mobile workshop app. Use when building or styling any screen, report,
  icon, or animation for Rodi, Rodi Vision, the HackEPS tire challenge, or the
  workshop intake. Read before choosing colors, type, icons, or motion.
---

# Rodi, for the phone

The look: a workshop instrument. Charcoal and Rodi yellow, condensed type, big numbers, and motion that shows the machine **reading, measuring, finding**.

## The kit

Files next to this one. Use them as they are, and copy the whole set into the app.

| File | Holds |
| --- | --- |
| `rodi.css` | Tokens, fonts, components, animations. The single source of values. |
| `rodi.js` | `Rodi.icon(name)`, `Rodi.countUp(el, n, {decimals})`, `Rodi.mount(root)` after each render |
| `demo.html` | Five working screens with invented data. Open it and copy its markup. |
| `fonts/` | Fira Sans Condensed 400, 500, 700, 800, local so it works on bad workshop wifi |
| `logo-white.png` | The wordmark |

In React or another framework, import `rodi.css` and keep the class names.

## Brand rules

- **Wordmark**: `logo-white.png` as shipped (yellow **RODI**, white **MOTOR SERVICES**), on a `--ink` bar only. It is the site's own header image, 368×25: show it 17px tall and keep its proportions. No recoloring, no redrawing.
- **Yellow** is the primary action, progress, and the scanner. One yellow button per screen, full width at the thumb. Text on yellow is `--ink`. Yellow text goes on charcoal only (on white it is unreadable).
- **Charcoal** is the bar, titles, and at most one hero card.
- **Type**: Fira Sans Condensed. Titles 700, 22–26px. Body 400, 16px. Buttons and labels uppercase. Measurements use `.num`, 34–56px. Rodi's deck sets headlines in Cargo D, the wordmark's stencil face: commercial and not in the kit, so use it only if Rodi supplies the file.
- **Icons**: filled, 24px, in a 44px target, drawn in `currentColor`. Add new glyphs to `rodi.js`.
- **Corners**: 8px; the bottom sheet is 20px on top; circles for single-icon buttons.
- **Signature**: the yellow tread strip (`.tread`) under the bar. It rolls (`.is-rolling`) only while the app is working. It is the one decoration.

## Tire semaphore

The official scale from Rodi's challenge deck ("Del mil·límetre al semàfor"). Always color **and** icon **and** word, so it survives sunlight and color blindness.

| Tread depth | Word | Chip / gauge | Icon |
| --- | --- | --- | --- |
| under 1.6 mm | Il·legal | `.chip--illegal` / `.is-illegal` | `cross` |
| 1.6 to under 3 mm | Canviar | `.chip--change` / `.is-change` | `warn` |
| 3 to under 4 mm | Planificar | `.chip--plan` / `.is-plan` | `clock` |
| 4 mm or more | Correcte | `.chip--ok` / default fill | `check` |

A new tire is about 8 mm: a gauge's `--v` is `mm / 8`. Rating a tire by its shallowest zone is this app's choice. The semaphore is the one place red, orange, and green appear.

## Screens

One idea per screen. The number or finding that matters is the largest thing.

| Moment | Use | Motion |
| --- | --- | --- |
| Start | `.card` rows | `.rise`, staggered with `data-stagger` |
| Sidewall photo | `.viewfinder` + `.brackets` + `.laser`, then `.sheet` | brackets lock on, laser sweeps, fields `.pop` one by one |
| Tread depth | `.gauge` for interior, central, exterior | bars fill, `data-count` counts up |
| 360° walk | `.ring` (`--p` 0–100), top-view car, `.pin` | ring follows real progress, each pin pops and pings as it is found |
| Report | charcoal hero + `.check`, 2×2 tires matching the car | check draws, cards rise, numbers count |

## Motion

Every animation reports something real. Tie progress to actual work: the laser stops and the tread stops rolling when the result arrives. Never add a fake delay (the demo's `data-wait` only stands in for analysis); the whole intake must fit in 3 minutes.

- Durations and easings: `--fast` for color and press, `--base`, `--sheet`, `--slow` for gauges; `--out` to arrive, `--spring` for things that snap or pop.
- Entrances play once. Loops (`.laser`, `.tread.is-rolling`, `.skeleton`) run only while waiting.
- Between screens, wrap the render in `document.startViewTransition` when it exists.
- Animate `transform`, `opacity`, `translate`, `scale` for new work, to stay smooth on a mid-range phone.
- `prefers-reduced-motion` is handled in `rodi.css` and `Rodi.countUp`. A new animation needs its reduced version there.

## Done when

- Colors come from `rodi.css` tokens (SVG illustrations may repeat the same hex).
- The screen fits a 360×740 viewport without horizontal scroll, and the primary button is reachable without scrolling.
- Tap targets are at least 44px; states carry icon and word.
- You looked at a screenshot of it, and checked it with reduced motion on.

Text for the customer is in Catalan (or Spanish), plain, without workshop jargon. Rodi's photos, videos, and data stay inside HackEPS: keep them out of public demos and repositories.

## Source

Looked up 28 November 2026 on [rodi.es](https://www.rodi.es/) (`styles.9f191446e72c8498d7e4.css` and the header). Brand: `#F6D000`, `#36373A`, `#F5F6F6`, `#646569`, `#B1B0B0`, `#D5D8DE`, `#FFFBE0`, `#E65900`; Fira Sans Condensed; 8px radius; a 0.4s sheet, a 15px rise, a 1.2s shimmer. The semaphore comes from the HackEPS 2026 challenge deck. Identity by [Espluga](https://www.espluga.net/rodi-motor-services-a-new-bold-strategy-and-identity-that-shakes-up-the-whole-category/): clarity and boldness. The scanner, gauges, ring, pins, tread strip, and springs are this app's own layer.
