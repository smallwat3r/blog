# smallwat3r.com

My personal website and blog. Pages are written in [Djot](https://djot.net/),
converted with [Pandoc](https://pandoc.org/), and put together by a small
Python script with Jinja templates.

## Build

```
make          # builds dist/ and dist.zip
make clean    # removes all build output
```

You need Python 3 and make. Pandoc and [Typst](https://typst.app/) are used
from the `PATH`, or downloaded into `.build/bin` if missing (Linux x86_64
only). Cloudflare runs the same `make` on deploy.

## Layout

- `content/`, pages and blog posts in Djot
- `templates/`, Jinja templates for pages, the feed and the sitemap
- `pandoc/`, Pandoc templates and Lua filters
- `static/`, CSS, JS, fonts and images, copied as is
- `build.py`, renders everything into `dist/`

## Writing a post

Add `content/blog/<slug>.dj`, with frontmatter:

```djot
---
title: Post title
description: Brief description for meta tags.
date: 2026-01-24T10:30
lastmod: 2026-01-24T12:00  # optional, defaults to date
tags: python, emacs        # optional
---

Your content here.
```

Images go in `static/images/<slug>/`.

## CV

`content/cv.dj` builds both the `/cv` page and `/cv.pdf`. The PDF is rendered
with Typst from `pandoc/cv.typ`, in [Inter](https://rsms.me/inter/), and
leaves out the press links. It should fit on one page, if an edit pushes it
to two, lower `gap` in `pandoc/cv.typ`.

## License

Content is copyrighted. Code is MIT.
