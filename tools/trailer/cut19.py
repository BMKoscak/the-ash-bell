"""Edits The Ash Bell 1.9 trailer from recorded shots (tools/trailer2.gd), cards (cards.py) and the
game's own music, voices and sound effects.

    python -I tools/trailer/cut.py <shots_dir> <cards_dir> <work_dir> <out.mp4>

Structure: a quiet cold open told in Eli's voice, a held breath and a hammer cock, a drop into
"Six Chambers" cut to its beat with flash and whip transitions, then silence, three knocks
under the chapel and the logo burning in on a bell toll.
"""
import os
import subprocess
import sys
import wave
import numpy as np

SHOTS, CARDS, WORK, OUT = sys.argv[1:5]
PROJ = os.getcwd()
FPS = 30
ROLL = 62          # first frame after the recorder's ROLL print
SR = 48000
BEAT = 60.0 / 136.0
BAR = BEAT * 4
os.makedirs(f"{WORK}/seg", exist_ok=True)


def run(cmd):
    subprocess.run(cmd, check=True)


# --------------------------------------------------------------------- edit decision list
# (source, src_start_s, slot_s, transition_in, transition_s, speed, push, sounds)
# source: shot name, "card:<name>", or "black". sounds: (at_s_in_slot, file, gain_db)
E = []


def add(src, start, slot, trans="cut", td=0.0, speed=1.0, push=0.0, sounds=(), ramp=None):
    # "glitch" is a hard cut with an RGB-split hit laid over it in the final pass.
    E.append(dict(src=src, start=start, slot=slot, trans=trans, td=td, speed=speed, push=push, sounds=list(sounds), ramp=ramp))


V = "vo/"
X = "sfx/"
LBL = {}   # segment index -> (top-left label, bottom-left label)


def tag(top, bottom=""):
    LBL[len(E) - 1] = (top, bottom)


# ACT I: the letter.
add("card:studio", 0, 3.2, sounds=[(0.6, X + "crow_caws.wav", -14)])
add("frontier", 0.6, 6.2, "fade", 0.9, push=0.05, sounds=[(0.6, V + "prologue_0.ogg", 0), (3.4, V + "prologue_1.ogg", 0)])
tag("THE RED HOLLOW BASIN // 1.6 KM OF FRONTIER", "ARIZONA TERRITORY // 1891")
add("card:year", 0, 2.6, "fade", 0.6)
add("dark_street", 0.6, 5.0, "fade", 0.6, push=0.05, sounds=[(0.3, V + "prologue_2.ogg", 0)])
tag("MAIN STREET // EVERY LAMP OUT")
add("spirit", 0.4, 5.6, "fade", 0.5, push=0.05, sounds=[(0.2, X + "spirit_hum.ogg", -6), (0.6, V + "spirit_stag_0.ogg", 1)])
tag("THE CINDER STAG // A DESERT SPIRIT", "LISTEN, AND THE LAND TELLS YOU THINGS")
add("bell", 0.4, 4.2, "cut", sounds=[(0.3, X + "bell_toll.wav", -2), (0.6, V + "prologue_3.ogg", 0)])
tag("THE ASH BELL // IT RANG ON ITS OWN")
add("graves", 0.5, 4.6, "fade", 0.25, push=0.06, sounds=[(0.1, X + "grave_rise.wav", -4), (2.2, V + "prologue_4.ogg", 0), (3.0, X + "husk_groan_1.wav", -6)])
tag("BOOT HILL // THE GRAVES OPEN")
add("marshal", 0.4, 5.6, "cut", push=0.05, sounds=[(1.3, V + "marshal_reveal_0.ogg", 1)])
tag("BOSS 01 // THE CINDER MARSHAL", "CHAPTER I // THE ASH BELL")
add("black", 0, 0.9, "cut", sounds=[(0.05, X + "colt_hammer_cock.wav", 2)])
DROP_INDEX = len(E)


def shots_at(times, g=-3):
    out = []
    for t in times:
        out += [(t, X + "revolver_shot.wav", g), (t + 0.05, X + "colt_shot_tail.wav", g - 5)]
    return out


