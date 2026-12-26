"""Joins the takes of the 3.1 trailer score (all 96 BPM in D) bar for bar into one cue."""
import subprocess, sys, pathlib
D = pathlib.Path(sys.argv[1]); out = sys.argv[2]
#  file, from, to, at, dB, fade in, fade out, extra filters
P = [("open1", 0, 51, 0.0, 1.5, .02, 1.2, ""),
     ("ride1", 9.94, 29.99, 50.80, 0, .01, .06, ""),
     ("ride2", 29.92, 55.5, 70.80, 0, .05, 1.0, ""),
     ("hush1", 0, 26.6, 94.60, 3, .05, .35, "rubberband=pitch=1.122462:pitchq=quality,"),
     ("last2", 19.94, 34.99, 120.80, 1.5, .01, .06, ""),
     ("ride1", 29.94, 55.5, 135.80, 1, .01, 2.0, ""),
     ("last2", 39.94, 60.5, 135.80, 1, .05, 1.0, "lowpass=f=170,lowpass=f=170,"),
     ("last2", 39.94, 60.5, 135.80, -7, .05, 1.0, "highpass=f=300,"),
     ("open1", 19.9, 27.2, 157.6, -1, .3, 2.2, "")]
cmd = ["ffmpeg", "-v", "error", "-y"]; f = []
for i, (n, a, b, at, db, fi, fo, x) in enumerate(P):
    cmd += ["-i", str(D / (n + ".mp3"))]
    L = b - a
    f.append(f"[{i}:a]aresample=48000,atrim={a}:{b},asetpts=PTS-STARTPTS,{x}volume={db}dB,afade=t=in:d={fi},"
             f"afade=t=out:st={L-fo}:d={fo},adelay={int(at*1000)}:all=1[a{i}]")
f.append("".join(f"[a{i}]" for i in range(len(P))) + f"amix={len(P)}:normalize=0:duration=longest,"
         "alimiter=limit=0.89:level=false:attack=4:release=80[m]")
subprocess.run(cmd + ["-filter_complex", ";".join(f), "-map", "[m]", "-c:a", "pcm_s16le", out], check=True)
