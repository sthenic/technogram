#import "palette.typ": DEFAULT-PALETTE, update-palette, generate-admonition-palette, table-fill, table-stroke, table-stroke-no-top-rule
#import "metadata.typ": get-metadata, update-metadata
#import "raw-links.typ" as _raw-links
#import "requirements.typ" as _requirements
#import "subfigure.typ" as _subfigure

/* Lookup table for custom reference formatters. */
#let _reference-formatters = (:
  .._requirements.reference-formatters,
  .._subfigure.reference-formatters,
)

/* A state that holds the page number where the `backmatter` starts at.
   We use this to exclude backmatter pages from the total page count. */
#let _page-before-backmatter = state("page-before-backmatter", none)

#let _margins = (
  right: 2.5cm,
  left: 2.5cm,
  top: 110pt,
  bottom: 79pt,
)

/* Header constructor */
#let _header(metadata, logotype) = grid(
  columns: (auto, 1fr, auto),
  align: top,
  logotype,
  v(42pt),
  if metadata != none {
    set text(size: 7pt)
    grid(
      columns: 2,
      gutter: 7pt,
      align: left,
      if metadata.classification != none { strong("Classification") },
      if metadata.date != none { strong("Date") },
      metadata.classification,
      metadata.date,
      if metadata.document-id != none { strong("Document ID") },
      if metadata.revision != none { strong("Revision") },
      metadata.document-id,
      metadata.revision,
    )
  },
)

/* Footer constructor (contextual) */
#let _footer(metadata) = context {
  set text(size: 9pt)
  let final-page = if _page-before-backmatter.final() != none {
    _page-before-backmatter.final()
  } else {
    counter(page).final().at(0)
  }

  grid(
    columns: (1fr, 1fr, 1fr),
    align: (left, center, right),
    grid.cell(colspan: 3)[
      #line(length: 100%, stroke: 0.5pt + black)
      #v(5pt)
    ],
    metadata.document-name,
    link(metadata.url.url)[#metadata.url.label],
    [Page #counter(page).display("1") of #final-page]
  )
}

#let _title-page(metadata, logotype, palette) = {
  /* Suppress the footer and remove the header metadata. */
  set page(
    header: _header(none, logotype),
    footer: none,
    margin: (.._margins, bottom: _margins.left)
  )

  /* Title and subtitle */
  set align(center + top)
  v(26%)
  text(size: 26pt, weight: "bold", fill: palette.primary)[#metadata.title]
  v(5pt)
  text(size: 16pt, weight: "bold", fill: palette.primary)[#metadata.subtitle]

  /* Helper to format the author line. */
  let format-author = {
    if type(metadata.author) == array {
      let label = if metadata.author.len() > 0 { "Authors:" } else { "Author:" }
      let author = metadata.author.join(", ", last: " and ")
      (strong(label), author)
    } else if type(metadata.author) == str {
      (strong("Author:"), metadata.author)
    }
  }

  /* Metadata typeset in the bottom left corner. */
  set align(left + bottom)
  grid(
    columns: 2,
    row-gutter: 7pt,
    column-gutter: 15pt,
    align: left,
    ..format-author,
    strong("Document ID:"), metadata.document-id,
    strong("Classification:"), metadata.classification,
    strong("Revision:"), metadata.revision,
    strong("Date:"), metadata.date,
  )
}

#let _title-line(metadata, palette) = {
  grid(
    columns: (1fr, 1fr),
    align: (left, right),
    /* Title on a line of its own. */
    grid.cell(colspan: 2)[
      #text(size: 22pt, weight: "bold", fill: palette.primary)[#metadata.title]
    ],
    /* A horizontal rule to separate. */
    grid.cell(colspan: 2, inset: (top: 12pt, bottom: 6pt))[
      #line(stroke: 0.4pt, length: 100%)
    ],
    /* The subtitle followed by the authors. */
    text(size: 14pt, weight: "bold", fill: palette.primary)[#metadata.subtitle],
    text(size: 12pt)[
      #if type(metadata.author) == array {
        metadata.author.join(", ", last: " and ")
      } else {
        metadata.author
      }
    ],
  )
  v(2em, weak: true)
}

/* Outline with custom styling applied in a scope so as not to affect other outlines. */
#let _outline() = {
  /* Remove the leaders from the topmost outline entries. */
  set outline.entry(fill: repeat[#h(3pt).#h(3pt)])
  show outline.entry.where(level: 1): set outline.entry(fill: none)

  /* Modify the outline entry to bold the topmost outline entries. */
  show outline.entry: it => {
    /* Set the link color to black. This rule only applies locally. */
    show link: set text(fill: black)
    let body = if it.level == 1 {
      v(2em, weak: true)
      strong(it.indented(it.prefix(), it.inner()))
    } else {
      it.indented(it.prefix(), it.inner())
    }

    link(it.element.location(), body)
  }

  outline()
}

#let _grid-columns-to-css(columns) = {
  if type(columns) == int {
    "repeat(" + str(columns) + ", auto)"
  } else if type(columns) == array {
    if columns.len() == 0 {
      "auto"
    } else {
      columns.map(repr).join(" ")
    }
  } else {
    repr(columns)
  }
}

#let _grid-gutter-to-css(gutter) = {
  /* We only support same-sized gutters in the grid. */
  if type(gutter) == array and gutter.len() > 0 {
    "calc(" + repr(gutter.first()) + ")"
  } else {
    repr(gutter)
  }
}

