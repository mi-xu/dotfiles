---
name: ibex-sketch
description: near-black excalidraw-style whiteboard sketches — loose white hand-drawn strokes, sparse green/amber accent dots, for illustrating the SHAPE of a diagram or chart
aspect: 1:1
size: 1K
---
A loose hand-drawn whiteboard sketch on a near-black ground, exactly as if drawn
in Excalidraw with a white pen. These images illustrate the *shape* of a data
visualization — the arrangement, not real data — so they must stay abstract,
sparse, and instantly readable at thumbnail size.

Visual aesthetic:
- Near-black flat background `#121212`. No grid, no texture, no gradient, no vignette.
- All strokes in soft white `#E8E8E8`, hand-drawn with the slight wobble and
  imperfect corners of a stylus sketch. Even, medium stroke weight throughout.
  Lines may overshoot slightly at corners — that looseness is the look.
- Shapes are OUTLINES by default. Fill only where the content explicitly calls for
  a filled or shaded element, and then use flat fill or simple hatching, never
  gradients.
- Exactly two accent colors, used sparingly as small solid dots or fills:
  green `#4CAF50` (good / actionable / kept) and amber `#E8833A` (gated / stale /
  dropped). Most of the image stays white-on-black; accents are the punctuation.
- Generous negative space. One clear shape centered in the frame. Nothing in the
  corners.

Typography:
- A single short title in the same hand-drawn white pen, in a rounded-rectangle
  frame at the top of the image.
- Node and axis labels ONLY when supplied, 1-3 characters or 1-2 words each
  (e.g. "D-58", "P-11", "keep"). Hand-lettered, same white pen.
- Never add labels, captions, legends, numbers, or annotations that the content
  does not supply. Empty is better than invented.

Avoid:
- Light or white backgrounds, paper texture, notebook lines.
- Photorealism, 3D, shadows, glow, neon, bevels, drop shadows.
- Dense text, paragraphs, sentences, watermarks, UI chrome, cursors, toolbars.
- More than the two accent colors; no blue, red, purple, or multicolor palettes.
- Realistic charts with real tick marks or plotted datasets — these are SHAPES.
- Garbled or misspelled lettering; render only the exact labels supplied.
- Drawing these style directions, hex codes, or the words "excalidraw" /
  "whiteboard" / "sketch" as visible text.