W_ = (-0.15, X + "quickstep_whoosh.wav", -8)
HIT = (0.0, X + "boss_impact.wav", -3)
# ACT II: the drop, cut on the bar.
add("fp_street", 1.15, 2 * BAR, "cut", sounds=shots_at([0.05, 0.85, 1.75]) + [(0.0, X + "boss_impact.wav", -6)])
tag("ROUNDS 6 // COLT SINGLE ACTION", "CHAPTER I // MAIN STREET")
add("card:six", 0, 3 * BEAT, "fadewhite", 0.12, sounds=[(-0.3, X + "quickstep_whoosh.wav", -6), HIT])
add("kill", 0.75, 3 * BAR, "glitch", 0.0, ramp=[(0.75, 1.65, 1.0), (1.65, 2.95, 0.42), (4.2, 5.4, 0.9)],
    sounds=shots_at([0.15, 0.75]) + [(0.9, X + "boss_impact.wav", -2), (0.95, X + "heartbeat_low.wav", -4),
                                    (3.85, X + "quickstep_whoosh.wav", -4), (4.0, X + "boss_impact.wav", -6), (4.0, X + "grave_rise.wav", -10)])
tag("IMPACT // SPEED RAMP", "TWO ROUNDS // ONE LESS")
add("impacts", 0.3, BAR, "glitch", sounds=shots_at([0.2, 0.55, 1.1, 1.24, 1.38, 1.52], -4))
tag("WOOD // DUST // IRON", "EVERY ROUND LEAVES A MARK")
add("card:one", 0, 3 * BEAT, "fadewhite", 0.12, sounds=[(-0.3, X + "quickstep_whoosh.wav", -6), HIT])
add("fp_mine", 1.25, 2 * BAR, "cut", sounds=shots_at([0.15, 0.29, 0.43, 0.57, 0.71, 0.85]))
tag("FAN THE HAMMER // SIX IN ONE BREATH", "CHAPTER II // THE RED VEIN")
add("foreman", 0.7, BAR, "glitch", push=0.08, sounds=[(0.1, X + "foreman_roar.wav", -3)])
tag("BOSS 02 // THE BELL-WRAITH FOREMAN")
add("undertaker", 3.7, BAR, "glitch", push=0.07, sounds=[(0.1, X + "grave_rise.wav", -6), (0.3, X + "boss_windup.wav", -5)])
tag("BOSS 03 // THE UNDERTAKER", "CHAPTER III // LIGHTS IN RED HOLLOW")
add("card:graves", 0, BAR, "fadewhite", 0.12, sounds=[(-0.3, X + "quickstep_whoosh.wav", -6), HIT])
add("ch4_street", 1.0, BAR, "hblur", 0.18, speed=1.2, sounds=[W_])
tag("CINDER REST // THE TOWN UNDER THE TOWN", "CHAPTER IV")
add("deacon", 0.8, BAR, "glitch", push=0.07, sounds=[(0.2, V + "deacon_taunt_0.ogg", 0), (0.1, X + "boss_windup.wav", -8)])
tag("BOSS 04 // THE DEACON")
add("card:choir", 0, BAR, "fadewhite", 0.12, sounds=[(-0.3, X + "quickstep_whoosh.wav", -6), HIT, (0.3, X + "handbell_alarm.ogg", -6)])
add("choir_patrol", 0.5, BAR, "cut", push=0.06, sounds=[(0.4, V + "choir_alert_0.ogg", 0)])
tag("THE HOLLOW CHOIR // STAY OUT OF THE LIGHT", "CHAPTER V // THE CHOIR")
add("cantor_fork", 0.8, BAR, "glitch", push=0.05, sounds=[(0.2, X + "fork_strike.ogg", -1), (0.25, X + "fork_shockwave.ogg", -2)])
tag("BOSS 05 // THE CANTOR")
add("fp_cantor", 0.4, BAR, "glitch", sounds=[(0.2, X + "fork_strike.ogg", -2), (0.3, X + "fork_shockwave.ogg", -1)] + shots_at([1.2, 1.7]))
tag("HE SPLITS THE AIR // YOU SPLIT HIM")
add("spirit_fox", 0.8, 6 * BEAT, "hblur", 0.18, sounds=[W_, (0.2, V + "spirit_fox_0.ogg", -2)])
tag("THE ASH FOX // FOUR SPIRITS, FOUR STORIES")
add("horde", 3.6, 6 * BEAT, "glitch", push=0.08, sounds=[(0.2, X + "husk_groan_2.wav", -6)])
add("inspect", 0.6, 2 * BAR, "fade", 0.2, push=0.03, sounds=[(0.6, X + "colt_spin.wav", 0), (2.6, X + "colt_cylinder_click.wav", 0)])
tag(".45 COLT // THE ONE YOU TRUST", "")
add("fp_street", 4.1, BAR, "glitch", sounds=shots_at([0.12, 0.26, 0.40, 0.54]))
END_DROP_INDEX = len(E)
# ACT III: the knock.
add("black", 0, 1.4, "cut", sounds=[(0.0, X + "boss_impact.wav", 0), (0.5, X + "deep_knock.wav", 0)])
add("crypt", 1.0, 5.6, "fade", 0.5, push=0.05, sounds=[(0.6, X + "deep_knock.wav", -4), (1.2, V + "ending_3.ogg", 0)])
tag("THE CHAPEL CRYPT // OPEN", "")
add("mara", 1.5, 2.8, "fade", 0.4, push=0.04, sounds=[(0.6, V + "bell_rung_1.ogg", 1), (1.6, X + "deep_knock.wav", -2)])
LOGO_INDEX = len(E)
add("card:logo", 0, 6.5, "fade", 0.3, sounds=[(0.3, X + "bell_toll.wav", 2), (0.35, X + "boss_impact.wav", -2)])
add("card:end", 0, 4.5, "fade", 0.5)


