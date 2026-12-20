"""Render the captured tile values at 20 pixels per tile."""
from PIL import Image
from check_frames import read_frames

palette = [13, 26, 44, 49, 205, 131, 255, 82, 80, 255, 207, 64]
images = []
for frame in read_frames("build/frames.txt"):
    image = Image.frombytes("P", (32, 16), frame)
    image.putpalette(palette)
    images.append(image.resize((640, 320), Image.Resampling.NEAREST))
images[0].save("docs/snake.gif", save_all=True, append_images=images[1:],
               duration=150, loop=0, optimize=False)
