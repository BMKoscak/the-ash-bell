"""Writes cut_210.json: the 2.1 trailer on a 100 BPM grid (a beat is 0.6 s; the score's big hits are 9.6 s apart)."""
import json
from pathlib import Path
C, T, A = [], [], []
SK = "../tools/trailer/audio/"


def clip(at, shot, i=0.0, fx="cut", **k):
    if shot and shot[:3] in ("evo", "fpb"):
        k.setdefault("gain", .72 if shot in ("evo9", "fpb9", "fpb3", "evo10", "fpb10") else .76)      # fire keeps its colour
    C.append({"at": round(at, 2), **({"shot": shot, "in": i} if shot else {"black": True}), "in_fx": fx, **k})
    if fx in ("whip", "whipr", "whipu"):
        A.append([SK + "whoosh.mp3", round(at - .2, 2), -4])
    if fx == "burn":
        A.append([SK + "burn.mp3", round(at - .05, 2), 7])


def title(at, dur, text, kicker="", slam=False, size=112, y=880, back=0):
    T.append({"at": at, "for": dur, "text": text, "size": size, "slam": slam, "y": y, "back": back, **({"kicker": kicker} if kicker else {})})


def vo(at, f, db=4, **k):
    A.append([f"vo/{f}.ogg", at, db, {"bus": "voice", **k}])


def sfx(at, f, db=-4, **k):
    A.append([f"sfx/{f}", round(at, 2), db, k])


def shots(*ts):
    for t in ts:
        sfx(t, "revolver_shot.wav", -4)


def impact(at, db=0):
    A.append([SK + "impact.mp3", at, db])


def fight(at, shot, fx="punch"):
    """Down the barrel: marks on the floor, two rounds, and the ground goes up on the beat."""
    clip(at, shot, 4.2, fx, hit=fx == "punch", hits=[.6], **({"d": .2} if fx == "whip" else {}))
    shots(at + .2, at + .6)
    sfx(at + .52, "fire_pillar.ogg", -4)


def word(at, text, size=150, dur=1.7):
    title(at, dur, text, slam=True, size=size, back=.7)
    impact(at - .02, 0)


BURST = 2.36          # the frame a boss comes apart in the evo shots

# Six rounds
A.append([SK + "score3.mp3", 0, -1.0, {"bus": "music", "for": 49.4, "out": 1.0}])
sfx(0, "red_hollow_wind_loop.wav", -13, **{"for": 9.0, "in": 1.0, "out": .1})
clip(0, "fp_open", .5, "black", d=1.4, z1=1.03, embers=0)
for n in range(5):            # each empty out, each round in, one click of the cylinder
    for f, o in (("colt_ejector", .06), ("colt_round_insert", .50), ("colt_cylinder_click", .60)):
        if .06 + .62 * n + o - .06 < 2.95:
            sfx(.62 * n + o, f + ".wav", -5)
