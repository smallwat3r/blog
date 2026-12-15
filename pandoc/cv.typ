// Mirrors the CV page styles (static/style.css, static/index.css),
// with sizes in em of the 17px body text
#let text-color = rgb("#222222")
#let muted = rgb("#666666")
#let border = rgb("#d9cba8")
#let link-color = rgb("#0000ee")

#let lastmod = "$lastmod$"
#let updated = datetime(
  year: int(lastmod.slice(0, 4)),
  month: int(lastmod.slice(5, 7)),
  day: int(lastmod.slice(8, 10)),
)

#set document(title: "Matt Petiteau, CV", author: "Matt Petiteau", date: none)
#set page(
  paper: "a4",
  margin: (x: 14mm, y: 12mm),
  footer: context {
    let total = counter(page).final().first()
    if total > 1 {
      set text(size: 0.82em, fill: muted)
      h(1fr)
      counter(page).display("1 of 1", both: true)
    }
  },
)

// Ascender to descender edges give Inter a line box of about 1.2em,
// the page's line-height, so the CSS margins below map 1:1 to the page,
// scaled down by gap to fit the CV on one A4 page
#let gap = 0.8
#set text(
  font: "Inter",
  size: 9pt,
  fill: text-color,
  lang: "en",
  region: "gb",
  top-edge: "ascender",
  bottom-edge: "descender",
)
#set par(leading: 0em, spacing: gap * 1em)
#set strong(delta: 100)

#show link: set text(fill: link-color)
#show link: underline

#show heading.where(level: 1): it => block(above: 0em, below: gap * 0.6em,
  text(size: 1.2em, weight: "bold", it.body))
#show heading.where(level: 2): it => block(above: gap * 1.65em, below: gap * 0.55em, sticky: true,
  text(size: 1.1em, weight: "bold", it.body))

// The gap pushes the date to the right margin, in line with the footer
#let cvtitle(body) = text(weight: 600, body) + h(1fr)
#let cvdate(body) = box(inset: (bottom: gap * 0.3em), body)

// Keeps each role together on one page
#let entry(body) = block(breakable: false, width: 100%, below: gap * 1em, body)

$body$

#v(gap * 1em)
#line(length: 100%, stroke: 0.75pt + border)
#v(gap * 0.4em)
#link("https://smallwat3r.com", "smallwat3r.com") ·
#link("https://github.com/smallwat3r", "github.com/smallwat3r") ·
#link("https://www.linkedin.com/in/smallwat3r", "linkedin.com/in/smallwat3r") ·
#link("mailto:matt@smallwat3r.com", "matt@smallwat3r.com")
#h(1fr)
#text(size: 0.82em, fill: muted)[Last updated #updated.display("[month repr:long] [year]")]
