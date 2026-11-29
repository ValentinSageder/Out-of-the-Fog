"""Make a gently flowing, seamless Aseprite loop from wateranim.aseprite.

The supplied five poses have unrelated caustic networks, which flicker at
100 ms per frame. This keeps the first hand-drawn network and locally bends
it with a periodic, pixel-locked displacement. The original is untouched.
"""

from __future__ import annotations

import math
from pathlib import Path
import shutil
import struct
import zlib

from PIL import Image


PROJECT = Path(__file__).resolve().parents[1]
FISHING_ART = PROJECT / "art" / "fishing"
SOURCE = FISHING_ART / "water_caustics_source.aseprite"
OUTPUT = FISHING_ART / "water_caustics_smooth.aseprite"
SHEET = FISHING_ART / "water_caustics_smooth_sheet.png"
PREVIEW = Path.home() / "Desktop" / "wateranim_smooth_preview.gif"
FRAME_COUNT = 12
FRAME_MS = 100


def source_art(data: bytes) -> tuple[Image.Image, list[bytes], bytes]:
    if struct.unpack_from("<H", data, 4)[0] != 0xA5E0:
        raise ValueError("Not an Aseprite file")
    _, width, height, depth = struct.unpack_from("<HHHH", data, 6)
    if depth != 32:
        raise ValueError("Expected an RGBA Aseprite file")
    _, magic, chunk_count = struct.unpack_from("<IHH", data, 128)
    if magic != 0xF1FA:
        raise ValueError("Bad first frame")
    artwork = Image.new("RGBA", (width, height))
    metadata: list[bytes] = []
    cel_header = b""
    offset = 144
    for _ in range(chunk_count):
        chunk_size, chunk_type = struct.unpack_from("<IH", data, offset)
        entire_chunk = data[offset : offset + chunk_size]
        body = entire_chunk[6:]
        if chunk_type == 0x2005:
            layer, x, y, opacity, cel_type, _ = struct.unpack_from("<HhhBHh", body)
            if cel_type != 2 or opacity != 255 or layer != 0:
                raise ValueError("Expected one compressed RGBA cel on layer zero")
            cel_width, cel_height = struct.unpack_from("<HH", body, 16)
            pixels = zlib.decompress(body[20:])
            cel = Image.frombytes("RGBA", (cel_width, cel_height), pixels)
            artwork.alpha_composite(cel, (x, y))
            cel_header = body[:20]
        else:
            metadata.append(entire_chunk)
        offset += chunk_size
    if not cel_header:
        raise ValueError("The first frame has no RGBA cel")
    return artwork, metadata, cel_header


def bend_frame(artwork: Image.Image, index: int) -> Image.Image:
    width, height = artwork.size
    source = artwork.load()
    frame = Image.new("RGBA", artwork.size)
    target = frame.load()
    phase = math.tau * index / FRAME_COUNT
    for y in range(height):
        for x in range(width):
            # Spatial waves wrap at the tile edges. Their temporal phase also
            # wraps, so frame 12 would equal frame 0 exactly.
            dx = 0.85 * math.sin(math.tau * y / height + phase)
            dx += 0.35 * math.sin(2.0 * math.tau * x / width - phase)
            dy = 0.72 * math.cos(math.tau * x / width - phase)
            dy += 0.28 * math.sin(2.0 * math.tau * y / height + phase)
            target[x, y] = source[round(x - dx) % width, round(y - dy) % height]
    return frame


def cel_chunk(frame: Image.Image, cel_header: bytes) -> bytes:
    body = cel_header + zlib.compress(frame.tobytes(), level=9)
    return struct.pack("<IH", len(body) + 6, 0x2005) + body


def aseprite_frame(chunks: list[bytes]) -> bytes:
    body = b"".join(chunks)
    header = bytearray(16)
    struct.pack_into("<IHHH", header, 0, len(body) + 16, 0xF1FA, len(chunks), FRAME_MS)
    struct.pack_into("<I", header, 12, len(chunks))
    return bytes(header) + body


def export() -> None:
    original = SOURCE.read_bytes()
    artwork, metadata, cel_header = source_art(original)
    frames = [bend_frame(artwork, index) for index in range(FRAME_COUNT)]
    output_frames = [aseprite_frame((metadata if index == 0 else []) + [cel_chunk(frame, cel_header)]) for index, frame in enumerate(frames)]
    header = bytearray(original[:128])
    struct.pack_into("<I", header, 0, 128 + sum(map(len, output_frames)))
    struct.pack_into("<H", header, 6, FRAME_COUNT)
    OUTPUT.write_bytes(bytes(header) + b"".join(output_frames))

    width, height = artwork.size
    strip = Image.new("RGBA", (width * FRAME_COUNT, height))
    for index, frame in enumerate(frames):
        strip.alpha_composite(frame, (index * width, 0))
    strip.save(SHEET)

    preview_frames = []
    for frame in frames:
        enlarged = frame.resize((width * 8, height * 8), Image.Resampling.NEAREST)
        water = Image.new("RGBA", enlarged.size, (7, 55, 105, 255))
        water.alpha_composite(enlarged)
        preview_frames.append(water.convert("RGB"))
    preview_frames[0].save(PREVIEW, save_all=True, append_images=preview_frames[1:], duration=FRAME_MS, loop=0, optimize=True)
    shutil.copy2(OUTPUT, Path.home() / "Desktop" / "wateranim_smooth.aseprite")
    shutil.copy2(SHEET, Path.home() / "Desktop" / "wateranim_smooth_sheet.png")
    print(f"Saved {FRAME_COUNT} smooth frames to {OUTPUT}")
    print(f"Sprite strip: {SHEET}")
    print(f"Preview: {PREVIEW}")


if __name__ == "__main__":
    export()
