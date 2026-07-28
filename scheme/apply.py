#!/usr/bin/env python3
"""Apply the Claude colour scheme desktop-wide.

caelestia only discovers schemes that live inside its Python package directory,
which is root-owned and wiped on every caelestia-cli update. This writes the
colours straight into caelestia's state instead and calls the same
`apply_colours` routine the CLI uses, so no root is needed.

Usage:
    ./apply.py [dark|light]
"""

import sys
from pathlib import Path

try:
    from caelestia.utils.paths import atomic_dump, scheme_path
    from caelestia.utils.theme import apply_colours
except ImportError:
    sys.exit("caelestia-cli is not installed (or not on this Python's path)")

SCHEME_DIR = Path(__file__).parent / "claude" / "main"


def parse(path: Path) -> dict[str, str]:
    colours = {}
    for line in path.read_text().strip().splitlines():
        key, value = line.split()
        colours[key] = value
    return colours


def main() -> None:
    mode = sys.argv[1] if len(sys.argv) > 1 else "dark"
    if mode not in ("dark", "light"):
        sys.exit(f"unknown mode: {mode} (expected 'dark' or 'light')")

    colours = parse(SCHEME_DIR / f"{mode}.txt")
    print(f"{len(colours)} colours parsed ({mode})")

    scheme_path.parent.mkdir(parents=True, exist_ok=True)
    atomic_dump(
        scheme_path,
        {
            "name": "claude",
            "flavour": "main",
            "mode": mode,
            "variant": "tonalspot",
            "colours": colours,
        },
    )
    print(f"wrote {scheme_path}")

    # Fans the palette out to the terminal, Hyprland, GTK, Qt, btop, fuzzel, …
    apply_colours(colours, mode)
    print("applied desktop-wide")


if __name__ == "__main__":
    main()
