#!/usr/bin/env python3
"""Rebuild logo_title.png so the plaque reads Sakura Mahjong."""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path("/tmp/zen-assets/logo_title.png")
OUT = ROOT / "Mahjong" / "Assets.xcassets" / "logo_title.imageset" / "logo_title.png"
PREVIEW = Path("/tmp/logo_sakura.png")
FONT_BOLD = ROOT / "scripts" / "fonts" / "Cinzel-Bold.ttf"

# Text layout box on the ivory plaque. Erase covers the baked letters separately.
# Use the full ivory so SAKURA / MAHJONG can fill the plaque.
PAINT = (292, 678, 640, 1720)  # y0, y1, x0, x1
LETTER_REGION = (302, 624, 656, 1672)
ERASE_Y = (296, 626)


def ivory_mask(rgb: np.ndarray) -> np.ndarray:
    r = rgb[:, :, 0].astype(np.int16)
    g = rgb[:, :, 1].astype(np.int16)
    b = rgb[:, :, 2].astype(np.int16)
    return (r > 246) & (g > 228) & (b > 204) & ((r - b) < 58)


def side_sample(arr: np.ndarray, ivory: np.ndarray, y: int, x_start: int, x_end: int) -> np.ndarray:
    x_start = max(0, x_start)
    x_end = min(arr.shape[1], max(x_start + 1, x_end))
    xs = np.where(ivory[y, x_start:x_end])[0] + x_start
    if xs.size < 4:
        # The rim margin can be thin; fall back to any bright ivory on this row.
        xs = np.where(ivory[y, 560:1780])[0] + 560
    if xs.size < 4:
        raise RuntimeError(f"row {y} has no clean ivory in {x_start}:{x_end}")
    # Keep the local plaque shading. Drop only walnut-dark outliers.
    usable = xs[arr[y, xs, 0] >= 200]
    chosen = usable if usable.size >= 3 else xs
    return np.median(arr[y, chosen, :3].astype(np.float32), axis=0)


def erase_lettering(arr: np.ndarray) -> np.ndarray:
    """Repaint each plaque row from the clean ivory beside the baked title."""
    y0, y1 = ERASE_Y
    out = arr.copy()
    ivory = ivory_mask(arr[:, :, :3])

    rng = np.random.default_rng(11)
    grain_src = arr[430:448, 1688:1760, :3].astype(np.float32)
    grain = grain_src - grain_src.mean(axis=(0, 1), keepdims=True)
    gh, gw = grain.shape[:2]

    for y in range(y0, y1):
        row = arr[y]
        walnut = (row[:, 0] < 150) & (row[:, 1] < 120) & (row[:, 2] < 100)
        plaque = (row[:, 3] > 200) & ~walnut
        rim = np.where(plaque[520:1820])[0] + 520
        if rim.size < 40:
            raise RuntimeError(f"row {y} is outside the ivory plaque")
        rim_l, rim_r = int(rim.min()), int(rim.max())
        fill_l = max(rim_l + 4, 632)
        fill_r = min(rim_r - 4, 1696)
        if fill_r - fill_l < 80:
            raise RuntimeError(f"row {y} fill span is too narrow")

        # Leave untouched ivory alone so the plaque keeps its original shading.
        core_l, core_r = max(fill_l, 660), min(fill_r, 1664)
        span = arr[y, core_l:core_r, :3].astype(np.int16)
        needs_paint = np.any((span[:, 0] < 246) | (span[:, 1] < 228) | ((span[:, 0] - span[:, 2]) > 58))
        if not needs_paint:
            continue

        left = side_sample(arr, ivory, y, rim_l, fill_l)
        right = side_sample(arr, ivory, y, fill_r, rim_r + 1)
        width = fill_r - fill_l
        t = np.linspace(0.0, 1.0, width, dtype=np.float32)[:, None]
        field = left * (1.0 - t) + right * t
        noise = grain[
            rng.integers(0, gh, size=(width,)),
            rng.integers(0, gw, size=(width,)),
        ]
        painted = np.clip(field + noise * 0.10, 0, 255)
        ref = np.median(arr[430, 900:1420, :3].astype(np.float32), axis=0)
        core = painted[max(0, 700 - fill_l):max(0, 1620 - fill_l)]
        if core.size:
            painted += ref - np.median(core, axis=0)
            painted = np.clip(painted, 0, 255)

        # Feather only against original ivory so letter shadows are not restored.
        feather = 18
        for i in range(width):
            edge = min(i, width - 1 - i)
            src = arr[y, fill_l + i, :3].astype(np.float32)
            if edge < feather and ivory[y, fill_l + i]:
                mix = (edge + 1) / (feather + 1)
                painted[i] = src * (1.0 - mix) + painted[i] * mix
        row_clean = bool(ivory[y, fill_l:fill_r].all())
        if row_clean and (y - y0 < feather or y1 - 1 - y < feather):
            edge = min(y - y0, y1 - 1 - y)
            mix = (edge + 1) / (feather + 1)
            src = arr[y, fill_l:fill_r, :3].astype(np.float32)
            painted = src * (1.0 - mix) + painted * mix

        out[y, fill_l:fill_r, :3] = painted.astype(np.uint8)
        out[y, fill_l:fill_r, 3] = 255

    leftover = leftover_title_pixels(out)
    if leftover:
        raise RuntimeError(f"erase left {leftover} title pixels")
    return out


