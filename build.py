#!/usr/bin/env python3
"""Build script for smallwat3r.com"""

import re
import shutil
from dataclasses import dataclass, replace
from datetime import datetime
from email.utils import format_datetime
from hashlib import sha256
from math import ceil
from operator import attrgetter
from pathlib import Path
from zoneinfo import ZoneInfo

from jinja2 import Environment, FileSystemLoader
from markupsafe import Markup

DOMAIN = "https://smallwat3r.com"
CONTENT = Path("content")
BUILD = Path(".build")
STATIC = Path("static")
TEMPLATES = Path("templates")
DIST = Path("dist")
# Frontmatter times without an offset are London time
TIMEZONE = ZoneInfo("Europe/London")
# Feeds announce new posts, the home page is the archive
FEED_LIMIT = 10
# Earlier posts listed at the end of a post
EARLIER_LIMIT = 3

LEADING_H1 = re.compile(r"\A\s*<h1[^>]*>(.*?)</h1>\s*", re.DOTALL)
TOC = re.compile(r'<nav class="toc".*?</nav>', re.DOTALL)
# Posts link each other by slug, pandoc/blog.lua checks that they exist
POST_LINK = re.compile(r'href="([\w-]+)(?:#[^"]*)?"')
# Tags name feed files and go in URLs, so they stay plain
TAG = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")


@dataclass
class Content:
    slug: str
    url: str
    title: str
    description: str
    date: datetime
    lastmod: datetime
    body: str
    heading: str | Markup
    # Link preview card, its path in both BUILD and DIST
    card: str
    read_time: int = 0
    tags: tuple[str, ...] = ()
    # Posts only, the body as plain HTML with absolute URLs
    feed_body: str = ""


def calc_read_time(html: str) -> int:
    """Calculate read time in minutes from HTML content (~200 wpm), without the TOC."""
    text = re.sub(r"<[^>]+>", "", TOC.sub("", html))
    return ceil(len(text.split()) / 200)


def parse_date(path: Path, value: str) -> datetime:
    """Parse a frontmatter date, in London time unless it carries an offset."""
    try:
        parsed = datetime.fromisoformat(value)
    except ValueError:
        raise SystemExit(f"Error: {path} has an invalid date: {value!r}") from None
    return parsed if parsed.tzinfo else parsed.replace(tzinfo=TIMEZONE)


def split_heading(body: str) -> tuple[Markup | None, str]:
    """Split a leading <h1> off a page body, for the page header."""
    match = LEADING_H1.match(body)
    if match is None:
        return None, body
    # Pandoc output from our own content, already escaped
    return Markup(match.group(1)), body[match.end() :]


def parse_frontmatter(path: Path) -> dict[str, str]:
    """Parse YAML frontmatter from file."""
    _, frontmatter, _ = path.read_text().split("---", 2)
    meta = {}
    for line in frontmatter.strip().split("\n"):
        if ":" in line:
            key, value = line.split(":", 1)
            meta[key.strip()] = value.strip()
    return meta


def collect_content(path: Path, prefix: str = "") -> Content:
    """Collect metadata and body from a content file."""
    meta = parse_frontmatter(path)
    for field in ("title", "description", "date"):
        if field not in meta:
            raise SystemExit(f"Error: {path} missing required field: {field}")
    slug = path.stem
    body = (BUILD / prefix / f"{slug}.html").read_text()
    card = f"og/{prefix}{slug}.png"
    if not (BUILD / card).is_file():
        raise SystemExit(f"Error: {path} has no link preview card at {BUILD / card}")
    # Posts take their header from the title, pages from their own <h1>
    heading, body = (None, body) if prefix else split_heading(body)
    tags = tuple(t.strip() for t in meta.get("tags", "").split(",") if t.strip())
    for tag in tags:
        if not TAG.fullmatch(tag):
            raise SystemExit(
                f"Error: {path} has an invalid tag {tag!r}, "
                "use lowercase letters, digits and hyphens"
            )
    date = parse_date(path, meta["date"])
    lastmod = parse_date(path, meta["lastmod"]) if "lastmod" in meta else date
    return Content(
        slug=slug,
        url=f"{DOMAIN}/{prefix}{slug}",
        title=meta["title"],
        description=meta["description"],
        date=date,
        lastmod=lastmod,
        body=body,
        heading=heading or meta["title"],
        card=card,
        read_time=calc_read_time(body),
        tags=tags,
        feed_body=(BUILD / "feed" / f"{slug}.html").read_text() if prefix else "",
    )


