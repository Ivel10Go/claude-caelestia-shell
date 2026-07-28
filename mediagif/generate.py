#!/usr/bin/env python3
"""Generate a typing-mascot GIF to replace caelestia's bongocat.

The dashboard's media widget plays `paths.mediaGif` while music is playing and
scales its speed by the tracked BPM, so this is a drop-in: same idea as the
bongocat, but the Claude Code creature hammering away at a laptop.

Four frames give an alternating left/right typing rhythm. The art is kept to
flat coral rectangles so it still reads after caelestia recolours it (the
widget can tint the whole gif to the theme's primary).

Usage:
    ./generate.py [outdir]
"""

import subprocess
import sys
import tempfile
from pathlib import Path

CORAL = "#D97757"
DARK = "#8A4A32"  # shading, still legible once recoloured
W, H = 200, 126

# Laptop lid, standing behind everything.
LID = (54, 12, 92, 62)
LID_INSET = 5

# Mascot, sitting at the machine and overlapping the lid.
BODY = (72, 22, 56, 40)
NUB_W, NUB_H = 8, 11
EYE_W, EYE_H = 6, 10
EYE_Y = 32
EYE_L, EYE_R = 85, 109

# Keyboard deck, seen from above and in front.
DECK = [(34, 116), (166, 116), (150, 78), (50, 78)]
TRACKPAD = (86, 104, 28, 8)

ARM_W = 10
ARM_X = (76, 114)
ARM_TOP = 56
ARM_DOWN = 100  # wrist resting on the keys
ARM_UP = 78  # lifted clear of them


def rect(x, y, w, h, fill=CORAL):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"/>'


def frame(left_down: bool, right_down: bool) -> str:
    parts = []

    # ── laptop lid, behind the mascot ────────────────────────────────────────
    lx, ly, lw, lh = LID
    parts.append(rect(lx, ly, lw, lh, DARK))
    parts.append(rect(lx + LID_INSET, ly + LID_INSET, lw - LID_INSET * 2, lh - LID_INSET * 2, "#5C2F1E"))

    # ── keyboard deck ────────────────────────────────────────────────────────
    pts = " ".join(f"{x},{y}" for x, y in DECK)
    parts.append(f'<polygon points="{pts}" fill="{DARK}"/>')

    # key rows, narrowing toward the back to sit with the perspective
    for y, inset, kw in [(84, 22, 9), (92, 17, 9), (100, 12, 10)]:
        x = DECK[0][0] + inset
        while x + kw < DECK[1][0] - inset:
            parts.append(rect(x, y, kw - 3, 4, CORAL))
            x += kw
    tx, ty, tw, th = TRACKPAD
    parts.append(rect(tx, ty, tw, th, CORAL))

    # ── mascot ───────────────────────────────────────────────────────────────
    bx, by, bw, bh = BODY
    parts.append(rect(bx, by, bw, bh))
    parts.append(rect(bx - NUB_W, by + 13, NUB_W, NUB_H))
    parts.append(rect(bx + bw, by + 13, NUB_W, NUB_H))

    # ── arms, last so the wrists read as resting on top of the keys ─────────
    for x, down in zip(ARM_X, (left_down, right_down)):
        bottom = ARM_DOWN if down else ARM_UP
        parts.append(rect(x, ARM_TOP, ARM_W, bottom - ARM_TOP))
        parts.append(rect(x - 2, bottom - 6, ARM_W + 4, 6))  # paw

    # ── eyes are knocked out of the body, as in the original mark ───────────
    cut = rect(EYE_L, EYE_Y, EYE_W, EYE_H, "#000") + rect(EYE_R, EYE_Y, EYE_W, EYE_H, "#000")

    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
        f'viewBox="0 0 {W} {H}" shape-rendering="crispEdges">\n'
        f'  <mask id="m"><rect width="{W}" height="{H}" fill="#fff"/>{cut}</mask>\n'
        f'  <g mask="url(#m)">' + "".join(parts) + "</g>\n</svg>\n"
    )


FRAMES = [
    (False, False),
    (True, False),
    (False, False),
    (False, True),
]


def main() -> None:
    outdir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
    outdir.mkdir(parents=True, exist_ok=True)
    out = outdir / "claude-typing.gif"

    with tempfile.TemporaryDirectory() as tmp:
        pngs = []
        for i, (left, right) in enumerate(FRAMES):
            svg = Path(tmp) / f"f{i}.svg"
            png = Path(tmp) / f"f{i}.png"
            svg.write_text(frame(left, right))
            subprocess.run(
                ["magick", "-background", "none", str(svg), "-resize", f"{W}x{H}", str(png)],
                check=True,
            )
            pngs.append(str(png))

        subprocess.run(
            ["magick", "-dispose", "background", "-delay", "8", "-loop", "0", *pngs, str(out)],
            check=True,
        )

    print(f"wrote {out}")


if __name__ == "__main__":
    main()