/* Render the simple, row-major subset of a grid. */
#let _grid-html(it) = {
  let style = (
    "--tg-grid-columns: " + _grid-columns-to-css(it.columns) + ";" +
    "--tg-grid-column-gutter: " + _grid-gutter-to-css(it.column-gutter) + ";" +
    "--tg-grid-row-gutter: " + _grid-gutter-to-css(it.row-gutter) + ";"
  )

  html.div(class: "tg-grid", style: style)[
    #for child in it.children {
      if child.func() == grid.cell {
        /* If a grid cell is manually constructed we support the rowspan and
           colspan configuration. */
        html.div(
          class: "tg-grid-cell",
          style: (
            "--tg-grid-column-span: " + str(child.at("colspan", default: 1)) + ";" +
            "--tg-grid-row-span: " + str(child.at("rowspan", default: 1)) + ";"
          ),
        )[#child.body]
      } else {
        /* Implicit cells, i.e. [A], [B] etc. */
        html.div(class: "tg-grid-cell")[#child]
      }
    }
  ]
}

#let _document-html(
  metadata,
  logotype,
  footer,
  canonical-url,
  font,
  monofont,
  mathfont,
  palette,
  body,
) = {
  /* FIXME: Implement footnotes */
  show footnote: it => { none }

  /* FIXME: Unsupported functions that generate warnings if used. */
  show v: it => { none }
  show pagebreak: it => { none }

  /* Dispatch general grid layouts to a handler that support simple cases.
     TODO: This may not be needed once Typst offers built-in support. */
  show grid: _grid-html

  /* Workaround to restore right-adjusted labels for block equations. */
  show math.equation.where(block: true): it => {
    html.div(class: "tg-equation-block")[
      #html.div(class: "tg-equation")[#it]
      #if it.numbering != none {
        html.span(class: "tg-equation-label")[#counter(math.equation).display()]
      }
    ]
  }

  /* Customize outline entires so that we can control alignment. */
  show outline.entry: it => {
    link(it.element.location())[
      #html.span[#it.prefix()]
      #html.span[#it.body()]
    ]
  }

  show table.where(stroke: table-stroke-no-top-rule): it => {
    html.div(class: "tg-table-no-top-rule")[#it]
  }

  /* Some CSS values propagate from the framework. */
  let style-overrides = ("--font: '" + font + "', 'Liberation Sans', sans-serif;" +
                         "--monofont: '" + monofont + "', 'Liberation Mono', monospace;" +
                         "--mathfont: '" + mathfont + "', 'STIX Two Math', serif;" +
                         "--link-color: " + palette.primary.to-hex())

  html.html(lang: "en")[
    #html.head[
      #html.title[#metadata.document-name]
      #if canonical-url != none { html.link( rel: "canonical", href: canonical-url ) }
      #html.style(read("html/styles.css"))
      #html.link(
        rel: "stylesheet",
        href: "https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.7.2/css/all.min.css",
      )
      #html.link(
        rel: "stylesheet",
        href: "https://cdn.jsdelivr.net/npm/@xz/fonts@1/serve/liberation-sans.min.css"
      )
      #html.link(
        rel: "stylesheet",
        href: "https://cdn.jsdelivr.net/npm/@xz/fonts@1/serve/liberation-mono.min.css"
      )
      #html.link(
        rel: "stylesheet",
        href: "https://cdn.jsdelivr.net/npm/@fontsource/stix-two-math@5.3.0/index.min.css"
      )
      #html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
      #html.meta(charset: "utf-8")
    ]
    #html.body(style: style-overrides)[#html.div(class: "container")[
      #html.button(class: "sidebar-toggle", aria-label: "Toggle navigation")[]
      #html.aside(class: "sidebar")[
        #if logotype != none { html.div(class: "sidebar-logo")[#logotype] }
        #html.nav[#outline(depth: 3)]
      ]
      #html.main(class: "content")[
        #if metadata.title != none { html.h1(class: "content-title")[#metadata.title] }
        #if metadata.subtitle != none or metadata.author != none {
          html.div(class: "content-subtitle")[
            #let format-author = if type(metadata.author) == array {
              metadata.author.join(", ", last: " and ")
            } else {
              metadata.author
            }
            #if metadata.subtitle != none { html.span(class: "subtitle")[#metadata.subtitle] }
            #if format-author != none { html.span(class: "author")[#format-author] }
          ]
        }
        #html.div(class: "content-meta")[
          #html.span[Document ID:] #html.span[#metadata.document-id]
          #html.span[Revision:] #html.span[#metadata.revision]
        ]
        #body
        #if footer != none { html.footer(class: "content-footer")[#footer] }
      ]
    ]]
    #html.script(read("html/sidebar-highlight.js"))
    #html.script(read("html/sidebar-toggle.js"))
  ]
}

