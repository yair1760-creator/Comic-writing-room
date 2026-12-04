#!/usr/bin/env python3
"""Draw a plain crescent placeholder. Do not add letters or story text."""

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "ComicWritingRoom" / "Assets.xcassets"


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def write_png(path: Path, width: int, height: int, pixels) -> None:
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        raw.extend(pixels(y))
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def crescent(x: float, y: float, w: float, h: float) -> bool:
    mx, my, mr = w * 0.46, h * 0.50, w * 0.20
    kx, ky, kr = w * 0.57, h * 0.45, w * 0.168
    return (x - mx) ** 2 + (y - my) ** 2 <= mr * mr and (x - kx) ** 2 + (y - ky) ** 2 > kr * kr


def icon_row(width: int, height: int, y: int) -> bytes:
    row = bytearray()
    for x in range(width):
        r, g, b = 10, 7, 7
        dx, dy = x - width / 2, y - height / 2
        dist = (dx * dx + dy * dy) ** 0.5
        ring = width * 0.36
        thickness = max(2.0, width * 0.012)
        if abs(dist - ring) <= thickness:
            r, g, b = 224, 98, 44
        if crescent(x, y, width, height):
            r, g, b = 230, 213, 190
        row.extend((r, g, b, 255))
    return bytes(row)


def mark_row(width: int, height: int, y: int) -> bytes:
    row = bytearray()
    for x in range(width):
        if crescent(x, y, width, height):
            row.extend((230, 213, 190, 255))
        else:
            row.extend((0, 0, 0, 0))
    return bytes(row)


def main() -> None:
    icon = ASSETS / "AppIcon.appiconset" / "AppIcon.png"
    write_png(icon, 1024, 1024, lambda y: icon_row(1024, 1024, y))
    for size, name in ((256, "LaunchMark.png"), (512, "LaunchMark@2x.png"), (768, "LaunchMark@3x.png")):
        path = ASSETS / "LaunchMark.imageset" / name
        write_png(path, size, size, lambda y, size=size: mark_row(size, size, y))
    print("wrote placeholder icons")


if __name__ == "__main__":
    main()
