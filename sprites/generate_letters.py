### Temp file to generate letter sprites.

from PIL import Image, ImageFont, ImageDraw
import os

WIDTH = 20
HEIGHT = 20

FONT_SIZE = 18
FONT_PATH = "arial.ttf"

OUTPUT_DIR = "sprites/letters"

os.makedirs(OUTPUT_DIR, exist_ok=True)

font = ImageFont.truetype(FONT_PATH, FONT_SIZE)

for letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":

    # Create a black background
    img = Image.new("1", (WIDTH, HEIGHT), 0)
    draw = ImageDraw.Draw(img)

    # Draw the letter in white
    draw.text((1, -1), letter, font=font, fill=1)

    # Save the sprite as a memory file
    with open(f"{OUTPUT_DIR}/{letter}.mem", "w") as file:

        for y in range(HEIGHT):
            for x in range(WIDTH):

                pixel = img.getpixel((x, y))

                file.write(f"{pixel}\n")

print("Letter sprites generated!")