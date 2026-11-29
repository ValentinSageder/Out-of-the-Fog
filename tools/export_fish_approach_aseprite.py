"""Export the four Fish_anim_fish.aseprite frames as a Godot sprite strip."""

from pathlib import Path
import struct
import zlib

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "art/fishing/Fish_anim_fish.aseprite"
OUTPUT = ROOT / "art/fishing/fish_approach.png"


def export() -> None:
    data = SOURCE.read_bytes()
    frame_count, width, height, depth = struct.unpack_from("<HHHH", data, 6)
    if data[4:6] != b"\xe0\xa5" or depth != 32 or frame_count != 4:
        raise ValueError("Expected four 32-bit RGBA Aseprite frames")
    strip = Image.new("RGBA", (width * frame_count, height))
    frame_offset = 128
    for frame_index in range(frame_count):
        frame_size, magic, chunk_count = struct.unpack_from("<IHH", data, frame_offset)
        if magic != 0xF1FA:
            raise ValueError(f"Invalid Aseprite frame {frame_index}")
        frame = Image.new("RGBA", (width, height))
        chunk_offset = frame_offset + 16
        for _ in range(chunk_count):
            chunk_size, chunk_type = struct.unpack_from("<IH", data, chunk_offset)
            chunk = data[chunk_offset + 6 : chunk_offset + chunk_size]
            if chunk_type == 0x2005:
                _, x, y, opacity, cel_type, _ = struct.unpack_from("<HhhBHh", chunk)
                if cel_type != 2 or opacity != 255:
                    raise ValueError("Only opaque compressed RGBA cels are supported")
                cel_width, cel_height = struct.unpack_from("<HH", chunk, 16)
                pixels = zlib.decompress(chunk[20:])
                frame.alpha_composite(Image.frombytes("RGBA", (cel_width, cel_height), pixels), (x, y))
            chunk_offset += chunk_size
        strip.alpha_composite(frame, (frame_index * width, 0))
        frame_offset += frame_size
    strip.save(OUTPUT)
    print(f"Exported {frame_count} frames to {OUTPUT}")


if __name__ == "__main__":
    export()
