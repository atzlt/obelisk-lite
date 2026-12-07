# The HTML output

What `init` emits when the target is HTML — the element tree, the hooks, and what
a consumer may rely on. The arguments themselves are in `CONFIGURATION.md`.

Typst's HTML export is structural: it emits no CSS, and it ignores layout
primitives (`align`, `place`, `v`, `pagebreak`, `set page`) *together with the
content inside them*, so the paged path cannot be reused. `html.typ` is a second
render path that emits markup and hooks only; `obelisk.css` (in `obelisk-web`)
owns every geometric decision. Both paths read the same resolved settings.

## The shape of a page

```
<!DOCTYPE html>
<html lang="en">                        ← Typst
<head>                                  ← Typst: charset, viewport, its
  <meta charset="utf-8">                     MathML house style when the
  <meta name="viewport" …>                   document has math
  <style>/* Alignment … */</style>
</head>
<body>
<style>…</style>                        ← the theme rules, then the link
<link rel="stylesheet" href="obelisk.css">   to the host's stylesheet, then
<script>…</script>                          the scripts (the last two only
<script src="index.js" defer></script>      with `stylesheet:` / `script:`)
<div class="obelisk" data-document-theme="default"
     data-themes="default" style="--ob-…:…">
  … the document …
</div>
</body>
```

Two things about this are deliberate and load-bearing.

**Everything the package emits is inside `<body>`.** The shell is applied as a
show rule around the document, so its elements land in the body flow, ahead of
the wrapper. A host stylesheet in `<head>` therefore comes *earlier* in document
order, and at equal specificity the package's rules win — which is what makes a
theme switch work against a host's own CSS. A host that means to override the
theme needs more specificity or a later rule.

**The `<link>` is a default for a standalone compile, not the wiring.** Its
`href` is relative to the document (`stylesheet:`), so it breaks as soon as the
page is written somewhere else. A host that owns `<head>` is expected to drop the
link and the scripts and re-emit them itself with its own paths; what it must
keep is the `<style>` block, which is per-page and inline because it is the
document's theme, and the wrapper attribute-for-attribute. `obelisk-web`'s
`split()` is exactly that reading of the output.

## Markup contract

Everything is class-scoped under the wrapper. No class or attribute of the
package's own making is emitted outside the table below — Typst's own classes
(the outline's `span.prefix`, for one) are not ours to promise.

| Construct | Element |
| --- | --- |
| document wrapper | `div.obelisk` — `style` carries the geometry, `data-document-theme` the web theme's name (the first name in `web-themes`, which with no `web-themes` input is the document's `theme:`), `data-themes` the themes the page offers |
| section heading (level 1) | `h2.h[data-level="1"]` > `span.section` > `span.section__emblem` > `span.section__num[aria-hidden]`, `span.section__kicker` (reads `Section 1`, or `Appendix A` for an appendix), `span.section__name` |
| subheading | `h3.h[data-level="2"]`, `h4.h[data-level="3"]` — content is `span.marker[aria-hidden][style="--ob-dy:…"]` > `span.marker__sym`, then the number and the title as plain text. `data-level` is the Typst level, one less than the tag it lands on |
| outline's own heading | `h2.h.outline-title[data-level="1"]` > `span.section` > `span.section__name` |
| outline | Typst's own `nav[role="doc-toc"]` > `ol` > `li` > `a[href="#…"]`; level-1 entries are rewritten to read `Section 1 <title>`, or `Appendix A <title>` for an appendix |
| theorem environment | `div.thm[data-kind]` > `span.thm__label` > `strong` (+ `span.thm__title` when titled), and `div.thm__body` |
| proof | `div.proof[data-proof]` > `button.proof__head[type="button"]` > `em`, and `div.proof__body` |
| margin note | `span.sidenote[style="--ob-dy:…"]`, inline at its anchor |
| reference | Typst's own `a[href="#…"]`; the label reads `THM 1.3` (or `THM A.2` inside an appendix), or the theorem's title for `@x[!]` |
| math | Typst's MathML (`<math>`) — untouched |
| ids | `id` appears only on elements something links to; a labelled environment takes the label as its id, on the outermost element the renderer emits |

