# Generate mem file from png

from PIL import Image


def convert_sprite(filename, output_name):
    img = Image.open(filename).convert("RGBA")

    width, height = img.size

    # Index 0 is reserved for transparency.
    palette = {}
    pixels = []

    for y in range(height):
        for x in range(width):
            r, g, b, a = img.getpixel((x, y))

            # Treat mostly transparent pixels as transparent.
            if a < 128:
                pixels.append(0)
                continue

            # Convert each RGB channel to 2 bits.
            r = ((r * 3 + 127) // 255) * 85
            g = ((g * 3 + 127) // 255) * 85
            b = ((b * 3 + 127) // 255) * 85

            color = (r, g, b)

            # Assign a new index if this color hasn't appeared.
            if color not in palette:
                if len(palette) >= 7:
                    raise ValueError("Sprite has more than 7 visible colors!")

                palette[color] = len(palette) + 1

            pixels.append(palette[color])

    # Generate the pixel memory file.
    with open(output_name + ".mem", "w") as f:
        for index in pixels:
            f.write(f"{index:03b}\n")

    # Generate the palette file.
    with open(output_name + ".pal", "w") as f:
        for r, g, b in palette:
            # Pack RGB222 into 6 bits.
            color = ((r // 85) << 4) | ((g // 85) << 2) | (b // 85)
            f.write(f"{color:06b}\n")

    # Generate a PPM preview.
    with open(output_name + ".ppm", "w") as f:
        f.write(f"P3\n{width} {height}\n255\n")

        colors = [(0, 0, 0)] + list(palette.keys())

        for y in range(height):
            for x in range(width):
                index = pixels[y * width + x]
                r, g, b = colors[index]
                f.write(f"{r} {g} {b} ")

            f.write("\n")

    print(f"Generated {output_name}")
    print(f"Dimensions: {width} x {height}")
    print(f"Visible colors: {len(palette)}")


convert_sprite("sprites/car1.png", "car")