A.append([SK + "vo_bell.mp3", .55, 5, {"bus": "voice"}])
clip(3.0, "bell", 1.0, "fade", d=.5, z1=1.03, embers=0)
clip(4.2, "graves", 1.9, "cut", z1=1.04, embers=0); sfx(4.15, "grave_rise.wav", -5)
sfx(5.98, "husk_groan_1.wav", -9)
sfx(8.55, "colt_hammer_cock.wav", 2)
clip(5.98, "fp_open", 5.6, "cut", z1=1.05, embers=0, speed=.8)
A.append([SK + "vo_six.mp3", 5.95, 5, {"bus": "voice"}])
A.append([SK + "riser2.mp3", 7.45, -5])
clip(9.36, None, embers=0)
# DRAW
word(9.58, "DRAW")
clip(9.58, "fp_open", 9.6, "flash", hit=True, force=1.6, hits=[.5], w=1.1); shots(9.6, 10.1)
clip(10.78, "kill", .8, "punch", hit=True); shots(10.88, 11.48); sfx(11.5, "headshot_crack.ogg", -4)
clip(11.98, "fp_mine", 1.3, "whip", d=.22); shots(12.1, 12.35, 12.6)
clip(13.18, "fp_draw", 1.0, "flash", w=.6, hit=True, hits=[.8]); shots(13.38, 13.98)
# RIDE
word(14.38, "RIDE")
clip(14.38, "win_ride", 1.35, "flash", w=.7, hit=True, embers=.05); sfx(14.4, "horse_neigh.wav", -8); shots(14.53, 15.93)
clip(16.78, "horse_ride", 1.5, "whip", d=.24)
clip(17.98, "n9_front", 5.0, "punch", hit=True, shake=2); sfx(17.95, "train_whistle.ogg", -6, **{"for": 1.4, "out": .4})
# HUNT
word(19.18, "HUNT")
clip(19.18, "spirit", 2.2, "burn", d=.5)
clip(20.38, "choir_patrol", 2.4, "whip", d=.24)
clip(21.58, "ch4_street", 1.4, "burn", d=.4)
clip(22.78, "n9_coach", 5.1, "flash", w=.5, hit=True, hits=[.8]); shots(22.88, 23.58)
# SURVIVE
word(23.98, "SURVIVE")
clip(23.98, "horde", 1.6, "flash", w=.7, hit=True); sfx(24.0, "husk_attack.wav", -4)
clip(25.18, "win_horde", 1.8, "whipr", d=.22, embers=.05); sfx(25.2, "husk_groan_1.wav", -3)
clip(26.38, "n9_tunnel", 5.2, "whip", d=.22, shake=1.6); sfx(26.3, "train_tunnel.ogg", -8, **{"for": 1.4, "out": .3})
A.append([SK + "riser.mp3", 26.6, -3])
clip(27.58, "evo8", BURST - 1.2, "whipr", d=.24); sfx(27.58, "boss_change.ogg", -3)
# Ten bosses
impact(28.78, 1); sfx(28.78, "fire_pillar.ogg", -2)
clip(28.78, "evo8", BURST, "flash", hit=True, force=1.7, w=1.0); title(28.95, 1.6, "TEN BOSSES", slam=True, size=132, back=.85)
clip(30.58, "fpb8", 4.35, "punch", hit=True); shots(30.63)
clip(31.18, "n9_vail_close", .8, "whip", d=.24); vo(31.3, "vail_tickets", 5)
clip(33.58, "evo7", BURST, "flash", hit=True, force=1.3); title(33.7, 1.65, "HURT THEM", slam=True, size=132, back=.85); sfx(33.6, "fire_pillar.ogg", -4)
fight(34.78, "fpb7")
clip(35.98, "evo3", BURST, "flash", hit=True, force=1.4); title(36.1, 1.9, "THEY GET WORSE", slam=True, size=124, back=.85); sfx(36.0, "thunder.ogg", -4)
fight(37.18, "fpb1")
clip(38.38, "evo4", BURST, "whipr", d=.2, hits=[.1], force=1.2); sfx(38.4, "fire_pillar.ogg", -4)
clip(39.58, "foreman", .9, "whip", d=.22); sfx(39.6, "foreman_roar.wav", -3)
clip(40.78, "evo5", BURST, "punch", hit=True); sfx(40.78, "fork_shockwave.ogg", -9)
fight(41.98, "fpb3")
clip(43.18, "evo6", BURST, "flash", w=.6, hit=True, force=1.2); sfx(43.2, "thunder.ogg", -5)
fight(44.38, "fpb4", "whip")
clip(45.58, "evo2", BURST, "whipr", d=.2, hits=[.1]); sfx(45.6, "fire_pillar.ogg", -4)
clip(46.78, "evo1", BURST - .6, "whip", d=.2, hits=[.6], force=1.4); sfx(47.38, "fire_pillar.ogg", -3)
# Everything stops
impact(47.98, -1)
A.append(["saltwell_waltz.ogg", 48.6, -11, {"bus": "music", "from": 1.0, "for": 8.5, "in": .8, "out": .08}])
sfx(47.98, "red_hollow_wind_loop.wav", -15, **{"for": 9.1, "in": .4, "out": .1})
clip(47.98, "win_tree", 1.6, "flash", w=.5, embers=0, z1=1.03)
clip(50.38, "win_sleigh", 3.2, "fade", d=.6, embers=0, z1=1.03)
clip(52.18, "v9_street", 1.5, "fade", d=.6, embers=0, z1=1.02)
clip(54.58, "v9_mayor", 3.0, "fade", d=.4, embers=0, z1=1.04); vo(54.75, "may_6", 5)
clip(57.1, None, embers=0)
# And it all comes back
A.append([SK + "score3.mp3", 57.3, -1.0, {"bus": "music", "from": 57.3, "for": 25.2, "in": .02, "out": .6}])
impact(57.58, 2); sfx(57.58, "fire_pillar.ogg", 0)
clip(57.58, "evo9", BURST, "flash", hit=True, force=1.9, w=1.2)
clip(59.38, "fpb9", 6.3, "punch", hit=True); shots(59.42)
word(59.98, "TEN CHAPTERS", 132, 2.6)
for n, (s, i, fx) in enumerate([("aerial", 1.6, "flash"), ("mine", 2.0, "whip"), ("fire_light", 1.7, "whipr"), ("v8_yard", 1.6, "whip"), ("ch6_lamps", 2.4, "whipr"),
        ("n9_brink", 4.6, "whip"), ("v8_hall", 2.0, "whipr"), ("v10_stair", 3.0, "whipu")]):
    clip(59.98 + .6 * n, s, i, fx, d=.18, w=.6)
