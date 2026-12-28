#!/usr/bin/env python3
"""Serve dist/ on this machine, to preview the site."""

import sys
from contextlib import suppress
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HOST = "localhost"
DIST = Path("dist")


class PreviewHandler(SimpleHTTPRequestHandler):
    """Finds the page of a URL without .html, as Cloudflare Pages does."""

    def translate_path(self, path: str) -> str:
        found = super().translate_path(path)
        page = f"{found}.html"
        if not Path(found).exists() and Path(page).is_file():
            return page
        return found


def main() -> None:
    if len(sys.argv) != 2 or not sys.argv[1].isdecimal():
        raise SystemExit(f"Usage: {sys.argv[0]} PORT")
    port = int(sys.argv[1])
    handler = partial(PreviewHandler, directory=str(DIST))
    try:
        server = ThreadingHTTPServer((HOST, port), handler)
    except (OSError, OverflowError) as error:
        raise SystemExit(f"Error: cannot use port {port}: {error}") from None
    with server, suppress(KeyboardInterrupt):
        print(f"Serving {DIST}/ at http://{HOST}:{port}, Ctrl-C to stop", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