# --------------------------------------------------------------------- video
def seg_len(i):
    e = E[i]
    return e["slot"] + (e["td"] if e["trans"] not in ("cut", "glitch") else 0.0)


def render_segment(i):
    e = E[i]
    out = f"{WORK}/seg/{i:02d}.mp4"
    n = seg_len(i)
    lead = e["td"] if e["trans"] not in ("cut", "glitch") else 0.0
    if e["src"] == "black":
        run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=black:s=1920x1080:r={FPS}", "-t", f"{n:.3f}",
             "-pix_fmt", "yuv420p", "-c:v", "libx264", "-crf", "14", out])
        return out
    if e["src"].startswith("card:"):
        name = e["src"][5:]
        run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", f"{CARDS}/{name}/%04d.png",
             "-vf", f"tpad=stop_mode=clone:stop_duration=3,trim=duration={n:.3f},format=yuv420p",
             "-c:v", "libx264", "-crf", "14", out])
        return out
    if e["ramp"]:
        parts = []
        fcr = []
        for k, (a0, a1, rs) in enumerate(e["ramp"]):
            fcr.append(f"[0:v]trim=start={ROLL / FPS + a0:.3f}:end={ROLL / FPS + a1:.3f},setpts=(PTS-STARTPTS)/{rs},fps={FPS}[r{k}]")
            parts.append(f"[r{k}]")
        fcr.append("".join(parts) + f"concat=n={len(parts)}:v=1:a=0,tpad=stop_mode=clone:stop_duration=3,trim=duration={n:.3f},format=yuv420p[out]")
        run(["ffmpeg", "-v", "error", "-y", "-i", f"{SHOTS}/{e['src']}.avi", "-filter_complex", ";".join(fcr), "-map", "[out]",
             "-an", "-c:v", "libx264", "-crf", "14", "-preset", "fast", out])
        return out
    sp = e["speed"]
    start = ROLL / FPS + e["start"] - lead * sp
    push = e["push"]
    vf = [f"trim=start={max(0.0, start):.3f}", "setpts=PTS-STARTPTS", f"setpts=PTS/{sp}", f"fps={FPS}"]
    vf.append("scale=1920:1080:flags=bicubic")
    if push > 0:
        vf.append(f"scale=w='1920*(1+{push}*t/{n:.3f})':h=-2:eval=frame:flags=bicubic,crop=1920:1080")
    vf += ["scale=1920:1080:flags=bicubic", "tpad=stop_mode=clone:stop_duration=3", f"trim=duration={n:.3f}", "format=yuv420p"]
    run(["ffmpeg", "-v", "error", "-y", "-i", f"{SHOTS}/{e['src']}.avi", "-vf", ",".join(vf), "-an",
         "-c:v", "libx264", "-crf", "14", "-preset", "fast", out])
    return out


SKIP = os.environ.get("SKIP_SEGS") == "1"
segs = [f"{WORK}/seg/{i:02d}.mp4" if SKIP else render_segment(i) for i in range(len(E))]
starts = []
t = 0.0
for e in E:
    starts.append(t)
    t += e["slot"]
TOTAL = t
print("total", round(TOTAL, 2), "drop at", round(starts[DROP_INDEX], 2))

inputs = []
for s in segs:
    inputs += ["-i", s]
inputs += ["-stream_loop", "-1", "-framerate", str(FPS), "-i", f"{CARDS}/embers/%04d.png"]
fc = []
for i in range(len(E)):
    fc.append(f"[{i}:v]fps={FPS},settb=AVTB,setsar=1,scale=1920:1080,format=yuv420p,setpts=PTS-STARTPTS[s{i}]")
