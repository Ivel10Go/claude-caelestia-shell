#!/usr/bin/env python3
"""Generate a Claude Code shimeji sprite sheet.

The Claude Code mark is a little pixel creature: a slab body with a nub on each
side, two tall rectangular eyes and four stubby legs. This redraws it in the
poses caelestia's shimeji player asks for, so it can walk around the desktop.

caelestia looks these up by filename (see modules/shimeji/ShimejiSprite.qml):

    shime1        idle / stand / walk frame 1
    shime2,3      walk frames 2 and 3
    shime20,21    sleep, lay down
    shime26       look up
    shime31,32,33 dangle
    shime11,15,16,17,27,28,29   eat cycle

Usage:
    ./generate.py [outdir]
"""

import subprocess
import sys
from pathlib import Path

CORAL = "#D97757"
CANVAS = 24  # the mark's own coordinate space
PX = 128  # output size

# Body geometry, in the mark's 24x24 space.
BODY = (3, 5, 18, 12)  # x, y, w, h
NUB_Y, NUB_H = 10.95, 3.1
NUB_W = 3
EYE_W, EYE_H = 1.49, 2.85
EYE_Y = 8.1
EYE_L, EYE_R = 6, 16.51
LEG_XS = (3, 6, 15, 18)
LEG_W, LEG_H = 1.49, 3
LEG_Y = 17


def rect(x, y, w, h):
    return f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}"/>'


def creature(
    *,
    dy=0.0,
    squash=0.0,
    eyes="open",
    eye_dy=0.0,
    legs=(0.0, 0.0, 0.0, 0.0),
    leg_len=None,
    mouth=0.0,
    tilt=0.0,
):
    """One pose. `legs` lifts each leg individually; `squash` flattens the body."""
    bx, by, bw, bh = BODY
    by += dy + squash
    bh -= squash
    parts = [rect(bx, by, bw, bh)]

    # side nubs
    parts.append(rect(0, NUB_Y + dy + squash * 0.5, NUB_W, NUB_H))
    parts.append(rect(CANVAS - NUB_W, NUB_Y + dy + squash * 0.5, NUB_W, NUB_H))

    # legs
    ll = LEG_H if leg_len is None else leg_len
    for x, lift in zip(LEG_XS, legs):
        parts.append(rect(x, LEG_Y + dy + lift, LEG_W, max(0.6, ll - lift)))

    body = f'<g fill="{CORAL}">' + "".join(parts) + "</g>"

    # eyes are knocked out of the body so they read as holes, like the original
    ey = EYE_Y + dy + eye_dy + squash
    if eyes == "open":
        cut = rect(EYE_L, ey, EYE_W, EYE_H) + rect(EYE_R, ey, EYE_W, EYE_H)
    elif eyes == "closed":
        y = ey + EYE_H / 2 - 0.35
        cut = rect(EYE_L, y, EYE_W, 0.7) + rect(EYE_R, y, EYE_W, 0.7)
    elif eyes == "squint":
        y = ey + EYE_H * 0.35
        cut = rect(EYE_L, y, EYE_W, EYE_H * 0.5) + rect(EYE_R, y, EYE_W, EYE_H * 0.5)
    else:
        cut = ""

    if mouth > 0:
        cut += rect(CANVAS / 2 - mouth / 2, ey + EYE_H + 1.2, mouth, 1.1)

    transform = ""
    if tilt:
        transform = f' transform="rotate({tilt} {CANVAS / 2} {CANVAS / 2})"'

    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {CANVAS} {CANVAS}" '
        f'width="{PX}" height="{PX}" shape-rendering="crispEdges">\n'
        f"  <g{transform}>\n"
        f'    <mask id="m"><rect width="{CANVAS}" height="{CANVAS}" fill="#fff"/>'
        f'<g fill="#000">{cut}</g></mask>\n'
        f'    <g mask="url(#m)">{body}</g>\n'
        "  </g>\n</svg>\n"
    )


# filename -> pose
POSES = {
    # idle and walk
    "shime1": dict(),
    "shime2": dict(legs=(0.0, 1.2, 0.0, 1.2), dy=-0.4),
    "shime3": dict(legs=(1.2, 0.0, 1.2, 0.0), dy=-0.4),
    # look up
    "shime26": dict(eye_dy=-1.1, dy=-0.5),
    # sleep / lay down
    "shime20": dict(eyes="closed", dy=1.5, squash=2.0, leg_len=1.4),
    "shime21": dict(eyes="closed", dy=2.2, squash=3.0, leg_len=0.8),
    # dangle
    "shime31": dict(tilt=-8, legs=(0.0, 0.4, 0.4, 0.0), leg_len=4.0),
    "shime32": dict(tilt=-14, legs=(0.6, 0.0, 0.6, 0.0), leg_len=4.4),
    "shime33": dict(tilt=-2, legs=(0.0, 0.6, 0.0, 0.6), leg_len=4.4),
    # eat cycle — chewing, alternating squint and mouth
    "shime11": dict(mouth=0.0, eyes="squint"),
    "shime15": dict(mouth=2.6, eyes="open"),
    "shime16": dict(mouth=1.2, eyes="squint"),
    "shime17": dict(mouth=3.2, eyes="open"),
    "shime27": dict(mouth=1.6, eyes="squint", dy=-0.3),
    "shime28": dict(mouth=3.0, eyes="open", dy=-0.3),
    "shime29": dict(mouth=0.8, eyes="squint"),
}


def main() -> None:
    outdir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "claude"
    outdir.mkdir(parents=True, exist_ok=True)

    if not subprocess.run(["which", "magick"], capture_output=True).returncode == 0:
        sys.exit("imagemagick (magick) is required")

    for name, pose in POSES.items():
        svg = outdir / f"{name}.svg"
        png = outdir / f"{name}.png"
        svg.write_text(creature(**pose))
        subprocess.run(
            ["magick", "-background", "none", str(svg), "-resize", f"{PX}x{PX}", str(png)],
            check=True,
        )
        svg.unlink()

    print(f"wrote {len(POSES)} sprites to {outdir}")


if __name__ == "__main__":
    main()
