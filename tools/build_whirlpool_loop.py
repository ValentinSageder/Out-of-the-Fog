"""Turn the eight painted vortex poses into seamless, pixel-art 32-frame loops.

The last pose blends back into the first, so the exported sprite sheets loop
without a frame jump. Every frame has its own painted current and foam shape;
no whole-sprite rotation is used at runtime.
"""

from pathlib import Path
from PIL import Image


PROJECT = Path(__file__).resolve().parents[1]
FISHING = PROJECT / "art" / "fishing"
SOURCE_COLUMNS = 4
OUTPUT_COLUMNS = 8
SOURCE_FRAMES = 8
INBETWEENS = 4


def build(source_name: str, target_name: str, source_cell: int, target_cell: int, colors: int) -> None:
    source = Image.open(FISHING / source_name).convert("RGBA")
    assert source.size == (source_cell * 4, source_cell * 2)
    poses: list[Image.Image] = []
    for index in range(SOURCE_FRAMES):
        left = (index % SOURCE_COLUMNS) * source_cell
        top = (index // SOURCE_COLUMNS) * source_cell
        pose = source.crop((left, top, left + source_cell, top + source_cell))
        poses.append(pose.resize((target_cell, target_cell), Image.Resampling.NEAREST))

    frames: list[Image.Image] = []
    for index in range(SOURCE_FRAMES):
        current = poses[index]
        following = poses[(index + 1) % SOURCE_FRAMES]
        for step in range(INBETWEENS):
            frames.append(Image.blend(current, following, step / INBETWEENS))

    sheet = Image.new("RGBA", (OUTPUT_COLUMNS * target_cell, 4 * target_cell))
    for index, frame in enumerate(frames):
        sheet.paste(frame, ((index % OUTPUT_COLUMNS) * target_cell, (index // OUTPUT_COLUMNS) * target_cell))

    # One shared palette keeps highlights consistent instead of flickering
    # between individually quantized frames.
    sheet = sheet.quantize(colors=colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGBA")
    sheet.save(FISHING / target_name, optimize=True)
    print(f"{target_name}: {len(frames)} frames, {target_cell}x{target_cell} pixels")


if __name__ == "__main__":
    build("caryptis_flow_8f.png", "caryptis_pixel_loop_32f.png", 256, 128, 48)
    build("hotspot_flow_8f.png", "hotspot_pixel_loop_32f.png", 64, 48, 40)
