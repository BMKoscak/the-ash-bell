"""Writes cut_310.json: the 2:45 trailer, laid on the bar grid of its score (96 BPM, one bar = 2.5 s).

    python tools/trailer/make_cut_310.py          write the cut; says which shots are still stand-ins
Score: 0 whistle | 28.34 march | 48.33 stop | 50.80 theme | 70.80 choir | 93.3 stop | 94.6 lullaby | 120.8 build | 135.8 peak | 155.85 last hit | 157.6 whistle
"""
import json, re
from pathlib import Path
HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
SHOTS = ROOT.parent / "ashbell_build/trailer/shots310"
OLD = ROOT.parent / "ashbell_build/trailer/shots300"
B = 0.625
C, T, A = [], [], []
missing = set()

def clip(at, shot, start=0.5, fx="cut", stand=None, **o):
    if not (SHOTS / f"{shot}.avi").exists():
        missing.add(shot)
        shot = stand or shot
    C.append(dict(at=round(at - .02, 3), shot=shot, **{"in": start}, in_fx=fx, **o))

def black(at):
    C.append(dict(at=round(at - .02, 3), black=True, in_fx="cut", embers=0))

def title(at, dur, text, size=100, slam=True, y=880, back=.7, **o):
    T.append(dict(at=at, **{"for": dur}, text=text, size=size, slam=slam, y=y, back=back if slam else 0, **o))

def say(f, at, db=6, **o):
    A.append([f"vo/{f}.ogg", at, db, dict(bus="voice", **o)])

def sfx(f, at, db=-6, **o):
    A.append([f"sfx/{f}", round(at, 3), db, o])

def fx(name, at, db):
    A.append([f"../tools/trailer/audio/{name}.mp3", round(at, 3), db])

A.append(["../review/score31/score310.wav", 0, 0, dict(bus="music", **{"for": 164.8}, out=1.5)])

# ---- 1. The letter (whistle and one guitar)
clip(0, "w_ride_side", .4, "black", d=1.6, embers=0)
say("prologue_0", .9)
clip(4.1, "w_ride_home", 1.5, "fade", d=.7, embers=0)
say("prologue_1", 4.4)
clip(8.9, "x_mine_mouth", .5, "fade", "mine", d=.6, embers=0)
say("prologue_2", 9.2)
clip(15.0, "w_tower", .5, "fade", d=.5, embers=0)
say("prologue_3", 15.4)
clip(18.0, "w_rope", .8, "fade", d=.5, embers=0)
clip(20.6, "graves", 1.7, "cut", embers=0)
say("prologue_4", 20.9)
sfx("bell_toll.wav", 15.5, -8); sfx("bell_toll.wav", 18.2, -13); sfx("grave_rise.wav", 20.6, -5)
sfx("red_hollow_wind_loop.wav", 0, -15, **{"for": 28, "in": 1, "out": 1})

# ---- 2. The life (snare march)
clip(24.0, "x_mount", .4, "fade", "fp_ride", d=.4, embers=0)
clip(28.34, "x_gallop", 1.0, "flash", "w_ride_front", w=.5)
title(28.5, 2.2, "AN OPEN FRONTIER", 92, False)
clip(30.84, "x_door", .4, "whip", "w_saloon", d=.24)
clip(32.09, "x_loot", -.32, "cut", "w_store", speed=.8)
clip(33.34, "x_street", .6, "whipr", "w_hotel", d=.24)
clip(34.59, "x_dog", .6, "cut", "w_gunsmith")
clip(35.84, "x_bench", .3, "flash", "w_gunsmith", w=.5, z1=1.02)
title(36.0, 4.6, "MAKE THE COLT YOURS", 92, False)
clip(40.84, "x_range", .4, "whip", "fp_draw", d=.24)
clip(42.71, "x_wheel", .4, "cut", "fp_draw")
clip(44.59, "x_bounty", .5, "whipr", "w_depot", d=.24)
clip(46.46, "x_camp", .8, "fade", "spirit", d=.25)
black(48.33)
fx("impact", 48.31, -5)
say("confession_intro_3", 48.36, 6, **{"from": 1.45, "in": .03})
sfx("colt_hammer_cock.wav", 50.42, 2)

# ---- 3. The fight (theme): every bar another way to use six rounds
n = 50.80
for k, (s, i, f, st, o) in enumerate([
    ("fp_open", 9.55, "flash", None, dict(hit=True, w=.6)), ("x_silver", .8, "whip", "fp_open", {}), ("x_powder", .8, "punch", "barrel", {}), ("x_salt", .8, "whipr", "horde", {}),
    ("x_horse_fight", 1.4, "burn", "fp_ride", {}), ("x_train_climb", .3, "whip", "n9_coach", {}), ("n9_fp", 1.4, "cut", None, {}), ("x_vault", .3, "whipr", "fp_mine", {})]):
    clip(n + 2.5 * k, s, i, f, st, **({"d": .26} if f.startswith("whip") else {}), **({"d": .5} if f == "burn" else {}), **o)
title(50.95, 2.1, "ONE REVOLVER", 132)
title(53.4, 2.0, "FOUR KINDS OF ROUNDS", 92)
title(60.9, 2.0, "A FAST HORSE", 110)
title(63.4, 2.0, "A HAUNTED TRAIN", 110)