cur = "[s0]"
L = E[0]["slot"]
for i in range(1, len(E)):
    e = E[i]
    nxt = f"[s{i}]"
    lab = f"[v{i}]"
    if e["trans"] in ("cut", "glitch"):
        fc.append(f"{cur}{nxt}concat=n=2:v=1:a=0{lab}")
    else:
        fc.append(f"{cur}{nxt}xfade=transition={e['trans']}:duration={e['td']:.3f}:offset={L - e['td']:.3f}{lab}")
    cur = lab
    L += e["slot"]
d0, d1 = starts[DROP_INDEX], starts[END_DROP_INDEX]
emb = len(E)
fc.append(f"[{emb}:v]fps={FPS},settb=AVTB,setsar=1,trim=duration={TOTAL:.3f},setpts=PTS-STARTPTS,format=gbrp[emb]")
fc.append(f"{cur}format=gbrp[base]")
fc.append(f"[base][emb]blend=all_mode=screen:all_opacity=0.5:enable='between(t,{d0:.2f},{d1:.2f})',format=yuv420p[blend]")
grade = ("colorbalance=rs=-0.02:gs=-0.01:bs=0.04:rh=0.04:gh=0.01:bh=-0.04,"
         "eq=contrast=1.07:saturation=1.06:gamma=0.98,vignette=angle=PI/5,"
         "noise=alls=3:allf=t,"
         "drawbox=x=0:y=0:w=iw:h=138:color=black:t=fill,drawbox=x=0:y=ih-138:w=iw:h=138:color=black:t=fill")
# Impact frames: two blown-out frames on every gunshot in the drop.
imp = []
for i in range(DROP_INDEX, END_DROP_INDEX):
    for at, f, g in E[i]["sounds"]:
        if f.endswith("revolver_shot.wav"):
            imp.append(starts[i] + at)
imp_en = "+".join(f"between(t,{x:.3f},{x + 2.0 / FPS:.3f})" for x in imp) or "0"
# Glitch hits: RGB split on glitch cuts and the drop's first frames.
gl = [starts[i] for i, e in enumerate(E) if e["trans"] == "glitch"] + [starts[DROP_INDEX]]
gl_en = "+".join(f"between(t,{x - 0.02:.3f},{x + 0.12:.3f})" for x in gl)
shk = []
for i in range(DROP_INDEX, END_DROP_INDEX):
    for at, f, g in E[i]["sounds"]:
        if f.endswith(("revolver_shot.wav", "boss_impact.wav", "fork_shockwave.ogg", "foreman_roar.wav")):
            shk.append((starts[i] + at, 0.28 if f.endswith(("fork_shockwave.ogg", "foreman_roar.wav")) else 0.14))
shk_en = "+".join(f"between(t,{x:.3f},{x + d:.3f})" for x, d in shk) or "0"
shake = (f"scale=1980:1114,crop=1920:1080:x='30+({shk_en})*18*sin(t*97)':y='17+({shk_en})*12*cos(t*83)'")
fx_chain = (f"{shake},eq=brightness=0.22:contrast=1.55:saturation=0.35:enable='{imp_en}',"
            f"rgbashift=rh=-14:bh=14:gv=4:enable='{gl_en}',"
            f"rgbashift=rh=-5:bh=5:enable='{imp_en}'")
os.makedirs(f"{WORK}/labels", exist_ok=True)
# Relative: a drive letter's colon breaks ffmpeg's filter syntax.
LBLDIR = os.path.relpath(f"{WORK}/labels").replace("\\", "/")
FONTF = "assets/fonts/BarlowCondensed-SemiBold.ttf"
dt = []
for i, (top, bot) in LBL.items():
    a0 = starts[i] + 0.15
    a1 = starts[i] + E[i]["slot"] - 0.05
    for k, (txt, y, size, col) in enumerate([(top, 52, 40, "0xF0E6D2"), (bot, 1080 - 92, 32, "0xD6AA68")]):
        if not txt:
            continue
        fn = f"{LBLDIR}/{i:02d}_{k}.txt"
        open(fn, "w", encoding="utf-8").write(txt)
        dt.append(f"drawtext=fontfile={FONTF}:textfile='{fn}':x=60:y={y}:fontsize={size}:fontcolor={col}:"
                  f"alpha='min(1,(t-{a0:.3f})*6)':enable='between(t,{a0:.3f},{a1:.3f})'")
