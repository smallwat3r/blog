// Link preview card for a page, the og:image in templates/partials/card.html.
// Make passes the page's source as --input src=/content/..., read from the
// repository root (--root .), and Typst takes the title and tags from its
// frontmatter. They are rendered as plain text, never evaluated as markup.

#let bg = rgb("#F5E4C1")
#let ink = rgb("#222222")
#let muted = rgb("#616161")
#let border = rgb("#d9cba8")

// The frontmatter as build.py reads it, the text between the first two "---"
#let frontmatter = read(sys.inputs.src).split("---").at(1, default: "")

#let field(name) = {
  let found = frontmatter.match(regex("(?m)^[ \t]*" + name + "[ \t]*:(.*)$"))
  if found == none { none } else { found.captures.first().trim() }
}

#let title = field("title")
#assert(title not in (none, ""), message: sys.inputs.src + " has no title")

#let tags = {
  let raw = field("tags")
  if raw == none { () } else { raw.split(",").map(t => t.trim()).filter(t => t != "") }
}

// 1200x630 pixels at --ppi 72
#set page(width: 1200pt, height: 630pt, margin: (x: 80pt, y: 64pt), fill: bg)
#set text(font: "Inter", size: 28pt, fill: ink)

// The title at the largest size it fits at
#let fit(body) = layout(region => {
  let sizes = (80pt, 68pt, 56pt, 44pt)
  for size in sizes {
    let sized = block(width: region.width, {
      set par(leading: 0.4em)
      text(size: size, weight: 600, body)
    })
    if size == sizes.last() or measure(sized).height <= region.height {
      return sized
    }
  }
})

#let chips = if tags.len() == 0 { [] } else {
  tags
    .map(tag => box(stroke: 2pt + border, inset: (x: 14pt, y: 10pt), text(fill: muted, tag)))
    .join(h(14pt))
}

#grid(
  rows: (auto, 1fr, auto),
  row-gutter: 36pt,
  // The title centred in the space between the header and the tags
  align: (_, y) => if y == 1 { horizon } else { top },
  // The site header, its title over a rule
  block(
    width: 100%,
    inset: (bottom: 22pt),
    stroke: (bottom: 2pt + border),
    text(size: 36pt, weight: "bold", "smallwat3r"),
  ),
  fit(title),
  chips,
)
