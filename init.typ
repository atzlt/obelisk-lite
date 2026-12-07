// The template entry point: #show: init.with(theme: "flexoki-light")

#import "settings.typ": (
  def-fonts, def-headings, def-margin, def-paper, def-side, def-texts,
  def-theme, heading-numbering, resolve-settings, settings,
)
#import "theme.typ": themes
#import "layout.typ": page-background, page-footer, paper-margin
#import "heading.typ": heading-rules
#import "theorem.typ": theorem-rules
#import "html.typ": offered-themes, shell as html-shell
#import "@preview/hydra:0.6.3": anchor

#let init(
  it,
  paper: def-paper,
  margin: def-margin,
  side: def-side,
  texts: def-texts,
  fonts: def-fonts,
  headings: def-headings,
  theme: def-theme,
  cover: none,
  stylesheet: "obelisk.css",
  script: none,
) = context {
  // The theme a build is for, which a site may name: a note written in one theme is
  // still read on paper in another. A build input rather than an argument, for the
  // same reason `web-themes` is one — which theme an artifact ends up in is the
  // site's decision, and a note keeps the one it was written for.
  let chosen = sys.inputs.at("theme", default: theme)
  let s = resolve-settings(paper, margin, side, texts, fonts, headings, chosen)
  let web = target() == "html"

  // The web ignores the theme a note was written in. `theme:` — and the `theme`
  // input a site sets from it — is the *document's* theme, which is to say the
  // PDF's: paper is read in the ink it was written for. A site themes every page
  // it builds alike, so there the site's own list decides: the first theme it
  // offers is the one a page starts in, and a reader's remembered choice only
  // overrides it. The base is always one of the offered names, so the reader can
  // come back to it. With no list, the document's theme is the one name there is
  // — the fixture's case, and a single document read on its own.
  if web {
    let base = offered-themes(s, sys.inputs.at("web-themes", default: none)).first()
    s.theme-name = base
    s.theme = themes.at(base)
  }

  // The line grid is built around the ascender of the body font at the configured
  // size, so measure it from the resolved settings. Both targets need it.
  s.texts.ascender = measure(text(font: s.fonts.body, size: s.texts.size, "h")).height

  // The stylesheet also needs the descent, to land a margin note's baseline on the
  // baseline of the line it is anchored to. Measured for the web output only: the
  // paged output has no use for it.
  if web {
    s.texts.descent = measure(text(
      font: s.fonts.body,
      size: s.texts.size,
      "H",
      top-edge: "baseline",
      bottom-edge: "descender",
    )).height
  }

  settings.update(_ => s)

  if web {
    set heading(numbering: heading-numbering)
    show: heading-rules
    show: theorem-rules.with(
      base-level: s.headings.thm.base,
      pattern: s.headings.thm.numbering,
    )
    html-shell(it, s, stylesheet, script)
  } else {
    let (paper, margin, side, body, fonts, texts, headings, theme) = s

    set page(
      fill: theme.page,
      margin: paper-margin(margin, texts),
      background: page-background(paper, margin, side, fonts, theme),
      footer: page-footer(body, margin, side, fonts, theme),
      header: anchor(),
    )

    set text(font: fonts.body, size: texts.size, fill: theme.text)
    set par(
      leading: texts.step,
      // Keep lines at least `step + ascender` apart so mixed font sizes stay on
      // the grid.
      spacing: (texts.step + texts.ascender) * 1.5 - texts.ascender,
      justify: true,
    )
    set block(breakable: true)

    show math.equation: set text(font: fonts.math)
    show math.equation.where(block: true): block.with(breakable: true)
    show math.equation.where(block: false): it => it // inline equations: unchanged

    // Number headings from level 2 on; level 1 is a divider page.
    set heading(numbering: heading-numbering)

    show: heading-rules
    show: theorem-rules.with(
      base-level: headings.thm.base,
      pattern: headings.thm.numbering,
    )

    // The cover is content, not a layout: it is put on a page of its own with
    // nothing of the page design on it — no rule, no footer, no number, no margin
    // — and what it draws there is the document's business. `page(..)` rather than
    // `set page(..)`: a set rule would leak into the pages after it, and a set rule
    // inside a container is an error in HTML export.
    //
    // It is not a numbered page either: the counter is put back at the foot of the
    // cover, so the document itself is numbered exactly as it would be without one,
    // and every page reference in it — the outline's, `@thm` cross-references —
    // keeps pointing at the same page. The web output drops the cover altogether:
    // it has a catalogue for that, and a divider page is a page.
    if cover != none {
      page(margin: 0pt, background: none, header: none, footer: none)[
        #cover
        #counter(page).update(0)
      ]
    }

    it
  }
}
