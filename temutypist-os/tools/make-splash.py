#!/usr/bin/env python3
"""Generate the 640x480 syslinux vesamenu background for Temu Typist OS.

Pure stdlib: draws a dark purple gradient, a soft glow grid, and blocky
pixel text (built-in 5x7 font for the handful of glyphs we need), then
writes a valid PNG using zlib.
"""

import struct
import sys
import zlib

W, H = 640, 480

# 5x7 pixel font for the characters used in the splash text.
FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
    ".": ["00000", "00000", "00000", "00000", "00000", "01100", "01100"],
    "+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
}


def lerp(a, b, t):
    return int(a + (b - a) * t)


def draw_text(px, text, scale, x0, y, color):
    """Blit pixel text into the RGB buffer; returns the end x coordinate."""
    x = x0
    for ch in text.upper():
        glyph = FONT.get(ch)
        if glyph is None:
            x += 6 * scale
            continue
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit != "1":
                    continue
                for sy in range(scale):
                    for sx in range(scale):
                        px_ = x + gx * scale + sx
                        py_ = y + gy * scale + sy
                        if 0 <= px_ < W and 0 <= py_ < H:
                            idx = (py_ * W + px_) * 3
                            px[idx], px[idx + 1], px[idx + 2] = color
        x += 6 * scale
    return x


def main(out_path: str) -> None:
    px = bytearray(W * H * 3)

    # vertical gradient: deep purple -> near black
    top = (46, 18, 92)
    bot = (13, 6, 26)
    for y in range(H):
        t = y / (H - 1)
        r, g, b = (lerp(top[i], bot[i], t) for i in range(3))
        row = bytes((r, g, b)) * W
        px[y * W * 3:(y + 1) * W * 3] = row

    # faint diagonal glow behind the title
    cx, cy = W // 2, 150
    for y in range(H):
        for x in range(W):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 < 30000:
                glow = (1.0 - d2 / 30000.0) * 0.35
                idx = (y * W + x) * 3
                px[idx] = min(255, int(px[idx] + glow * 120))
                px[idx + 1] = min(255, int(px[idx + 1] + glow * 40))
                px[idx + 2] = min(255, int(px[idx + 2] + glow * 160))

    # pixel text: title + subtitle
    title = "TEMU TYPIST OS"
    scale = 6
    text_w = len(title) * 6 * scale - scale
    draw_text(px, title, scale, (W - text_w) // 2, 110, (255, 214, 102))
    # simple 1px "shadow" line under the title
    y_shadow = 110 + 7 * scale + 14
    for x in range((W - text_w) // 2, (W + text_w) // 2):
        idx = (y_shadow * W + x) * 3
        px[idx], px[idx + 1], px[idx + 2] = (255, 214, 102)

    sub = "ARCH LINUX LIVE"
    sscale = 3
    sub_w = len(sub) * 6 * sscale - sscale
    draw_text(px, sub, sscale, (W - sub_w) // 2, y_shadow + 22, (190, 170, 235))

    hint = "MUSIC + TEMUTYPIST.COM AT STARTUP"
    hscale = 2
    hint_w = len(hint) * 6 * hscale - hscale
    draw_text(px, hint, hscale, (W - hint_w) // 2, H - 70, (140, 120, 190))

    # encode PNG (RGB8, no interlace)
    raw = bytearray()
    stride = W * 3
    for y in range(H):
        raw.append(0)  # filter type 0 (None)
        raw += px[y * stride:(y + 1) * stride]

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (struct.pack(">I", len(data)) + tag + data +
                struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")

    with open(out_path, "wb") as f:
        f.write(png)
    print(f"wrote {out_path} ({len(png)} bytes, {W}x{H})")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "splash.png")
