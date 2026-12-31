#!/usr/bin/env python3
"""Composite home and gameplay preview renders from catalog art.

Phone frame is 430×932 pt at 3x (1290×2796). HUD, action bar, and board
framing follow the SwiftUI / SpriteKit layout, including BoardMetrics.
"""

from __future__ import annotations

import json
import math
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Mahjong" / "Assets.xcassets"
OUT = ROOT / "previews"
FONT = ROOT / "scripts" / "fonts" / "Cinzel-Bold.ttf"
FONT_REG = ROOT / "scripts" / "fonts" / "Cinzel-Regular.ttf"

# 430×932 pt @3x, matching a tall portrait iPhone.
SCALE = 3
W, H = 430 * SCALE, 932 * SCALE
SAFE_TOP = 59 * SCALE
SAFE_BOTTOM = 34 * SCALE

# Keep these in lockstep with Mahjong/Game/BoardMetrics.swift.
BODY_ASPECT = 843 / 600
ROW_GAP = 0.012
LAYER_SHIFT_X = 0.20
LAYER_SHIFT_Y = 0.17
SIDE_PADDING = 4 * SCALE
VERTICAL_PADDING = 6 * SCALE
SHADOW_PAD = 0.08
BODY_WIDTH_FRACTION = 600 / 792
CANVAS_ASPECT = 1035 / 792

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
    return fit(asset("hud_pill"), width=width, height=height)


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