def earlier_posts(post: Content, posts: list[Content]) -> list[Content]:
    """Pick older posts to read after this one, those sharing the most tags first.

    Never newer ones, a post only points to what was there when it was written.
    Those it already links to are left out. Posts come newest first.
    """
    linked = set(POST_LINK.findall(post.body))
    tags = set(post.tags)
    earlier = [
        p
        for p in posts
        if p.date < post.date and p.slug not in linked and tags.intersection(p.tags)
    ]
    # The sort is stable, so the newest stay first among equals
    earlier.sort(key=lambda p: len(tags.intersection(p.tags)), reverse=True)
    return earlier[:EARLIER_LIMIT]


def asset_url(path: str) -> str:
    """URL of a file in static/, with a hash of its content.

    Browsers keep CSS and JS for hours but always ask for the page again, so
    without the hash a new page could be shown with the old styles.
    """
    digest = sha256((STATIC / path).read_bytes()).hexdigest()
    return f"/{path}?v={digest[:10]}"


def create_jinja_env() -> Environment:
    """Create Jinja2 environment with filters and globals."""
    env = Environment(loader=FileSystemLoader(TEMPLATES), autoescape=True)
    env.globals["domain"] = DOMAIN
    env.globals["asset"] = asset_url
    env.globals["year"] = datetime.now().year
    env.filters["date_display"] = lambda d: d.strftime("%d %b %Y")
    env.filters["date_short"] = lambda d: d.date().isoformat()
    env.filters["date_month"] = lambda d: d.strftime("%B %Y")
    env.filters["iso"] = lambda d: d.isoformat()
    env.filters["rfc822"] = format_datetime
    return env


def write(path: str, content: str) -> None:
    """Write content to dist."""
    (DIST / path).write_text(content)
    print(f"  {path}")


def write_feed(
    env: Environment,
    path: str,
    posts: list[Content],
    *,
    title: str,
    description: str,
    link: str,
    updated: datetime,
) -> None:
    """Write an RSS feed of the latest posts to dist.

    Posts come newest first, updated is when the feed last changed.
    """
    feed = env.get_template("feed.xml").render(
        posts=posts[:FEED_LIMIT],
        title=title,
        description=description,
        link=link,
        self_url=f"{DOMAIN}/{path}",
        updated=updated,
    )
    write(path, feed)


def build() -> None:
    """Build the site."""
    shutil.rmtree(DIST, ignore_errors=True)
    DIST.mkdir(parents=True)
    shutil.copytree(STATIC, DIST, dirs_exist_ok=True)
    shutil.copy2(BUILD / "cv.pdf", DIST / "cv.pdf")
    (DIST / "blog").mkdir(exist_ok=True)

    env = create_jinja_env()

    posts = sorted(
        [collect_content(p, "blog/") for p in (CONTENT / "blog").glob("*.dj")],
        key=attrgetter("date"),
        reverse=True,
    )
    all_tags = sorted({t for p in posts for t in p.tags})
    pages = [collect_content(CONTENT / f"{name}.dj") for name in ("about", "cv")]
    index = collect_content(CONTENT / "index.dj")
    # The home page lists the posts, so it changes whenever one is published
    index = replace(index, lastmod=max([index.lastmod, *(p.date for p in posts)]))

    # Only the cards of pages that still exist, not stale ones left in BUILD
    for content in (*posts, *pages, index):
        (DIST / content.card).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(BUILD / content.card, DIST / content.card)

    print("Building:")
    for post in posts:
        write(
            f"blog/{post.slug}.html",
            env.get_template("blog.html").render(
                post=post, earlier=earlier_posts(post, posts),
            ),
        )
    for page in pages:
        write(
            f"{page.slug}.html",
            env.get_template("page.html").render(page=page),
        )
    write(
        "index.html",
        env.get_template("index.html").render(
            index=index, posts=posts, tags=all_tags,
        ),
    )
    write(
        "sitemap.xml",
        env.get_template("sitemap.xml").render(
            posts=posts, pages=pages, index=index,
        ),
    )
    write("404.html", env.get_template("404.html").render())
    write_feed(
        env,
        "feed.xml",
        posts,
        title=index.title,
        description=index.description,
        link=f"{DOMAIN}/",
        updated=index.lastmod,
    )
    # A feed per tag, for aggregators that only want one topic
    (DIST / "feeds").mkdir()
    for tag in all_tags:
        tagged = [p for p in posts if tag in p.tags]
        write_feed(
            env,
            f"feeds/{tag}.xml",
            tagged,
            title=f"{index.title} ({tag})",
            description=f"Posts tagged {tag} on {index.title}.",
            link=f"{DOMAIN}/?tags={tag}",
            updated=max(p.date for p in tagged),
        )

    shutil.make_archive("dist", "zip", DIST)
    print("Done")


if __name__ == "__main__":
    build()
