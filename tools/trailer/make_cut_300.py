"""Writes cut_300.json: the 3.0 trailer, two minutes on a 120 BPM western score (beats fall on .48 and .98)."""
import json
from pathlib import Path
C, T, A = [], [], []
SK = "../tools/trailer/audio/"
BURST = 2.36          # the frame a boss comes apart in the evo shots


def clip(at, shot, i=0.0, fx="cut", **k):
    if shot and shot[:3] in ("evo", "fpb"):
        k.setdefault("gain", .72 if shot in ("evo9", "fpb9", "fpb3", "evo10", "fpb10") else .76)      # fire keeps its colour
    C.append({"at": round(at, 2), **({"shot": shot, "in": round(i, 3)} if shot else {"black": True}), "in_fx": fx, **k})
    if fx in ("whip", "whipr", "whipu"):
        A.append([SK + "whoosh.mp3", round(at - .2, 2), -7])
    if fx == "burn":
        A.append([SK + "burn.mp3", round(at - .05, 2), 3])


def title(at, dur, text, kicker="", slam=False, size=112, y=880, back=0, **k):
    T.append({"at": round(at, 2), "for": dur, "text": text, "size": size, "slam": slam, "y": y, "back": back, **({"kicker": kicker} if kicker else {}), **k})


def vo(at, f, db=5, **k):
    A.append([f"vo/{f}.ogg", at, db, {"bus": "voice", **k}])


def sfx(at, f, db=-4, **k):
    A.append([f"sfx/{f}", round(at, 2), db, k])


def shots(*ts):
    for t in ts:
        sfx(t, "revolver_shot.wav", -5)


def impact(at, db=-2):
    A.append([SK + "impact.mp3", round(at, 2), db])


def word(at, text, size=132, dur=1.8, **k):
    title(at, dur, text, slam=True, size=size, back=.7, **k)
    impact(at - .02)


A.append(["../review/trailer3/trailer_west.ogg", 0, 0, {"bus": "music", "for": 127.4, "out": 1.2}])

# ---- A whistle, a rider, a bell nobody is ringing
sfx(0, "red_hollow_wind_loop.wav", -14, **{"for": 15.2, "in": 1.0, "out": .2})
clip(0, "w_ride_side", .4, "black", d=1.6, z1=1.03, embers=0)
for n in range(30):
    if n % 4 != 3:
        sfx(.3 + n * .145, f"hoof_{n % 5}.wav", -17 + min(n, 6))
vo(.9, "prologue_0")
clip(3.98, "w_ride_home", 1.5, "fade", d=.7, z1=1.02, embers=0)
clip(7.48, "w_tower", .5, "fade", d=.5, z1=1.03, embers=0); sfx(7.7, "bell_toll.wav", -7)
vo(7.6, "prologue_3")
clip(10.28, "w_rope", .8, "fade", d=.5, z1=1.03, embers=0); sfx(10.4, "bell_toll.wav", -13)
clip(12.48, "graves", 1.7, "cut", z1=1.05, embers=0); sfx(12.45, "grave_rise.wav", -5); vo(12.62, "prologue_4")
clip(14.78, None, embers=0); sfx(14.95, "colt_hammer_cock.wav", 2)

# ---- The guitar: the gun, the town, the country
impact(15.46)
clip(15.48, "fp_open", .45, "flash", w=.9, hit=True, z1=1.04)
word(15.6, "ONE REVOLVER", 132, 2.4)
for n in range(3):
    for f, o in (("colt_ejector", .06), ("colt_round_insert", .50), ("colt_cylinder_click", .60)):
        sfx(15.5 + .62 * n + o, f + ".wav", -6)
clip(17.98, "w_gunsmith", .8, "whip", d=.26)
clip(19.48, "w_saloon", 1.6, "flash", w=.5); sfx(19.4, "saloon_doors.ogg", -5)
title(19.6, 3.7, "EVERY DOOR OPENS", size=96)
clip(20.98, "w_hotel", 1.5, "whipr", d=.26)
clip(22.48, "w_store", 2.4, "whip", d=.26)
clip(23.48, "w_nave", 1.2, "burn", d=.5); sfx(23.4, "chapel_door.ogg", -6)
clip(25.48, "w_ride_front", .8, "flash", w=.5)
title(25.6, 2.7, "AN OPEN FRONTIER", size=96)
clip(27.48, "spirit", 2.2, "burn", d=.5)
vo(28.2, "confession_intro_3", 6, **{"from": 1.45, "in": .03})
clip(28.98, "horde", 1.2, "whip", d=.26); sfx(29.0, "husk_groan_1.wav", -8)
clip(30.48, "w_duel_wide", 2.0, "fade", d=.3, embers=0)
clip(31.68, None, embers=0); sfx(31.55, "colt_hammer_cock.wav", 1)

