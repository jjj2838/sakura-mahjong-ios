#!/usr/bin/env python3
"""Composite home and 3D gameplay previews at iPhone resolution.

Gameplay boards are rendered in Blender with the same geometry, camera, and
lighting numbers as the SceneKit scene, then the garden backdrop and HUD are
composited on top.
"""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Mahjong" / "Assets.xcassets"
OUT = ROOT / "previews"
FONT = ROOT / "scripts" / "fonts" / "Cinzel-Bold.ttf"
FONT_REG = ROOT / "scripts" / "fonts" / "Cinzel-Regular.ttf"
CACHE = Path("/tmp/sakura-3d-cache")

SCALE = 3
W, H = 430 * SCALE, 932 * SCALE
SAFE_TOP = 59 * SCALE
SAFE_BOTTOM = 34 * SCALE

INK = (56, 32, 18)
JADE = (72, 120, 88)
WALNUT = (72, 42, 22)
IVORY = (255, 248, 236)


def pt(value: float) -> int:
    return int(round(value * SCALE))


def asset(name: str) -> Image.Image:
    folder = ASSETS / f"{name}.imageset"
    path = folder / f"{name}.png"
    return Image.open(path).convert("RGBA")


def fit(image: Image.Image, width: int | None = None, height: int | None = None) -> Image.Image:
    if width is None and height is None:
        return image
    if width is None:
        width = int(image.width * (height / image.height))
    elif height is None:
        height = int(image.height * (width / image.width))
    return image.resize((max(1, width), max(1, height)), Image.Resampling.LANCZOS)


def paste(base: Image.Image, image: Image.Image, xy: tuple[int, int], center: bool = False) -> None:
    x, y = xy
    if center:
        x -= image.width // 2
        y -= image.height // 2
    base.alpha_composite(image, (int(x), int(y)))


def cover(path: Path) -> Image.Image:
    image = Image.open(path).convert("RGBA")
    scale = max(W / image.width, H / image.height)
    resized = image.resize((int(image.width * scale), int(image.height * scale)), Image.Resampling.LANCZOS)
    left = (resized.width - W) // 2
    top = (resized.height - H) // 2
    return resized.crop((left, top, left + W, top + H))


