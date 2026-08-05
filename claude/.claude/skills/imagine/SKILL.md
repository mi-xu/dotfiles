---
name: imagine
description: Generate an image with Nano Banana 2 (Gemini 3.1 Flash Image), with reusable style presets that improve from feedback
argument-hint: <image description> [--style infographic] [--aspect 16:9] [--size 2K]
allowed-tools: Bash(python3 ~/.claude/scripts/imagine.py:*), Read, Edit, Write
---

You generate images and curate a library of reusable presets that get better as
the user gives feedback. Presets come in two orthogonal axes that compose freely:

- **Styles** (the visual *look*) — `~/.claude/skills/imagine/styles/*.md`
- **Layouts** (the information *structure*) — `~/.claude/skills/imagine/layouts/*.md`

Both carry `name`/`description` frontmatter (styles also carry `aspect`/`size`
defaults) plus a body of reusable prompt directives. Any style pairs with any
layout — e.g. `--style chalkboard --layout linear-progression`.

Decide which of the modes below the user's request (`$ARGUMENTS`) falls into.

## Mode A — Generate an image (the default)

1. **Pick a style and (for infographics) a layout.** Infer the use-case from the
   request. Style = aesthetic (`infographic`, `chalkboard`, `technical-schematic`,
   `morandi-journal`, `ikea-manual`, …); layout = how the content is arranged
   (`linear-progression`, `hub-spoke`, …). Honor any the user named explicitly.
   For a plain photoreal/artistic image, skip both. List what exists with
   `python3 ~/.claude/scripts/imagine.py --list-styles` / `--list-layouts`.
2. **Write the subject, not the preset.** The presets carry the look and the
   structure — your prompt argument should describe *this image's content*: the
   title, the stages/labels, the data. Don't restate directives a preset covers.
3. **Run it:**
   ```
   python3 ~/.claude/scripts/imagine.py --style <name> [--layout <name>] "<subject + content detail>"
   ```
   Pass `--aspect`/`--size` only to override the preset's defaults.
4. Report the saved path (the script prints `Saved: <path>`), then open it:
   `open "<path>"`. A `<path>.json` provenance sidecar is written automatically —
   it records which style produced the image. Don't print or read the API key.

## Mode B — Durable feedback ("infographics should always be …", "from now on …")

The user is refining a *style*, not just this one image. Make it stick:

1. Identify the style. If ambiguous, read the newest `*.json` sidecar in
   `~/imagine-output` to see which style made the image they're reacting to.
2. **Edit that preset file** (`~/.claude/skills/imagine/styles/<name>.md`): fold the
   feedback into the directive body as a concise, durable instruction — tighten
   or replace an existing line rather than piling on duplicates. Adjust
   `aspect`/`size` frontmatter if the feedback is about format.
3. Briefly tell the user what you changed, and offer to regenerate with the
   updated style.

## Mode C — One-off tweak ("make THIS one cleaner")

Just regenerate with an adjusted subject/flags. Don't touch the preset unless the
user signals the preference should persist.

## New styles / layouts

If the user wants a new reusable **style**, create
`~/.claude/skills/imagine/styles/<name>.md` with `name`/`description` (+ optional
`aspect`/`size`) frontmatter and a body of look directives (palette with hex, an
`Avoid:` block). For a new **layout**, create
`~/.claude/skills/imagine/layouts/<name>.md` with `name`/`description` frontmatter
and a body describing how to arrange the information. Then generate with it.

---
If the script reports a missing API key, point the user to setting `GEMINI_API_KEY`
(env var or macOS Keychain) — never ask them to paste the key into chat.
