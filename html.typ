// HTML output: markup and hooks only.
//
// Typst's HTML export is structural. It emits no CSS, and it ignores layout
// primitives (`align`, `place`, `v`, `pagebreak`, `set page`) *together with the
// content inside them*, so nothing in the paged path may wrap real content.
// Every renderer here emits plain elements plus class and custom-property
// hooks; `obelisk.css` owns all of the geometry.

#import "settings.typ": design
#import "theme.typ": theorem-style, themes

// A length in the reading size the stylesheet picks. Expressing geometry this way
// keeps the design proportional on screen and makes a token mean the same length
// on every element, whatever font size it inherits.
#let factor(x, s) = str(calc.round(x.pt() / s.texts.size.pt() * 100000) / 100000)

#let len(x, s) = "calc(" + factor(x, s) + " * var(--ob-reading-size))"

// Per-element nudges are absolute: they default to zero and are not geometry.
#let pt-len(x) = str(calc.round(x.pt() * 100) / 100) + "pt"

#let decls(pairs) = pairs.pairs().map(((k, v)) => k + ":" + v).join(";")

#let quote(name) = "\"" + name + "\""

// A paint spec (a color or `striped`) as a CSS background image.
#let paint-css(paint, s) = {
  if type(paint) == dictionary {
    // `mono-stripes` tiles two 45° lines per `spacing` square, so the stripes
    // repeat every `spacing / sqrt(2)` measured perpendicular to them.
    let stops = (
      paint.fg.to-hex() + " 0 " + len(paint.thickness, s),
      paint.bg.to-hex()
        + " "
        + len(paint.thickness, s)
        + " "
        + len(paint.spacing / calc.sqrt(2), s),
    )
    "repeating-linear-gradient(45deg," + stops.join(",") + ")"
  } else {
    "linear-gradient(" + paint.to-hex() + "," + paint.to-hex() + ")"
  }
}

// The line pitch as a multiple of the font size. CSS line boxes already scale
// with the font size, so this stays unitless instead of an absolute metric.
#let pitch(s) = str(
  calc.round((s.texts.step + s.texts.ascender).pt() / s.texts.size.pt() * 10000) / 10000,
)

// The colour a theme leads with, for anything that has to show a theme rather than
// be one: its theorem stroke, the one colour that is neither paper nor ink.
#let accent(theme) = {
  if theme.theorem.keys().contains("theorem") {
    theorem-style(theme, "theorem").label.to-hex()
  } else {
    theme.strong.to-hex()
  }
}

// A theme's colours: the only values that change when a reader switches theme.
#let theme-decls(theme) = decls((
  "--ob-page": theme.page.to-hex(),
  "--ob-text": theme.text.to-hex(),
  "--ob-line": theme.line.to-hex(),
  "--ob-muted": theme.muted.to-hex(),
  "--ob-strong": theme.strong.to-hex(),
  "--ob-accent": accent(theme),
))

// A theme's swatch colours, for whatever element names the theme. A control that
// offers a choice has to show every theme at once, and an element can only resolve
// the variables declared on itself or inherited — so these are declared on an
// element carrying the name, beside the page-wide override rather than instead of
// it. Nothing but a swatch reads them.
#let swatch-decls(theme) = decls((
  "--ob-swatch-page": theme.page.to-hex(),
  "--ob-swatch-ink": theme.text.to-hex(),
  "--ob-swatch-accent": accent(theme),
))

// One theme as CSS: its colours, and the label colour and stroke paint of every
// environment, which are theme data too. `prefix` scopes it — empty for the
// document's own theme, `html[data-theme='..'] ` for one a reader can switch to.
#let theme-block(prefix, theme, s) = {
  let kinds = theme.theorem.pairs().map(((key, _)) => {
    let style = theorem-style(theme, key)
    prefix + ".thm[data-kind='" + key + "']{" + decls((
      "--ob-label": style.label.to-hex(),
      "--ob-paint": paint-css(style.paint, s),
    )) + "}"
  }).join("")
  prefix + ".obelisk{" + theme-decls(theme) + "}" + kinds
}