# ---- Full rhythm: ten chapters, two cuts each
NAMES = ["THE ASH BELL", "THE RED VEIN", "LIGHTS IN RED HOLLOW", "CINDER REST", "THE CHOIR", "SANDOVAL'S CONFESSION", "NUMBER NINE", "THE FOUNDRY", "SALTWELL", "THE GREAT BELL"]
ROMAN = "I II III IV V VI VII VIII IX X".split()
PAIRS = [(("fp_open", 9.55), ("fp_open", 10.55)), (("mine", 2.0), ("fp_mine", 1.35)), (("fire_light", 1.75), ("fp_draw", 1.12)), (("ch4_street", 1.4), ("fpb4", 3.95)),
         (("choir_patrol", 2.4), ("fpb5", 3.95)), (("ch6_lamps", 2.4), ("fpb6", 3.95)), (("n9_front", 5.0), ("n9_fp", 4.15)), (("v8_yard", 1.6), ("v8_hall", 2.0)),
         (("v9_street", 1.5), ("fpb9", 3.25)), (("v10_stair", 3.0), ("v10_bell", 2.55))]
for n, (a, b) in enumerate(PAIRS):
    t = 31.98 + 2 * n
    clip(t, *a, "flash", w=.6, hit=True, force=.8)
    clip(t + 1, *b, ["whip", "whipr"][n % 2], d=.2, hits=[.12])
    title(t + .06, 1.86, NAMES[n], kicker="CHAPTER " + ROMAN[n], size=78, y=884, back=.55, slam=True)
    impact(t - .02, -6)
shots(32.03, 32.53, 33.23, 33.4, 33.57, 33.74, 35.1, 35.25, 35.4, 35.55, 37.07, 37.67, 39.08, 39.48, 41.08, 41.48, 43.08, 43.48, 45.1, 45.3, 45.5)
sfx(43.95, "train_whistle.ogg", -8, **{"for": 1.6, "out": .4}); sfx(49.05, "revolver_shot.wav", -5); sfx(49.45, "revolver_shot.wav", -5)
sfx(51.02, "great_toll.ogg", -4, **{"for": 3.0, "out": 1.2})

# ---- The train, and the ride
impact(51.96)
clip(51.98, "n9_coach", 5.1, "flash", w=.7, hit=True, hits=[.8]); shots(52.08, 52.78, 53.48)
word(52.05, "A HAUNTED TRAIN", 116, 1.9)
clip(53.98, "n9_tunnel", 5.2, "whip", d=.22, shake=1.4); sfx(53.9, "train_tunnel.ogg", -9, **{"for": 1.6, "out": .4})
clip(55.48, "n9_brink", 4.6, "whipr", d=.22, shake=1.2)
clip(56.98, "fp_ride", 1.33, "flash", w=.6, hit=True, hits=[.15]); shots(57.15, 58.55); sfx(57.0, "horse_neigh.wav", -9)
word(57.05, "A FAST HORSE", 116, 1.8)
clip(58.98, "win_ride", 2.72, "whip", d=.22, hits=[.18], embers=.05); shots(59.16)
clip(59.98, "w_ride_side", 3.0, "whipr", d=.22)
clip(60.98, "win_horde", 1.8, "flash", w=.6, hit=True, embers=.05); sfx(61.0, "husk_attack.wav", -5)
clip(61.98, "win_sleigh", 3.2, "burn", d=.4, embers=0)
clip(62.98, "kill", .8, "punch", hit=True); shots(63.08, 63.68); sfx(63.72, "headshot_crack.ogg", -5)

# ---- The trumpet: ten bosses, a bar and a half to every two of them
BOSS = [("THE CINDER MARSHAL", "evo1", BURST - .5), ("THE FOREMAN", "evo2", BURST - .5), ("THE UNDERTAKER", "evo3", BURST - .5), ("THE DEACON", "evo4", BURST - .5), ("THE CANTOR", "cantor_fork", .8),
        ("THE PRECENTOR", "evo6", BURST - .5), ("THE CONDUCTOR", "n9_vail_close", .8), ("THE SMELTER", "evo8", BURST - .5), ("THE MAYOR", "evo9", BURST - .5), ("THE BELLWRIGHT", "v10_boss", 1.0)]
SND = ["fire_pillar.ogg", "foreman_roar.wav", "thunder.ogg", "fire_pillar.ogg", "fork_shockwave.ogg", "thunder.ogg", "train_whistle.ogg", "fire_pillar.ogg", "fire_pillar.ogg", "great_toll.ogg"]
for n, (nm, s, i) in enumerate(BOSS):
    t = 63.98 + 1.5 * n
    clip(t, s, i, ["flash", "whip", "punch", "whipr", "flash", "whip", "burn", "punch", "flash", "burn"][n], w=.7, d=.24, hit=n % 3 == 0, hits=[.5], force=1.3)
    title(t + .05, 1.4, nm, kicker=ROMAN[n], size=84, slam=True, back=.8)
    impact(t - .02, -5)
    sfx(t + (0 if n in (1, 6, 9) else .48), SND[n], -7, **({"for": 1.5, "out": .4} if n in (6, 9) else {}))
clip(78.98, None, fx="flash", w=1.2, embers=.5)
word(79.0, "TEN BOSSES", 150, .98, y=600)

