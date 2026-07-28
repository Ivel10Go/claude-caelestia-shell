#!/usr/bin/env python3
"""Generate the Claude spark mark and a matching wallpaper.

The mark is twelve round-tipped spokes of uneven length radiating from a common
centre — drawn as round-capped strokes rather than tapered polygons, which is
what gives it the blunt, hand-drawn feel of the original.

Usage:
    ./generate.py [outdir]        # writes claude-spark.svg + claude-spark.png
"""

import math
import subprocess
import sys
from pathlib import Path

CORAL = "#D97757"
KRAFT = "#D4A27F"

SIZE = 1024
C = SIZE / 2
R = SIZE / 2 * 0.94

# (angle°, length factor, stroke half-width factor) — 0° points up, clockwise.
SPOKES = [
    (-5, 1.00, 0.088),
    (27, 0.86, 0.078),
    (58, 0.74, 0.070),
    (87, 0.98, 0.082),
    (115, 0.82, 0.072),
    (143, 0.70, 0.066),
    (171, 0.95, 0.080),
    (200, 0.79, 0.072),
    (232, 0.69, 0.066),
    (263, 0.99, 0.082),
    (290, 0.84, 0.074),
    (322, 0.75, 0.070),
]

INNER = 0.06  # spokes start just off centre so the core reads as solid

W, H = 1920, 1080


def spoke_lines() -> str:
    out = []
    for angle, length, width in SPOKES:
        a = math.radians(angle - 90)
        x1, y1 = C + math.cos(a) * R * INNER, C + math.sin(a) * R * INNER
        x2, y2 = C + math.cos(a) * R * length, C + math.sin(a) * R * length
        out.append(
            f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
            f'stroke-width="{R * width * 2:.1f}"/>'
        )
    return "\n    ".join(out)


def mark_svg() -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}" '
        f'width="{SIZE}" height="{SIZE}">\n'
        f'  <g stroke="{CORAL}" stroke-linecap="round" fill="none">\n    '
        + spoke_lines()
        + "\n  </g>\n</svg>\n"
    )


def placed(lines: str, cx: float, cy: float, size: float, colour: str, opacity: float) -> str:
    s = size / SIZE
    return (
        f'<g transform="translate({cx - size / 2:.1f},{cy - size / 2:.1f}) scale({s:.4f})" '
        f'stroke="{colour}" stroke-linecap="round" fill="none" opacity="{opacity}">{lines}</g>'
    )


def wallpaper_svg() -> str:
    lines = spoke_lines()
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <defs>
    <radialGradient id="bg" cx="0.66" cy="0.42" r="0.8">
      <stop offset="0%" stop-color="#332723"/>
      <stop offset="45%" stop-color="#26231f"/>
      <stop offset="100%" stop-color="#1a1918"/>
    </radialGradient>
    <radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0%" stop-color="{CORAL}" stop-opacity="0.26"/>
      <stop offset="55%" stop-color="{CORAL}" stop-opacity="0.06"/>
      <stop offset="100%" stop-color="{CORAL}" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="{W}" height="{H}" fill="url(#bg)"/>
  <circle cx="1270" cy="455" r="540" fill="url(#halo)"/>
  {placed(lines, 430, 790, 140, CORAL, 0.10)}
  {placed(lines, 1665, 205, 90, KRAFT, 0.13)}
  {placed(lines, 1270, 455, 460, CORAL, 0.95)}
</svg>"""


def main() -> None:
    outdir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
    outdir.mkdir(parents=True, exist_ok=True)

    mark = outdir / "claude-spark.svg"
    mark.write_text(mark_svg())
    print(f"wrote {mark}")

    wall_svg = outdir / "claude-wallpaper.svg"
    wall_svg.write_text(wallpaper_svg())
    print(f"wrote {wall_svg}")

    png = outdir / "claude-spark.png"
    try:
        subprocess.run(
            ["magick", "-background", "none", str(wall_svg), "-resize", f"{W}x{H}", str(png)],
            check=True,
        )
        print(f"wrote {png}")
    except (subprocess.CalledProcessError, FileNotFoundError):
        print("imagemagick not found — SVGs written, PNG skipped")


if __name__ == "__main__":
    main()