# ---- 4. The ten (choir): three beats each
NAMES = ["THE CINDER MARSHAL", "THE FOREMAN", "THE UNDERTAKER", "THE DEACON", "THE CANTOR", "THE PRECENTOR", "THE CONDUCTOR", "THE SMELTER", "THE MAYOR", "THE BELLWRIGHT"]
ROMAN = "I II III IV V VI VII VIII IX X".split()
for k in range(10):
    at = 70.80 + 3 * B * k
    half = 2 * B
    clip(at, f"evo{k + 1}", 1.6, ["flash", "whip", "whipr"][k % 3], "v8_smelter" if k == 7 else None, d=.22, hit=True, force=.7)
    clip(at + half, f"fpb{k + 1}", 3.9, "punch")
    title(at + .04, 3 * B - .1, NAMES[k], 82, y=880, back=.8, kicker=ROMAN[k])
clip(89.55, "horde", 1.0, "flash", hit=True)
title(89.6, 2.2, "TEN BOSSES", 150, y=600)
clip(91.43, "x_ash", .6, "whip", "kill", d=.24)
black(93.30)

# ---- 5. The quiet (music box)
clip(94.6, "x_campfire", .5, "fade", "fire_light", d=1.2, embers=.1, gain=.95)
say("b10_i2", 96.4)
clip(98.4, "graves", 4.6, "fade", d=.7, embers=0, speed=.7)
clip(101.3, "w_stair", .5, "fade", d=.8, embers=0, speed=.5)
say("bw_far_1", 103.2)
clip(107.2, "v9_street", 2.0, "fade", d=.8, embers=0)
say("may_3", 107.4, 6, **{"for": 4.35, "out": .12})
clip(113.6, "v10_stair", 1.0, "fade", d=.6, embers=0)
say("bw_taunt_2", 117.9, 4)
clip(117.6, "v10_under", .6, "burn", d=.5, embers=0)
fx("riser", 117.6, -3)

# ---- 6. The build, then everything
seq = [("v10_bell", 2.4, "flash", None), ("n9_tunnel", 2.0, "whip", None), ("v8_yard", 1.5, "burn", None), ("choir_patrol", 1.0, "whipr", None), ("w_duel_eli", 1.0, "cut", None), ("w_duel_fp", 1.0, "punch", None)]
for k, (s, i, f, st) in enumerate(seq):
    clip(120.8 + 2.5 * k, s, i, f, st, d=.5 if f == "burn" else .26, hit=(k == 0))
say("smelter_summon", 125.9, 10); say("may_taunt_0", 130.0, 10)
title(120.95, 2.2, "SOMETHING IS RINGING UNDER THE TOWN", 60, False); T[-1]["back"] = .8
clip(135.8, "x_mount_fight", .5, "flash", "fp_ride", hit=True, w=.7)
title(135.95, 2.2, "TWO ENDINGS", 140)
rush = [("x_powder", 1.6, "barrel"), ("fpb7", 4.6, None), ("x_ladder", .6, "w_stair"), ("fpb10", 5.2, None), ("x_silver", 2.0, "kill"), ("foreman", 1.0, None), ("x_salt", 1.75, "n9_brink"), ("fpb2", 5.0, None),
        ("x_ash", 1.4, "kill"), ("fpb9", 5.2, None), ("x_horse_fight", 3.4, "fp_ride"), ("fpb4", 5.0, None), ("x_vault", 1.05, None), ("fp_mine", 1.5, None)]
at = 138.3
for k, (s, i, st) in enumerate(rush):
    step = 2 * B if k < 10 else B
    clip(at, s, i, ["whip", "cut", "whipr", "punch"][k % 4], st, d=.2)
    at += step
clip(at, "x_last_shot", .4, "flash", "w_duel_fp", hits=[0, B, 2 * B])
black(155.85)
fx("impact", 155.8, 2)
sfx("great_toll.ogg", 155.85, 2, **{"for": 8.5, "out": 3})
for k in range(3):
    sfx("deep_knock.wav", 162.2 + .62 * k, 3)

C.sort(key=lambda c: c["at"])
C[0]["at"] = 0
for a, b in zip(C, C[1:]):
    a["end"] = b["at"]
C[-1]["end"] = 164.9
# Sounds that follow the picture: a whoosh under each whip, a thud on each flash, and the shots as they were fired in the take.
for c in C:
    f = c["in_fx"]
    if f.startswith("whip"): fx("whoosh", c["at"] - .18, -8)
    if f in ("flash", "punch"): fx("impact", c["at"], -6)
    if f == "burn": fx("burn", c["at"] - .05, 2)
    if c.get("black") or c["at"] < 24: continue
    log = next((d / f"{c['shot']}.log" for d in (SHOTS, OLD) if (d / f"{c['shot']}.log").exists()), None)
    ev = re.findall(r"^EV ([\d.]+) (\w+)", log.read_text(errors="ignore"), re.M) if log else []
    for t, name in ev:
        at = c["at"] + float(t) - c["in"]
        if not c["at"] <= at < c["end"] - .05: continue
        for d in ([0] if name == "fire" else [0, .16, .32, .48] if name == "fan" else []):
            sfx("revolver_shot.wav", at + d, -1)
A.sort(key=lambda a: a[1])
out = dict(length=164.9, clips=C, titles=T, logo=dict(at=155.9, off=164.9, line="PLAY IT TONIGHT.  IT IS FREE.", line2="VERSION 3.1  ON ITCH.IO FOR WINDOWS"), audio=A)
(HERE / "cut_310.json").write_text(json.dumps(out, indent=0, ensure_ascii=False), encoding="utf8")
print(len(C), "clips,", len(A), "sounds; still to film:", " ".join(sorted(missing)))
for c in C:
    if not c.get("black") and not any((d / f"{c['shot']}.avi").exists() for d in (SHOTS, OLD)): print("  NO FOOTAGE", c["shot"])
