// Package defaults, configuration merging, and the resolved `settings` state.

#import "theme.typ": def-theme, themes

// Paper: a 1 : sqrt(2) rectangle (A4 proportions) by default.
#let def-paper-width = 21cm
#let def-paper = (
  width: def-paper-width,
  height: def-paper-width * calc.sqrt(2),
)

// Margins, proportional to the paper width. `e` (outer) hosts the sidenotes.
#let def-margin = (
  t: def-paper-width / 9,
  f: def-paper-width / 6,
  e: def-paper-width / 4,
  s: def-paper-width / 9,
)

#let def-side = (
  half-gutter: 0.3cm, // gap between the text body and the sidenote text
  margin: def-margin.s / 3, // extra spacing toward the paper edge
)

// `step` sets the line grid: consecutive baselines sit one step apart.
// `ascender` is not configurable — `init` measures it from the body font.
#let def-texts = (
  size: 11.5pt,
  step: 7.5pt,
)

#let def-fonts = (
  body: "Charis SIL",
  math: "TeX Gyre Pagella Math",
  sans: "Hanken Grotesk",
)

#let def-headings = (
  h2: (
    sym: sym.circle.filled,
    dy: 0pt,
    size: 2,
  ),
  h3: (
    sym: sym.triangle.filled.small.b,
    dy: 0pt,
    size: 1.5,
  ),
  thm: (
    base: 1, // heading level at which theorem numbering restarts
    numbering: "1.1.1", // <section>.<subsection>.<theorem>
  ),
)

// Geometry fixed by the design rather than by configuration. Both render paths
// and `obelisk.css` read these, so the stylesheet holds no number the package
// does not own.
#let design = (
  // Page chrome.
  rule: 0.75pt,
  outline-rule: 0.25pt,
  // Section opening.
  emblem: 7cm,
  emblem-overhang: 10pt,
  emblem-font: 120pt,
  emblem-stroke: 3pt,
  emblem-border: 0.75pt,
  title-scale: 3.5,
  lead: 3,
  title-space: 2,
  // Subheadings, in grid steps.
  h2-gap: (above: 4, below: 3),
  h3-gap: (above: 3, below: 2),
  // Margin notes.
  small-scale: 2 / 3,
  small-size: 0.75,
  // Theorem environments.
  bar: 4pt,
)

// Recursively fill missing (or `none`) entries of `user` from `defaults`.
// Neither argument is mutated.
#let merge-defaults(user, defaults) = {
  if type(defaults) != dictionary {
    return if user == none { defaults } else { user }
  }
  if type(user) != dictionary {
    return defaults
  }
  let merged = (:)
  for (key, default) in defaults {
    merged.insert(key, merge-defaults(user.at(key, default: none), default))
  }
  for (key, value) in user {
    if not merged.keys().contains(key) {
      merged.insert(key, value)
    }
  }
  merged
}

// Merge the user's configuration with the defaults and derive the computed
// values: the text body, the sidenote width, and the resolved theme dictionary.
#let resolve-settings(paper, margin, side, texts, fonts, headings, theme) = {
  let s = merge-defaults(
    (
      paper: paper,
      margin: margin,
      side: side,
      texts: texts,
      fonts: fonts,
      headings: headings,
      theme: theme,
    ),
    (
      paper: def-paper,
      margin: def-margin,
      side: def-side,
      texts: def-texts,
      fonts: def-fonts,
      headings: def-headings,
      theme: def-theme,
    ),
  )

  if not themes.keys().contains(s.theme) {
    panic("Unknown theme: " + str(s.theme))
  }

  // Keep the name as well as the dictionary: the web can offer several themes,
  // and the one the document asks for is the base they are switched from.
  s.theme-name = s.theme

  s.side.width = s.margin.e - s.side.margin - s.side.half-gutter
  s.body = (
    width: s.paper.width - s.margin.s - s.margin.e,
    height: s.paper.height - s.margin.t - s.margin.f,
  )
  s.theme = themes.at(s.theme)
  s
}

// Published by `init` and read by every other module.
#let settings = state("obelisk:settings", none)

// The appendix counter: one entry per `appendix`, lettered from A.
#let appendix-index = counter("appendix")

// Marks a heading as an appendix. An appendix is a level-1 heading, but it
// renders under its own letter instead of a section number: this numbering
// function has no output, so the heading prints its title alone while still
// stepping `counter(heading)` — which leaves the sections' numbers untouched
// and gives the heading a value the show rules can recognise
// (`it.numbering == appendix-numbering`).
#let appendix-numbering = (..levels) => none

// Rewrite a numbering pattern for an appendix: the first numeral becomes the
// appendix letter, so a theorem pattern `1.1.1` reads `A.1.1`.
#let appendix-pattern(pattern) = {
  let out = ()
  let replaced = false
  for cluster in pattern.clusters() {
    if not replaced and cluster == "1" {
      out.push("A")
      replaced = true
    } else {
      out.push(cluster)
    }
  }
  out.join()
}

// Heading numbering: a section (level 1) is a divider page and carries no
// number, deeper levels are dotted. Both targets set this — `counter(heading)`
// only advances while numbering is active, and theorem numbers anchor to it.
// Inside an appendix the letter replaces the first component: `A.1`, `A.1.1`.
#let heading-numbering(..levels) = context {
  let parts = levels.pos()
  if parts.len() <= 1 { return none }
  let index = appendix-index.get()
  if index.at(0) > 0 {
    numbering(
      "A" + range(parts.len() - 1).map(_ => ".1").join(""),
      ..index,
      ..parts.slice(1),
    )
  } else {
    parts.map(str).join(".")
  }
}