`data-kind` is the environment's theme key (`theorem`, `proposition`,
`corollary`, `lemma`, `definition`, `example`, `remark`) — the same string the
theme rules select on, so a colour and a stroke travel with the environment
rather than with a class a host would have to keep in step.

A consumer may rely on: the class names above, the `data-*` attributes, the
existence of exactly one wrapper per document, the wrapper's inline geometry, and
the `<style>` rules. Nothing else — not attribute order, not whitespace or
text-node splitting, not ids (see below), and nothing Typst itself emits: the
`<head>`, the outline's `<ol>`, the MathML, the `loc-` anchor names.

## Custom properties

Three groups, and the split between them is the contract.

**Emitted inline on the wrapper** — geometry and configuration, 34 of them, all
derived from the resolved settings so the stylesheet holds no number the package
does not own:

- type: `--ob-font-body`, `--ob-font-math`, `--ob-font-sans`, `--ob-size`,
  `--ob-step`, `--ob-ascender`, `--ob-descent`, `--ob-pitch`
- page: `--ob-paper-w`, `--ob-margin-t`, `--ob-margin-f`, `--ob-margin-e`,
  `--ob-margin-s`, `--ob-side-w`, `--ob-half-gutter`
- headings: `--ob-h2-size`, `--ob-h3-size`, `--ob-h2-gap-above`,
  `--ob-h2-gap-below`, `--ob-h3-gap-above`, `--ob-h3-gap-below`,
  `--ob-title-scale`, `--ob-lead`
- section emblem: `--ob-emblem`, `--ob-emblem-overhang`, `--ob-emblem-font`,
  `--ob-emblem-stroke`, `--ob-emblem-border`
- small text and strokes: `--ob-small-size`, `--ob-small-scale`, `--ob-bar`,
  `--ob-rule`, `--ob-outline-rule`

A length in this group is `calc(<ratio> * var(--ob-reading-size))`, where the
ratio is the length divided by `texts.size`. Not an `em`, and not an absolute
length: the ratio makes a token mean the same length on a descendant with a
different font size (a margin label, a marker), and the reading size keeps the
design proportional on screen. The exceptions are numbers, not lengths, and are
emitted bare: `--ob-pitch`, `--ob-h2-size`, `--ob-h3-size`, `--ob-h2-gap-*`,
`--ob-h3-gap-*`, `--ob-title-scale`, `--ob-lead`, `--ob-small-size`,
`--ob-small-scale`. `--ob-size` is the one absolute length: the print size, from
which the host derives the screen size.

**Emitted in `<style>`, never inline** — colour, because a page can offer several
themes and an inline declaration cannot be overridden:

| Scope | Properties |
| --- | --- |
| `.obelisk` | `--ob-page`, `--ob-text`, `--ob-line`, `--ob-muted`, `--ob-strong`, `--ob-accent` |
| `.thm[data-kind='…']` | `--ob-label`, `--ob-paint` |
| `[data-theme='…']` | `--ob-swatch-page`, `--ob-swatch-ink`, `--ob-swatch-accent` |

`--ob-dy` is the one property outside both groups: a per-element nudge, emitted
inline on the `.sidenote` or `.marker` it belongs to, in absolute `pt` and
defaulting to zero. It is a nudge, not geometry, so it does not scale with the
reading size.

The theme rules are three blocks: the theme the site leads with as the base
(`.obelisk`, `.thm[data-kind='…']`, unscoped); every theme the page offers as an
override keyed on the root element (`html[data-theme='…'] .obelisk`, …), which is
where a switcher puts the reader's choice; and each theme's swatch colours on any
element that names it (`[data-theme='…']`), which is the only way a control can
preview a theme that is not in force. The web never reads the document's `theme:`,
which is the PDF's; the base is the first name in `web-themes`, and with no
`web-themes` input set the document's own theme is that name, so the base and one
override are emitted, both naming it.

