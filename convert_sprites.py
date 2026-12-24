# Converts PNG images of sprites into memory files the FPGA can load.
from PIL import Image
from pathlib import Path
import json
import math

SOURCE_DIR = Path("sprites/source_images")
OUTPUT_DIR = Path("sprites")

OUTPUT_DIR.mkdir(exist_ok=True)

# All sprites share these two memories.
combined_bits = []
combined_palette = []
metadata = {}

def quantize_color(r, g, b):
    """Convert RGB888 into RGB222."""
    r = round(r * 3 / 255)
    g = round(g * 3 / 255)
    b = round(b * 3 / 255)

    return (r, g, b)


def convert_all_sprites():

    png_files = sorted(SOURCE_DIR.glob("*.png"))

    if not png_files:
        raise ValueError("No PNG files found in source_images!")

    for sprite_number, filename in enumerate(png_files):

        img = Image.open(filename).convert("RGBA")
        width, height = img.size

        # Each sprite has its own palette.
        palette = {}
        pixels = []

        for y in range(height):
            for x in range(width):

                r, g, b, a = img.getpixel((x, y))

                # Index 0 represents transparency.
                if a < 128:
                    pixels.append(0)
                    continue

                color = quantize_color(r, g, b)

                if color not in palette:
                    palette[color] = len(palette) + 1

                pixels.append(palette[color])

        # Minimum bits needed for this sprite.
        visible_colors = len(palette)
        bpp = max(1, visible_colors.bit_length())

        # Record where this sprite begins.
        start_bit = len(combined_bits)
        palette_start = len(combined_palette)

        # Add this sprite's pixels to the combined bitstream.
        for index in pixels:
            for bit in range(bpp - 1, -1, -1):
                combined_bits.append((index >> bit) & 1)

        # Add this sprite's visible colors to the combined palette.
        for r, g, b in palette:
            color = (r << 4) | (g << 2) | b
            combined_palette.append(color)

        # Store sprite metadata.
        metadata[filename.stem] = {
            "index": sprite_number,
            "width": width,
            "height": height,
            "start_bit": start_bit,
            "bits_per_pixel": bpp,
            "palette_start": palette_start,
            "num_colors": visible_colors
        }

        print(
            f"{filename.name}: "
            f"{width}x{height}, "
            f"{visible_colors} colors, "
            f"{bpp} BPP, "
            f"starts at bit {start_bit}"
        )

    # Pad the combined bitstream to a whole number of bytes.
    while len(combined_bits) % 8 != 0:
        combined_bits.append(0)

    # Write packed 8-bit sprite memory.
    with open(OUTPUT_DIR / "sprites.mem", "w") as f:
        for i in range(0, len(combined_bits), 8):
            byte = 0

            for bit in combined_bits[i:i+8]:
                byte = (byte << 1) | bit

            f.write(f"{byte:08b}\n")

    # Write combined 6-bit RGB222 palette memory.
    with open(OUTPUT_DIR / "palette.mem", "w") as f:
        for color in combined_palette:
            f.write(f"{color:06b}\n")

    # Write metadata.
    with open(OUTPUT_DIR / "metadata.json", "w") as f:
        json.dump(metadata, f, indent=4)

    print("\nConversion complete!")
    print(f"Total sprite bits: {len(combined_bits)}")
    print(f"Total sprite bytes: {len(combined_bits) // 8}")
    print(f"Total palette colors: {len(combined_palette)}")


convert_all_sprites()