def leftover_title_pixels(arr: np.ndarray) -> int:
    y0, y1, x0, x1 = LETTER_REGION
    rgb = arr[y0:y1, x0:x1, :3].astype(np.int16)
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    dark = (r < 150) & (g < 120) & (b < 100)
    gold = (r > 170) & (g > 110) & (g < 230) & (b < 160) & ((r - b) > 45)
    shadow = (r < 246) & (g < 230) & (b < 210) & (r > 150)
    return int(dark.sum() + gold.sum() + shadow.sum())


def text_width(font: ImageFont.FreeTypeFont, text: str, tracking: int) -> float:
    widths = [font.getlength(ch) for ch in text]
    return sum(widths) + tracking * max(0, len(text) - 1)


def glyph_mask(
    size: tuple[int, int],
    text: str,
    font: ImageFont.FreeTypeFont,
    center: tuple[float, float],
    tracking: int,
) -> Image.Image:
    mask = Image.new("L", size, 0)
    draw = ImageDraw.Draw(mask)
    total = text_width(font, text, tracking)
    x = center[0] - total / 2
    bbox = font.getbbox(text)
    y = center[1] - (bbox[1] + bbox[3]) / 2
    cursor = x
    for ch in text:
        draw.text((cursor, y), ch, font=font, fill=255)
        cursor += font.getlength(ch) + tracking
    return mask


