// Heading and outline rendering.

#import "settings.typ": appendix-index, appendix-numbering, design, settings
#import "layout.typ": blank-page, place-node
#import "html.typ": (
  heading as html-heading, node as html-node, number as html-number,
  outline-title as html-outline-title, section as html-section,
)

// Insert an appendix: a level-1 divider outside the section count, lettered
// from A. Appendices are a terminal run — a numbered section after one is not
// supported.
#let appendix(body) = {
  appendix-index.step()
  heading(level: 1, numbering: appendix-numbering, body)
}

// Text drawn twice in the page color — once outlined, once filled — so it reads
// as a glyph with a bold inner border.
#let outlined-text(body, stroke: luma(180), ..args) = context {
  let page = settings.get().theme.page
  box(
    place(text(body, stroke: stroke, fill: page, ..args))
      + text(body, stroke: none, fill: page, ..args),
  )
}

// The divider page that opens a section.
#let section-page(title, symbol, margin, texts) = context {
  let s = settings.get()
  let step = texts.step
  blank-page(weak: true)

  let emblem = box(
    width: design.emblem,
    height: design.emblem,
    stroke: design.emblem-border + s.theme.line,
    fill: s.theme.page,
    align(
      center + horizon,
      outlined-text(
        font: s.fonts.sans,
        size: design.emblem-font,
        stroke: design.emblem-stroke + s.theme.line,
        [#symbol],
      ),
    ),
  )
  place(
    top + left,
    dx: -margin.e - design.emblem-overhang,
    dy: -margin.t - step - design.emblem-overhang,
    emblem,
  )

  v(step * design.lead * 4)
  set par(leading: step * design.lead, justify: false)
  set block(
    above: step * design.lead,
    below: step * design.title-space,
    breakable: false,
  )
  text(
    size: texts.size * design.title-scale,
    font: s.fonts.sans,
    align(right, title),
  )
  v(step * design.lead)
}

#let contents-icon = "<?xml version=\"1.0\" encoding=\"utf-8\"?><svg width=\"800px\" height=\"800px\" viewBox=\"0 0 24 24\" fill=\"none\" xmlns=\"http://www.w3.org/2000/svg\"><path d=\"M4 6H20M4 12H14M4 18H9\" stroke=\"#eaeaea\" stroke-width=\"2\" stroke-linecap=\"square\"/></svg>"

// One outline entry: a clickable title, a leader line, and a page number.
#let outline-entry(it, step) = {
  let location = it.element.location()
  let numbers = counter(heading).at(location)
  let index = appendix-index.at(location)
  let title = {
    show linebreak: ""
    it.element.body
  }
  let label = if it.level == 1 {
    if it.element.numbering == appendix-numbering {
      [Appendix #numbering("A", ..index) #title]
    } else {
      [Section #numbering("1", ..numbers) #title]
    }
  } else if index.at(0) > 0 {
    [#numbering(
        "A" + range(numbers.len() - 1).map(_ => ".1").join(""),
        ..index,
        ..numbers.slice(1),
      ) #title]
  } else {
    [#numbering("1.1.1", ..numbers) #title]
  }

  let entry = link(location, label)
  if it.fill != none {
    entry += [ ] + box(width: 1fr, it.fill) + [ ]
  } else {
    entry += h(1fr)
  }
  entry += link(location, it.page())

  block(
    if it.level == 1 {
      v(step) + strong(entry)
    } else {
      h(1.5em * (it.level - 2)) + entry
    },
  )
}

// HTML: the emblem and the markers are ordinary elements that the stylesheet
// positions. The heading tag is emitted here because a show rule that replaces
// a heading bypasses Typst's own tag generation, and the number is spelled out
// because a replacement loses the numbering Typst would have rendered.
#let html-heading-rules(it, s) = {
  show heading.where(level: 1): it => context {
    if it.numbering == appendix-numbering {
      html-heading(1, html-section(
        numbering("A", ..appendix-index.at(here())),
        it.body,
        word: "Appendix",
      ))
    } else {
      html-heading(1, html-section(counter(heading).at(here()).at(0), it.body))
    }
  }
  show heading.where(level: 2): it => context {
    html-heading(2, [
      #html-node(s.headings.h2.sym, dy: s.headings.h2.dy)
      #html-number(2, counter(heading).at(here()), appendix: appendix-index.at(here())) #it.body
    ])
  }
  show heading.where(level: 3): it => context {
    html-heading(3, [
      #html-node(s.headings.h3.sym, dy: s.headings.h3.dy)
      #html-number(3, counter(heading).at(here()), appendix: appendix-index.at(here())) #it.body
    ])
  }
  // `outline` carries a heading of its own, which is a title rather than a
  // section and would otherwise open with an emblem. Level-1 entries read like
  // the paged contents page — `Section 1 A` — while Typst keeps the rest.
  show outline: it => {
    show heading: it => html-heading(
      1,
      html-outline-title(it.body),
      class: "h outline-title",
    )
    show outline.entry: it => {
      if it.level == 1 {
        let location = it.element.location()
        let numbers = counter(heading).at(location)
        let index = appendix-index.at(location)
        if it.element.numbering == appendix-numbering {
          link(location, [Appendix #numbering("A", ..index) #it.element.body])
        } else {
          link(location, [Section #numbering("1", ..numbers) #it.element.body])
        }
      } else {
        it
      }
    }
    it
  }
  it
}

// Installed by `init` via `show: heading-rules`.
#let heading-rules(it) = context {
  let s = settings.get()
  if target() == "html" { return html-heading-rules(it, s) }

  let (margin, fonts, texts, headings, theme) = s
  let step = texts.step

  // Headings are set in the sans face.
  show heading: it => {
    set text(font: fonts.sans)
    it
  }

  // Level 1 opens the section on its own divider page — with its letter, when
  // it is an appendix.
  show heading.where(level: 1): it => context {
    let is-appendix = it.numbering == appendix-numbering
    let number = if is-appendix {
      numbering("A", ..appendix-index.at(here()))
    } else {
      str(counter(heading).at(here()).at(0))
    }
    let word = if is-appendix { "Appendix" } else { "Section" }
    section-page(
      [#text(weight: "light")[#word #number]\ #text(weight: "extrabold", it)],
      number,
      margin,
      texts,
    )
  }

  // Level 2: a marker in the margin, then the heading text.
  show heading.where(level: 2): it => {
    set text(size: texts.size * headings.h2.size)
    set block(
      above: step * design.h2-gap.above,
      below: step * design.h2-gap.below,
      breakable: false,
    )
    set par(leading: step, justify: false)
    block(breakable: false)[#place-node(
        $#headings.h2.sym$,
        dy: headings.h2.dy,
      ) #h(2pt)#box(it)]
  }

  // Level 3: the same, one step tighter.
  show heading.where(level: 3): it => {
    set text(size: texts.size * headings.h3.size)
    set block(
      above: step * design.h3-gap.above,
      below: step * design.h3-gap.below,
      breakable: false,
    )
    set par(leading: step, justify: false)
    block(breakable: false)[#place-node(
        $#headings.h3.sym$,
        dy: headings.h3.dy,
      ) #it]
  }

  // The outline gets a divider page of its own.
  show outline: it => {
    show heading: _ => section-page(
      [table of contents],
      image(bytes(contents-icon), format: "svg", width: 60%),
      margin,
      texts,
    )
    it
  }

  set outline.entry(fill: line(length: 100%, stroke: design.outline-rule + theme.line))
  show outline.entry: it => outline-entry(it, step)

  it
}
