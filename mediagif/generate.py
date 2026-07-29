#!/usr/bin/env python3
"""Generate the typing-mascot GIF that replaces caelestia's bongocat.

The dashboard's media widget plays `paths.mediaGif` while music is playing and
scales its speed by the tracked BPM, so this is a drop-in: same idea as the
bongocat, but the Claude Code creature hunched over a laptop.

The staging follows Claude Code's own mascot: side on rather than face on, a
darker band down the back where the light does not reach, one visible eye, and
the laptop drawn as a plain slab with the lid stepping away at 45°. One paw
does the work — it drops onto the keys and lifts again while the body bobs
along. Four frames on even delays, because caelestia stretches them to the beat
and uneven ones would fight it.

The art is axis-aligned rectangles on an 8px grid, so it is drawn straight into
an indexed bitmap and written out as a GIF here — no SVG, no ImageMagick, just
python3.

Usage:
    ./generate.py [outdir]
"""

import sys
from pathlib import Path

# ── palette ─────────────────────────────────────────────────────────────────
# Index 0 is transparent; the widget can recolour the rest to the theme.
TRANSPARENT, CORAL, DARK, GREY = range(4)
COLOURS = [(0, 0, 0), (0xD9, 0x77, 0x57), (0x8A, 0x4A, 0x32), (0x8F, 0x8B, 0x82)]

U = 8  # pixels per unit
CANVAS = (30, 17)  # units
DELAY = 8  # centiseconds per frame

# ── staging, in units, measured off the mascot in Claude Code ───────────────
BODY = (1, 1.2, 16.5, 11.3)
SHADE = (1, 1.2, 4, 11.3)  # the band down its back
EYE = (7.5, 4.4, 1.8, 1.9)
BROW = (15.7, 4.4, 1.8, 1.9)  # a step bitten out of the front edge, over the arm

LEG_XS = (1.4, 5.4, 9.8, 13.8)
LEG_W, LEG_H, LEG_Y = 2, 3.2, 12.5

ARM = (16, 6.8, 4.3, 4.4)  # snout and foreleg, reaching for the keys
ARM_SHADE = (17.5, 10.2, 2.8, 1)  # the underside of it, out of the light
PAW_X, PAW_W, PAW_H = 19.4, 1.9, 2.2
PAW_DOWN, PAW_UP = 12.2, 10.2  # resting on the keys / lifted clear

DECK = (17.7, 14.4, 6.1, 1.3)
# The lid is one step thick, each block overlapping the last, so it reads as a
# thin diagonal rather than a flight of stairs.
LID = [(22.6, 13.2), (23.7, 12.1), (24.8, 11), (25.9, 9.9), (27, 8.8)]
LID_W, LID_H = 1.8, 1.1

# (paw down, how far the body rides up, which pair of feet is lifted)
FRAMES = [
    (True, 0.0, 0),
    (False, -0.5, 1),
    (True, 0.0, 1),
    (False, -0.5, 0),
]


class Bitmap:
    """An indexed canvas with one operation: fill a rectangle."""

    def __init__(self, width: int, height: int, fill: int = TRANSPARENT):
        self.width = width
        self.height = height
        self.px = bytearray([fill]) * (width * height)

    def rect(self, x: float, y: float, w: float, h: float, colour: int) -> None:
        x0, x1 = max(0, round(x * U)), min(self.width, round((x + w) * U))
        y0, y1 = max(0, round(y * U)), min(self.height, round((y + h) * U))
        if x1 <= x0:
            return
        run = bytes([colour]) * (x1 - x0)
        for row in range(y0, y1):
            self.px[row * self.width + x0:row * self.width + x1] = run


