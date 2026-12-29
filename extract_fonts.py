#!/usr/bin/env python3
"""Verify the Inter release archive and extract the fonts the link preview cards use."""

import hashlib
import sys
import zipfile
from pathlib import Path

STYLES = (
    "Regular",
    "Italic",
    "Medium",
    "MediumItalic",
    "SemiBold",
    "SemiBoldItalic",
    "Bold",
    "BoldItalic",
)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    if len(sys.argv) != 4:
        raise SystemExit(f"Usage: {sys.argv[0]} ARCHIVE SHA256 OUTDIR")
    archive, expected, out = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])

    actual = sha256(archive)
    if actual != expected:
        raise SystemExit(f"Error: {archive} checksum {actual} != {expected}")

    out.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive) as zf:
        # Written under fixed names, never paths from the archive
        for style in STYLES:
            name = f"Inter-{style}.ttf"
            (out / name).write_bytes(zf.read(f"extras/ttf/{name}"))


if __name__ == "__main__":
    main()