# ---- Everything stops. Two men and one street.
sfx(79.98, "red_hollow_wind_loop.wav", -12, **{"for": 4.3, "in": .2, "out": .05})
sfx(80.2, "heartbeat_low.wav", -4, **{"for": 4.0, "out": .1})
clip(79.98, "w_duel_wide", 1.0, "cut", z1=1.06, embers=0)
clip(81.48, "w_duel_eli", .8, "cut", z1=1.08, embers=0, gain=.82)
clip(82.68, "w_duel_foe", .8, "cut", z1=1.10, embers=0, gain=.85)
vo(79.95, "undertaker_reveal_1", 6)
clip(84.0, None, embers=0); sfx(84.05, "colt_hammer_cock.wav", 3)
clip(84.48, "w_duel_fp", 1.58, "flash", w=1.3, hit=True, force=1.8, hits=[.68]); shots(84.5, 85.18); sfx(84.6, "fire_pillar.ogg", -5)
clip(85.98, "fpb3", 3.95, "whip", d=.2, hits=[.4]); shots(86.03, 86.43)

# ---- The road under the chapel
sfx(86.98, "deep_knock.wav", 0)
clip(86.98, "w_slab", 1.6, "burn", d=.4, embers=.05); sfx(87.0, "slab_grind.ogg", -3, **{"for": 3.2, "out": .8})
vo(87.1, "crypt_opens_0", 6)
clip(90.48, "w_stair", 1.4, "fade", d=.4, z1=1.02, embers=.05); vo(90.9, "crypt_opens_1", 6)
clip(94.48, "w_crypt", 5.2, "fade", d=.4, embers=.05)
title(94.6, 2.4, "SOMETHING IS RINGING UNDER THE TOWN", size=58)
clip(97.48, "v9_mayor", 2.9, "flash", w=.5, embers=0); vo(97.6, "may_6", 6)
impact(100.96, 0); sfx(100.98, "great_toll.ogg", -1, **{"for": 4, "out": 1.6})
clip(100.98, "v10_under", 2.2, "flash", hit=True, force=1.5, w=.8)
clip(102.98, "v10_boss", 3.6, "burn", d=.4)
word(101.05, "TWO ENDINGS", 140, 2.2)

# ---- Down to the wire
FAST = [("fpb1", 3.95, "punch"), ("fpb7", 3.95, "whip"), ("fp_mine", 1.35, "flash"), ("fpb8", 3.95, "whipr"), ("undertaker", 3.9, "whip")]
for n, (s, i, fx) in enumerate(FAST):
    t = 104.48 + n
    clip(t, s, i, fx, d=.18, w=.6, hit=fx in ("punch", "flash"), hits=[.5])
    if s[:2] == "fp":
        shots(t + .05, t + .5)
HALF = [("fpb2", 4.78, "punch"), ("evo2", BURST, "flash"), ("cantor_fork", 1.0, "whipr"), ("fpb9", 3.3, "punch"), ("marshal", 5.0, "flash"), ("n9_fp", 4.3, "punch"),
        ("w_ride_front", 2.6, "whip"), ("evo5", BURST, "punch"), ("rise_close", 1.5, "flash"), ("fpb5", 4.7, "whip"), ("ch6_precentor", 4.4, "whipr"), ("fpb10", 3.9, "punch")]
for n, (s, i, fx) in enumerate(HALF):
    t = 109.48 + .5 * n
    clip(t, s, i, fx, d=.16, hit=fx in ("punch", "flash"), w=.5)
    if s.startswith(("fpb", "n9_fp")):
        shots(t + .04, t + .28)
A.append([SK + "riser.mp3", 114.3, -2])
for n, (s, i) in enumerate([("evo3", BURST), ("w_duel_eli", 2.0), ("fpb7", 4.75), ("evo8", BURST), ("w_duel_foe", 2.0), ("evo1", BURST), ("evo10", BURST), ("v10_under", 2.25)]):
    clip(115.48 + .25 * n, s, i, "flash", w=.6, hit=True, force=1.4)
    if n % 2 == 0:
        sfx(115.48 + .25 * n, "revolver_shot.wav", -4)
LOGO, OFF, LENGTH = 117.48, 126.3, 127.6
clip(LOGO, None, fx="flash", w=1.5, hit=True, embers=.9)
impact(LOGO, 2); sfx(LOGO, "great_toll.ogg", 2, **{"for": 7.0, "out": 3}); sfx(LOGO + .07, "fire_ignite.wav", -5)
for n in range(3):            # three knocks, and nothing after them
    sfx(124.4 + .62 * n, "deep_knock.wav", 4)
clip(OFF, None, embers=0)

for a, b in zip(C, C[1:] + [{"at": LENGTH}]):
    a["end"] = b["at"]
    assert a["end"] > a["at"], a
json.dump({"length": LENGTH, "clips": C, "titles": T, "logo": {"at": LOGO, "off": OFF, "line": "PLAY IT TONIGHT.  IT IS FREE.", "line2": "VERSION 3.0  ON ITCH.IO FOR WINDOWS"}, "audio": A},
          open(Path(__file__).with_name("cut_300.json"), "w", encoding="utf8"), indent=1)
print(len(C), "clips", len(T), "titles", len(A), "sounds")
print("NEED", *sorted({c["shot"] for c in C if c.get("shot")}))
