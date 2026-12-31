#!/usr/bin/env python3
"""Bake face, sand, stone, and glow textures for the Blender board renderer."""

from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Mahjong" / "Assets.xcassets"
PARAMS = json.loads((ROOT / "scripts" / "scene3d.json").read_text())
CACHE = Path("/tmp/sakura-3d-cache")


def make_top_textures(board: dict) -> None:
    cache = CACHE / "tops"
    cache.mkdir(parents=True, exist_ok=True)
    crop = tuple(PARAMS["faceCrop"])
    ivory = tuple(int(c * 255) for c in PARAMS["ivoryColor"])
    stamp = CACHE / "tops_stamp.txt"
    key = json.dumps({"ivory": PARAMS["ivoryColor"], "crop": PARAMS["faceCrop"]})
    if stamp.exists() and stamp.read_text() != key:
        for old in cache.glob("*.png"):
            old.unlink()
    stamp.write_text(key)
    for tile in board["tiles"]:
        asset = tile["asset"]
        out = cache / f"{asset}.png"
        if out.exists():
            continue
        src = ASSETS / f"{asset}.imageset" / f"{asset}.png"
        face = Image.open(src).convert("RGBA")
        body = face.crop(crop)
        top = Image.new("RGBA", body.size, (*ivory, 255))
        top.alpha_composite(body)
        top.save(out)


def make_sand_texture() -> None:
    path = CACHE / "sand.png"
    CACHE.mkdir(parents=True, exist_ok=True)
    size = 1024
    image = Image.new("RGB", (size, size), (214, 190, 158))
    pixels = image.load()
    cx, cy = size / 2, size / 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - cx, (y - cy) * 1.06
            radius = math.hypot(dx, dy)
            wave = 0.5 + 0.5 * math.sin(radius * 0.28)
            shade = 0.74 + 0.10 * wave
            noise = ((x * 13 + y * 7) % 17) / 200
            pixels[x, y] = (
                int(255 * min(1, shade + noise)),
                int(255 * min(1, shade * 0.90 + noise)),
                int(255 * min(1, shade * 0.72 + noise * 0.6)),
            )
    image.save(path)


def make_stone_texture() -> None:
    path = CACHE / "stone.png"
    CACHE.mkdir(parents=True, exist_ok=True)
    size = 512
    stone = tuple(int(c * 255) for c in PARAMS["stoneColor"])
    image = Image.new("RGB", (size, size), stone)
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            n = ((x * 17 + y * 31) % 23) / 220
            m = ((x * 5 + y * 11) % 13) / 240
            edge = min(x, y, size - 1 - x, size - 1 - y)
            carve = 0.035 if edge < 18 or edge % 42 < 2 else 0
            pixels[x, y] = (
                int(255 * min(1, PARAMS["stoneColor"][0] + n - carve)),
                int(255 * min(1, PARAMS["stoneColor"][1] + n * 0.95 - carve)),
                int(255 * min(1, PARAMS["stoneColor"][2] + m - carve)),
            )
    image.save(path)


def make_glow_texture() -> None:
    path = CACHE / "glow.png"
    CACHE.mkdir(parents=True, exist_ok=True)
    size = (360, 460)
    halo = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(halo)
    draw.rounded_rectangle((34, 40, size[0] - 35, size[1] - 41), radius=46, outline=(255, 196, 58, 200), width=20)
    halo = halo.filter(ImageFilter.GaussianBlur(radius=12))
    rim = Image.new("RGBA", size, (0, 0, 0, 0))
    rim_draw = ImageDraw.Draw(rim)
    rim_draw.rounded_rectangle((58, 68, size[0] - 59, size[1] - 69), radius=34, outline=(255, 228, 140, 230), width=7)
    rim = rim.filter(ImageFilter.GaussianBlur(radius=1.8))
    halo.alpha_composite(rim)
    spark = ImageDraw.Draw(halo)
    for x, y, r in (
        (52, 78, 6), (300, 96, 5), (64, 360, 6), (292, 348, 7),
        (180, 40, 5), (42, 220, 4), (318, 230, 5), (120, 420, 4), (250, 48, 4),
    ):
        spark.ellipse((x - r, y - r, x + r, y + r), fill=(255, 244, 190, 240))
        spark.ellipse((x - 1, y - r - 4, x + 1, y + r + 4), fill=(255, 250, 220, 180))
        spark.ellipse((x - r - 4, y - 1, x + r + 4, y + 1), fill=(255, 250, 220, 180))
    halo.save(path)


def prepare(board: dict) -> None:
    stamp = CACHE / "params_stamp.txt"
    key = json.dumps(PARAMS, sort_keys=True)
    if not stamp.exists() or stamp.read_text() != key:
        for name in ("sand.png", "stone.png", "glow.png"):
            path = CACHE / name
            if path.exists():
                path.unlink()
        stamp.write_text(key)
    make_sand_texture()
    make_stone_texture()
    make_glow_texture()
    make_top_textures(board)


if __name__ == "__main__":
    import sys

    board = json.loads(Path(sys.argv[1]).read_text())
    prepare(board)
    print(f"prepared textures in {CACHE}")
