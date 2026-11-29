"""Export the supplied 32x32 RGBA Aseprite frames as one Godot sprite strip.

This asset has one normal image layer with one compressed cel per frame. The
small parser deliberately checks those assumptions instead of silently
flattening unsupported Aseprite features incorrectly.
"""

from __future__ import annotations

import argparse
import struct
import zlib
from pathlib import Path

from PIL import Image


def export(source: Path, destination: Path) -> None:
    data = source.read_bytes()
    byte_count, magic, frame_count, width, height, depth = struct.unpack_from(
        "<IHHHHH", data, 0
    )
    if byte_count != len(data) or magic != 0xA5E0 or depth != 32:
        raise ValueError("Expected an intact 32-bit RGBA Aseprite file")
    if (width, height) != (32, 32):
        raise ValueError(f"Expected 32x32 frames, got {width}x{height}")

    strip = Image.new("RGBA", (width * frame_count, height), (0, 0, 0, 0))
    frame_start = 128
    layer_count = 0
    for frame_index in range(frame_count):
        frame_size, frame_magic, old_chunks, _duration = struct.unpack_from(
            "<IHHH", data, frame_start
        )
        if frame_magic != 0xF1FA:
            raise ValueError(f"Bad Aseprite frame header at {frame_index + 1}")
        new_chunks = struct.unpack_from("<I", data, frame_start + 12)[0]
        chunk_count = new_chunks or old_chunks
        chunk_start = frame_start + 16
        frame = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        cel_count = 0
        for _ in range(chunk_count):
            chunk_size, chunk_type = struct.unpack_from("<IH", data, chunk_start)
            body = chunk_start + 6
            if chunk_type == 0x2004:
                flags, layer_type = struct.unpack_from("<HH", data, body)
                if layer_count != 0 or layer_type != 0 or not flags & 1:
                    raise ValueError("Unexpected hidden, grouped, or extra layer")
                layer_count += 1
            elif chunk_type == 0x2005:
                layer, x, y, opacity, cel_type = struct.unpack_from(
                    "<HhhBH", data, body
                )
                if layer != 0 or opacity != 255 or cel_type != 2:
                    raise ValueError(f"Unsupported cel in frame {frame_index + 1}")
                cel_width, cel_height = struct.unpack_from("<HH", data, body + 16)
                pixels = zlib.decompress(data[body + 20:chunk_start + chunk_size])
                cel = Image.frombytes("RGBA", (cel_width, cel_height), pixels)
                frame.alpha_composite(cel, (x, y))
                cel_count += 1
            chunk_start += chunk_size
        if cel_count != 1 or chunk_start != frame_start + frame_size:
            raise ValueError(f"Unexpected cel layout in frame {frame_index + 1}")
        strip.paste(frame, (frame_index * width, 0))
        frame_start += frame_size
    if frame_start != len(data):
        raise ValueError("Frame data does not reach the end of the file")
    destination.parent.mkdir(parents=True, exist_ok=True)
    strip.save(destination)
    print(f"Exported {frame_count} frames, {strip.width}x{strip.height}: {destination}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    export(args.source, args.destination)