d0s, d1s = starts[DROP_INDEX], starts[END_DROP_INDEX]
tcfile = f"{LBLDIR}/tc.txt"
open(tcfile, "w", encoding="utf-8").write("136 BPM // %{pts:hms}")
dt.append(f"drawtext=fontfile={FONTF}:textfile='{tcfile}':expansion=normal:x=w-tw-60:y=1080-92:fontsize=32:fontcolor=0xD6AA68:"
          f"enable='between(t,{d0s:.3f},{d1s:.3f})'")
fc.append(f"[blend]{grade},{fx_chain},{','.join(dt)}[vout]")

# Shots of the xfade timing: xfade offset must sit at the running length minus nothing, since
# each incoming segment already carries its transition lead.

# --------------------------------------------------------------------- audio
def load(path):
    tmp = f"{WORK}/_a.wav"
    run(["ffmpeg", "-v", "error", "-y", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "wav", tmp])
    w = wave.open(tmp)
    a = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768.0
    return a.reshape(-1, 2)


N = int((TOTAL + 1.0) * SR)
music = np.zeros((N, 2), np.float32)
fx = np.zeros((N, 2), np.float32)
vo = np.zeros((N, 2), np.float32)


def place(buf, clip, at, gain_db=0.0, fade_in=0.0, fade_out=0.0, length=None):
    g = 10 ** (gain_db / 20)
    c = clip.copy()
    if length is not None:
        c = c[: int(length * SR)]
    if fade_in > 0:
        k = min(len(c), int(fade_in * SR))
        c[:k] *= np.linspace(0, 1, k)[:, None]
    if fade_out > 0:
        k = min(len(c), int(fade_out * SR))
        c[-k:] *= np.linspace(1, 0, k)[:, None]
    i0 = int(at * SR)
    if i0 < 0:
        c = c[-i0:]
        i0 = 0
    i1 = min(N, i0 + len(c))
    buf[i0:i1] += c[: i1 - i0] * g


A = PROJ + "/audio/"
wind = load(A + "sfx/red_hollow_wind_loop.wav")
place(fx, wind, 0.0, -12, 1.5, 2.0, length=starts[DROP_INDEX])
place(fx, wind, starts[END_DROP_INDEX], -12, 1.0, 2.0)
ash = load(A + "ash_on_the_wind.ogg")
place(music, ash[int(2.0 * SR):], 2.2, -5, 2.0, 1.2, length=starts[DROP_INDEX] - 2.2)
six = load(A + "six_chambers.ogg")
place(music, six[int(21.36 * SR):], starts[DROP_INDEX], -1, 0.0, 0.35, length=starts[END_DROP_INDEX] - starts[DROP_INDEX] + 0.2)
hill = load(A + "boot_hill_rises.ogg")
place(music, hill, starts[END_DROP_INDEX] + 0.8, -7, 2.5, 3.0, length=TOTAL - starts[END_DROP_INDEX] - 0.8)
place(fx, load(A + "sfx/heartbeat_low.wav"), starts[END_DROP_INDEX] + 0.6, -10, 0.5, 1.5, length=starts[LOGO_INDEX] - starts[END_DROP_INDEX])

cache = {}
for i, e in enumerate(E):
    for at, f, g in e["sounds"]:
        if f not in cache:
            cache[f] = load(A + f)
        buf = vo if f.startswith("vo/") else fx
        place(buf, cache[f], starts[i] + at, g)

# Duck the music under every voice line.
env = np.abs(vo).max(1)
k = int(0.25 * SR)
env = np.convolve(env, np.ones(k) / k, "same")
duck = 1.0 - 0.6 * np.clip(env * 12, 0, 1)
mix = music * duck[:, None] + fx + vo * 1.25
peak = np.abs(mix).max()
mix = np.tanh(mix / max(peak, 1e-6) * 1.4) * 0.92
wav = f"{WORK}/mix.wav"
w = wave.open(wav, "wb")
w.setnchannels(2)
w.setsampwidth(2)
w.setframerate(SR)
w.writeframes((mix[: int(TOTAL * SR)] * 32767).astype(np.int16).tobytes())
w.close()

# --------------------------------------------------------------------- final
cmd = ["ffmpeg", "-v", "warning", "-y"] + inputs + ["-i", wav, "-filter_complex", ";".join(fc),
       "-map", "[vout]", "-map", f"{len(E) + 1}:a", "-c:v", "libx264", "-crf", "19", "-preset", "medium",
       "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "256k", "-t", f"{TOTAL:.3f}", "-movflags", "+faststart", OUT]
run(cmd)
print("wrote", OUT)