def compose_tile(face_asset: str, canvas_w: int, dim: bool = False, layer: int = 0) -> Image.Image:
    canvas_h = int(round(canvas_w * CANVAS_ASPECT))
    shadow = fit(asset("tile_shadow"), width=canvas_w, height=canvas_h)
    base = fit(asset("tile_base"), width=canvas_w, height=canvas_h)
    face = fit(asset(face_asset), width=canvas_w, height=canvas_h)
    pad_x, pad_y = max(8, canvas_w // 18), max(10, canvas_h // 16)
    tile = Image.new("RGBA", (canvas_w + pad_x * 2, canvas_h + pad_y * 2), (0, 0, 0, 0))

    shadow_alpha = 0.42 if layer == 0 else 0.78
    shadow = shadow.copy()
    red, green, blue, alpha = shadow.split()
    alpha = alpha.point(lambda value: int(value * shadow_alpha))
    shadow = Image.merge("RGBA", (red, green, blue, alpha))
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=max(1, canvas_w // 64)))
    tile.alpha_composite(shadow, (pad_x + int(canvas_w * 0.042), pad_y + int(canvas_h * 0.068)))
    tile.alpha_composite(base, (pad_x, pad_y))
    tile.alpha_composite(face, (pad_x, pad_y))
    if dim:
        red, green, blue, alpha = tile.split()
        alpha = alpha.point(lambda value: int(value * 0.82))
        tile = Image.merge("RGBA", (red, green, blue, alpha))
    tile.info["pad"] = (pad_x, pad_y)
    return tile


def unit_center(tile: dict) -> tuple[float, float]:
    # Body-width units. Y grows upward, matching SpriteKit.
    x = tile["x"] / 2 - tile["z"] * LAYER_SHIFT_X
    y = -tile["y"] / 2 * BODY_ASPECT * (1 + ROW_GAP) + tile["z"] * LAYER_SHIFT_Y * BODY_ASPECT
    return x, y


def board_layout(tiles: list[dict], area: tuple[int, int, int, int]) -> dict:
    left, top, right, bottom = area
    scene_w = max(1, right - left)
    scene_h = max(1, bottom - top)
    available_width = max(1, scene_w - SIDE_PADDING * 2)
    available_height = max(1, scene_h - VERTICAL_PADDING * 2)
    half_height = BODY_ASPECT / 2

    min_x = min_y = float("inf")
    max_x = max_y = float("-inf")
    for tile in tiles:
        cx, cy = unit_center(tile)
        min_x = min(min_x, cx - 0.5)
        max_x = max(max_x, cx + 0.5)
        min_y = min(min_y, cy - half_height)
        max_y = max(max_y, cy + half_height)

    span_x = max(0.001, max_x - min_x + SHADOW_PAD)
    span_y = max(0.001, max_y - min_y + SHADOW_PAD)
    body_w = max(28, min(available_width / span_x, available_height / span_y))
    canvas_w = body_w / BODY_WIDTH_FRACTION
    return {
        "body_w": body_w,
        "canvas_w": canvas_w,
        "origin_x": -((min_x + max_x) / 2) * body_w,
        "origin_y": -((min_y + max_y) / 2) * body_w,
        "scene_w": scene_w,
        "scene_h": scene_h,
        "left": left,
        "top": top,
        "span_x": span_x,
        "span_y": span_y,
    }


def tile_center(tile: dict, layout: dict) -> tuple[float, float]:
    # SpriteKit y grows upward; preview y grows downward.
    unit_x, unit_y = unit_center(tile)
    scene_x = layout["origin_x"] + unit_x * layout["body_w"]
    scene_y = layout["origin_y"] + unit_y * layout["body_w"]
    preview_x = layout["left"] + layout["scene_w"] / 2 + scene_x
    preview_y = layout["top"] + layout["scene_h"] / 2 - scene_y
    return preview_x, preview_y


def draw_sun(canvas: Image.Image, cx: int, cy: int, radius: int) -> None:
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    for angle in range(0, 360, 45):
        rad = angle * math.pi / 180
        x0 = cx + int((radius + 6) * math.cos(rad))
        y0 = cy + int((radius + 6) * math.sin(rad))
        x1 = cx + int((radius + 16) * math.cos(rad))
        y1 = cy + int((radius + 16) * math.sin(rad))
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


def render_gameplay(board: dict) -> Image.Image:
    canvas = cover(ASSETS / "bg_zen_garden.imageset" / "bg_zen_garden.png")
    draw = ImageDraw.Draw(canvas)

    hud_h = pt(50)
    side = pt(12)
    header_top = SAFE_TOP + pt(6)
    paste(canvas, fit(asset("btn_back"), height=hud_h), (side, header_top))
    paste(canvas, fit(asset("btn_pause"), height=hud_h), (W - side - hud_h, header_top))

    coin_w = pt(92)
    coins_x = W - side - hud_h - pt(8) - coin_w
    paste(canvas, pill(coin_w, hud_h), (coins_x, header_top))
    paste(canvas, fit(asset("coin_icon"), height=pt(26)), (coins_x + pt(14), header_top + (hud_h - pt(26)) // 2))
    text(draw, (coins_x + pt(48), header_top + hud_h // 2), "60", pt(17), INK, anchor="lm")

    gap_left = side + hud_h + pt(8)
    gap_right = coins_x - pt(8)
    title_w = min(pt(168), max(pt(120), gap_right - gap_left))
    title_x = gap_left + (gap_right - gap_left - title_w) // 2
    paste(canvas, pill(title_w, hud_h), (title_x, header_top))
    title_cx = title_x + title_w // 2
    text(draw, (title_cx, header_top + pt(18)), f"Level {board['level']}", pt(16), INK)
    difficulty = board["difficulty"]
    diff_color = JADE if difficulty == "Normal" else ((196, 92, 56) if difficulty == "Hard" else (168, 72, 96))
    text(draw, (title_cx, header_top + pt(34)), difficulty, pt(11), diff_color)

    icon = pt(92)
    bar_pad_y = pt(14)
    bar_h = bar_pad_y * 2 + icon
    bar_w = W - side * 2
    bar_x = side
    bar_y = H - SAFE_BOTTOM - pt(10) - bar_h
    paste(canvas, frosted_bar(bar_w, bar_h), (bar_x, bar_y))
    labels = (("btn_hint", "Hint", 6), ("btn_undo", "Undo", None), ("btn_shuffle", "Shuffle", 10))
    slot = bar_w / 3
    for index, (name, label, cost) in enumerate(labels):
        cx = int(bar_x + slot * index + slot / 2)
        icon_img = fit(asset(name), height=icon)
        paste(canvas, icon_img, (cx, bar_y + bar_pad_y + icon // 2), center=True)
        if cost is not None:
            badge = cost_badge(cost)
            paste(canvas, badge, (cx + pt(24), bar_y + bar_pad_y - pt(2)))
        label_y = bar_y + bar_pad_y + icon - pt(16)
        text(draw, (cx + 1, label_y + 1), label, pt(13), (42, 24, 12))
        text(draw, (cx, label_y), label, pt(13), IVORY)

    tiles = board["tiles"]
    play_top = header_top + hud_h + pt(8)
    play_bottom = bar_y - pt(8)
    play_area = (side, play_top, W - side, play_bottom)
    layout = board_layout(tiles, play_area)
    canvas_w = int(round(layout["canvas_w"]))
    canvas_h = int(round(canvas_w * CANVAS_ASPECT))

    ordered = sorted(tiles, key=lambda tile: (tile["z"], tile["y"], tile["x"]))
    sprites: dict[tuple[str, bool, int], Image.Image] = {}
    for tile in ordered:
        key = (tile["asset"], not tile["free"], tile["z"])
        if key not in sprites:
            sprites[key] = compose_tile(tile["asset"], canvas_w, dim=not tile["free"], layer=tile["z"])
        sprite = sprites[key]
        pad_x, pad_y = sprite.info["pad"]
        cx, cy = tile_center(tile, layout)
        paste(canvas, sprite, (int(round(cx - canvas_w / 2 - pad_x)), int(round(cy - canvas_h / 2 - pad_y))))

    print(
        f"level {board['level']} body_w={layout['body_w']:.1f}px "
        f"span={layout['span_x']:.2f}x{layout['span_y']:.2f} "
        f"play={play_area[2]-play_area[0]}x{play_area[3]-play_area[1]}"
    )
    return canvas


def save_preview(image: Image.Image, name: str) -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / name
    image.save(path)
    artifacts = Path("/opt/cursor/artifacts")
    artifacts.mkdir(parents=True, exist_ok=True)
    image.save(artifacts / name)
    return path


def main() -> None:
    home = render_home()
    early = dump_board(1)
    mid = dump_board(250)
    home_path = save_preview(home, "home_preview.png")
    early_path = save_preview(render_gameplay(early), "early_level_preview.png")
    mid_path = save_preview(render_gameplay(mid), "level_250_preview.png")
    save_preview(Image.open(early_path), "gameplay_preview.png")
    logo = Image.open(ASSETS / "logo_title.imageset" / "logo_title.png")
    logo.save(Path("/opt/cursor/artifacts") / "logo_title.png")
    print(f"wrote {home_path}")
    print(f"wrote {early_path}")
    print(f"wrote {mid_path}")
    print(f"early level {early['level']} tiles {len(early['tiles'])} layout {early['layout']}")
    print(f"mid level {mid['level']} tiles {len(mid['tiles'])} layout {mid['layout']}")
    faces = {tile["face"] for tile in early["tiles"]}
    print("early faces", " ".join(sorted(faces)))


if __name__ == "__main__":
    main()