def pill(width: int, height: int) -> Image.Image:
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    radius = height // 2
    draw.rounded_rectangle((0, 0, width - 1, height - 1), radius=radius, fill=(255, 250, 242, 168))
    draw.rounded_rectangle((1, 1, width - 2, height - 2), radius=radius - 1, outline=(255, 255, 255, 190), width=max(2, height // 18))
    return image


def text(
    draw: ImageDraw.ImageDraw,
    xy: tuple[int, int],
    value: str,
    size: int,
    fill: tuple[int, int, int],
    anchor: str = "mm",
    regular: bool = False,
) -> None:
    font = ImageFont.truetype(str(FONT_REG if regular else FONT), size=size)
    draw.text(xy, value, font=font, fill=fill, anchor=anchor)


def dump_board(level: int) -> dict:
    binary = Path("/tmp/sakura-mahjong-dump")
    sources = list((ROOT / "Mahjong" / "Engine").glob("*.swift"))
    subprocess.check_call(
        ["swiftc", "-O", "-o", str(binary), *[str(path) for path in sources], str(ROOT / "Tools" / "LinuxVerify" / "dump_board.swift")]
    )
    raw = subprocess.check_output([str(binary), str(level)])
    return json.loads(raw)


def matching_highlight(board: dict) -> list[int]:
    free = [tile for tile in board["tiles"] if tile.get("free")]
    best: tuple[int, list[int]] | None = None
    for i, first in enumerate(free):
        for second in free[i + 1 :]:
            same = first["face"] == second["face"] or (
                first["face"].startswith("flower-") and second["face"].startswith("flower-")
            ) or (
                first["face"].startswith("season-") and second["face"].startswith("season-")
            )
            if not same:
                continue
            # Prefer a visible front pair, like the concept's glowing tiles.
            # Prefer a neighboring front pair near the middle, like the concept.
            mid_x = sum(tile["x"] for tile in free) / max(1, len(free))
            adjacent = abs(first["x"] - second["x"]) <= 2 and abs(first["y"] - second["y"]) <= 2
            front = min(first["y"], second["y"])
            score = (
                front * 20
                + (first["y"] + second["y"]) * 2
                - abs((first["x"] + second["x"]) / 2 - mid_x) * 2
                - abs(first["x"] - second["x"]) * 0.4
            )
            if best is None or score > best[0]:
                best = (score, [first["id"], second["id"]])
    return best[1] if best else []


def render_board_3d(board: dict, highlight: list[int], engine: str, samples: int) -> Image.Image:
    CACHE.mkdir(parents=True, exist_ok=True)
    board_path = CACHE / f"board_{board['level']}.json"
    board_path.write_text(json.dumps(board))
    subprocess.check_call(["python3", str(ROOT / "scripts" / "prepare_3d_textures.py"), str(board_path)])
    out = CACHE / f"board_{board['level']}.png"
    cmd = [
        "blender", "-b", "-P", str(ROOT / "scripts" / "render_board_3d.py"), "--",
        "--board", str(board_path),
        "--out", str(out),
        "--width", str(W),
        "--height", str(H),
        "--samples", str(samples),
        "--engine", engine,
    ]
    if highlight:
        cmd.extend(["--highlight", ",".join(str(i) for i in highlight)])
    subprocess.check_call(cmd)
    return Image.open(out).convert("RGBA")


def draw_sun(canvas: Image.Image, cx: int, cy: int, radius: int) -> None:
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    for angle in range(0, 360, 45):
        rad = angle * 3.1415926535 / 180
        x0 = cx + int((radius + 6) * __import__("math").cos(rad))
        y0 = cy + int((radius + 6) * __import__("math").sin(rad))
        x1 = cx + int((radius + 16) * __import__("math").cos(rad))
        y1 = cy + int((radius + 16) * __import__("math").sin(rad))
        draw.line((x0, y0, x1, y1), fill=(232, 168, 72, 255), width=5)
    draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=(242, 196, 86, 255))
    canvas.alpha_composite(overlay)


def frosted_bar(width: int, height: int) -> Image.Image:
    bar = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(bar)
    radius = height // 2
    draw.rounded_rectangle((0, 0, width - 1, height - 1), radius=radius, fill=(255, 248, 236, 176))
    draw.rounded_rectangle((2, 2, width - 3, height - 3), radius=radius - 2, outline=(255, 255, 255, 160), width=3)
    return bar.filter(ImageFilter.GaussianBlur(radius=0.4))


def cost_badge(cost: int) -> Image.Image:
    badge = Image.new("RGBA", (pt(34), pt(18)), (0, 0, 0, 0))
    draw = ImageDraw.Draw(badge)
    draw.rounded_rectangle((0, 0, badge.width - 1, badge.height - 1), radius=badge.height // 2, fill=(230, 184, 87, 255), outline=(72, 42, 22, 180), width=2)
    coin = fit(asset("coin_icon"), height=pt(12))
    badge.alpha_composite(coin, (pt(4), (badge.height - coin.height) // 2))
    text(draw, (pt(22), badge.height // 2), str(cost), pt(11), INK)
    return badge


def plus_badge() -> Image.Image:
    badge = Image.new("RGBA", (pt(22), pt(22)), (0, 0, 0, 0))
    draw = ImageDraw.Draw(badge)
    draw.ellipse((0, 0, badge.width - 1, badge.height - 1), fill=(72, 158, 108, 255))
    text(draw, (badge.width // 2, badge.height // 2), "+", pt(14), (255, 255, 255))
    return badge


def render_home() -> Image.Image:
    canvas = cover(ASSETS / "bg_home.imageset" / "bg_home.png")
    draw = ImageDraw.Draw(canvas)

    hud_h = pt(50)
    top = SAFE_TOP + pt(12)
    side = pt(22)

    coin_w = pt(92)
    paste(canvas, pill(coin_w, hud_h), (side, top))
    paste(canvas, fit(asset("coin_icon"), height=pt(26)), (side + pt(14), top + (hud_h - pt(26)) // 2))
    text(draw, (side + pt(48), top + hud_h // 2), "60", pt(17), INK, anchor="lm")
    paste(canvas, fit(asset("btn_settings"), height=hud_h), (W - side - hud_h, top))

    logo = fit(asset("logo_title"), width=W - side * 2)
    logo_y = top + hud_h + pt(18)
    paste(canvas, logo, ((W - logo.width) // 2, logo_y))

    panel = fit(asset("panel_bg"), width=W - side * 2)
    panel_y = logo_y + logo.height + pt(22)
    paste(canvas, panel, ((W - panel.width) // 2, panel_y))
    icon_cx = side + pt(18) + pt(27)
    icon_cy = panel_y + panel.height // 2
    draw.ellipse((icon_cx - pt(27), icon_cy - pt(27), icon_cx + pt(27), icon_cy + pt(27)), fill=(72, 42, 22, 36))
    draw_sun(canvas, icon_cx, icon_cy, pt(14))
    text(draw, (side + pt(78), icon_cy - pt(12)), "Daily Challenge", pt(18), INK, anchor="lm")
    text(draw, (side + pt(78), icon_cy + pt(14)), "Normal", pt(12), JADE, anchor="lm")
    text(draw, (W - side - pt(18), icon_cy - pt(12)), "Resets in", pt(11), (96, 64, 40), anchor="rm")
    text(draw, (W - side - pt(18), icon_cy + pt(14)), "11:36:42", pt(18), WALNUT, anchor="rm")

    play = fit(asset("btn_play"), height=pt(92))
    select_h = pt(54)
    select_y = H - SAFE_BOTTOM - pt(18) - select_h
    play_y = select_y - pt(14) - play.height
    paste(canvas, play, ((W - play.width) // 2, play_y))
    text(draw, (W // 2, play_y + play.height // 2 - pt(10)), "Level 1", pt(22), IVORY)
    text(draw, (W // 2, play_y + play.height // 2 + pt(14)), "Normal", pt(13), IVORY)

    button = Image.new("RGBA", (W - side * 2, select_h), (0, 0, 0, 0))
    button_draw = ImageDraw.Draw(button)
    button_draw.rounded_rectangle((0, 0, button.width - 1, select_h - 1), radius=select_h // 2, fill=(72, 42, 22, 255), outline=(230, 184, 87, 255), width=pt(2))
    paste(canvas, button, (side, select_y))
    text(draw, (W // 2 - pt(10), select_y + select_h // 2), "Level Select", pt(18), IVORY)
    text(draw, (W // 2 + pt(92), select_y + select_h // 2), "›", pt(22), IVORY)
    return canvas


def composite_hud(canvas: Image.Image, board: dict) -> Image.Image:
    draw = ImageDraw.Draw(canvas)
    hud_h = pt(46)
    side = pt(14)
    header_top = SAFE_TOP + pt(6)

    title = "DAILY" if board.get("daily") else f"LEVEL {board['level']}"
    title_w = pt(128)
    paste(canvas, pill(title_w, hud_h), (side, header_top))
    text(draw, (side + title_w // 2, header_top + hud_h // 2), title, pt(15), INK)

    settings = hud_h
    gear = Image.new("RGBA", (settings, settings), (0, 0, 0, 0))
    gear_draw = ImageDraw.Draw(gear)
    gear_draw.ellipse((0, 0, settings - 1, settings - 1), fill=(255, 250, 242, 176), outline=(255, 255, 255, 200), width=max(2, settings // 18))
    cx = cy = settings // 2
    outer = pt(11)
    inner = pt(7)
    hole = pt(3.4)
    teeth = []
    import math
    for i in range(16):
        angle = i * math.pi / 8
        radius = outer if i % 2 == 0 else inner
        teeth.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
    gear_draw.polygon(teeth, fill=INK)
    gear_draw.ellipse((cx - hole, cy - hole, cx + hole, cy + hole), fill=(255, 250, 242, 230))
    paste(canvas, gear, (W - side - settings, header_top))

    coin_w = pt(148)
    coins_x = W - side - settings - pt(8) - coin_w
    paste(canvas, pill(coin_w, hud_h), (coins_x, header_top))
    paste(canvas, fit(asset("coin_icon"), height=pt(24)), (coins_x + pt(12), header_top + (hud_h - pt(24)) // 2))
    coins = "2,450" if board.get("level") == 12 else "60"
    text(draw, (coins_x + pt(42), header_top + hud_h // 2), coins, pt(16), INK, anchor="lm")
    paste(canvas, plus_badge(), (coins_x + coin_w - pt(30), header_top + (hud_h - pt(22)) // 2))

    icon = pt(96)
    bar_pad_y = pt(12)
    bar_h = bar_pad_y * 2 + icon
    bar_w = W - side * 2
    bar_x = side
    bar_y = H - SAFE_BOTTOM - pt(10) - bar_h
    paste(canvas, frosted_bar(bar_w, bar_h), (bar_x, bar_y))
    labels = (("btn_hint", "Hint"), ("btn_shuffle", "Shuffle"), ("btn_undo", "Undo"))
    slot = bar_w / 3
    for index, (name, label) in enumerate(labels):
        cx = int(bar_x + slot * index + slot / 2)
        icon_img = fit(asset(name), height=icon)
        paste(canvas, icon_img, (cx, bar_y + bar_pad_y + icon // 2), center=True)
        label_y = bar_y + bar_pad_y + icon - pt(16)
        text(draw, (cx + 1, label_y + 1), label, pt(14), (42, 24, 12))
        text(draw, (cx, label_y), label, pt(14), IVORY)
    return canvas


def fade_sand_horizon(rendered: Image.Image) -> Image.Image:
    """Let the garden sky and trees show above the 3D sand plane."""
    image = rendered.copy()
    alpha = image.split()[-1]
    bbox = alpha.getbbox()
    if bbox is None:
        return image
    # Find the first mostly-opaque row, then fade a band above the pedestal.
    pixels = image.load()
    top = bbox[1]
    fade = max(80, int(image.height * 0.08))
    start = max(0, top)
    end = min(image.height, start + fade)
    for y in range(start, end):
        factor = (y - start) / fade
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            pixels[x, y] = (r, g, b, int(a * factor))
    return image


def bloom_gold(rendered: Image.Image) -> Image.Image:
    """Soft gold bloom around highlighted tiles, matching the concept halo."""
    import numpy as np

    arr = np.asarray(rendered).astype(np.int16)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    gold = (a > 20) & (r > 190) & (g > 140) & (b < 170) & (r > b + 40)
    if not gold.any():
        return rendered
    mask = np.clip((r - b) * 1.4, 0, 255).astype(np.uint8)
    mask[~gold] = 0
    glow = Image.new("RGBA", rendered.size, (255, 206, 84, 0))
    glow.putalpha(Image.fromarray(mask, mode="L").filter(ImageFilter.GaussianBlur(radius=max(8, rendered.width // 70))))
    out = rendered.copy()
    out.alpha_composite(glow)
    return out


def render_gameplay(board: dict, engine: str = "CYCLES", samples: int = 48) -> Image.Image:
    highlight = matching_highlight(board) if board.get("level") in (1, 12) else []
    rendered = bloom_gold(render_board_3d(board, highlight, engine=engine, samples=samples))
    canvas = cover(ASSETS / "bg_zen_garden.imageset" / "bg_zen_garden.png")
    canvas.alpha_composite(rendered)
    return composite_hud(canvas, board)


def save_preview(image: Image.Image, name: str) -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / name
    image.save(path)
    artifacts = Path("/opt/cursor/artifacts")
    artifacts.mkdir(parents=True, exist_ok=True)
    image.save(artifacts / name)
    return path


def main() -> None:
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument("--engine", default="CYCLES")
    parser.add_argument("--samples", type=int, default=48)
    parser.add_argument("--levels", default="1,12,250")
    parser.add_argument("--skip-home", action="store_true")
    parser.add_argument("--scale", type=float, default=1.0)
    args = parser.parse_args()
    global W, H, SAFE_TOP, SAFE_BOTTOM, SCALE
    if args.scale != 1.0:
        SCALE = max(1, int(round(3 * args.scale)))
        W, H = 430 * SCALE, 932 * SCALE
        SAFE_TOP = 59 * SCALE
        SAFE_BOTTOM = 34 * SCALE

    if not args.skip_home:
        home_path = save_preview(render_home(), "home_preview.png")
        print(f"wrote {home_path}")

    names = {1: "early_level_preview.png", 12: "level_12_preview.png", 250: "level_250_preview.png"}
    for level in [int(part) for part in args.levels.split(",") if part]:
        board = dump_board(level)
        image = render_gameplay(board, engine=args.engine, samples=args.samples)
        path = save_preview(image, names.get(level, f"level_{level}_preview.png"))
        if level == 1:
            save_preview(image, "gameplay_preview.png")
        print(f"wrote {path} layout={board['layout']} tiles={len(board['tiles'])}")


if __name__ == "__main__":
    main()
