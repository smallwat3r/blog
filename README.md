# smallwat3r.com

My personal website and blog. Pages are written in [Djot](https://djot.net/),
converted with [Pandoc](https://pandoc.org/), and put together by a small
Python script with Jinja templates.

## Build

```
make          # builds dist/ and dist.zip
make serve    # builds, then serves dist/ at http://localhost:8000
make clean    # removes all build output
```

You need Python 3 and make. Pandoc and [Typst](https://typst.app/) are used
from the `PATH`, or downloaded into `.build/bin` if missing (Linux x86_64
only). A pandoc older than 3.1.12 cannot read djot, so it is downloaded then
too. Cloudflare runs the same `make` on deploy.

`make serve PORT=8001` uses another port. It finds pages without `.html` in the
URL as Cloudflare does, but leaves out `_headers` and `_redirects`.

## Layout

- `content/`, pages and blog posts in Djot
- `templates/`, Jinja templates for pages, the feed and the sitemap, and
  `og.typ`, which Typst renders into each page's link preview card from its
  title and tags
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

Images go in `static/images/<slug>/`, the build fails if a post links one that
is missing. Link other posts by slug, `[text](fast-zsh)` or
`[text](fast-zsh#section)`, the build fails on a link to a missing post or one
ending in `.html`. Tags are lowercase letters, digits and hyphens, and each one
gets its own feed at `/feeds/<tag>.xml`. `static/_headers` sets the response headers, Content-Security-Policy
included, so allow any new third-party script or embed there. `static/_redirects`
holds the redirects.
