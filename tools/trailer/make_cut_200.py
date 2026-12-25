"""Writes cut_200.json: the 2.0 trailer on a 100 BPM grid (a beat is 0.6 s; the score's big hits are 9.6 s apart)."""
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


BURST = 2.36          # the frame a boss comes apart in the evo shots

# The stair
A.append([SK + "score2.mp3", 0, -1.5, {"bus": "music", "for": 47.98, "out": .12}])
sfx(0, "cavern_loop.ogg", -12, **{"for": 9.6, "in": 1.0, "out": .3})
clip(0, "v10_stair", .3, "black", d=1.6, z1=1.03, embers=0, speed=.9)
vo(1.1, "b10_i1", 4)
clip(5.38, "v10_bell", 4.7, "fade", d=.7, z1=1.03, embers=0, speed=.62)
vo(7.0, "bw_taunt_2", 1, room=1)
A.append([SK + "riser2.mp3", 7.45, -4])
impact(9.58, 0); sfx(9.58, "great_toll.ogg", 0, **{"for": 5.5, "out": 2.5})
clip(9.58, "v10_under", 2.25, "flash", hit=True, force=1.6, w=.8)
# Where we are
clip(11.98, "aerial", 1.0, "burn", d=.6); title(12.3, 2.0, "RED HOLLOW", "ARIZONA TERRITORY  1891")
clip(14.38, "rise_close", 1.4, "flash", w=.5, hit=True, force=.6); sfx(14.3, "grave_rise.wav", -3)
clip(15.58, "marshal", 2.4, "whip", d=.26)
clip(16.78, "horse_ride", 1.5, "whip", d=.26); sfx(16.8, "horse_neigh.wav", -8)
clip(17.98, "n9_front", 5.0, "punch", hit=True, shake=2); sfx(17.95, "train_whistle.ogg", -6, **{"for": 1.6, "out": .4})
# The foundry
impact(19.18, 0)
clip(19.18, "v8_yard", 1.2, "flash", w=.7, hit=True); title(19.5, 2.1, "THE FOUNDRY", "CHAPTER VIII", back=.6)
vo(19.5, "f8_intro_3", 4, **{"for": 1.7, "out": .1})
clip(21.58, "v8_hall", 1.5, "burn", d=.5); sfx(21.5, "foundry_loop.ogg", -9, **{"for": 9, "in": .3, "out": .5})
clip(23.98, "v8_smelter", .4, "whipr", d=.26); vo(24.1, "smelter_reveal", 5)
clip(26.98, "evo8", BURST - 1.8, "whip", d=.26); sfx(26.98, "boss_change.ogg", -3)
A.append([SK + "riser.mp3", 26.6, -3])
# They get worse
impact(28.78, 1); sfx(28.78, "fire_pillar.ogg", -2)
clip(28.78, "evo8", BURST, "flash", hit=True, force=1.7, w=1.0); title(29.0, 1.6, "TEN BOSSES", slam=True, size=132, back=.85)
fight(30.58, "fpb8")
clip(31.78, "evo1", BURST - .6, "whip", d=.24, hits=[.6]); sfx(32.38, "fire_pillar.ogg", -4)
clip(33.58, "evo3", BURST, "flash", hit=True, force=1.3); title(33.7, 1.65, "THEY GET WORSE", slam=True, size=124, back=.85); sfx(33.6, "thunder.ogg", -4)
fight(35.38, "fpb1")
clip(36.58, "evo7", BURST, "whipr", d=.22, hits=[.1]); sfx(36.65, "fire_pillar.ogg", -5)
clip(37.78, "evo5", BURST, "punch", hit=True); sfx(37.78, "fork_shockwave.ogg", -10)
# Ten chapters
impact(38.38, 0)
clip(38.38, "fp_street", 1.0, "flash", w=.8, hit=True); title(38.5, 1.6, "TEN CHAPTERS", slam=True, size=132, back=.6); shots(38.55, 39.35)
clip(39.58, "foreman", .9, "whip", d=.22); sfx(39.6, "foreman_roar.wav", -3)
clip(40.78, "ch4_street", 1.4, "burn", d=.4)
clip(41.98, "ch6_lamps", 2.0, "flash", w=.5, hit=True)
clip(43.18, "n9_tunnel", 5.2, "whip", d=.22, shake=1.6); sfx(43.1, "train_tunnel.ogg", -8, **{"for": 1.4, "out": .3})
clip(44.38, "win_horde", 1.8, "whipr", d=.22, embers=.05); sfx(44.4, "husk_groan_1.wav", -3)
clip(45.58, "kill", .8, "punch", hit=True); shots(45.68, 46.28); sfx(46.3, "headshot_crack.ogg", -4)
clip(46.78, "evo4", BURST, "flash", w=.6, hit=True, force=1.2); sfx(46.8, "fire_pillar.ogg", -4)
# Saltwell: everything stops
A.append(["saltwell_waltz.ogg", 47.98, -13, {"bus": "music", "from": 1.0, "for": 7.18, "in": .15, "out": .06}])
sfx(47.98, "red_hollow_wind_loop.wav", -15, **{"for": 7.1, "in": .2, "out": .1})
clip(47.98, "v9_street", 1.5, "cut", embers=0, z1=1.02); title(49.2, 2.2, "SALTWELL", "CHAPTER IX", back=.75)
vo(48.6, "may_1", 3, **{"for": 2.15, "out": .15})
clip(51.58, "v9_mayor", 3.1, "fade", d=.4, embers=0, z1=1.03)
vo(51.75, "may_6", 5)
# And it all comes back
A.append([SK + "score2.mp3", 55.18, -1.0, {"bus": "music", "from": 57.58, "for": 26.4, "out": .1}])
impact(55.18, 2); sfx(55.18, "fire_pillar.ogg", 0)
clip(55.18, "evo9", BURST, "flash", hit=True, force=1.9, w=1.2)
clip(56.98, "fpb9", 4.05, "punch", hit=True, hits=[.6]); sfx(57.5, "fire_pillar.ogg", -3)
clip(58.18, "horde", 1.6, "whip", d=.22); sfx(58.2, "husk_attack.wav", -5)
fight(59.38, "fpb3")
clip(60.58, "n9_vail_close", .8, "flash", w=.6, hit=True)
clip(61.78, "evo2", BURST, "whipr", d=.22, hits=[.1]); sfx(61.85, "fire_pillar.ogg", -4)
fight(62.98, "fpb4")
# The Great Bell
impact(64.78, 1); sfx(64.78, "great_toll.ogg", 0, **{"for": 5, "out": 2})
clip(64.78, "v10_bell", 4.2, "flash", hit=True, force=1.6, w=.8); title(65.1, 2.0, "THE GREAT BELL", "CHAPTER X", back=.6)
clip(67.18, "v10_boss", .5, "burn", d=.4); vo(67.3, "bw_summon", 4, room=1)
clip(69.58, "evo10", BURST - .6, "whip", d=.24, hits=[.6]); sfx(70.18, "fire_pillar.ogg", -1)
clip(71.38, "fpb10", 3.9, "punch", hit=True, hits=[.9]); sfx(72.25, "fire_pillar.ogg", -3)
fight(72.58, "fpb7", "whip")
clip(73.78, "evo6", BURST, "flash", w=.6, hit=True); sfx(73.8, "thunder.ogg", -5)
# Down to the wire: a cut a beat
impact(74.98, -1)
for n, (s, i, fx) in enumerate([("fpb2", 4.78, "punch"), ("undertaker", 3.9, "whip"), ("evo8", 2.7, "punch"), ("n9_fp", 4.3, "punch"), ("cantor_fork", 1.0, "whipr"),
        ("fpb9", 6.35, "punch"), ("evo1", BURST, "flash"), ("fpb5", 4.7, "whip"), ("fpb4", 7.35, "punch")]):
    t = 74.98 + .6 * n
    clip(t, s, i, fx, d=.16, hit=fx in ("punch", "flash"), w=.5)
    if s.startswith(("fpb", "n9_fp")):
        shots(t + .04, t + .3)
A.append([SK + "riser.mp3", 78.4, 0])
clip(80.38, "v10_under", 1.7, "flash", w=.7, hit=True, hits=[.55], force=1.5, shake=1.5)
clip(81.58, None, fx="flash", w=1.5, hit=True, embers=.9)
impact(81.58, 3); sfx(81.58, "great_toll.ogg", 3, **{"for": 7.2, "out": 3}); sfx(81.65, "fire_ignite.wav", -5)

LENGTH = 88.8
for a, b in zip(C, C[1:] + [{"at": LENGTH}]):
    a["end"] = b["at"]
json.dump({"length": LENGTH, "clips": C, "titles": T, "logo": {"at": 81.58, "line": "THE STORY ENDS HERE", "line2": "VERSION 2.0  FREE ON ITCH.IO FOR WINDOWS"}, "audio": A},
          open(Path(__file__).with_name("cut_200.json"), "w", encoding="utf8"), indent=1)
print(len(C), "clips", len(T), "titles", len(A), "sounds")
