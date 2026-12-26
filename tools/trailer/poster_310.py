"""The trailer's poster: a powderhead bursting on Main Street, the logo beside it. The README's copy has a play button."""
import subprocess, re, io, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
R = Path(__file__).resolve().parents[2]; S = R.parent / "ashbell_build/trailer/shots310"
roll = int(re.findall(r"ROLL frame (\d+)", (S / "x_powder.log").read_text(errors="ignore"))[0])
t = float(sys.argv[1]) if len(sys.argv) > 1 else 1.42
png = subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", str(roll / 60 + t), "-i", str(S / "x_powder.avi"), "-frames:v", "1", "-f", "image2pipe", "-c:v", "png", "-"], capture_output=True).stdout
im = Image.open(io.BytesIO(png)).convert("RGB")
# the picture moves right to leave the logo its own dark side
z = im.resize((2208, 1242), 3); can = Image.new("RGB", (1920, 1080)); can.paste(z, (0, -100))
shade = Image.linear_gradient("L").rotate(90, expand=True).resize((1920, 1080)).point(lambda v: int(max(0, 1 - v / 118) ** .8 * 225))
can = Image.composite(Image.new("RGB", can.size, (10, 6, 5)), can, shade)
logo = Image.open(R / "assets/brand/the_ash_bell_logo.png").convert("RGBA"); k = 600 / logo.width; logo = logo.resize((600, int(logo.height * k)), 3)
sh = Image.new("RGBA", can.size); sh.paste((0, 0, 0, 200), (90, 150), logo.split()[3]); can.paste(sh.filter(ImageFilter.GaussianBlur(16)), (0, 0), sh.filter(ImageFilter.GaussianBlur(16)))
can.paste(logo, (90, 150), logo)
can.save(R.parent / "bds-home/assets/film/trailer.webp", quality=82)
d = ImageDraw.Draw(can); x, y = 390, 790; r = 92
d.ellipse((x - r, y - r, x + r, y + r), fill=(26, 16, 12), outline=(246, 222, 176), width=7); d.polygon([(x - 28, y - 46), (x - 28, y + 46), (x + 50, y)], fill=(246, 222, 176))
can.resize((1600, 900), 3).save(R / "docs/media/trailer_poster.jpg", quality=88, optimize=True, progressive=True)