A paint is a background image: `linear-gradient(c,c)` for a solid stroke, and for
`striped` a `repeating-linear-gradient(45deg, fg 0 <t>, bg <t> <spacing/√2>)` —
`mono-stripes` tiles two lines per `spacing` square, so the period perpendicular
to the stripes is `spacing/√2`.

**Not emitted at all — the host's half.** The package never defines
`--ob-reading-size`, which every length in the first group resolves against;
until a host defines it, every one of those declarations is invalid. The host
also owns the gaps derived from the grid (`--ob-env-gap`, `--ob-block-gap`,
`--ob-chapter-gap`), the column plumbing (`--ob-gutter`), the indent a list adds
to the box its items sit in (`--ob-list-indent`), and the screen tuning
(`--ob-marker-scale`, `--ob-swatch-size`). The script owns `--ob-clamp` and
`--ob-label-h` on a `.thm`, and `--ob-header-h` on the wrapper.

## Escaping

CSS and JS must be built as **strings in code**, never written as markup text
inside the element:

```typst
html.elem("style")[#theme-css(s, offered)]   // right: a string
html.elem("style")[.a { color: red }]        // wrong: markup
```

Markup text goes through Typst's smart punctuation, so a straight `'` becomes
`‘` and a `"` becomes `“` — a syntax error in both CSS and JS, and a silent one:
the page renders unstyled. String values interpolated from code are passed
through byte for byte, including `<`, `>`, `&`, which need no escaping inside a
raw-text element. That is the whole rule, and it is why the theme rules are
built by a function returning a string rather than written out inside an
`html.elem`. Typst does guard one case loudly: content containing the element's
own closing tag is an error, not a broken page.

An attribute is the normal case: Typst escapes `"` as `&quot;` there and the
browser decodes it, which is how `--ob-font-body:"XCharter"` survives.

## Ids and anchors

Typst emits an `id` only for an element something links to. A heading is a target
because the outline's entries link to it, so the fixture's headings carry
`id="loc-N"`, and a labelled environment takes its label as its id — but *only if
some `@ref` points at it*. A note with an outline gets anchors for free; a
labelled theorem nobody references has no anchor, and a page with no outline has
no heading ids at all. A host that needs a stable anchor per heading has to
supply one.

The id lands on the outermost element a show rule emits, which for a theorem is
the `div.thm` itself — that is why `@thm-a` resolves to `#thm-a` even though the
figure's own element is discarded.

## Robustness

The whole feature is behind `--features html`, and Typst says of it, on every
build: *"html export is under active development and incomplete … its behaviour
may change at any time … do not rely on this feature for production use cases."*
That is the honest headline: the package's own half of the contract is stable,
because it is ordinary Typst code emitting ordinary elements; everything the
package *borrows* from Typst is not covered by any promise.

`typst.toml` declares no `compiler` key, so nothing states which Typst version
the HTML path was written against. It is 0.15.1; adding `compiler = "0.15.1"`
would say so, and cost nothing.

### What the package borrows, by risk

**High — Typst's own HTML output, which is still being designed.** The skeleton
(`<!DOCTYPE html>`, `<html lang>`, the `<head>`, where `<body>` opens); its
MathML `<style>`; heading level *n* → `h(n+1)` with `h1` reserved for the
document title; the outline's markup (`nav[role="doc-toc"]`, `<ol>`, the
`<span class="prefix">` around a number, the localized title); id generation and
the `loc-` names; which layout constructs are ignored *with their content*; the
warning text for each; and the smart-punctuation behaviour inside raw-text
elements. Every one of these is observable in the output, and every one could
change in a minor release.

