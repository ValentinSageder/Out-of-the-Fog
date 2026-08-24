#!/usr/bin/env python3
"""Normalize the irregular generated class sheets into isolated Godot atlas cells."""

from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = ROOT / "art" / "classes" / "generated"
CELL_SIZE = 256
FOOT_ANCHOR_Y = 224

# Image generation produced visually regular grids with non-uniform row heights.
# These boundaries sit in the transparent gaps between the generated poses.
CONFIGS = {
    "berserk": {
        "x": [0, 204, 401, 607, 812, 1005, 1254],
        "y": [0, 153, 293, 430, 581, 715, 845, 986, 1115, 1251],
        "logical_rows": list(range(9)),
    },
    "healer": {
        "x": [0, 174, 344, 520, 677, 840, 1020],
        "y": [0, 201, 375, 561, 735, 900, 1070, 1214, 1363, 1530],
        "logical_rows": list(range(9)),
    },
    "mage": {
        "x": [0, 177, 349, 512, 673, 847, 1020],
        "y": [0, 182, 357, 533, 710, 901, 1093, 1284, 1530],
        # The generated source omitted a separate back-walk row. Reuse the
        # animated back-idle sequence for that direction and keep attack rows.
        "logical_rows": [0, 1, 2, 3, 4, 2, 5, 6, 7],
    },
    "tank": {
        "x": [0, 180, 349, 510, 679, 832, 1020],
        "y": [0, 201, 389, 565, 735, 900, 1075, 1245, 1384, 1530],
        "logical_rows": list(range(9)),
    },
}


def alpha_bbox(image: Image.Image) -> tuple[int, int, int, int] | None:
    return image.getchannel("A").getbbox()


def central_foot_y(image: Image.Image, fallback: int) -> int:
    alpha = image.getchannel("A")
    width, height = image.size
    left = int(width * 0.30)
    right = max(left + 1, int(width * 0.70))
    central = alpha.crop((left, 0, right, height))
    bbox = central.getbbox()
    if bbox is None:
        return fallback
    return bbox[3] - 1


def connected_components(image: Image.Image) -> list[dict]:
    alpha = image.getchannel("A")
    width, height = image.size
    opaque = bytearray(1 if value > 8 else 0 for value in alpha.get_flattened_data())
    visited = bytearray(width * height)
    components: list[dict] = []
    for start in range(width * height):
        if not opaque[start] or visited[start]:
            continue
        visited[start] = 1
        stack = [start]
        points: list[int] = []
        min_x = width
        min_y = height
        max_x = 0
        max_y = 0
        while stack:
            index = stack.pop()
            points.append(index)
            x = index % width
            y = index // width
            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)
            for ny in range(max(0, y - 1), min(height, y + 2)):
                row = ny * width
                for nx in range(max(0, x - 1), min(width, x + 2)):
                    neighbor = row + nx
                    if opaque[neighbor] and not visited[neighbor]:
                        visited[neighbor] = 1
                        stack.append(neighbor)
        components.append(
            {
                "points": points,
                "area": len(points),
                "bbox": (min_x, min_y, max_x + 1, max_y + 1),
            }
        )
    return components


def bbox_distance(a: tuple[int, int, int, int], b: tuple[int, int, int, int]) -> int:
    dx = max(0, a[0] - b[2], b[0] - a[2])
    dy = max(0, a[1] - b[3], b[1] - a[3])
    return max(dx, dy)


def remove_neighbor_fragments(image: Image.Image, allow_effect_chain: bool) -> Image.Image:
    components = connected_components(image)
    if not components:
        return image
    main = max(components, key=lambda component: component["area"])
    kept = [main]
    remaining = []
    main_bbox = main["bbox"]
    for component in components:
        if component is main:
            continue
        bbox = component["bbox"]
        touches_edge = bbox[0] <= 1 or bbox[1] <= 1 or bbox[2] >= CELL_SIZE - 1 or bbox[3] >= CELL_SIZE - 1
        if touches_edge:
            component["forced_remove"] = True
            remaining.append(component)
            continue
        if not allow_effect_chain:
            vertical_overlap = min(bbox[3], main_bbox[3]) - max(bbox[1], main_bbox[1])
            if vertical_overlap > 2 and bbox_distance(bbox, main_bbox) <= 44:
                kept.append(component)
            else:
                remaining.append(component)
            continue
        remaining.append(component)

    # Keep weapon trails and magic particles that form a short visual chain
    # from the main character. Detached feet/heads from adjacent source rows
    # are much farther away and are discarded.
    if allow_effect_chain:
        changed = True
        while changed:
            changed = False
            for component in remaining[:]:
                if component.get("forced_remove", False):
                    continue
                minimum_area = 5 if component["area"] < 80 else 1
                if component["area"] < minimum_area:
                    continue
                if any(bbox_distance(component["bbox"], item["bbox"]) <= 26 for item in kept):
                    kept.append(component)
                    remaining.remove(component)
                    changed = True

    pixels = list(image.get_flattened_data())
    for component in remaining:
        for index in component["points"]:
            pixels[index] = (0, 0, 0, 0)
    cleaned = Image.new("RGBA", image.size, (0, 0, 0, 0))
    cleaned.putdata(pixels)
    return cleaned


def normalize_frame(source: Image.Image, box: tuple[int, int, int, int], is_attack: bool) -> Image.Image:
    frame = source.crop(box)
    bbox = alpha_bbox(frame)
    output = Image.new("RGBA", (CELL_SIZE, CELL_SIZE), (0, 0, 0, 0))
    if bbox is None:
        return output

    foot_y = central_foot_y(frame, bbox[3] - 1)
    offset_x = (CELL_SIZE - frame.width) // 2
    offset_y = FOOT_ANCHOR_Y - foot_y
    output.alpha_composite(frame, (offset_x, offset_y))
    return remove_neighbor_fragments(output, is_attack)


def build_sheet(class_id: str, config: dict) -> Path:
    source_path = SOURCE_DIR / f"{class_id}_sheet.png"
    output_path = SOURCE_DIR / f"{class_id}_sheet_clean.png"
    source = Image.open(source_path).convert("RGBA")
    x_bounds = config["x"]
    y_bounds = config["y"]
    logical_rows = config["logical_rows"]
    expected_size = (x_bounds[-1], y_bounds[-1])
    if source.size != expected_size:
        raise ValueError(f"{class_id}: expected {expected_size}, got {source.size}")

    atlas = Image.new("RGBA", (CELL_SIZE * 6, CELL_SIZE * 9), (0, 0, 0, 0))
    for logical_row, source_row in enumerate(logical_rows):
        for column in range(6):
            box = (
                x_bounds[column],
                y_bounds[source_row],
                x_bounds[column + 1],
                y_bounds[source_row + 1],
            )
            frame = normalize_frame(source, box, logical_row >= 6)
            atlas.alpha_composite(frame, (column * CELL_SIZE, logical_row * CELL_SIZE))

    atlas.save(output_path, optimize=True)
    return output_path


def main() -> None:
    for class_id, config in CONFIGS.items():
        path = build_sheet(class_id, config)
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
