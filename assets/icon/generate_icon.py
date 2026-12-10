from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import platform

SIZE = 1024
out = Path("assets/icon")
out.mkdir(parents=True, exist_ok=True)
im = Image.new("RGBA", (SIZE, SIZE), (37, 99, 235, 255))
draw = ImageDraw.Draw(im)
draw.rounded_rectangle((150, 175, 890, 770), radius=145, fill="white")
draw.polygon([(285, 690), (285, 900), (505, 770)], fill="white")

font = None
for candidate in [
    "C:/Windows/Fonts/arialbd.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation2/LiberationSans-Bold.ttf",
]:
    try:
        font = ImageFont.truetype(candidate, 500)
        break
    except OSError:
        pass
if font is None:
    font = ImageFont.load_default()

bbox = draw.textbbox((0, 0), "S", font=font)
tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
draw.text(((SIZE - tw) / 2 - bbox[0], (SIZE - th) / 2 - bbox[1] - 5),
          "S", font=font, fill=(37, 99, 235, 255))
im.save(out / "send_me.png")
print("Generated assets/icon/send_me.png")

if platform.system() == "Windows":
    im.save("windows/runner/resources/app_icon.ico", format="ICO",
            sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
    print("Generated Windows ICO")
