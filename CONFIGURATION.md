| Field       | Subfield     | Description                                                          |
| ----------- | ------------ | -------------------------------------------------------------------- |
| `paper`     | `width`      | Page width. Default `21cm`.                                          |
|             | `height`     | Page height. Default `width * sqrt(2)` (A4 height).                  |
| `margin`    | `t`, `f`     | Top / bottom margins.                                                |
|             | `e`, `s`     | Outer / inner margins.                                               |
| `side`      | `half-gutter`| Gap between the text body and margin sidenotes. Default `0.3cm`.     |
|             | `margin`     | Extra margin-side spacing. Default `s / 3`.                          |
| `texts`     | `size`       | Body font size. Default `11pt`.                                      |
|             | `ascender`   | Ascender height of the body font at `size`; measured automatically, and the line grid is built on it. |
|             | `descent`    | Descender depth at `size`; measured for the web output only, where it places a margin note's first baseline. |
|             | `step`       | Line-grid step used for vertical rhythm. Default `7.5pt`.            |
| `fonts`     | `body`       | Body font.                                                           |
|             | `math`       | Math font.                                                           |
|             | `sans`       | Sans-serif font.                                                     |
| `headings`  | `h2`         | Level-2 heading style: `sym`, `dy`, `size`.                          |
|             | `h3`         | Level-3 heading style: `sym`, `dy`, `size`.                          |
|             | `thm`        | Theorem numbering: `base` (restart level, default `1`) and `numbering` (default `"1.1.1"`). |
| `theme`     | *(name)*     | Theme name from `theme.typ`, e.g. `"default"` or `"monochrome"`.     |
| `cover`     | *(content)*  | A cover page: any content, on a page of its own with none of the page design on it. The web output ignores it. Default `none`. |

## Cover

`cover` takes any content and gives it a page of its own, before everything else:

```typst
#show: init.with(
  cover: [
    #align(center + horizon, text(size: 40pt, weight: 700)[Algebraic Geometry])
  ],
)
```

The page it lands on carries none of the document's design — no margin rule, no
footer, no page number, no margin at all — so the cover decides its own layout and
may be text, a drawing, or both. It is not a numbered page: the counter is put
back at the foot of it, so the document itself is numbered exactly as it would be
without one, and every reference in it — the outline's, `@thm` cross-references —
keeps pointing at the same page.

The web output drops the cover entirely: a divider page is a page, and a site has
a catalogue for finding things. A note with a cover therefore compiles to both
targets unchanged — which is what the argument is for, since a `set page` inside a
container, the way a cover is usually written by hand, is an error in HTML export.
The cover's own page settings are applied with `page(..)` rather than
`set page(..)`; a set rule would leak into the pages after it.

## Themes

Themes are defined in `theme.typ` and selected by name, e.g.
`init.with(theme: "monochrome")`. Each theme is a dictionary of colors/strokes:

| Theme key | Description                                                        |
| --------- | ------------------------------------------------------------------ |
| `page`    | Page background color.                                             |
| `text`    | Default text color.                                                |
| `line`    | Default line/stroke color (margin rule, decorations, outline dots).|
| `muted`   | Secondary text (blank-page note).                                  |
| `faint`   | Tertiary text (running header).                                    |
| `strong`  | Accent text (page number).                                         |
| `theorem` | Per-environment strokes: `theorem`, `proposition`, `corollary`, `lemma`, `definition`, `example`, `remark`. |

Built-in themes:

- `default` — full-color accents on white.
- `monochrome` — grayscale luma tones on white; striped (45° white stripes)
  strokes for `proposition`, `lemma`, `example`, `remark`.
- `flexoki-light`, `flexoki-dark` — Flexoki palettes.
- `solarized-light`, `github-light`, `one-light`, `everforest-light`,
  `catppuccin-latte`, `rose-pine-dawn` — light palettes.
- `rose-pine-moon`, `rose-pine` — dark palettes.

Add new themes by inserting entries into the `themes` dictionary in
`theme.typ`. Each `theorem` entry is a style: either a plain color, or
`(color: .., pattern: ..)` where `color` is the base color (used for the
margin label) and `pattern` is the bar paint — `striped(color, fg:, spacing:,
thickness:)`, which the paged path renders as a tiling and the HTML path as a
repeating gradient. The bar thickness is fixed by the renderer.

## Appendices

An appendix is a level-1 heading outside the section count. Insert one where it
begins:

```typst
#appendix[characteristic classes]
```

Each call takes the next letter of its own sequence — A, B, … — and leaves the
sections alone, so a document may hold both `Section 2` and `Appendix B`. An
appendix opens on a divider page in the PDF and inline on the web, exactly as a
section does, and numbers its own subheadings `A.1`, `A.1.1`. Its theorem
environments restart with it and read `A.1`, `A.2`, …; `@ref`s follow, so a
reference into the first appendix reads `Theorem A.1`. The outline entry and the
divider page read `Appendix A <title>`, in the PDF and on the web alike.

Appendices are a terminal run: insert every `#appendix` after the last numbered
section. Numbered sections after an appendix are not supported.

## HTML output

Compile with `--features html`:

```
typst compile --features html --format html doc.typ doc.html
```

Typst's HTML export is structural — it emits no CSS, and it ignores layout
primitives (`align`, `place`, `v`, `pagebreak`, `set page`) *together with the
content inside them*, so the paged render path cannot be reused. `html.typ` is a
second render path that emits markup and hooks instead, and `obelisk.css` owns
every geometric decision. Both paths read the same resolved settings, so themes,
sizes, margins and ratios stay in one place.

The markup, the hooks, the custom properties and the guarantees behind them are
in `HTML-OUTPUT.md`.

`init` takes one extra argument:

