#!/usr/bin/env python3
"""Headless Blender renderer for the SceneKit board.

Uses the same tile, pedestal, camera, and lighting numbers as
Mahjong/Game/Board3DMetrics.swift and scripts/scene3d.json.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Mahjong" / "Assets.xcassets"
PARAMS = json.loads((ROOT / "scripts" / "scene3d.json").read_text())


def argv_after_dash() -> list[str]:
    if "--" in sys.argv:
        return sys.argv[sys.argv.index("--") + 1 :]
    return sys.argv[1:]


def parse_args() -> dict:
    args = argv_after_dash()
    parsed = {
        "board": None,
        "out": None,
        "width": 1290,
        "height": 2796,
        "samples": 48,
        "highlight": [],
        "engine": "CYCLES",
    }
    i = 0
    while i < len(args):
        key = args[i]
        if key == "--board":
            parsed["board"] = Path(args[i + 1])
            i += 2
        elif key == "--out":
            parsed["out"] = Path(args[i + 1])
            i += 2
        elif key == "--width":
            parsed["width"] = int(args[i + 1])
            i += 2
        elif key == "--height":
            parsed["height"] = int(args[i + 1])
            i += 2
        elif key == "--samples":
            parsed["samples"] = int(args[i + 1])
            i += 2
        elif key == "--highlight":
            parsed["highlight"] = [int(part) for part in args[i + 1].split(",") if part]
            i += 2
        elif key == "--engine":
            parsed["engine"] = args[i + 1]
            i += 2
        else:
            i += 1
    if parsed["board"] is None or parsed["out"] is None:
        raise SystemExit("usage: blender -b -P scripts/render_board_3d.py -- --board board.json --out out.png")
    return parsed


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def principled(name: str, color, roughness: float, metallic: float = 0.02, coat: float = 0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    if "Metallic" in bsdf.inputs:
        bsdf.inputs["Metallic"].default_value = metallic
    if coat > 0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        if "Coat Roughness" in bsdf.inputs:
            bsdf.inputs["Coat Roughness"].default_value = 0.18
    return mat


def image_material(name: str, path: Path, roughness: float, emission: float = 0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(path))
    tex.interpolation = "Smart"
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    if emission > 0 and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = (1.0, 0.84, 0.40, 1)
        bsdf.inputs["Emission Strength"].default_value = emission
    elif emission > 0 and "Emission" in bsdf.inputs:
        bsdf.inputs["Emission"].default_value = (1.0, 0.84, 0.40, 1)
    return mat


def emission_material(name: str, path: Path | None, color, strength: float):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    output = nodes.new("ShaderNodeOutputMaterial")
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs["Strength"].default_value = strength
    if path is not None:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(path))
        links.new(tex.outputs["Color"], emit.inputs["Color"])
        mix = nodes.new("ShaderNodeMixShader")
        transparent = nodes.new("ShaderNodeBsdfTransparent")
        links.new(tex.outputs["Alpha"], mix.inputs["Fac"])
        links.new(transparent.outputs["BSDF"], mix.inputs[1])
        links.new(emit.outputs["Emission"], mix.inputs[2])
        links.new(mix.outputs["Shader"], output.inputs["Surface"])
        mat.blend_method = "BLEND"
        if hasattr(mat, "shadow_method"):
            mat.shadow_method = "NONE"
    else:
        emit.inputs["Color"].default_value = (*color, 1)
        links.new(emit.outputs["Emission"], output.inputs["Surface"])
    return mat


def add_cube(name: str, size, location, material, bevel: float):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 6
        mod.limit_method = "ANGLE"
        mod.harden_normals = True
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(material)
    return obj


def add_plane(name: str, size, location, rotation, material):
    bpy.ops.mesh.primitive_plane_add(size=1, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], 1)
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(material)
    return obj


def footprint_outline(tiles: list[dict], center, margin: float) -> list[tuple[float, float]]:
    """Outer contour of expanded tile rectangles, matching Board3DScene.footprintOutline."""
    cell = 0.05
    rects = []
    for tile in tiles:
        x, y, _z = tile_origin(tile, center)
        hw = PARAMS["tileWidth"] / 2 + margin
        hd = PARAMS["tileDepth"] / 2 + margin
        rects.append((x - hw, x + hw, y - hd, y + hd))
    min_x = min(r[0] for r in rects) - cell
    max_x = max(r[1] for r in rects) + cell
    min_y = min(r[2] for r in rects) - cell
    max_y = max(r[3] for r in rects) + cell
    cols = max(2, int(math.ceil((max_x - min_x) / cell)) + 1)
    rows = max(2, int(math.ceil((max_y - min_y) / cell)) + 1)
    filled = [[False] * cols for _ in range(rows)]
    for row in range(rows):
        cy = min_y + (row + 0.5) * cell
        for col in range(cols):
            cx = min_x + (col + 0.5) * cell
            filled[row][col] = any(r[0] <= cx <= r[1] and r[2] <= cy <= r[3] for r in rects)

    outgoing: dict[tuple[int, int], list[tuple[int, int]]] = {}

    def add_edge(a, b):
        outgoing.setdefault(a, []).append(b)

    for row in range(rows):
        for col in range(cols):
            if not filled[row][col]:
                continue
            if row == 0 or not filled[row - 1][col]:
                add_edge((col, row), (col + 1, row))
            if col == cols - 1 or not filled[row][col + 1]:
                add_edge((col + 1, row), (col + 1, row + 1))
            if row == rows - 1 or not filled[row + 1][col]:
                add_edge((col + 1, row + 1), (col, row + 1))
            if col == 0 or not filled[row][col - 1]:
                add_edge((col, row + 1), (col, row))

    start = min(outgoing)
    loop = [start]
    current = start
    for _ in range(cols * rows * 4):
        nxts = outgoing.get(current) or []
        if not nxts:
            break
        nxt = nxts.pop(0)
        if nxt == start:
            break
        loop.append(nxt)
        current = nxt

    points = [(min_x + x * cell, min_y + y * cell) for x, y in loop]
    return simplify(points)


def simplify(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
    if len(points) <= 3:
        return points
    kept = []
    count = len(points)
    for index, current in enumerate(points):
        prev = points[index - 1]
        nxt = points[(index + 1) % count]
        ax, ay = current[0] - prev[0], current[1] - prev[1]
        bx, by = nxt[0] - current[0], nxt[1] - current[1]
        if abs(ax * by - ay * bx) > 0.0004:
            kept.append(current)
    return kept if len(kept) >= 3 else points


def add_row_shelves(tiles, center, material, margin: float, z0: float, z1: float, prefix: str) -> None:
    """Stepped stone shelves, one per tile row, matching the concept pedestal."""
    rows: dict[int, list[dict]] = {}
    for tile in tiles:
        rows.setdefault(tile["y"], []).append(tile)
    pitch_z = PARAMS["tileDepth"] + PARAMS["tileGap"]
    depth = PARAMS["tileDepth"] + margin * 2 + PARAMS["tileGap"] * 0.35
    height = z1 - z0
    for index, y in enumerate(sorted(rows)):
        xs = []
        for tile in rows[y]:
            x, _yy, _z = tile_origin(tile, center)
            xs.extend([x - PARAMS["tileWidth"] / 2, x + PARAMS["tileWidth"] / 2])
        _x, row_y, _z = tile_origin(rows[y][0], center)
        width = (max(xs) - min(xs)) + margin * 2
        cx = (min(xs) + max(xs)) / 2
        add_cube(
            f"Shelf{prefix}{index}",
            (width, depth, height),
            (cx, row_y, z0 + height / 2),
            material,
            min(PARAMS["pedestalChamfer"], height * 0.35),
        )


def add_hull_slab(name: str, hull: list[tuple[float, float]], z0: float, z1: float, material, bevel: float):
    mesh = bpy.data.meshes.new(name)
    verts = [(x, y, z0) for x, y in hull] + [(x, y, z1) for x, y in hull]
    count = len(hull)
    faces = [list(range(count - 1, -1, -1)), list(range(count, count * 2))]
    for i in range(count):
        j = (i + 1) % count
        faces.append([i, j, count + j, count + i])
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
    obj.data.materials.append(material)
    return obj


def tile_origin(tile: dict, center) -> tuple[float, float, float]:
    pitch_x = PARAMS["tileWidth"] + PARAMS["tileGap"]
    pitch_z = PARAMS["tileDepth"] + PARAMS["tileGap"]
    x = tile["x"] / 2 * pitch_x - center[0]
    y = tile["y"] / 2 * pitch_z - center[1]
    z = PARAMS["pedestalHeight"] + tile["z"] * PARAMS["tileHeight"]
    return x, y, z


def board_bounds(tiles: list[dict]):
    pitch_x = PARAMS["tileWidth"] + PARAMS["tileGap"]
    pitch_z = PARAMS["tileDepth"] + PARAMS["tileGap"]
    xs, ys, zs = [], [], []
    for tile in tiles:
        x = tile["x"] / 2 * pitch_x
        y = tile["y"] / 2 * pitch_z
        z = PARAMS["pedestalHeight"] + tile["z"] * PARAMS["tileHeight"]
        xs.extend([x - PARAMS["tileWidth"] / 2, x + PARAMS["tileWidth"] / 2])
        ys.extend([y - PARAMS["tileDepth"] / 2, y + PARAMS["tileDepth"] / 2])
        zs.extend([z, z + PARAMS["tileHeight"]])
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    min_z, max_z = min(zs), max(zs)
    center = ((min_x + max_x) / 2, (min_y + max_y) / 2)
    return {
        "min": (min_x, min_y, min_z),
        "max": (max_x, max_y, max_z),
        "center": center,
    }


def look_at(obj, target) -> None:
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def fit_camera(camera, bounds, width: int, height: int) -> None:
    scene = bpy.context.scene
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    tilt = math.radians(PARAMS["cameraTiltDegrees"])
    look = Vector((0, 0, PARAMS["cameraLookLift"] + (bounds["max"][2] - bounds["min"][2]) * 0.22))
    fov = math.radians(PARAMS["cameraFOV"])
    camera.data.sensor_fit = "HORIZONTAL"
    camera.data.angle = fov
    pad = 0.06
    corners = []
    min_x = bounds["min"][0] - bounds["center"][0] - pad
    max_x = bounds["max"][0] - bounds["center"][0] + pad
    min_y = bounds["min"][1] - bounds["center"][1] - pad
    max_y = bounds["max"][1] - bounds["center"][1] + pad
    for x in (min_x, max_x):
        for y in (min_y, max_y):
            for z in (0.0, bounds["max"][2] + 0.06):
                corners.append(Vector((x, y, z)))

    play_top = 1.0 - PARAMS["cameraPlayTop"]
    play_bottom = PARAMS["cameraPlayBottom"]
    fill = PARAMS["cameraFill"]
    side = (1 - fill) / 2

    def place(distance: float, look_at_pt: Vector) -> None:
        camera.location = Vector((0, distance * math.sin(tilt), look_at_pt.z + distance * math.cos(tilt)))
        look_at(camera, look_at_pt)
        bpy.context.view_layer.update()

    def overflow(distance: float, look_at_pt: Vector) -> bool:
        place(distance, look_at_pt)
        xs, ys = [], []
        for corner in corners:
            co = bpy_world_to_camera(scene, camera, corner)
            if co.z <= 0:
                return True
            xs.append(co.x)
            ys.append(co.y)
        width_overflow = min(xs) < side or max(xs) > 1 - side
        height_overflow = min(ys) < play_bottom or max(ys) > play_top
        return width_overflow or height_overflow

    lo, hi = 5.0, 52.0
    best = hi
    for _ in range(22):
        mid = (lo + hi) / 2
        if overflow(mid, look):
            lo = mid
        else:
            best = mid
            hi = mid

    place(best, look)
    ys = []
    xs = []
    for corner in corners:
        co = bpy_world_to_camera(scene, camera, corner)
        ys.append(co.y)
        xs.append(co.x)
    print(f"fit distance={best:.2f} x={min(xs):.3f}-{max(xs):.3f} y={min(ys):.3f}-{max(ys):.3f} look={tuple(look)}")
    target_mid = (play_top + play_bottom) / 2
    current_mid = (min(ys) + max(ys)) / 2
    look.z += (target_mid - current_mid) * 0.55
    # Sit the stack a little lower, closer to the action bar, like the concept.
    look.z += 0.18
    place(best, look)


def bpy_world_to_camera(scene, camera, coord):
    from bpy_extras.object_utils import world_to_camera_view

    return world_to_camera_view(scene, camera, coord)


def setup_world() -> None:
    world = bpy.data.worlds.new("GardenWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (1.0, 0.86, 0.68, 1)
    bg.inputs["Color"].default_value = (1.0, 0.88, 0.72, 1)
    bg.inputs["Strength"].default_value = 0.16


def setup_lights() -> None:
    key_data = bpy.data.lights.new("Key", "SUN")
    key_data.energy = 3.7
    key_data.color = tuple(PARAMS["keyLightColor"])
    key_data.angle = math.radians(4.2)
    key = bpy.data.objects.new("Key", key_data)
    bpy.context.collection.objects.link(key)
    key.location = (6.4, 2.6, 8.2)
    look_at(key, (0, 0, 0.2))

    fill_data = bpy.data.lights.new("Fill", "SUN")
    fill_data.energy = 0.16
    fill_data.color = tuple(PARAMS["fillLightColor"])
    fill_data.angle = math.radians(18)
    fill = bpy.data.objects.new("Fill", fill_data)
    bpy.context.collection.objects.link(fill)
    fill.location = (-4.8, 2.2, 5.0)
    look_at(fill, (0, 0, 0.2))

    rim_data = bpy.data.lights.new("Rim", "AREA")
    rim_data.energy = 12
    rim_data.color = (1.0, 0.82, 0.52)
    rim_data.size = 4.5
    rim = bpy.data.objects.new("Rim", rim_data)
    bpy.context.collection.objects.link(rim)
    rim.location = (2.2, -3.8, 3.6)
    look_at(rim, (0, 0, 0.4))


def add_petals() -> None:
    petal = ASSETS / "petal_particle.imageset" / "petal_particle.png"
    mat = emission_material("Petal", petal, (0.93, 0.62, 0.68), 1.2)
    spots = [
        (-2.6, 1.6, 2.8, 0.20, 0.4),
        (2.3, 0.4, 3.2, 0.17, 1.1),
        (-1.4, -1.6, 2.3, 0.19, 2.0),
        (1.8, -2.4, 1.9, 0.16, 0.7),
        (0.2, 2.8, 3.5, 0.18, 1.6),
        (-3.0, -0.6, 1.6, 0.15, 2.4),
        (2.9, 2.0, 2.9, 0.17, 0.2),
        (-0.6, -3.1, 1.4, 0.16, 1.8),
        (1.1, 1.2, 3.8, 0.15, 0.9),
        (-2.1, -2.6, 2.6, 0.14, 1.4),
        (3.2, -1.1, 2.2, 0.15, 2.2),
        (-0.2, 0.2, 4.2, 0.13, 0.5),
    ]
    for index, (x, y, z, size, rot) in enumerate(spots):
        plane = add_plane(f"Petal{index}", (size, size * 1.05), (x, y, z), (0.6, 0.2, rot), mat)
        plane.visible_shadow = False


def build_scene(board: dict, highlight: list[int], cache: Path):
    tiles = [tile for tile in board["tiles"] if not tile.get("removed")]
    bounds = board_bounds(tiles)
    sand_path = cache / "sand.png"
    stone_path = cache / "stone.png"
    glow_path = cache / "glow.png"
    for path in (sand_path, stone_path, glow_path):
        if not path.exists():
            raise SystemExit(f"missing prepared texture {path}")

    ivory = principled("Ivory", PARAMS["ivoryColor"], PARAMS["ivoryRoughness"], 0.02, coat=0.22)
    jade = principled("Jade", PARAMS["jadeColor"], PARAMS["jadeRoughness"], 0.02)
    stone = image_material("Stone", stone_path, PARAMS["stoneRoughness"])
    sand = image_material("Sand", sand_path, 0.90, 0.0)
    glow = emission_material("Glow", glow_path, (1.0, 0.82, 0.32), 5.2)

    sand_plane = add_plane("Sand", (48, 48), (0, 0, PARAMS["sandY"]), (0, 0, 0), sand)
    sand_plane.is_shadow_catcher = True
    sand_plane.visible_camera = False

    base_h = PARAMS["pedestalBaseHeight"]
    top_h = PARAMS["pedestalHeight"] - base_h
    add_hull_slab(
        "PedestalBase",
        footprint_outline(tiles, bounds["center"], PARAMS["pedestalMargin"] + PARAMS["pedestalLip"]),
        0.0,
        base_h,
        stone,
        PARAMS["pedestalChamfer"] * 0.7,
    )
    add_hull_slab(
        "Pedestal",
        footprint_outline(tiles, bounds["center"], PARAMS["pedestalMargin"]),
        base_h,
        base_h + top_h,
        stone,
        PARAMS["pedestalChamfer"],
    )

    highlight_set = set(highlight)
    for tile in tiles:
        x, y, z = tile_origin(tile, bounds["center"])
        lift = 0.08 if tile["id"] in highlight_set else 0.0
        jade_h = PARAMS["jadeHeight"]
        ivory_h = PARAMS["ivoryHeight"]
        add_cube(
            f"Jade{tile['id']}",
            (PARAMS["tileWidth"], PARAMS["tileDepth"], jade_h),
            (x, y, z + lift + jade_h / 2),
            jade,
            PARAMS["chamfer"],
        )
        add_cube(
            f"Ivory{tile['id']}",
            (PARAMS["tileWidth"] * 0.978, PARAMS["tileDepth"] * 0.982, ivory_h),
            (x, y, z + lift + jade_h + ivory_h / 2),
            ivory,
            PARAMS["chamfer"] * 0.96,
        )
        top_path = cache / "tops" / f"{tile['asset']}.png"
        if not top_path.exists():
            raise SystemExit(f"missing prepared face texture {top_path}")
        face_mat = image_material(
            f"Face{tile['id']}",
            top_path,
            0.36,
            0.06 if tile["id"] in highlight_set else 0.0,
        )
        face_w = PARAMS["tileWidth"] - PARAMS["faceInset"] * 2
        face_d = PARAMS["tileDepth"] - PARAMS["faceInset"] * 2
        add_plane(
            f"Face{tile['id']}",
            (face_w, face_d),
            (x, y, z + lift + PARAMS["tileHeight"] + 0.008),
            (0, 0, math.pi),
            face_mat,
        )
        if tile["id"] in highlight_set:
            glow_plane = add_plane(
                f"Glow{tile['id']}",
                (PARAMS["tileWidth"] + 0.72, PARAMS["tileDepth"] + 0.72),
                (x, y, z + lift + PARAMS["tileHeight"] + 0.002),
                (0, 0, 0),
                glow,
            )
            glow_plane.visible_shadow = False
            spark = emission_material(f"Spark{tile['id']}", None, (1.0, 0.90, 0.55), 14.0)
            for spark_i, (sx, sy) in enumerate(((-0.62, -0.42), (0.64, -0.28), (-0.58, 0.50), (0.60, 0.46), (0.0, -0.78), (0.08, 0.80))):
                bpy.ops.mesh.primitive_uv_sphere_add(radius=0.028, location=(x + sx, y + sy, z + lift + PARAMS["tileHeight"] + 0.05))
                bead = bpy.context.active_object
                bead.name = f"Spark{tile['id']}_{spark_i}"
                bead.data.materials.append(spark)
                bead.visible_shadow = False

    add_petals()
    setup_world()
    setup_lights()

    cam_data = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", cam_data)
    bpy.context.collection.objects.link(camera)
    bpy.context.scene.camera = camera
    return bounds, camera


def configure_render(width: int, height: int, samples: int, engine: str, out: Path) -> None:
    scene = bpy.context.scene
    scene.render.engine = engine
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(out)
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.render.use_motion_blur = False
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = -0.02
    scene.view_settings.gamma = 1.0
    if engine == "CYCLES":
        scene.cycles.device = "CPU"
        scene.cycles.samples = samples
        scene.cycles.use_denoising = True
        scene.cycles.max_bounces = 8
        scene.cycles.use_fast_gi = False
    else:
        scene.eevee.taa_render_samples = max(16, samples)
        if hasattr(scene.eevee, "use_gtao"):
            scene.eevee.use_gtao = True
        if hasattr(scene.eevee, "use_bloom"):
            scene.eevee.use_bloom = True
        if hasattr(scene.eevee, "use_soft_shadows"):
            scene.eevee.use_soft_shadows = True
        if hasattr(scene.eevee, "use_shadows"):
            scene.eevee.use_shadows = True


def main() -> None:
    args = parse_args()
    board = json.loads(args["board"].read_text())
    cache = Path("/tmp/sakura-3d-cache")
    cache.mkdir(parents=True, exist_ok=True)
    clear_scene()
    bounds, camera = build_scene(board, args["highlight"], cache)
    fit_camera(camera, bounds, args["width"], args["height"])
    configure_render(args["width"], args["height"], args["samples"], args["engine"], args["out"])
    print(
        "camera",
        tuple(round(v, 3) for v in camera.location),
        "rot",
        tuple(round(v, 3) for v in camera.rotation_euler),
        "res",
        bpy.context.scene.render.resolution_x,
        bpy.context.scene.render.resolution_y,
        "sensor",
        camera.data.sensor_fit,
        "angle",
        round(camera.data.angle, 4),
    )
    args["out"].parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print(f"wrote {args['out']}")


if __name__ == "__main__":
    main()
