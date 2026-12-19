"""Builds the game folder into a zip, appends it to the installer stub, then the 16-byte trailer
(int64 offset of the zip + b"ASHBELL1"). The zip is built on its own first so every offset in it
is relative to the zip's start, which is how the installer reads it back."""
import sys, os, zipfile, struct, shutil
stub, game, out = sys.argv[1], sys.argv[2], sys.argv[3]
tmp = out + ".zip.tmp"
STORE = (".pck", ".mp3", ".ogg", ".jpg", ".png")
with zipfile.ZipFile(tmp, "w", allowZip64=True) as z:
    for base, _, files in os.walk(game):
        for name in sorted(files):
            p = os.path.join(base, name)
            arc = os.path.relpath(p, game).replace(os.sep, "/")
            comp = zipfile.ZIP_STORED if name.lower().endswith(STORE) else zipfile.ZIP_DEFLATED
            z.write(p, arc, compress_type=comp, compresslevel=6 if comp == zipfile.ZIP_DEFLATED else None)
            print("packed", arc)
shutil.copy(stub, out)
off = os.path.getsize(out)
with open(out, "ab") as f, open(tmp, "rb") as src:
    shutil.copyfileobj(src, f, 16 << 20)
    f.write(struct.pack("<q", off) + b"ASHBELL1")
os.remove(tmp)
print("payload offset", off)