def draw_gold_line(
    canvas: Image.Image,
    text: str,
    font: ImageFont.FreeTypeFont,
    center: tuple[float, float],
    tracking: int,
    stroke: int,
) -> None:
    scale = 2
    hi = Image.new("RGBA", (canvas.size[0] * scale, canvas.size[1] * scale), (0, 0, 0, 0))
    hi_font = ImageFont.truetype(font.path, size=font.size * scale)
    mask = glyph_mask(
        hi.size,
        text,
        hi_font,
        (center[0] * scale, center[1] * scale),
        tracking * scale,
    )

    shadow = mask.filter(ImageFilter.GaussianBlur(6 * scale))
    shadow_layer = Image.new("RGBA", hi.size, (62, 30, 10, 0))
    shadow_layer.putalpha(shadow.point(lambda v: int(v * 0.58)))
    hi.alpha_composite(shadow_layer, (6 * scale, 9 * scale))

    # Extruded side face, matching the original plaque lettering.
    extrusion = Image.new("L", hi.size, 0)
    for step in range(1, 5 * scale):
        shifted = Image.new("L", hi.size, 0)
        shifted.paste(mask, (step // 2, step))
        extrusion = Image.fromarray(np.maximum(np.array(extrusion), np.array(shifted)))
    extrude_layer = Image.new("RGBA", hi.size, (120, 68, 18, 0))
    extrude_layer.putalpha(extrusion)
    hi.alpha_composite(extrude_layer)

    outline = mask.filter(ImageFilter.MaxFilter(stroke * scale * 2 + 1))
    outline_layer = Image.new("RGBA", hi.size, (74, 38, 14, 0))
    outline_layer.putalpha(outline)
    hi.alpha_composite(outline_layer)

    ink = mask.getbbox()
    if not ink:
        return
    mask_arr = np.array(mask)
    gold_arr = np.zeros((hi.size[1], hi.size[0], 4), dtype=np.uint8)
    top, bottom = ink[1], max(ink[1] + 1, ink[3])
    span = max(1, bottom - top)
    stops = [
        (0.00, (255, 242, 178)),
        (0.18, (247, 212, 123)),
        (0.42, (238, 193, 98)),
        (0.72, (220, 162, 64)),
        (1.00, (186, 121, 36)),
    ]
    for yy in range(ink[1], ink[3] + 1):
        t = (yy - top) / span
        color = stops[-1][1]
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t0 <= t <= t1:
                u = 0 if t1 == t0 else (t - t0) / (t1 - t0)
                color = tuple(int(c0[i] + (c1[i] - c0[i]) * u) for i in range(3))
                break
        row = mask_arr[yy]
        gold_arr[yy, :, 0] = color[0]
        gold_arr[yy, :, 1] = color[1]
        gold_arr[yy, :, 2] = color[2]
        gold_arr[yy, :, 3] = row
    hi.alpha_composite(Image.fromarray(gold_arr))

    highlight = Image.new("L", hi.size, 0)
    highlight.paste(mask, (-scale, -2 * scale))
    inner = Image.fromarray(
        np.minimum(np.array(highlight), np.array(mask.filter(ImageFilter.MinFilter(3))))
    )
    hi_layer = Image.new("RGBA", hi.size, (255, 244, 196, 0))
    hi_layer.putalpha(inner.point(lambda v: int(v * 0.42)))
    hi.alpha_composite(hi_layer)

    foot = Image.new("L", hi.size, 0)
    foot.paste(mask, (scale, 2 * scale))
    rim = Image.fromarray(
        np.maximum(0, np.array(foot).astype(np.int16) - np.array(mask).astype(np.int16)).astype(np.uint8)
    )
    foot_layer = Image.new("RGBA", hi.size, (120, 62, 16, 0))
    foot_layer.putalpha(rim.point(lambda v: int(v * 0.50)))
    hi.alpha_composite(foot_layer)

    canvas.alpha_composite(hi.resize(canvas.size, Image.Resampling.LANCZOS))


def fit_font(
    path: Path,
    text: str,
    max_width: float,
    start: int,
    tracking: int,
    max_height: float,
) -> ImageFont.FreeTypeFont:
    size = start
    while size > 18:
        font = ImageFont.truetype(str(path), size=size)
        glyph = font.getbbox(text)
        glyph_h = glyph[3] - glyph[1]
        if glyph_h <= max_height and text_width(font, text, tracking) <= max_width:
            return font
        size -= 1
    return ImageFont.truetype(str(path), size=18)


def ink_box(
    canvas_size: tuple[int, int],
    text: str,
    font: ImageFont.FreeTypeFont,
    center: tuple[float, float],
    tracking: int,
    stroke: int,
) -> tuple[int, int, int, int]:
    probe = Image.new("RGBA", canvas_size, (0, 0, 0, 0))
    draw_gold_line(probe, text, font, center, tracking, stroke)
    alpha = np.array(probe.getchannel("A"))
    solid = alpha >= 160
    ys, xs = np.where(solid)
    if xs.size == 0:
        raise RuntimeError(f"no ink for {text}")
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def widest_tracking(font: ImageFont.FreeTypeFont, text: str, max_width: float, cap: int) -> int:
    tracking = 0
    while tracking < cap and text_width(font, text, tracking + 1) <= max_width:
        tracking += 1
    return tracking


def main() -> None:
    if not SOURCE.exists():
        raise SystemExit(f"missing source logo: {SOURCE}")
    if not FONT_BOLD.exists():
        raise SystemExit(f"missing font: {FONT_BOLD}")

    source = Image.open(SOURCE).convert("RGBA")
    cleaned = erase_lettering(np.array(source))
    Image.fromarray(cleaned).save("/tmp/logo_erased.png")
    canvas = Image.fromarray(cleaned)

    # Ivory interior. Width is taken from the plaque middle, where the oval is widest.
    inner_top, inner_bottom = 312, 630
    inner_left, inner_right = 668, 1710
    cx = (inner_left + inner_right) / 2
    max_width = inner_right - inner_left

    # Three lines cannot match the original two-line cap height, so size the
    # titles to the vertical budget and open the tracking until they fill the plaque.
    sakura = fit_font(FONT_BOLD, "SAKURA", max_width, 230, 0, 124)
    mahjong = fit_font(FONT_BOLD, "MAHJONG", max_width, 210, 0, 128)
    garden = fit_font(FONT_BOLD, "ZEN GARDEN", max_width * 0.40, 34, 4, 24)
    sakura_track = widest_tracking(sakura, "SAKURA", max_width * 0.98, 46)
    mahjong_track = widest_tracking(mahjong, "MAHJONG", max_width * 0.99, 36)
    garden_track = 5

    lines = [
        ("SAKURA", sakura, sakura_track, 5),
        ("MAHJONG", mahjong, mahjong_track, 5),
        ("ZEN GARDEN", garden, garden_track, 2),
    ]
    measured = []
    for text, font, tracking, stroke in lines:
        box = ink_box(canvas.size, text, font, (cx, 460), tracking, stroke)
        measured.append(box[3] - box[1])

    gap_title = 10
    gap_garden = 8
    block = sum(measured) + gap_title + gap_garden
    cursor = inner_top + max(0, (inner_bottom - inner_top - block) / 2)
    centers = []
    for height in measured:
        centers.append(cursor + height / 2)
        cursor += height
        if len(centers) == 1:
            cursor += gap_title
        elif len(centers) == 2:
            cursor += gap_garden

    for (text, font, tracking, stroke), center_y in zip(lines, centers):
        draw_gold_line(canvas, text, font, (cx, center_y), tracking, stroke)

    boxes = [
        ink_box(canvas.size, text, font, (cx, center_y), tracking, stroke)
        for (text, font, tracking, stroke), center_y in zip(lines, centers)
    ]
    for earlier, later in zip(boxes, boxes[1:]):
        if later[1] < earlier[3] + 4:
            raise RuntimeError(f"plaque lines overlap: {earlier} then {later}")
        if earlier[0] < inner_left - 8 or earlier[2] > inner_right + 8:
            raise RuntimeError(f"plaque line escapes the ivory: {earlier}")
    if boxes[-1][0] < inner_left or boxes[-1][2] > inner_right:
        raise RuntimeError(f"garden line escapes the ivory: {boxes[-1]}")
    if boxes[0][1] < inner_top - 8 or boxes[-1][3] > inner_bottom + 8:
        raise RuntimeError(f"plaque lettering escapes vertically: {boxes}")

    print(
        f"sizes sakura={sakura.size}/{sakura_track} "
        f"mahjong={mahjong.size}/{mahjong_track} garden={garden.size}"
    )
    print("ink", boxes)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(OUT)
    canvas.save(PREVIEW)
    canvas.crop((560, 250, 1760, 700)).save("/tmp/logo_plaque_crop.png")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