**Medium — evaluation, which the structural export still has to make work.**
`target()` returning `"html"`; `measure()` being permitted at all (the line grid
is built on a measurement of the body font); `counter(heading).at(here())` inside
a show rule; `state` + `context` ordering — the wrapper's properties are read
after `settings.update`; `html.elem` taking its body positionally; `str()` of a
number using U+2212 rather than a hyphen; `.pt()` on a length and `.to-hex()` on
a colour.

**Low — the language itself.** `set`/`show` scoping, `figure`, `counter`, `sym`
as text, `calc.round`. These are settled, and the paged path depends on them just
as much.

### What would break first, and how it would look

| If this moves | The symptom |
| --- | --- |
| A layout primitive is implemented instead of ignored | Content that used to be dropped reappears, or a `place`/`align` starts laying out where the design expects the stylesheet to. Not an error — a page that is subtly wrong. |
| An ignored construct becomes an error | The build fails outright, which is the good case: loud. |
| `measure()` is refused in HTML export | The build fails (`init` measures before anything else). |
| The `<style>`/`<link>` move out of `<body>` | The cascade flips: a host stylesheet in `<head>` would start winning ties, and theme overrides would stop applying. |
| Smart punctuation is applied to interpolated strings too | The theme rules and the snippet — both strings — acquire curly quotes and stop parsing. Silence: the page just renders unstyled. |
| `str()` of a number starts using an ASCII hyphen | Nothing breaks; the opposite change is what hurts. |
| `data-*` attributes are reordered or classes merged | Host selectors that are order-sensitive (a `split()` that matches the wrapper's opening tag, a `class="h outline-title"` literal) stop matching. |

### Guards

- **Build clean.** `typst compile --features html --format html test.typ out.html`
  must print exactly one warning — the feature notice. Any *other* warning means
  the export dropped something, which is what the fixture is for: it exercises
  sections, an appendix, all seven environments, a titled theorem, a sidenote, a
  proof, display math and the outline.
- **Vocabulary audit.** Every `--ob-*` the package emits must be read by
  `obelisk-web`'s CSS or JS, and every read must be emitted —
  `grep -ohE '[-]{2}ob-[a-z0-9-]+' *.typ` against the stylesheets and the script,
  then `comm`.
- **Shape check.** The wrapper's opening tag is one line, carries all 34
  properties, and `data-themes` matches the `web-themes` build input. A host reads
  the wrapper by the literal `<div class="obelisk"`.
- **Calibration.** The measured geometry against the PDF — hairline at 4.95cm,
  emblem 7cm² at (−0.35, −0.35)cm, bar left 4.95cm, body text 5.25cm, label and
  sidenote right 4.65cm, marker centred on 4.95cm, pitch 14.881pt — is the only
  check that catches a silently wrong page. It needs a browser and a built site:
  the assets are copied at build time, so a stale `site/` will mis-measure everything.

### Known sharp edges

- **A negative length does nothing on the web.** `str()` writes a negative
  number with U+2212, which is not a CSS minus, so `--ob-dy:−2pt` is invalid at
  computed-value time and the declaration is dropped. It reaches every property
  `len()`, `pt-len()` and `factor()` serialise, so a configured `dy`, a negative
  `side.half-gutter`, a negative margin: all fine in the PDF, all silently
  ignored in HTML. The knobs that invite a negative value are `sidenote(dy:)`
  and `headings.h2.dy` / `headings.h3.dy`, and both are fine in the PDF.
- **A font name is interpolated into the wrapper's inline style without
  validation**, so a `;` in a font name would inject a declaration. Theme names
  are validated against `theme.typ`; font names are not.
- **No `id` without a reference** (above), which no amount of CSS can recover.
- **`<title>`, `<meta>`, and everything in `<head>` are the host's.** The package
  emits none of it, so a standalone compile has Typst's default title.

*Verified against Typst 0.15.1 with `test.typ` and throwaway probe documents
(appendices, refs, titled environments, script, several themes, layout
primitives, escaping).*
