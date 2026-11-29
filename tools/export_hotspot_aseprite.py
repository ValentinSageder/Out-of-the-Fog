"""Export art/fishing/Hotspot.aseprite to hotspot.png (requires Pillow)."""

from pathlib import Path
import struct
import zlib

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "art/fishing/Hotspot.aseprite"
OUTPUT = ROOT / "art/fishing/hotspot.png"


def export() -> None:
    data = SOURCE.read_bytes()
    frames, width, height, depth = struct.unpack_from("<HHHH", data, 6)
    if data[4:6] != b"\xe0\xa5" or frames != 1 or depth != 32:
        raise ValueError("Expected a single-frame 32-bit RGBA Aseprite image")
    _, magic, chunks = struct.unpack_from("<IHH", data, 128)
    if magic != 0xF1FA:
        raise ValueError("Invalid Aseprite frame")
    image = Image.new("RGBA", (width, height))
    offset = 144
    for _ in range(chunks):
        chunk_size, chunk_type = struct.unpack_from("<IH", data, offset)
        chunk = data[offset + 6 : offset + chunk_size]
        if chunk_type == 0x2005:
            _, x, y, opacity, kind, _ = struct.unpack_from("<HhhBHh", chunk)
            if kind != 2 or opacity != 255:
                raise ValueError("Only compressed RGBA cels are supported")
            cel_width, cel_height = struct.unpack_from("<HH", chunk, 16)
            pixels = zlib.decompress(chunk[20:])
            image.alpha_composite(Image.frombytes("RGBA", (cel_width, cel_height), pixels), (x, y))
        offset += chunk_size
    image.save(OUTPUT)
    print(f"Exported {OUTPUT}")


if __name__ == "__main__":
    export()