#let _document-pdf(
  metadata,
  logotype,
  backmatter,
  show-title-page,
  show-outline,
  show-footer,
  font,
  monofont,
  mathfont,
  fontsize,
  palette,
  body,
) = {
  /* Page */
  set page(
    paper: "a4",
    margin: _margins,
    header: _header(metadata, logotype.default),
    footer: if show-footer { _footer(metadata) } else { none },
    header-ascent: 24pt,
    footer-descent: 12pt,
  )

  /* Paragraphs */
  set par(leading: 0.8em, spacing: 0.8em, first-line-indent: 15pt, justify: true)

  /* Fonts */
  set text(font: font, size: fontsize)
  show raw: set text(font: monofont, size: fontsize)
  set super(typographic: false, baseline: -0.6em)
  show math.equation: it => {
    /* Inside equations we have to get a bit more clever to control the fonts.
       The goal is to use the mathfont (which is supposed to have proper math
       support) for symbols but _not_ for longer strings of text. Inside the
       math environment, such text ends up as a math.text object, allowing us to
       style it appropriately. However, the same goes for raw text, which we
       want to style in yet another way. To be able to separate the two types of
       math.text objects, we set the text.lang property to "zxx" (ISO code for
       "no linguistic content") for raw text inside equations. We don't lose out
       on anything by overriding the language because typesetting code blocks
       with full syntax highlighting _within_ equations is really not a use case
       we're likely to encounter. */
    set text(font: if mathfont == none { text.font } else { mathfont })
    show raw: set text(font: monofont, size: fontsize, lang: "zxx")
    show math.text: math-text => context {
      if text.lang == "zxx" {
        math-text
      } else {
        set text(font: font)
        math-text
      }
    }
    it
  }

  /* Footnote entries (we add some spacing after the counter and a grid to align
     multiline footnotes). */
  set footnote.entry(indent: 1em, gap: 0.8em)
  show footnote.entry: it => {
    grid(
      columns: (it.indent, auto, 0.3em, 1fr),
      none,
      {
        /* For some reason we need content (made invisible) for `super` to anchor correctly. */
        box(width: 0pt)[#hide[M]]
        super[#counter(footnote).at(it.note.location()).first()]
      },
      none,
      it.note.body
    )
  }

  /* Equations */
  show math.equation: set block(above: 2em, below: 2em)

  /* Sections */
  show heading: set block(above: 2.4em, below: 1.4em)

  /* Links (we don't color references) */
  show link: set text(fill: palette.primary)

  /* Tables and figures */
  show table.cell.where(y: 0): strong
  show table.cell: set par(justify: false)
  set table(fill: table-fill, stroke: table-stroke, align: left,
            inset: (top: 0.65em, bottom: 0.65em))
  show figure.where(kind: table): it => {
    set block(breakable: true)
    block(sticky: true, below: it.gap, it.caption)
    block(above: 0pt, it.body)
  }
  show figure: set block(above: 3em , below: 3em, breakable: false)
  set figure(gap: 1.5em)

  /* Custom caption formatting to get the alignment right. */
  show figure.caption: it => {
    let label = [
      #it.supplement #context numbering(it.numbering, it.counter.get().first())#it.separator
    ]
    grid(
      columns: (auto, auto),
      align: left,
      column-gutter: 0.4em,
      label, it.body,
    )
  }

  /* Lists */
  show list: set block(above: 1.5em, below: 1.5em)
  show enum: set block(above: 1.5em, below: 1.5em)
  set list(indent: 1.5em, body-indent: 1em, spacing: 1.5em)
  set enum(
    indent: 1.5em,
    body-indent: 1em,
    spacing: 1.5em,
    number-align: start,
    full: true,
    numbering: (..n) => {
      let remainder = calc.rem(n.pos().len(), 4)
      let format = if remainder == 1 {
        "1."
      } else if remainder == 2 {
        "(a)"
      } else if remainder == 3 {
        "i."
      } else if remainder == 0 {
        "A."
      }
      numbering(format, n.pos().last())
    }
  )

  /* We only want the first level of a list to be indented so we have a global
     show rule to make it so the objects are created with a nonzero indentation.
     Then, once the show rules below are invoked, we change the indentation to
     zero. This works (I think) because nested lists specified with the markdown
     syntax do not create list objects until they are encountered when walking
     through the top level items. */

  show list: it => {
    set list(indent: 0pt)
    it
  }

  show enum: it => {
    set enum(indent: 0pt)
    it
  }

  /* Conditionally insert the title page. */
  if show-title-page {
    _title-page(metadata, logotype.title-page, palette)
    counter(page).update(1)
  } else {
    _title-line(metadata, palette)
  }

  /* Conditionally insert the outline and a pagebreak. */
  if show-outline {
    _outline()
    pagebreak()
  }

  /* FIXME: Probably need referenceable enumeration items with https://gist.github.com/PgBiel/23a116de4a235ad4cf6c7a05d6648ca9 */

  /* Typeset the document body. */
  body

  /* Check for duplicate requirements. */
  _requirements.check-for-duplicates()

  /* Typeset any backmatter. */
  backmatter
}

#let document(
  title: none,
  subtitle: none,
  document-name: none,
  author: none,
  classification: "Public",
  revision: sys.inputs.at("revision", default: none),
  document-id: none,
  date: sys.inputs.at("date", default: datetime.today().display()),
  url: none,
  logotype: none,
  backmatter: none,
  html-footer: none,
  show-title-page: true,
  show-outline: true,
  show-footer: true,
  raw-ignore-prefix: false,
  font: "Liberation Sans",
  monofont: "Latin Modern Mono",
  mathfont: none,
  fontsize: 10pt,
  palette-overrides: none,
  canonical-url: none,
  body,
) = {
  /* Merge the default palette with any user overrides. */
  palette-overrides = DEFAULT-PALETTE + palette-overrides

  /* Construct the document name. */
  if document-name == none and title != none {
    document-name = title
    if subtitle != none {
      document-name += [ --- #subtitle]
    }
  }

  /* Pack a metadata dictionary for to pass to typesetting functions. */
  let metadata = (
    title: title,
    subtitle: subtitle,
    document-name: document-name,
    author: author,
    classification: classification,
    revision: revision,
    document-id: document-id,
    date: date,
    url: url,
  )

  /* Sections */
  set heading(numbering: "1.1  ")

  /* Equations */
  set math.equation(numbering: "(1)")

  /* Hook to pass raw content through the function library. */
  show raw: it => { _raw-links.format-raw(it, ignore-prefix: raw-ignore-prefix) }
  show raw.line: it => { _raw-links.format-raw-line(it) }
  show math.equation: it => {
    show raw: r => { _raw-links.format-raw-in-math(r, ignore-prefix: raw-ignore-prefix) }
    it
  }

  /* Show rule to hook into the reference framework for custom typesetting of
     references. This mechanism is based on a dict where custom formatters are
     registered to trigger on a specific "kind" of element. */
  show ref: it => {
    let kind = if it.element != none and it.element.has("kind") {
      it.element.kind
    } else {
      none
    }

    let formatter = if type(kind) == str {
      _reference-formatters.at(kind, default: none)
    }

    if formatter != none {
      formatter(it)
    } else {
      it
    }
  }

  /* Update the global palette and generate a matching one for admonition boxes. */
  set raw(theme: "raw.tmTheme")
  update-palette(..palette-overrides)
  generate-admonition-palette(palette-overrides.primary, palette-overrides.secondary)

  /* Update the global document metadata for arbitrary access to the values
     provided to the template. We spread the dictionary be because each named
     argument gets inserted into the metadata (we don't interact with the state
     variable directly). */
  update-metadata(..metadata)

  /* Normalize the logotype variable. We allow a single image object or a dict
     with at least the `default` key. Other keys are derived from that. */
  if type(logotype) != dictionary {
    logotype = (default: logotype)
  } else if "default" not in logotype.keys() {
    panic("A 'default' logotype must be specified.")
  }
  logotype = (title-page: logotype.default, html: logotype.default) + logotype

  context if target() == "html" {
    _document-html(metadata, logotype.html, html-footer, canonical-url, font, monofont, mathfont,
                   palette-overrides, body)
  } else {
    _document-pdf(metadata, logotype, backmatter, show-title-page, show-outline, show-footer,
                  font, monofont, mathfont, fontsize, palette-overrides, body)
  }
}

/* Insert unnumbered pages w/o header and footer at the end of the document. */
#let backmatter(logotype: none, footer: none, body) = {
  context _page-before-backmatter.update(counter(page).get().at(0))
  set page(footer: footer, header: _header(none, logotype), numbering: none)
  body
}

/* FIXME: Call it "document history" instead? */
#let changelog(..any) = context {
  if target() != "html" {
    pagebreak(weak: true)
    heading(level: 1, numbering: none, outlined: false, bookmarked: false)[Changelog]
    table(
      columns: (0.2fr, 0.8fr),
      fill: none,
      table.header[Location][Description],
      ..any.pos().flatten(),
    )
    pagebreak()
  }
}

#let changelog-section(hide: false, label, date, ..any) = (
  /* Add a section header row. */
  table.cell(colspan: 2, stroke: (top: 0.7pt, bottom: 0.7pt))[
    #if label == auto {
      strong("Revision " + context get-metadata().revision)
    } else {
      strong("Revision " + label)
    }
    #h(1fr)
    #if date == auto {
      context get-metadata().date
    } else {
      date
    }
  ],
  /* Interpret the positional arguments as table cells which we apply an
     alternating fill color to in pairs of two (since we have two columns).
     If `hide` is set to true, we skip these cells. */
  ..if not hide {
    any.pos().enumerate().map(((i, x)) => {
      table.cell(fill: if calc.odd(int(i / 2)) { luma(240) } )[#x]
    })
  }
)

#let appendix(body) = {
  set heading(numbering: "A.1  ", supplement: [Appendix])
  counter(heading).update(0)
  body
}