// The themes a page offers, as CSS. The document's own theme is the base — it
// applies whether or not anything is scripted — and every offered theme is an
// override keyed on the root element, which is where the pre-paint snippet puts
// the reader's choice. A remembered theme that a page does not offer matches
// nothing, and the base stands, so nothing has to be validated.
#let theme-css(s, offered) = {
  let page = theme-block("", s.theme, s)
  let overrides = offered.map(name => theme-block("html[data-theme='" + name + "'] ", themes.at(name), s)).join("")
  let swatches = offered.map(name => "[data-theme='" + name + "']{" + swatch-decls(themes.at(name)) + "}").join("")
  page + overrides + swatches
}

// The themes a page offers a reader: the document's own, plus whatever the build
// named. `none` offers only the document's own, `"all"` offers every theme the
// package defines, and anything else is one comma-separated list of names — which
// is the shape a build passes: `--input web-themes=default,flexoki-light`. A name
// nothing matches is refused here rather than emitted as a rule that quietly never
// applies.
//
// A document knows nothing of this: which themes a *site* offers is the site's
// business, and the document's own theme is the one it is built with.
#let offered-themes(s, web-themes) = {
  let list = if web-themes == none {
    (s.theme-name,)
  } else if web-themes == "all" {
    themes.keys()
  } else if type(web-themes) == str {
    web-themes.split(",").map(name => name.trim()).filter(name => name != "")
  } else {
    panic("web-themes takes \"all\", or a comma-separated list of theme names")
  }
  if list.len() == 0 { list = (s.theme-name,) }
  for name in list {
    if not themes.keys().contains(name) {
      panic("web-themes names an unknown theme: " + name + ". The known themes are " + themes.keys().join(", ") + ".")
    }
  }
  list
}

// The geometry and configuration as CSS custom properties. The theme is not here:
// a page can offer several themes, so those values live in stylesheet rules, where
// the root element can override them.
#let vars(s) = decls((
  "--ob-font-body": quote(s.fonts.body),
  "--ob-font-math": quote(s.fonts.math),
  "--ob-font-sans": quote(s.fonts.sans),
  // Type. `--ob-size` is the print size and stays absolute: the stylesheet
  // derives the screen size from it.
  "--ob-size": pt-len(s.texts.size),
  "--ob-step": len(s.texts.step, s),
  "--ob-ascender": len(s.texts.ascender, s),
  "--ob-descent": len(s.texts.descent, s),
  "--ob-pitch": pitch(s),
  // Page geometry.
  "--ob-paper-w": len(s.paper.width, s),
  "--ob-margin-t": len(s.margin.t, s),
  "--ob-margin-f": len(s.margin.f, s),
  "--ob-margin-e": len(s.margin.e, s),
  "--ob-margin-s": len(s.margin.s, s),
  "--ob-side-w": len(s.side.width, s),
  "--ob-half-gutter": len(s.side.half-gutter, s),
  // Headings and sections.
  "--ob-h2-size": str(s.headings.h2.size),
  "--ob-h3-size": str(s.headings.h3.size),
  "--ob-h2-gap-above": str(design.h2-gap.above),
  "--ob-h2-gap-below": str(design.h2-gap.below),
  "--ob-h3-gap-above": str(design.h3-gap.above),
  "--ob-h3-gap-below": str(design.h3-gap.below),
  "--ob-title-scale": str(design.title-scale),
  "--ob-lead": str(design.lead),
  "--ob-emblem": len(design.emblem, s),
  "--ob-emblem-overhang": len(design.emblem-overhang, s),
  "--ob-emblem-font": len(design.emblem-font, s),
  "--ob-emblem-stroke": len(design.emblem-stroke, s),
  "--ob-emblem-border": len(design.emblem-border, s),
  "--ob-small-size": str(design.small-size),
  "--ob-small-scale": str(calc.round(design.small-scale * 10000) / 10000),
  // Rules and strokes.
  "--ob-bar": len(design.bar, s),
  "--ob-rule": len(design.rule, s),
  "--ob-outline-rule": len(design.outline-rule, s),
))

// The pre-paint snippet. It has to survive being written into a script element,
// where the export's escapes for `<`, `>` and `&` would be read as JavaScript, so
// it contains none of them.
#let snippet(offered) = {
  let names = offered.map(name => "'" + name + "'").join(",")
  let head = "document.documentElement.classList.add('js');try{var t=localStorage.getItem('obelisk-theme');if(["
  let tail = "].includes(t))document.documentElement.dataset.theme=t}catch(e){}"
  head + names + tail
}

