"""Resources baked into the custom installer exe."""
import sys, os, shutil
from PIL import Image
root, out, ver = sys.argv[1], sys.argv[2], sys.argv[3]
def img(src, name, w, fmt="JPEG", q=88):
    im = Image.open(os.path.join(root, src))
    if fmt == "JPEG": im = im.convert("RGB")
    h = round(im.height * w / im.width)
    im.resize((w, h), Image.LANCZOS).save(os.path.join(out, name), fmt, **({"quality": q} if fmt == "JPEG" else {}))
img("docs/media/hero.jpg", "hero.jpg", 1600)
for i in range(1, 11):
    img("assets/ui/chapter_%d.jpg" % i, "chapter_%d.jpg" % i, 1600)
img("assets/brand/the_ash_bell_logo.png", "logo.png", 900, "PNG")
img("assets/brand/icon_1024.png", "icon.png", 64, "PNG")
shutil.copy(os.path.join(root, "assets/brand/the_ash_bell.ico"), os.path.join(out, "icon.ico"))
for f in ["Cinzel.ttf", "Barlow-Regular.ttf", "BarlowCondensed-SemiBold.ttf"]:
    shutil.copy(os.path.join(root, "assets/fonts", f), os.path.join(out, f))
open(os.path.join(out, "version.txt"), "w").write(ver)
print("resources ready")
