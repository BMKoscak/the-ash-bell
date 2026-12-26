"""Cuts the exported game folder into small compressed pieces for the online installer.

    python -I pack.py <game folder> <out folder> <version> <base url> <manifest file>

All files are read as one long row of bytes, cut every 16 MB, deflated, and laid end to end in
TheAshBell-<version>-data-N.bin (each under GitHub's 2 GB limit). The manifest, which is baked into the
installer, says where every piece is and its SHA-256, so any piece can be fetched, checked and resumed."""
import sys, os, zlib, hashlib
from concurrent.futures import ThreadPoolExecutor
game, out, ver, base, manifest = sys.argv[1:6]
CHUNK, LIMIT = 16 << 20, 1900 << 20
os.makedirs(out, exist_ok=True)
files = []
for d, dirs, names in os.walk(game):
    dirs.sort()
    for n in sorted(names):
        p = os.path.join(d, n)
        files.append((p, os.path.relpath(p, game).replace(os.sep, "/"), os.path.getsize(p)))
def pieces():
    buf = bytearray()
    for p, _, _ in files:
        with open(p, "rb") as f:
            while True:
                b = f.read(CHUNK - len(buf))
                if not b: break
                buf += b
                if len(buf) == CHUNK:
                    yield bytes(buf); buf = bytearray()
    if buf: yield bytes(buf)
def squeeze(raw):
    c = zlib.compressobj(9, zlib.DEFLATED, -15)
    z = c.compress(raw) + c.flush()
    if len(z) > len(raw) * 0.985: return raw, 0, len(raw), hashlib.sha256(raw).hexdigest()
    return z, 1, len(raw), hashlib.sha256(z).hexdigest()
lines = ["version " + ver, "base " + base] + ["file %d %s" % (s, a) for _, a, s in files]
part, f, chunks, total = 0, None, [], 0
def name(i): return "TheAshBell-%s-data-%d.bin" % (ver, i)
def rows():
    # a few at a time so memory stays small
    with ThreadPoolExecutor(8) as ex:
        wait = []
        for raw in pieces():
            wait.append(ex.submit(squeeze, raw))
            if len(wait) >= 16: yield wait.pop(0).result()
        for w in wait: yield w.result()
for z, m, n, h in rows():
    if f is None or f.tell() + len(z) > LIMIT:
        if f: f.close()
        part += 1; f = open(os.path.join(out, name(part)), "wb"); lines.append("part " + name(part))
    chunks.append("chunk %d %d %d %d %d %s" % (part - 1, f.tell(), len(z), n, m, h))
    f.write(z); total += len(z)
f.close()
open(manifest, "w", newline="\n", encoding="utf-8").write("\n".join(lines + chunks) + "\n")
print("%d files, %.2f GB -> %d pieces, %.2f GB in %d parts" % (len(files), sum(x[2] for x in files) / 2**30, len(chunks), total / 2**30, part))
