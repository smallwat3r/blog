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

You need Python 3 and make. Pandoc and [Typst](https://typst.app/) are
downloaded if missing (Linux x86_64 only). Cloudflare runs `make` on deploy.

## Layout

- `content/`, pages and blog posts
- `templates/`, Jinja templates, and the Typst one for link preview cards
- `pandoc/`, Pandoc templates and Lua filters
- `static/`, files copied as is, with Cloudflare's `_headers` and `_redirects`
- `build.py`, renders everything into `dist/`

## Writing a post

Add `content/blog/<slug>.dj`:

```djot
---
title: Post title
description: Brief description for meta tags.
date: 2026-01-24T10:30
lastmod: 2026-01-24T12:00
tags: security, ai
---

Your content here.
```

`lastmod` and `tags` are optional.

Images go in `static/images/<slug>/`, linked as `../images/<slug>/<file>`. Link
other posts by slug, `[text](fast-zsh)` or `[text](fast-zsh#section)`. The build
fails if an image or a post is missing.

Every image gets a caption, 10 words at most:

```djot
![Alt text](../images/<slug>/<file>){caption="Short caption"}
```