def frame(paw_down: bool, dy: float, feet: int) -> Bitmap:
    bmp = Bitmap(CANVAS[0] * U, CANVAS[1] * U)

    # ── legs, behind everything ─────────────────────────────────────────────
    for i, x in enumerate(LEG_XS):
        lift = 0.5 if i % 2 == feet else 0.0
        bmp.rect(x, LEG_Y + dy + lift, LEG_W, LEG_H - lift, CORAL)

    # ── body, with the shaded back and the one eye that shows ───────────────
    bx, by, bw, bh = BODY
    bmp.rect(bx, by + dy, bw, bh, CORAL)
    sx, sy, sw, sh = SHADE
    bmp.rect(sx, sy + dy, sw, sh, DARK)
    ex, ey, ew, eh = EYE
    bmp.rect(ex, ey + dy, ew, eh, TRANSPARENT)
    nx, ny, nw, nh = BROW
    bmp.rect(nx, ny + dy, nw, nh, TRANSPARENT)

    # ── the laptop it is hunched over ───────────────────────────────────────
    dx, dyy, dw, dh = DECK
    bmp.rect(dx, dyy, dw, dh, GREY)
    for lx, ly in LID:
        bmp.rect(lx, ly, LID_W, LID_H, GREY)

    # ── the working arm, last so the paw reads as on top of the keys ────────
    ax, ay, aw, ah = ARM
    bmp.rect(ax, ay + dy, aw, ah, CORAL)
    sx, sy, sw, sh = ARM_SHADE
    bmp.rect(sx, sy + dy, sw, sh, DARK)
    bmp.rect(PAW_X, (PAW_DOWN if paw_down else PAW_UP) + dy, PAW_W, PAW_H, DARK)

    return bmp


# ── GIF writing ─────────────────────────────────────────────────────────────
class BitWriter:
    """LZW codes are packed least-significant bit first, into 255-byte blocks."""

    def __init__(self):
        self.out = bytearray()
        self.bits = 0
        self.nbits = 0

    def write(self, code: int, width: int) -> None:
        self.bits |= code << self.nbits
        self.nbits += width
        while self.nbits >= 8:
            self.out.append(self.bits & 0xFF)
            self.bits >>= 8
            self.nbits -= 8

    def blocks(self) -> bytes:
        if self.nbits:
            self.out.append(self.bits & 0xFF)
            self.bits, self.nbits = 0, 0
        out = bytearray()
        for i in range(0, len(self.out), 255):
            chunk = self.out[i:i + 255]
            out.append(len(chunk))
            out += chunk
        out.append(0)
        return bytes(out)


def lzw(pixels: bytes, min_code_size: int) -> bytes:
    clear, end = 1 << min_code_size, (1 << min_code_size) + 1
    writer = BitWriter()

    def reset():
        return {bytes([i]): i for i in range(1 << min_code_size)}, end + 1, min_code_size + 1

    table, nxt, width = reset()
    writer.write(clear, width)

    prefix = b""
    for px in pixels:
        candidate = prefix + bytes([px])
        if candidate in table:
            prefix = candidate
            continue

        writer.write(table[prefix], width)
        if nxt == 4096:
            writer.write(clear, width)
            table, nxt, width = reset()
        else:
            table[candidate] = nxt
            nxt += 1
            # The decoder adds each entry one code later than we do, so it also
            # needs the wider codes one step later: widen once nxt has passed
            # what the current width can hold.
            if nxt == (1 << width) + 1 and width < 12:
                width += 1
        prefix = bytes([px])

    if prefix:
        writer.write(table[prefix], width)
    writer.write(end, width)
    return writer.blocks()


def gif(frames: list[Bitmap]) -> bytes:
    width, height = frames[0].width, frames[0].height
    out = bytearray(b"GIF89a")
    # logical screen: 4-entry global colour table, background is index 0
    out += width.to_bytes(2, "little") + height.to_bytes(2, "little")
    out += bytes([0b1000_0001, 0, 0])
    for r, g, b in COLOURS:
        out += bytes([r, g, b])
    # loop forever
    out += b"\x21\xff\x0bNETSCAPE2.0\x03\x01\x00\x00\x00"

    for bmp in frames:
        # dispose to background, so the transparent holes do not smear
        out += bytes([0x21, 0xF9, 4, 0b0000_1001]) + DELAY.to_bytes(2, "little")
        out += bytes([TRANSPARENT, 0])
        out += b"\x2c" + (0).to_bytes(2, "little") + (0).to_bytes(2, "little")
        out += width.to_bytes(2, "little") + height.to_bytes(2, "little") + bytes([0])
        out += bytes([2]) + lzw(bytes(bmp.px), 2)

    out += b"\x3b"
    return bytes(out)


def main() -> None:
    outdir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
    outdir.mkdir(parents=True, exist_ok=True)
    out = outdir / "claude-typing.gif"

    out.write_bytes(gif([frame(*spec) for spec in FRAMES]))
    print(f"wrote {out} ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
