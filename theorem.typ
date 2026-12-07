// Theorem environments: shared numbering, margin labels, and references.

#import "settings.typ": appendix-index, appendix-numbering, appendix-pattern, design, settings
#import "theme.typ": paint-stroke, theorem-style
#import "layout.typ": place-side
#import "html.typ": proof as html-proof, theorem as html-theorem

// All environments share one counter, numbered `<section>.<subsection>.<n>`.
#let thm-counter = counter("theorem")

// Render one environment: a margin bar, a label, and the body.
#let theorem-render(env, title, number, body, theme-key: "theorem") = context {
  let s = settings.get()

  // In HTML the label is an element floated into the margin and the bar is a
  // background image; `place` and `outset` would drop both.
  if target() == "html" {
    return html-theorem(env, title, number, body, theme-key)
  }

  let style = theorem-style(s.theme, theme-key)

  let label = block(
    width: s.side.width,
    text(
      fill: style.label,
      font: s.fonts.sans,
      [*#env #number*\ #if title != none { title }],
    ),
  )

  // The bar overshoots the block by half a grid step on each side.
  let overshoot = s.texts.step / 2
  block(
    block([#place-side(label) #body], width: s.body.width, breakable: true),
    width: 100%,
    breakable: true,
    outset: (
      left: s.side.half-gutter,
      right: s.side.half-gutter,
      top: overshoot,
      bottom: overshoot,
    ),
    stroke: (left: (paint: paint-stroke(style.paint), thickness: design.bar)),
  )
}

// Formats `@thm`, and its `@thm[!]` caption form. Inside an appendix the
// pattern picks up the appendix letter, so a reference reads `A.1`.
#let ref-rule(pattern) = it => context {
  let el = it.element
  if el != none and el.func() == figure and el.kind == "theorem" {
    let location = el.location()
    if it.supplement == [!] and el.caption != none {
      return link(location, el.caption.body)
    }
    let p = if appendix-index.at(location).at(0) > 0 {
      appendix-pattern(pattern)
    } else {
      pattern
    }
    return link(
      location,
      [#el.supplement #numbering(p, ..thm-counter.at(location))],
    )
  }
  it
}

// HTML: `align` is unsupported and would drop the environment body, and
// `set heading(numbering: ..)` does not carry over, so numbering restarts on the
// level alone rather than on numbered headings.
#let html-theorem-rules(it, base-level, pattern) = {
  show figure.where(kind: "theorem"): it => it.body

  thm-counter.update((1,))

  show heading: it => {
    it
    if it.level <= base-level {
      context {
        let prefix = if it.numbering == appendix-numbering {
          appendix-index.get()
        } else {
          counter(heading).get()
        }
        thm-counter.update(prefix + (1,))
      }
    }
  }

  show ref: ref-rule(pattern)
  it
}

// Installed by `init` via `show: theorem-rules.with(...)`: suppresses the default
// figure layout, restarts numbering each section, and formats `@thm` / `@thm[!]`.
#let theorem-rules(it, base-level: 1, pattern: "1.1.1") = context {
  if target() == "html" { return html-theorem-rules(it, base-level, pattern) }

  show figure.where(kind: "theorem"): it => align(left, it.body)

  thm-counter.update((1,))

  // Restart numbering, keeping the heading numbers as a prefix — the appendix
  // letter replacing the section number inside an appendix.
  show heading: it => {
    it
    if it.numbering != none and it.level <= base-level {
      context {
        let prefix = if it.numbering == appendix-numbering {
          appendix-index.get()
        } else {
          counter(heading).get()
        }
        thm-counter.update(prefix + (1,))
      }
    }
  }

  show ref: ref-rule(pattern)

  it
}

// Environments take either `[body]` or `[title][body]`.
#let split-arguments(args, name) = {
  if args.len() == 1 {
    (none, args.at(0))
  } else if args.len() == 2 {
    (args.at(0), args.at(1))
  } else {
    panic(
      name + " expects 1 or 2 positional arguments, got " + str(args.len()) + ".",
    )
  }
}

// Build an environment function. `theme-key` selects its stroke from the theme.
#let make-environment(full-name, short-name, theme-key) = (..args) => {
  let (title, body) = split-arguments(args.pos(), full-name)
  figure(
    kind: "theorem",
    supplement: full-name,
    caption: title,
    outlined: false,
  )[
    #context {
      let s = settings.get()
      thm-counter.step(level: s.headings.thm.base + 1)
      let pattern = if appendix-index.get().at(0) > 0 {
        appendix-pattern(s.headings.thm.numbering)
      } else {
        s.headings.thm.numbering
      }
      theorem-render(
        short-name,
        title,
        numbering(pattern, ..thm-counter.get()),
        body,
        theme-key: theme-key,
      )
    }
  ]
}

#let theorem = make-environment("Theorem", "THM", "theorem")
#let proposition = make-environment("Proposition", "PROP", "proposition")
#let corollary = make-environment("Corollary", "COR", "corollary")
#let lemma = make-environment("Lemma", "LEM", "lemma")
#let definition = make-environment("Definition", "DEF", "definition")
#let example = make-environment("Example", "EX", "example")
#let remark = make-environment("Remark", "REM", "remark")

#let proof(..args) = context {
  let (title, body) = split-arguments(args.pos(), "Proof")
  if target() == "html" { return html-proof(title, body) }
  let s = settings.get()
  let half-gutter = s.side.half-gutter
  block(
    width: 100%,
    breakable: true,
    outset: (
      left: half-gutter,
      right: half-gutter,
      top: s.texts.ascender,
      bottom: 0pt,
    ),
  )[
    _#if title != none { [#title] } else { [Proof] }._ #body #h(1fr) $square$
  ]
}
