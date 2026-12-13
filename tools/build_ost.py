"""Build the downloadable soundtrack: tagged 320k MP3s from data/soundtrack.json.

    python tools/build_ost.py <out_dir>

Puts the MP3s plus cover.jpg in <out_dir>. Copy that folder next to the exported .exe as
Soundtrack/ (the in-game Soundtrack screen opens it) and zip it for the store page.
"""
import json, os, subprocess, sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "build", "Soundtrack")
os.makedirs(out, exist_ok=True)
tracks = json.load(open(os.path.join(root, "data", "soundtrack.json"), encoding="utf-8"))
cover = os.path.join(root, "assets", "ui", "the_ash_bell_title_art.jpg")
n = len(tracks)
for i, t in enumerate(tracks, 1):
    src = os.path.join(root, t["file"].replace("res://", ""))
    if not os.path.exists(src):
        print("skip (missing)", t["title"])
        continue
    dst = os.path.join(out, t["ost"])
    cmd = ["ffmpeg", "-v", "error", "-y", "-i", src, "-i", cover, "-map", "0:a", "-map", "1:v",
           "-c:a", "libmp3lame", "-b:a", "320k", "-c:v", "mjpeg", "-disposition:v", "attached_pic",
           "-id3v2_version", "3",
           "-metadata", "title=" + t["title"], "-metadata", "artist=Blind Dragon Studios",
           "-metadata", "album=The Ash Bell (Original Soundtrack)", "-metadata", "track=%d/%d" % (i, n),
           "-metadata", "genre=Soundtrack", "-metadata", "date=2026", dst]
    subprocess.run(cmd, check=True)
    print("ok", t["ost"])
with open(os.path.join(out, "README.txt"), "w", encoding="utf-8") as f:
    f.write("The Ash Bell - Original Soundtrack\nBlind Dragon Studios, 2026\n\n")
    for i, t in enumerate(tracks, 1):
        f.write("%02d  %s  - %s\n" % (i, t["title"], t.get("note", "")))
    f.write("\nFree to listen to and to use in videos of the game.\n")
import shutil
shutil.copy(cover, os.path.join(out, "cover.jpg"))