| Argument     | Description                                                      |
| ------------ | ---------------------------------------------------------------- |
| `stylesheet` | Stylesheet URL for the emitted `<link>`, so the output is styled as soon as `obelisk.css` from `obelisk-web` sits next to it. Default `"obelisk.css"`; pass `none` to leave linking to the host page. |
| `script`     | URL of a deferred `<script>` for the interactive output. Setting it also emits an inline snippet that marks the document as scripted before the first paint, which is what lets a stylesheet fold the proofs without a flash of the unfolded state. Default `none`. |

### What changes without pages

- Section headings (level 1) keep the emblem, kicker and title, but open inline
  instead of on a divider page.
- No page breaks, blank pages, page numbers or TOC page numbers. The outline
  falls back to Typst's own HTML rendering. The running header a site shows is
  written by its host, not here.
- The line grid is not measured: the pitch is handed to CSS as a unitless
  multiple of the font size, so it scales per element the way CSS line boxes do.
- Heading levels map one tag deeper (`h1` is reserved for the document title),
  matching Typst's own mapping.

### Themes on the web

A theme is colour and stroke data and nothing else — no geometry, no label text —
so the web output can carry several at once and let a reader switch between them.
`init` keeps them out of the wrapper's inline style, which nothing can override,
and emits them as rules instead: the theme the site leads with as the base, and
every offered theme as an override keyed on the root element's `data-theme`, which
is where the companion's switcher puts the reader's choice. The rules are in
`HTML-OUTPUT.md`.

A document names no themes of its own, and the web output ignores the `theme:` it
does name: that one is the document's, which is to say the PDF's. Which themes a
*site* offers a reader is the site's decision, and reaches the build as an input:

```console
$ typst compile --features html --format html --input web-themes=default,flexoki-light doc.typ
```

`web-themes` takes `"all"` for every theme the package defines, or one
comma-separated list of names; unset, the page offers the document's own theme
alone. A name nothing matches is refused at compile time rather than emitted as a
rule that quietly never applies. `obelisk-web` sets this input from the
`web-themes` key in its site config, which is where it belongs.

The `web-themes` list is the web's only theme channel, and its first entry is the
theme every page of the site starts in. A site that wants flexoki paper puts
`flexoki-light` first; one that wants each page in the document's own theme orders
that first. Nothing on the web reads `theme:`.

The PDF has a channel of its own, which a site sets so paper is read in the
document's ink whatever theme a note was written in:

```console
$ typst compile --input theme=default doc.typ
```

The `theme` argument keeps its meaning — the theme the *document* is built with —
and the input takes precedence over it where it is given. Both are the PDF's, and
neither reaches the web. Left alone, that is the package default, so a note need
not name a theme at all. `obelisk-web` passes the input for the PDF only, from its
`pdf-theme` key, which is `"default"` unless the config says otherwise. A
remembered theme that a page does not offer matches no rule, so the base stands and
nothing has to be validated.

Each offered theme costs about 1 KB of CSS **on every page**, inline, because the
rules have to travel with the page: `"all"` is about 13 KB of the packaged themes,
which compresses well but is worth a shortlist on a site with many pages.

### Screen and print

The stylesheet is written for the screen, and derives everything from the
package: `init` forwards the theme, the configuration and the fixed design
geometry as custom properties, and every length in `obelisk.css` is one of those
ratios multiplied by a reading size. The reading size is itself a viewport ratio
— `clamp(1rem, 0.15 * texts.size + 1.2vw, 1.55rem)` — so the column keeps the
design's proportions, and roughly seventy characters per line, from a laptop up
to a wide monitor: the text column stays centered at about 70% of the viewport,
and the type grows with it rather than the measure.

Below the column's width (`54rem`) the margin column folds back into the flow,
notes and labels lose their float, and a section opens as a plain heading —
there is no room for an emblem on a phone.

A sidenote is nudged vertically so its first baseline lands on the baseline of
the line it is anchored to, computed from the measured ascent and descent of the
body font. The theorem bars are centered on the margin rule.
Fonts are the reader's on screen. The package emits the configured families as
custom properties, and the stylesheet falls back to their design relatives —
Charter and Charis SIL for XCharter, HK Grotesk and the system sans for Hanken
Grotesk — so a reader who has none of them still gets the design's proportions,
since the grid is a ratio of the font size rather than a measurement of the face.
The math face is named first, before those fallbacks: a browser reaches for a math
font of its own otherwise, and formulas would read in a different voice from the
text around them. Typst embeds the real faces in the PDF, so the paged output is
unaffected.
Print stays Typst's job; there is deliberately no `@media print` block.

## Package layout

| File            | Responsibility                                                  |
| --------------- | --------------------------------------------------------------- |
| `lib.typ`       | Public API: re-exports everything below.                        |
| `init.typ`      | `init`: applies the resolved settings as `set`/`show` rules.     |
| `settings.typ`  | Defaults, config merging, derived values, the `settings` state, and the shared `design` geometry. |
| `layout.typ`    | Layout primitives (`v-step`, `place-side`, …) and page chrome.   |
| `heading.typ`   | Heading and outline rules.                                      |
| `theorem.typ`   | Theorem environments, numbering, and references.                |
| `theme.typ`     | Color themes.                                                   |
| `html.typ`      | HTML render path: markup and CSS hooks, no geometry.             |

`HTML-OUTPUT.md` is the contract that path implements: the element tree, the
custom properties, and what a consumer may rely on.

Rendering code never reads user arguments directly: `init` resolves them once
and publishes the result through the `settings` state, which every module reads
with `settings.get()`.

The HTML geometry is not here: `obelisk.css` lives in `obelisk-web`, along with
the behaviour that goes with it. This package emits the markup and the custom
properties it needs, and `stylesheet` names the file the host links.
