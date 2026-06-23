#!/usr/bin/env python3
"""Generate Cosmo VPN branding: app icon + tray states."""
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
SIZE = 256


def png_chunk(tag: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(tag + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)


def pixel_color(x: int, y: int, connected: bool) -> tuple[int, int, int]:
    t = y / (SIZE - 1)
    r = int(6 + 14 * t)
    g = int(8 + 20 * t)
    b = int(24 + 48 * t)

    cx, cy = SIZE * 0.5, SIZE * 0.52
    dx, dy = x - cx, y - cy
    dist = (dx * dx + dy * dy) ** 0.5

    accent = (61, 220, 151) if connected else (124, 92, 255)
    accent2 = (0, 212, 255) if connected else (91, 140, 255)

    if 80 <= dist <= 96:
        mix = max(0.0, 1 - abs(dist - 88) / 8)
        r = int(r * (1 - mix) + accent[0] * mix)
        g = int(g * (1 - mix) + accent[1] * mix)
        b = int(b * (1 - mix) + accent[2] * mix)

    if dist < 60:
        core = dist / 60
        r = int(accent2[0] * (1 - core) + accent[0] * core * 0.5)
        g = int(accent2[1] * (1 - core) + accent[1] * core * 0.5)
        b = int(accent2[2] * (1 - core) + accent[2] * core * 0.5)

    if (x - cx + 16) ** 2 + (y - cy + 20) ** 2 < 160:
        r, g, b = min(255, r + 45), min(255, g + 45), min(255, b + 35)

    if ((x * 41 + y * 97) % 127) < 2 and y < SIZE * 0.38:
        r, g, b = 215, 225, 255

    return r, g, b


def make_png(connected: bool = False) -> bytes:
    rows = []
    for y in range(SIZE):
        row = bytearray([0])
        for x in range(SIZE):
            row.extend(pixel_color(x, y, connected))
        rows.append(bytes(row))

    raw = b"".join(rows)
    compressed = zlib.compress(raw, 9)
    ihdr = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + png_chunk(b"IHDR", ihdr)
        + png_chunk(b"IDAT", compressed)
        + png_chunk(b"IEND", b"")
    )


def write_ico(png_bytes: bytes, ico_path: Path) -> None:
    header = struct.pack("<HHH", 0, 1, 1)
    entry = struct.pack("<BBBBHHII", 0, 0, 0, 0, 1, 32, len(png_bytes), 6 + 16)
    ico_path.write_bytes(header + entry + png_bytes)


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)

    main_png = make_png(False)
    connected_png = make_png(True)

    (ASSETS / "icon.png").write_bytes(main_png)
    write_ico(main_png, ASSETS / "icon.ico")
    write_ico(main_png, ASSETS / "tray-disconnected.ico")
    write_ico(connected_png, ASSETS / "tray-connected.ico")

    print(f"Wrote branding assets in {ASSETS}")


if __name__ == "__main__":
    main()