# The Great Bell
impact(64.78, 1); sfx(64.78, "great_toll.ogg", 0, **{"for": 5, "out": 2})
clip(64.78, "v10_under", 2.25, "flash", hit=True, force=1.6, w=.8); title(65.0, 1.9, "THE GREAT BELL", slam=True, size=116, back=.7)
clip(67.18, "v10_boss", .5, "burn", d=.4); vo(67.3, "bw_summon", 4, room=1)
clip(69.58, "evo10", BURST - .6, "whip", d=.24, hits=[.6]); sfx(70.18, "fire_pillar.ogg", -1)
clip(71.38, "fpb10", 3.9, "punch", hit=True, hits=[.6]); sfx(71.9, "fire_pillar.ogg", -3)
clip(72.58, "fp_ride", 1.35, "whip", d=.22, hits=[.15]); shots(72.73)
clip(73.78, "win_colt", 1.5, "burn", d=.4, embers=.1); title(74.0, 1.5, "ONE REVOLVER", slam=True, size=132, back=.7)
# Down to the wire: a cut a beat, then a cut a half beat
impact(75.58, -1)
for n, (s, i, fx) in enumerate([("fpb2", 4.78, "punch"), ("undertaker", 3.9, "whip"), ("n9_fp", 4.3, "punch"), ("evo8", 2.7, "punch"),
        ("cantor_fork", 1.0, "whipr"), ("fpb9", 3.3, "punch"), ("rise_close", 1.5, "flash"), ("fpb5", 4.7, "whip")]):
    t = 75.58 + .6 * n
    clip(t, s, i, fx, d=.16, hit=fx in ("punch", "flash"), w=.5)
    if s.startswith(("fpb", "n9_fp")):
        shots(t + .04, t + .3)
A.append([SK + "riser.mp3", 78.4, 0])
for n, (s, i) in enumerate([("evo3", BURST), ("fpb7", 4.75), ("evo1", BURST), ("v10_under", 2.25)]):
    clip(80.38 + .3 * n, s, i, "flash", w=.7, hit=True, force=1.4)
    sfx(80.38 + .3 * n, "revolver_shot.wav", -3)
clip(81.58, None, fx="flash", w=1.5, hit=True, embers=.9)
impact(81.58, 3); sfx(81.58, "great_toll.ogg", 3, **{"for": 7.0, "out": 3}); sfx(81.65, "fire_ignite.wav", -5)
A.append([SK + "vo_ride.mp3", 84.7, 6, {"bus": "voice"}])
# His last word
OFF = 88.6
shots(OFF)
clip(OFF, None, fx="flash", w=1.6, embers=0)

LENGTH = 89.6
for a, b in zip(C, C[1:] + [{"at": LENGTH}]):
    a["end"] = b["at"]
json.dump({"length": LENGTH, "clips": C, "titles": T, "logo": {"at": 81.58, "off": OFF, "line": "PLAY IT TONIGHT.  IT IS FREE.", "line2": "VERSION 2.1  ON ITCH.IO FOR WINDOWS"}, "audio": A},
          open(Path(__file__).with_name("cut_210.json"), "w", encoding="utf8"), indent=1)
print(len(C), "clips", len(T), "titles", len(A), "sounds")
print("NEED", *sorted({c["shot"] for c in C if c.get("shot")}))