// The document shell: the theme rules, the stylesheet, whatever the host asked
// for to make the document interactive, then a wrapper carrying the geometry.
#let shell(body, s, stylesheet, script) = {
  let offered = offered-themes(s, sys.inputs.at("web-themes", default: none))
  html.elem("style")[#theme-css(s, offered)]
  if stylesheet != none {
    html.elem("link", attrs: (rel: "stylesheet", href: stylesheet))
  }
  if script != none {
    // Two things have to happen before anything is painted: mark the document as
    // scripted, which is what lets the interaction stylesheet fold proofs without
    // a flash, and put the reader's theme back, which is what stops a remembered
    // choice flashing as the base theme first. Both live here because this
    // snippet does.
    html.elem("script")[#snippet(offered)]
    html.elem("script", attrs: (src: script, defer: ""))
  }
  html.elem("div", attrs: (
    class: "obelisk",
    // The document's own theme, for a control that has to know what to fall back
    // to. Kept off `data-theme`, which is what names a theme on an element and so
    // has to stay free for a swatch to use.
    data-document-theme: s.theme-name,
    data-themes: offered.join(" "),
    style: vars(s),
  ))[#body]
}

// A sidenote at its anchor position, floated into the margin by the stylesheet.
#let sidenote(it, dy: 0pt) = html.elem("span", attrs: (
  class: "sidenote",
  style: decls(("--ob-dy": pt-len(dy))),
))[#it]

// A heading element. Typst reserves `h1` for the document title and maps heading
// levels one tag deeper, so the emitted level keeps its depth when nested
// content brings headings of its own.
#let heading(level, body, class: "h") = html.elem(
  "h" + str(level + 1),
  attrs: (class: class, data-level: str(level)),
)[#body]

// The outline's own heading: the section title treatment, without an emblem to
// reserve space for.
#let outline-title(body) = html.elem("span", attrs: (class: "section"))[
  #html.elem("span", attrs: (class: "section__name"))[#body]
]

// The heading number, as Typst resolves it. `counter(heading)` only advances
// while `set heading(numbering: ..)` is active, so both targets set it. Inside
// an appendix the letter replaces the first component: `A.1`, `A.1.1`.
#let number(level, levels, appendix: (0,)) = {
  if appendix.at(0) > 0 {
    numbering(
      "A" + range(level - 1).map(_ => ".1").join(""),
      ..appendix,
      ..levels.slice(1),
    )
  } else {
    numbering(range(level).map(_ => "1").join("."), ..levels)
  }
}

// A heading marker, centered on the body edge.
#let node(sym, dy: 0pt) = html.elem("span", attrs: (
  aria-hidden: "true",
  class: "marker",
  style: decls(("--ob-dy": pt-len(dy))),
))[#html.elem("span", attrs: (class: "marker__sym"))[#sym]]

// The section opening: the emblem, then the kicker and title. `word` names the
// kind of divider: a numbered `Section`, or an `Appendix`.
#let section(number, title, word: "Section") = {
  let number = str(number)
  html.elem("span", attrs: (class: "section"))[
    #html.elem("span", attrs: (class: "section__emblem"))[
      #html.elem(
        "span",
        attrs: (aria-hidden: "true", class: "section__num"),
      )[#number]
    ]
    #html.elem("span", attrs: (class: "section__kicker"))[#word #number]
    #html.elem("span", attrs: (class: "section__name"))[#title]
  ]
}

// One theorem environment: a margin label and a body marked by a bar. Its colour
// and stroke come from the theme rules, keyed on its kind, so switching themes
// switches them.
#let theorem(env, title, number, body, theme-key) = {
  html.elem("div", attrs: (
    class: "thm",
    data-kind: theme-key,
  ))[
    #html.elem("span", attrs: (class: "thm__label"))[
      #strong[#env #number]
      #if title != none {
        html.elem("span", attrs: (class: "thm__title"))[#title]
      }
    ]
    #html.elem("div", attrs: (class: "thm__body"))[#body]
  ]
}

// A proof: a head that toggles, and the text it folds away. The head is a real
// button so the fold is keyboard-operable and announced; the structure is the
// same whether or not anything scripts it, and only the stylesheet decides what
// a folded proof looks like.
#let proof(title, body) = {
  let head = if title != none { title } else { [Proof] }
  html.elem("div", attrs: (class: "proof", data-proof: ""))[
    #html.elem(
      "button",
      attrs: (type: "button", class: "proof__head"),
    )[#emph(head + [.])]
    #html.elem("div", attrs: (class: "proof__body"))[#body]
  ]
}
