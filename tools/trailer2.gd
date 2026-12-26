extends Node
## Trailer shot recorder, take two: keyframed cameras, staged events (graves opening, fires
## lit, bosses moving, the revolver firing in first person) and no HUD. Record muted with the
## movie writer so every frame renders at a fixed rate:
##   Godot --audio-driver Dummy --path . --write-movie shot.avi --fixed-fps 30 \
##     --resolution 1920x1080 res://tools/trailer2.tscn -- <shot>
## Recording that matters starts at the "ROLL frame N" print; trim the frames before it.

const S := {
	# A slow push down Main Street after dark, the dead standing in it, every lamp out.
	"dark_street": {"ch": 3, "len": 8.0, "husks": "freeze",
		"cam": [[0.0, Vector3(0.6, 1.5, 25), Vector3(0, 1.6, -20), 44.0], [8.0, Vector3(0.2, 1.45, 14), Vector3(0, 1.7, -20), 40.0]]},
	# Ground level: a hand breaks the street and a husk hauls itself upright.
	"rise_close": {"ch": 1, "len": 7.0, "husks": "hide", "bait": Vector3(2.6, 0, 14),
		"cam": [[0.0, Vector3(1.9, 0.35, 9.4), Vector3(0, 0.4, 7.6), 38.0], [7.0, Vector3(1.6, 0.9, 9.9), Vector3(0, 1.45, 7.8), 36.0]],
		"ev": [[0.6, "rise", [Vector3(0, 0, 7.6)], true]]},
	# Boot Hill wakes: four graves open at once under the BOOT HILL board.
	"graves": {"ch": 1, "len": 8.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(-7.5, 1.1, -30.5), Vector3(-12, 0.6, -35), 40.0], [8.0, Vector3(-8.6, 1.8, -31.5), Vector3(-12.5, 1.0, -36), 44.0]],
		"ev": [[0.8, "rise_graves", 5]]},
	# A signal fire catching: the flame, then the street lamps coming back down the row.
	"fire_light": {"ch": 3, "len": 7.0, "husks": "freeze",
		"cam": [[0.0, Vector3(-1.2, 2.0, 11.5), Vector3(-4.2, 2.4, 8.5), 34.0], [7.0, Vector3(-0.4, 1.6, 13.5), Vector3(-4.2, 2.6, 8.5), 42.0]],
		"ev": [[1.4, "light", 0]]},
	# The horde: low wide lens, the dead coming straight down the street at the lens.
	"horde": {"ch": 1, "len": 7.0, "husks": "hunt", "bait": Vector3(0.3, 0, 19.5),
		"extra": [Vector3(-2, 0, 8), Vector3(2.5, 0, 6), Vector3(-0.5, 0, 4), Vector3(3.5, 0, 1), Vector3(-3.5, 0, 2), Vector3(1, 0, -1)],
		"cam": [[0.0, Vector3(0.6, 0.55, 18.5), Vector3(0, 1.3, 2), 50.0], [7.0, Vector3(0.6, 0.5, 19.2), Vector3(0, 1.4, 2), 54.0]]},
	# First person: the revolver works the street.
	"fp_street": {"ch": 1, "len": 9.0, "husks": "hunt", "fp": true, "bait": Vector3(0, 0, 16),
		"extra": [Vector3(-2.5, 0, 6), Vector3(2.0, 0, 4), Vector3(0.5, 0, 1)],
		"ev": [[1.2, "fire"], [2.0, "fire"], [2.9, "fire"], [4.2, "fan"], [6.6, "fire"], [7.4, "fire"]]},
	# The hero shot: the Colt turned over in the lamplight.
	"inspect": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(-5.2, 0, 6.2), "aim_at": Vector3(-5.6, 1.2, 4.0),
		"ev": [[0.5, "inspect"]]},
	# Fanning the hammer in the mine: muzzle flashes light the drift.
	"fp_mine": {"ch": 2, "len": 7.0, "husks": "hunt", "fp": true, "bait": Vector3(0, 0, 18),
		"extra": [Vector3(-0.8, 0, 9), Vector3(0.9, 0, 7)],
		"ev": [[1.4, "fan"], [4.4, "fire"], [5.2, "fire"]]},
	# The Cinder Marshal steps out of the dust toward a low lens.
	"marshal": {"ch": 1, "len": 7.0, "husks": "hide", "bait": Vector3(0, 0, 14),
		"boss_at": Vector3(0, 0, -8), "boss_to": Vector3(0, 0, -2.5),
		"cam": [[0.0, Vector3(0.5, 0.7, 3.5), Vector3(0, 1.6, -6), 34.0], [7.0, Vector3(0.4, 0.8, 2.6), Vector3(0, 1.8, -3), 30.0]],
		"ev": [[0.0, "boss_walk", 5.0], [5.1, "anim", "taunt"]]},
	# The Foreman's roar under his lamp.
	"foreman": {"ch": 2, "len": 6.0, "husks": "hide", "bait": Vector3(0, 0, 30),
		"cam": [[0.0, "bossf+0.9,1.0,3.4", "boss+0,1.9,0", 40.0], [6.0, "bossf+0.6,1.2,2.5", "boss+0,2.0,0", 34.0]],
		"ev": [[0.8, "anim", "taunt"]]},
	# The Undertaker straightens up from a grave and calls the dead out of it.
	"undertaker": {"ch": 3, "len": 8.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, "bossf+1.2,1.2,4.6", "boss+0,1.5,0", 38.0], [8.0, "bossf+0.7,1.4,3.0", "boss+0,1.8,0", 32.0]],
		"ev": [[1.0, "anim", "taunt"], [4.2, "anim", "summon"], [4.4, "summon"]]},
	# The Ash Bell swinging on its own.
	"bell": {"ch": 1, "len": 6.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(1.8, 1.6, -25.5), Vector3(0, 2.6, -29), 36.0], [6.0, Vector3(1.0, 2.3, -26.0), Vector3(0, 2.8, -29), 30.0]],
		"ev": [[0.7, "ring"]]},
	# Red Hollow from above at night.
	"aerial": {"ch": 1, "len": 9.0, "husks": "freeze", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(18, 13, 32), Vector3(0, 1, -8), 46.0], [9.0, Vector3(7, 9, 22), Vector3(0, 1, -20), 44.0]]},
	# Down the Red Vein drift.
	"mine": {"ch": 2, "len": 7.0, "husks": "freeze", "bait": Vector3(0, 0, 40),
		"cam": [[0.0, Vector3(0.2, 1.7, 22), Vector3(0, 1.5, -10), 52.0], [7.0, Vector3(0, 1.6, 8), Vector3(0, 1.4, -14), 48.0]]},
	# Mara behind the cage bars.
	"mara": {"ch": 2, "len": 6.0, "husks": "hide", "bait": Vector3(0, 0, 40),
		"cam": [[0.0, "mara+1.0,1.55,2.3", "mara+0,1.5,0", 30.0], [6.0, "mara+0.6,1.55,1.7", "mara+0,1.52,0", 26.0]]},
	# Rounds into a storefront: splinters, dust and holes in the clapboard.
	"impacts": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(-6.4, 0, -2.0), "aim_at": Vector3(-10.4, 1.55, -2.1),
		"ev": [[0.5, "fire"], [0.85, "fire"], [1.25, "fan"]]},
	# One of the dead taken apart up close: two rounds, then it goes to ash.
	"kill": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(0.4, 0, 15.6),
		"extra": [Vector3(0.0, 0, 11.2)],
		"ev": [[0.9, "fire"], [1.5, "fire"], [2.0, "fire"]]},
	# Low on Main Street: a fire barrel roaring, embers lifting past the lens.
	"barrel": {"ch": 1, "len": 6.0, "husks": "freeze", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, "barrel+3.4,1.2,3.6", "barrel+0,1.0,0", 38.0], [6.0, "barrel+2.4,1.0,2.6", "barrel+0,1.1,0", 34.0]]},
	# The Bilco crypt doors swing up on a warm throat glow beside the chapel steps.
	"crypt": {"ch": 3, "len": 8.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(6.8, 1.35, -27.8), Vector3(4.2, 0.4, -31.5), 40.0], [8.0, Vector3(4.6, 2.5, -28.4), Vector3(4.2, 0.1, -31.8), 44.0]],
		"ev": [[0.0, "crypt"], [1.4, "crypt_open"]]},
	# --- 1.13: Number Nine ---
	# The headlight comes out of the snow and the whole train slides past the platform.
	"n9_arrive": {"ch": 7, "len": 10.0, "husks": "keep", "bait": Vector3(4.6, 0, 54), "keep_cast": true,
		"cam": [[0.0, Vector3(3.2, 1.0, 48.0), Vector3(0.2, 2.0, 90.0), 44.0], [4.0, Vector3(3.1, 0.9, 48.4), Vector3(0.0, 1.9, 80.0), 40.0], [10.0, Vector3(4.0, 1.7, 51.0), Vector3(0.6, 1.6, 10.0), 56.0]],
		"ev": [[0.0, "n9_arrive", 9.0]]},
	# Flat out through the snow, straight at a lens lying in the ballast.
	"n9_front": {"ch": 7, "len": 7.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(4.2, -0.2, -92.0), Vector3(0, 1.8, -70.0), 38.0], [7.0, Vector3(2.7, -0.5, -75.0), Vector3(0.1, 1.9, -66.0), 58.0]],
		"ev": [[0.0, "n9_run"]]},
	# Off the wing of the engine: rods, fire and smoke, the country tearing by.
	"n9_rods": {"ch": 7, "len": 6.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(5.4, 0.4, -57.0), Vector3(0.4, 0.2, -66.0), 40.0], [6.0, Vector3(3.9, 0.0, -64.5), Vector3(0.6, -0.2, -68.5), 46.0]],
		"ev": [[0.0, "n9_run"]]},
	"n9_aerial": {"ch": 7, "len": 9.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(21, 11, -14), Vector3(0, 0, -62), 46.0], [9.0, Vector3(13, 5.0, -34), Vector3(0, 1.0, -78), 50.0]],
		"ev": [[0.0, "n9_run"]]},
	# The coach: red lamps, and every seat getting to its feet.
	"n9_coach": {"ch": 7, "len": 9.0, "husks": "keep", "fp": true, "bait": Vector3(0, 0, 51.6), "aim_at": Vector3(0, 1.45, 44.0), "aim_live": true,
		"ev": [[0.0, "n9_run"], [0.2, "n9_coach"], [5.2, "fire"], [5.9, "fire"], [6.6, "fan"]]},
	# The dead at dinner.
	"n9_diner": {"ch": 7, "len": 8.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(0.05, 1.65, 14.6), Vector3(0.0, 1.25, 4.0), 56.0], [8.0, Vector3(-0.05, 1.5, 9.6), Vector3(0.25, 1.15, 1.0), 48.0]],
		"ev": [[0.0, "n9_run"]]},
	# A ticket punched: gold up through the roof and an empty chair.
	"n9_release": {"ch": 7, "len": 6.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, "lady+1.7,1.55,-1.5", "lady+0,1.05,0", 40.0], [6.0, "lady+1.3,1.4,-1.1", "lady+0,1.35,0", 36.0]],
		"ev": [[0.0, "n9_run"], [1.0, "n9_release", "lady"]]},
	# The Conductor on the last flat.
	"n9_vail": {"ch": 7, "len": 7.0, "husks": "hide", "bait": Vector3(0, 0, -31), "boss_show": true, "boss_at": Vector3(0, 0, -47.5), "boss_to": Vector3(0, 0, -30),
		"cam": [[0.0, Vector3(-3.2, 0.7, -40.0), Vector3(0, 1.5, -47.5), 38.0], [7.0, Vector3(-1.1, 1.3, -44.4), Vector3(0, 1.7, -47.5), 34.0]],
		"ev": [[0.0, "n9_run"], [3.6, "anim", "summon"], [4.4, "n9_jolt"]]},
	"n9_vail_close": {"ch": 7, "len": 6.0, "husks": "hide", "bait": Vector3(0, 0, -31), "boss_show": true, "boss_at": Vector3(0, 0, -47.5), "boss_to": Vector3(0, 0, -30),
		"cam": [[0.0, "bossf+0.7,1.45,1.9", "boss+0,1.68,0", 34.0], [6.0, "bossf+0.35,1.6,1.25", "boss+0,1.74,0", 30.0]],
		"ev": [[0.0, "n9_run"], [2.4, "anim", "taunt"]]},
	# The fight, down the barrel.
	"n9_fp": {"ch": 7, "len": 10.0, "husks": "hide", "fp": true, "bait": Vector3(0.2, 0, -31.0), "aim_boss": true, "boss_at": Vector3(0, 0, -47.5), "boss_to": Vector3(0, 0, -30),
		"ev": [[0.0, "n9_run"], [0.1, "n9_fight"], [1.5, "fire"], [2.3, "fire"], [3.1, "fire"], [4.2, "fan"], [7.0, "fire"], [7.8, "fire"]]},
	# The hill opens its mouth over the whole train.
	"n9_tunnel": {"ch": 7, "len": 14.0, "husks": "hide", "bait": Vector3(0, 0, -31), "boss_show": true, "boss_at": Vector3(0.2, 0, -47.5), "boss_to": Vector3(0, 0, -30),
		"cam": [[0.0, Vector3(0.9, 2.3, -30.0), Vector3(0, 1.9, -60), 56.0], [14.0, Vector3(0.5, 1.7, -36.0), Vector3(0, 1.8, -60), 60.0]],
		"ev": [[0.0, "n9_run"], [0.1, "n9_tunnel"]]},
	# The bell on the boiler: three rounds and three rings of light.
	"n9_bell": {"ch": 7, "len": 6.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(2.3, 2.6, -60.6), Vector3(0, 2.5, -63.4), 34.0], [6.0, Vector3(1.8, 2.9, -61.3), Vector3(0, 2.55, -63.4), 30.0]],
		"ev": [[0.0, "n9_run"], [0.1, "n9_brake"], [1.0, "n9_ring"], [2.4, "n9_ring"], [3.8, "n9_ring"]]},
	# Iron on iron to the edge of the broken trestle.
	"n9_brink": {"ch": 7, "len": 11.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(4.6, -0.2, -62.0), Vector3(0.6, -0.4, -70.0), 54.0], [3.4, Vector3(7.0, 1.4, -78.0), Vector3(0, 0.6, -68.0), 50.0], [11.0, Vector3(-17.0, 4.4, -92.0), Vector3(0, -1.4, -66.0), 44.0]],
		"ev": [[0.0, "n9_brink"]]},
	# Christmas morning on Coffin Creek.
	"n9_dawn": {"ch": 7, "len": 9.0, "husks": "hide", "bait": Vector3(0, 0, -31),
		"cam": [[0.0, Vector3(5.0, 2.6, -50.0), Vector3(0, 2.0, -110.0), 50.0], [9.0, Vector3(3.4, 5.6, -55.0), Vector3(0, 5.0, -190.0), 40.0]],
		"ev": [[0.0, "n9_dawn"]]},
	# Out on the frontier: lit windows where there are no rails.
	"n9_ghost": {"ch": 3, "len": 14.0, "husks": "hide", "bait": Vector3(0, 0, 60), "ghost_cam": true,
		"cam": [[0.0, Vector3.ZERO, Vector3.FORWARD, 40.0], [14.0, Vector3.ZERO, Vector3.FORWARD, 40.0]],
		"ev": [[0.0, "n9_ghost"]]},
	# --- 1.13: the Long Night (ASHBELL_WINTER=1) ---
	"win_street": {"ch": 1, "len": 8.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(-3.0, 1.2, 14.0), Vector3(6.0, 3.0, -8.0), 46.0], [8.0, Vector3(1.6, 1.7, 3.4), Vector3(10.1, 3.4, -8.0), 44.0]],
		"ev": [[0.0, "win_night"]]},
	"win_tree": {"ch": 1, "len": 8.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(4.6, 0.9, -3.2), Vector3(10.1, 1.6, -8.0), 44.0], [8.0, Vector3(4.0, 3.2, -2.6), Vector3(10.1, 5.0, -8.0), 46.0]],
		"ev": [[0.0, "win_night", 0.0], [1.2, "win_light", 4.0]]},
	"win_colt": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(4.6, 0, -3.4), "aim_at": Vector3(8.6, 1.9, -7.4),
		"ev": [[0.0, "win_night"], [0.1, "win_finish"], [0.7, "inspect"]]},
	"win_sleigh": {"ch": 1, "len": 9.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(1.0, 1.6, 12.0), "team+0,0,0", 40.0], [9.0, Vector3(0.4, 1.7, 10.0), "team+0,0,0", 34.0]],
		"ev": [[0.0, "win_night"], [0.0, "win_sleigh"]]},
	"win_fireworks": {"ch": 1, "len": 26.0, "husks": "hide", "bait": Vector3(30, 0, 30),
		"cam": [[0.0, Vector3(0.4, 1.4, 16.0), Vector3(0, 20.0, -60.0), 62.0], [26.0, Vector3(-0.4, 2.6, 9.0), Vector3(0, 26.0, -66.0), 64.0]],
		"ev": [[0.0, "win_night"], [0.0, "win_newyear"]]},
	"win_horde": {"ch": 1, "len": 7.0, "husks": "hunt", "bait": Vector3(0.3, 0, 19.5),
		"extra": [Vector3(-2, 0, 8), Vector3(2.5, 0, 6), Vector3(-0.5, 0, 4), Vector3(3.5, 0, 1), Vector3(-3.5, 0, 2), Vector3(1, 0, -1)],
		"cam": [[0.0, Vector3(0.6, 0.55, 18.5), Vector3(0, 1.3, 2), 50.0], [7.0, Vector3(0.6, 0.5, 19.2), Vector3(0, 1.4, 2), 54.0]]},
	# --- 1.11 ---
	# Chapter VI: Wren's arc lamps lit down Main Street at true night, open Bilco crypt ahead.
	"ch6_lamps": {"ch": 6, "len": 7.0, "husks": "freeze", "bait": Vector3(0, 0, 50),
		"cam": [[0.0, Vector3(-1.5, 4.2, 22.0), Vector3(0.0, 1.5, -20.0), 46.0], [7.0, Vector3(0.5, 2.4, 8.0), Vector3(0.0, 2.2, -29.0), 42.0]],
		"ev": [[0.0, "ch6_lit"]]},
	# Chapter VI: The Precentor walks down Main Street under the burning arc lamps.
	"ch6_precentor": {"ch": 6, "len": 6.5, "husks": "hide", "bait": Vector3(0, 0, -24.0), "boss_show": true,
		"boss_at": Vector3(0, 0, 9.5), "boss_to": Vector3(0, 0, 3.0),
		"cam": [[0.0, Vector3(1.4, 1.2, -2.5), Vector3(0, 1.7, 8.5), 36.0], [6.5, Vector3(0.9, 1.5, -1.2), Vector3(0, 1.8, 3.0), 30.0]],
		"ev": [[0.0, "ch6_lit"], [0.0, "boss_walk", 4.5], [4.6, "anim", "taunt"]]},
	# Horse galloping east-northeast across the Red Hollow frontier basin toward the mesas.
	"horse_ride": {"ch": 1, "len": 6.5, "husks": "hide", "bait": Vector3(0, 0, 60),
		"cam": [[0.0, Vector3(106.0, 2.1, -2.0), Vector3(100.0, 1.4, -6.0), 40.0], [6.5, Vector3(164.0, 2.5, -16.0), Vector3(158.0, 1.4, -20.0), 38.0]],
		"ev": [[0.0, "horse_gallop"]]},
	# --- 1.9 ---
	# Cinder Rest: the buried street under the ember-veined cavern roof, ash falling.
	"ch4_street": {"ch": 4, "len": 8.0, "husks": "freeze", "bait": Vector3(0, 0, 60),
		"cam": [[0.0, Vector3(1.2, 1.3, 22), Vector3(0, 2.6, -25), 46.0], [8.0, Vector3(0.4, 2.8, 8), Vector3(0, 1.8, -28), 42.0]]},
	# The Deacon at the old chapel door, calling his choir.
	"deacon": {"ch": 4, "len": 7.0, "husks": "hide", "bait": Vector3(0, 0, 60), "boss_show": true,
		"boss_at": Vector3(0, 0, -26.0), "boss_to": Vector3(0, 0, -16),
		"cam": [[0.0, "bossf+1.3,1.1,4.6", "boss+0,1.6,0", 36.0], [7.0, "bossf+0.6,1.3,2.8", "boss+0,1.8,0", 30.0]],
		"ev": [[0.8, "anim", "taunt"], [4.0, "anim", "summon"]]},
	# The Choir's lanterns coming down the street in procession, low lens.
	"choir_patrol": {"ch": 5, "len": 7.0, "husks": "keep", "watch": true, "bait": Vector3(0, 0, 70),
		"cam": [[0.0, Vector3(-3.4, 0.45, 4.0), Vector3(0, 1.4, -8), 40.0], [7.0, Vector3(-2.6, 0.6, 1.0), Vector3(0.5, 1.5, -9), 36.0]]},
	# The Cantor strikes his fork: the ring tears across the street toward the lens.
	"cantor_fork": {"ch": 5, "len": 6.0, "husks": "hide", "bait": Vector3(6, 0, -4.0), "boss_show": true, "boss_at": Vector3(0, 0, -21.0), "boss_to": Vector3(1.5, 0, -12),
		"cam": [[0.0, "boss+2.8,1.0,7.0", "boss+0,1.4,0", 44.0], [6.0, "boss+1.8,1.3,5.2", "boss+0,1.5,0", 40.0]],
		"ev": [[0.4, "anim", "summon"], [1.0, "fork"], [3.6, "anim", "summon"], [4.2, "fork"]]},
	# First person against the Cantor: the shockwave hits the screen, the Colt answers.
	"fp_cantor": {"ch": 5, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(0.6, 0, -11.5),
		"aim_at": Vector3(0, 1.5, -18.5),
		"ev": [[0.6, "fork"], [1.6, "fire"], [2.1, "fire"], [2.6, "fan"]]},
	# A desert spirit forms out of ember-light at the Harlan homestead.
	"spirit": {"ch": 1, "len": 8.0, "husks": "hide", "spirit": "stag",
		"cam": [[0.0, "spirit+6.4,1.3,6.6", "spirit+0,1.7,0", 38.0], [8.0, "spirit+4.6,1.6,4.8", "spirit+0,1.9,0", 34.0]],
		"ev": [[0.0, "spirit_form"]]},
	"spirit_fox": {"ch": 1, "len": 6.0, "husks": "hide", "spirit": "fox",
		"cam": [[0.0, "spirit+3.6,0.7,3.8", "spirit+0,0.9,0", 36.0], [6.0, "spirit+2.6,0.8,2.8", "spirit+0,1.0,0", 32.0]],
		"ev": [[0.0, "spirit_form"]]},
	# The open basin from the air at dusk: mesas, washes, the mission on its rise.
	"frontier": {"ch": 1, "len": 9.0, "husks": "freeze", "bait": Vector3(0, 0, 60),
		"cam": [[0.0, Vector3(-170, 75, 210), Vector3(0, 4, 0), 48.0], [9.0, Vector3(-95, 42, 105), Vector3(0, 3, -10), 44.0]]},
}

## --- 2.0: the last three chapters, and every boss at the moment he stops being a man ---
static func late_shots() -> Dictionary:
	var out := {
		# --- 2.1: through Eli's eyes ---
		# Six rounds go in while the street fills up; then he uses them.
		"fp_open": {"ch": 1, "len": 13.0, "husks": "freeze", "fp": true, "bait": Vector3(0.2, 0, 17.5), "aim_at": Vector3(0.1, 1.25, 6.0),
			"extra": [Vector3(-1.9, 0, 7.4), Vector3(0.3, 0, 5.6), Vector3(2.4, 0, 6.6), Vector3(-3.4, 0, 3.0), Vector3(1.4, 0, 1.6), Vector3(-0.9, 0, 0.4), Vector3(3.6, 0, 1.0)],
			"ev": [[0.0, "empty"], [0.2, "reload"], [9.0, "wake"], [9.6, "fire"], [10.1, "fire"], [10.8, "fan"]]},
		"fp_draw": {"ch": 3, "len": 6.0, "husks": "hunt", "fp": true, "bait": Vector3(0, 0, 14),
			"extra": [Vector3(-1.2, 0, 6.5), Vector3(1.4, 0, 5.0), Vector3(0.1, 0, 2.5)],
			"ev": [[0.2, "draw"], [1.2, "fire"], [1.8, "fire"], [2.4, "fan"]]},
		# At a gallop, one hand on the reins, the other busy.
		"fp_ride": {"ch": 1, "len": 9.0, "husks": "hide", "fp": true, "bait": Vector3(98, 0, -2), "ride": true, "aim_at": Vector3(400, 26, -80),
			"extra": [Vector3(133, 0, -10.5), Vector3(152, 0, -22.5), Vector3(170, 0, -19.5), Vector3(188, 0, -31)],
			"ev": [[0.0, "ride"], [1.5, "fire"], [2.9, "fire"], [4.2, "fire"], [5.4, "fire"]]},
		"win_ride": {"ch": 1, "len": 9.0, "husks": "hide", "fp": true, "bait": Vector3(98, 0, -2), "ride": true, "aim_at": Vector3(400, 26, -80),
			"extra": [Vector3(133, 0, -10.5), Vector3(152, 0, -22.5), Vector3(170, 0, -19.5), Vector3(188, 0, -31)],
			"ev": [[0.0, "ride"], [1.5, "fire"], [2.9, "fire"], [4.2, "fire"], [5.4, "fire"]]},
		"v8_yard": {"ch": 8, "len": 8.0, "husks": "freeze", "bait": Vector3(9, 0, 99),
			"cam": [[0.0, Vector3(9.0, 3.2, 74.0), Vector3(-1.0, 6.0, 30.0), 52.0], [8.0, Vector3(4.0, 7.5, 60.0), Vector3(-1.0, 5.0, 20.0), 46.0]]},
		"v8_hall": {"ch": 8, "len": 8.0, "husks": "freeze", "bait": Vector3(0, 0, 77),
			"cam": [[0.0, Vector3(1.6, 0.7, 13.5), Vector3(0.0, 1.6, -21.0), 50.0], [8.0, Vector3(1.0, 1.5, 3.0), Vector3(0.0, 3.4, -21.0), 46.0]]},
		"v8_smelter": {"ch": 8, "len": 8.0, "husks": "hide", "bait": Vector3(0, 0, 77), "boss_show": true, "boss_at": Vector3(-1.4, 0, 4.0), "boss_to": Vector3(2, 0, 14),
			"cam": [[0.0, "bossf+1.1,0.8,4.4", "boss+0,1.7,0", 44.0], [8.0, "bossf+0.5,1.2,3.0", "boss+0,1.9,0", 40.0]],
			"ev": [[0.0, "boss_walk", 1.6], [2.2, "anim", "taunt"]]},
		"v9_street": {"ch": 9, "len": 9.0, "husks": "hide", "bait": Vector3(0.8, 0, 60), "keep_cast": true,
			"cam": [[0.0, Vector3(-1.8, 1.5, 22.0), Vector3(0.6, 2.2, -30.0), 46.0], [9.0, Vector3(-0.8, 1.6, 12.0), Vector3(0.6, 2.4, -30.0), 40.0]]},
		"v9_mayor": {"ch": 9, "len": 7.0, "husks": "hide", "bait": Vector3(0.8, 0, 60), "boss_show": true, "boss_at": Vector3(2.9, 0.4, -28.6), "boss_to": Vector3(2.0, 0, -10),
			"cam": [[0.0, "bossf+0.9,1.5,3.0", "boss+0,1.5,0", 36.0], [7.0, "bossf+0.5,1.65,1.6", "boss+0,1.68,0", 30.0]],
			"ev": [[0.0, "anim", "talk"], [2.6, "anim", "taunt"]]},
		"v10_stair": {"ch": 10, "len": 8.0, "husks": "hide", "bait": Vector3(0.6, 6.0, 62.0),
			"cam": [[0.0, Vector3(0.6, 7.5, 58.0), Vector3(-0.1, 6.8, 48.0), 50.0], [8.0, Vector3(0.1, 7.0, 51.5), Vector3(0, 3.6, 40.0), 46.0]]},
		"v10_bell": {"ch": 10, "len": 9.0, "husks": "hide", "bait": Vector3(0.6, 6.0, 62.0),
			"cam": [[0.0, Vector3(1.0, 1.5, 28.5), Vector3(0, 5.4, 0), 60.0], [9.0, Vector3(0.2, 3.4, 19.0), Vector3(0, 7.4, 0), 52.0]],
			"ev": [[0.0, "turn_bell"], [2.6, "toll"]]},
		"v10_under": {"ch": 10, "len": 8.0, "husks": "hide", "bait": Vector3(0.6, 6.0, 62.0),
			"cam": [[0.0, Vector3(2.6, 0.5, 4.6), Vector3(0, 9.0, 0), 66.0], [8.0, Vector3(1.4, 0.7, 3.2), Vector3(0, 9.6, 0), 60.0]],
			"ev": [[2.2, "toll"]]},
		"v10_boss": {"ch": 10, "len": 7.0, "husks": "hide", "bait": Vector3(0.6, 6.0, 62.0), "stage": "boss", "boss_show": true, "boss_at": Vector3(0, 0, 5.0), "boss_to": Vector3(0, 0, 8.4),
			"cam": [[0.0, "bossf+1.2,0.6,6.5", "boss+0,2.4,0", 48.0], [7.0, "bossf+0.7,0.8,3.4", "boss+0,2.2,0", 44.0]],
			"ev": [[0.0, "turn_bell"], [0.0, "boss_walk", 4.0], [4.2, "anim", "taunt"]]},
	}
	out.merge(western_shots())
	for c in [[1, Vector3(0, 0, 2)], [2, Vector3(0, 0, -4)], [3, Vector3(0, 0, -8)], [4, Vector3(0, 0, -14)], [5, Vector3(0, 0, -16)], [6, Vector3(0, 0, -4)],
			[7, Vector3(0, 0, -44)], [8, Vector3(-1.2, 0, 4)], [9, Vector3(0, 0, -8)], [10, Vector3(0, 0, 7)]]:
		var ch: int = c[0]
		var at: Vector3 = c[1]
		var far := Vector3(0, 0, -31) if ch == 7 else Vector3(0.6, 6.0, 62.0) if ch == 10 else Vector3(0, 0, 77) if ch == 8 else Vector3(0, 0, 40) if ch == 2 else Vector3(0, 0, 60)
		var run: Array = [[0.0, "n9_run"]] if ch == 7 else [[0.0, "ch6_lit"]] if ch == 6 else []
		out["evo%d" % ch] = {"ch": ch, "len": 6.0, "husks": "hide", "bait": far, "stage": "boss", "boss_show": true, "boss_at": at, "boss_to": at + Vector3(0, 0, 9),
			"cam": [[0.0, "bossf+1.5,0.7,5.2", "boss+0,1.6,0", 46.0], [6.0, "bossf+0.9,0.9,3.7", "boss+0,1.9,0", 44.0]],
			"ev": run + [[0.6, "change", 3]]}
		# And down the barrel, with the ground coming up.
		out["fpb%d" % ch] = {"ch": ch, "len": 9.0, "husks": "hide", "fp": true, "bait": at + (Vector3(0.2, 0, 13) if ch == 7 else Vector3(0.8, 0, 9.0)), "stage": "boss", "aim_boss": true, "boss_show": true, "boss_at": at, "boss_to": at + Vector3(0, 0, 9),
			"ev": run + [[0.1, "change", 2], [1.0, "fire"], [1.5, "fire"], [3.2, "move", 0], [4.0, "fire"], [4.4, "fire"], [4.8, "fan"], [6.0, "move", 1]]}
	# Closer, and in their last form.
	for ch in [9, 10]:
		var f: Dictionary = out["fpb%d" % ch]
		f.bait = f.boss_at + Vector3(0.6, 0, 6.6)
		f.len = 7.0
		f.ev = [[0.1, "change", 3], [2.9, "move", 0], [3.3, "fire"], [3.7, "fire"], [5.0, "move", 1], [5.4, "fan"]]
	for n in ["evo10", "fpb10"]:
		out[n].ev = [[0.0, "turn_bell"]] + out[n].get("ev", [])
	return out


## --- 3.0: the western: a rider, open doors, the road under the chapel, and one stand-off ---
static func western_shots() -> Dictionary:
	var gone := Vector3(30, 0, 30)
	return {
		# Up the road at a gallop, the town and the last of the light ahead of him.
		"w_ride_home": {"ch": 1, "len": 8.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "land+9.4,0.8,134.0", "land+4.0,4.0,40.0", 36.0], [8.0, "land+4.0,2.4,78.0", "land+1.0,4.6,0.0", 32.0]],
			"ev": [[0.0, "rider", Vector3(16, 0, 146.0), Vector3(2.0, 0, 60.0), 7.6]]},
		# Alongside, low, with the mesas going by behind.
		"w_ride_side": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "rider+4.6,0.8,2.4", "rider+0,1.75,0.5", 34.0], [6.0, "rider+4.2,0.9,-0.6", "rider+0,1.75,0.7", 30.0]],
			"ev": [[0.0, "rider", Vector3(100, 0, -6), Vector3(168, 0, -22), 6.0]]},
		"w_ride_front": {"ch": 1, "len": 5.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "rider+4.6,1.0,8.0", "rider+0,1.75,0.3", 27.0], [5.0, "rider+3.4,1.2,4.8", "rider+0,1.9,0.3", 27.0]],
			"ev": [[0.0, "rider", Vector3(60, 0, 90), Vector3(20, 0, 132), 5.4]]},
		"w_tower": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "tower+3.4,-1.9,6.4", "tower+0,-0.2,0", 34.0], [6.0, "tower+2.2,-1.5,4.6", "tower+0,-0.1,0", 30.0]],
			"ev": [[0.2, "ring"], [2.2, "ring"], [4.2, "ring"]]},
		"w_nave": {"ch": 1, "len": 7.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "nave+0.0,2.3,4.6", "nave+0,4.6,15", 46.0], [7.0, "nave+0,2.4,8.0", "nave+0,4.2,15", 44.0]]},
		# The rope, going up and down by itself.
		"w_rope": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "nave+-0.5,1.3,5.6", "nave+0.5,1.7,2.2", 38.0], [6.0, "nave+-0.2,1.4,4.6", "nave+0.55,1.8,2.2", 34.0]],
			"ev": [[0.1, "pull"], [1.9, "pull"], [3.7, "pull"]]},
		"w_slab": {"ch": 3, "len": 9.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "nave+0.2,-1.3,12.6", "nave+0,0.9,8.6", 74.0], [9.0, "nave+0.05,-0.5,11.4", "nave+0,2.0,7.6", 70.0]],
			"ev": [[0.6, "slab", 5.0]]},
		"w_stair": {"ch": 3, "len": 9.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "nave+0,1.95,7.7", "nave+0,-1.6,13.0", 60.0], [3.6, "nave+0,0.3,11.0", "nave+0,-3.0,16.5", 62.0], [6.4, "nave+0,-2.7,15.2", "nave+0,-3.3,20.0", 62.0], [9.0, "nave+0.1,-3.1,18.0", "nave+1.0,-3.3,24.0", 58.0]],
			"ev": [[0.0, "slab", 0.0], [0.8, "torches"]]},
		"w_crypt": {"ch": 3, "len": 9.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "nave+3.9,-3.0,32.0", "nave+4.6,-3.4,41.0", 58.0], [9.0, "nave+4.4,-2.9,39.0", "nave+4.6,-3.5,46.0", 52.0]],
			"ev": [[0.0, "slab", 0.0], [0.0, "torches_now"]]},
		"w_saloon": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "saloon+2.6,1.75,3.9", "saloon+-1.8,1.5,-3.6", 52.0], [6.0, "saloon+0.6,1.7,1.4", "saloon+-2.2,1.6,-3.9", 42.0]]},
		"w_hotel": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "hotel+2.6,1.8,3.6", "hotel+-0.8,1.6,-3.7", 54.0], [6.0, "hotel+0.9,1.7,0.8", "hotel+-0.5,1.6,-3.8", 40.0]]},
		"w_gunsmith": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "gunsmith+-2.3,1.8,3.0", "gunsmith+0.6,1.4,-1.8", 54.0], [6.0, "gunsmith+-0.6,1.7,1.0", "gunsmith+0.75,1.55,-1.8", 40.0]]},
		"w_store": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "general_store+2.8,1.8,3.4", "general_store+0,1.4,-3.7", 54.0], [6.0, "general_store+1.4,1.7,0.9", "general_store+0.6,1.55,-3.8", 40.0]]},
		"w_depot": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "depot+-1.6,1.7,1.6", "depot+1.7,1.2,5.0", 50.0], [6.0, "depot+-0.6,1.5,2.9", "depot+1.72,1.2,5.0", 40.0]]},
		# A hand on the rope, and the whole tower answering.
		"w_pull": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(0.2, 0.4, -35.7), "aim_at": "nave+0.55,1.9,2.2",
			"ev": [[0.7, "grab"], [0.95, "pull"], [2.8, "grab"], [3.05, "pull"]]},
		# Two men and one street.
		"w_duel_wide": {"ch": 3, "len": 7.0, "husks": "hide", "bait": gone, "boss_show": true, "boss_at": Vector3(0.75, 0, -1.0), "boss_to": Vector3(0, 0, 8),
			"cam": [[0.0, "eli+0.80,0.62,-1.7", "eli+-0.45,1.2,9.0", 40.0], [7.0, "eli+0.72,0.66,-1.5", "eli+-0.45,1.25,9.0", 35.0]],
			"ev": [[0.0, "eli", Vector3(0.2, 0, 8.0), Vector3(0.2, 0, -8.0)]]},
		"w_duel_eli": {"ch": 3, "len": 5.0, "husks": "hide", "bait": gone, "boss_show": true, "boss_at": Vector3(0.2, 0, -8.0), "boss_to": Vector3(0, 0, 8),
			"cam": [[0.0, "eli+0.12,1.50,1.08", "eli+0,1.64,0", 19.0], [5.0, "eli+0.06,1.51,1.0", "eli+0,1.645,0", 16.0]],
			"ev": [[0.0, "eli", Vector3(0.2, 0, 8.0), Vector3(0.2, 0, -8.0)]]},
		"w_duel_foe": {"ch": 3, "len": 5.0, "husks": "hide", "bait": gone, "boss_show": true, "boss_at": Vector3(0.2, 0, -8.0), "boss_to": Vector3(0, 0, 8),
			"cam": [[0.0, "bossf+0.12,1.72,1.45", "boss+0,1.83,0", 23.0], [5.0, "bossf+0.05,1.74,1.35", "boss+0,1.86,0", 20.0]]},
		"w_duel_fp": {"ch": 3, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(0.2, 0, 1.0), "stage": "boss", "aim_boss": true, "boss_show": true, "boss_at": Vector3(0.2, 0, -8.0), "boss_to": Vector3(0, 0, 8),
			"ev": [[0.0, "holster"], [1.0, "draw"], [1.62, "fire"], [1.7, "change", 2], [2.3, "fire"], [2.8, "fan"]]},
	}


var shot: Dictionary
var name_: String
var t := 0.0
var roll := -1.0
var cam: Camera3D
var m: Node
var p: Node
var boss: Node3D
var _events: Array = []
var _hatch: Node3D
var _last_aim := Vector3.ZERO
var _fork_drive := false
var _horse_riding := false
var _ghosting := false
var _ghost_eye := Vector3.ZERO
var _spirit: Dictionary = {}
var _rider: Node3D
var _eli: Node3D
var node: Node3D          # what a 3.1 shot looks at
var foe: Node3D
var folk := Callable()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	name_ = OS.get_cmdline_user_args()[0]
	var new_ones: Dictionary = preload("res://tools/trailer_shots31.gd").shots()
	shot = new_ones[name_] if new_ones.has(name_) else (S[name_] if S.has(name_) else late_shots()[name_])
	shot = shot.duplicate()
	if OS.get_cmdline_user_args().size() > 1:      # only as much of it as the cut uses
		shot = shot.duplicate()
		shot.len = minf(shot.len, float(OS.get_cmdline_user_args()[1]))
	Game.chapter_to_load = int(shot.ch)
	Game.play_intro = false
	Settings.data["quality"] = 3   # Ultra for the camera; never saved
	Settings.apply()
	_go.call_deferred()


func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().change_scene_to_file("res://main.tscn")


func _process(d: float) -> void:
	t += d
	if m == null:
		var cs := get_tree().current_scene
		if cs == null or not cs.get("game_started"):
			return
		_setup(cs)
		return
	_clean_frame()
	if t < roll:
		_frame(0.0)
		return
	var st := t - roll
	if st < d * 1.5:
		print("ROLL frame ", Engine.get_frames_drawn())
	while not _events.is_empty() and float(_events[0][0]) <= st:
		_fire_event(_events.pop_front())
	if _fork_drive and m.get("ch5"):
		m.ch5._fork_pulse(d)
	_frame(st)
	if st >= float(shot.len):
		get_tree().quit()


func _setup(cs: Node) -> void:
	m = cs
	Game.fade_to(0.0, 0.01)
	m.get("hud").visible = false
	m.set("boss_revealed", true)   # no reveal cutscenes mid-shot
	p = m.get("player")
	boss = m.get("marshal")
	if boss:
		boss.set_active(false)
		if shot.has("boss_at"):
			boss.global_position = m._ground_at(shot.boss_at)
			var to: Vector3 = shot.get("boss_to", shot.boss_at + Vector3(0, 0, 1))
			boss.look_at(Vector3(to.x, boss.global_position.y, to.z), Vector3.UP)
	if boss and shot.get("boss_show", false):
		boss.visible = true
	if m.get("ch5") and not shot.get("watch", false):
		m.ch5.stage = 3   # no reveal cutscene, no watchers raising alarms mid-shot
	if m.get("late") and shot.has("stage"):
		m.late.stage = shot.stage
	var fp := bool(shot.get("fp", false))
	var bait: Vector3 = shot.get("bait", Vector3(0, -50, 80))
	if shot.has("spirit") and m.get("spirits"):
		_spirit = m.spirits.spirits[shot.spirit]
		var sp: Vector3 = _spirit.pos
		bait = sp + Vector3(6.0, 0, 6.0)
	p.global_position = m._ground_at(bait) + Vector3(0, 0.1, 0)
	if fp:
		p.set_active(true)
		p.set("health", 100000)
		cam = p.camera
	else:
		p.process_mode = Node.PROCESS_MODE_DISABLED
		p.hero.visible = false
		cam = Camera3D.new()
		m.add_child(cam)
		cam.make_current()
	var mode: String = shot.get("husks", "freeze")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == boss:
			continue
		match mode:
			"hide":
				e.queue_free()
			"freeze":
				e.set_active(false)
			"hunt":
				e.set_active(true)
			"keep":
				pass
	var k := 0
	for pt in shot.get("extra", []):
		var e = m._make_husk(m._ground_at(pt), 300 + k)
		e.set_active(mode == "hunt")
		k += 1
	_events = shot.get("ev", []).duplicate()
	roll = t + float(shot.get("settle", 2.0))
	if shot.has("go"):
		(shot.go as Callable).call(self)


## Turns him at once, for a shot that starts where it should.
func snap(at: Vector3) -> void:
	_last_aim = at


func tap(a: String) -> void:
	await get_tree().process_frame
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(a)


## A prop scaled so that it stands `high`, with a box he can stand on.
func fit(n: Node3D, high: float) -> void:
	if n == null:
		return
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var h: float = (mi as MeshInstance3D).get_aabb().size.y
		n.scale *= high / maxf(h * n.scale.y, 0.05)
		break


func sit_eli(at: Vector3, fire: Vector3) -> void:
	_fire_event([0.0, "eli", at, fire])
	var file := "res://assets/models/actors/eli.glb"
	var man := _eli.get_child(0) as Node3D
	ActorRig.retarget_cached("res://assets/anim/ual1.glb", "Sitting_Idle", man, file, "ual_sit")
	var ap := ActorRig.player_of(man)
	ap.get_animation("ual_sit").loop_mode = Animation.LOOP_LINEAR
	ap.play("ual_sit")


## Trailer framing: no wind-up rings, no hurt tint, nobody actually hurts Eli.
func _clean_frame() -> void:
	if p and p.get("damage_overlay"):
		p.damage_overlay.visible = false
	if p:
		p.set("health", 100000)
	m.hud.visible = false
	var pf = m.get("post_fx") if m else null
	if pf:
		pf.set("_hurt", 0.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		var r = e.get("warning_ring")
		if r:
			r.visible = false
		if e.get("_aim_line"):
			e._aim_line.visible = false


func _resolve(v) -> Vector3:
	if v is Vector3:
		return v
	var s := String(v)
	var parts := s.split("+")
	var base := Vector3.ZERO
	if parts[0] in ["node", "foe", "folk", "seat"]:
		var who: Node3D = {"node": node, "foe": foe, "seat": _eli}.get(parts[0]) if parts[0] != "folk" else folk.call()
		var o := parts[1].split_floats(",")
		return who.global_transform * Vector3(o[0], o[1], o[2]) if is_instance_valid(who) else base
	if m and parts[0] in ["nave", "rider", "eli", "tower", "land"] or parts[0] in ["saloon", "hotel", "gunsmith", "depot", "general_store"]:
		var g := parts[1].split_floats(",")
		var v3 := Vector3(g[0], g[1], g[2])
		if parts[0] == "nave":
			return m.chapel.to_global(Vector3(v3.x, v3.y, -v3.z))
		if parts[0] == "land":
			return Vector3(v3.x, Frontier.height(v3.x, v3.z) + v3.y, v3.z)
		if parts[0] == "tower":
			return m.chapel.to_global(Vector3(0, Chapel.BELL_Y, -1.5)) + v3
		if parts[0] in ["rider", "eli"]:
			var who := _rider if parts[0] == "rider" else _eli
			return who.global_transform * v3 if is_instance_valid(who) else v3
		for r in m.rooms:
			if r.id == parts[0]:
				return r.to_global(v3)
		return v3
	if parts[0] == "boss" and boss:
		base = boss.global_position
	elif parts[0] == "bossf" and boss:
		# In the boss's own frame: x to his left/right, y up, z out in front of him.
		var f0 := parts[1].split_floats(",")
		var b := boss.global_basis
		var fwd := -b.z
		fwd.y = 0
		fwd = fwd.normalized()
		var side := fwd.cross(Vector3.UP)
		return boss.global_position + side * f0[0] + Vector3.UP * f0[1] + fwd * f0[2]
	elif parts[0] == "barrel":
		var best := 1e9
		for n in m.find_children("fire_barrel*", "", true, false):
			var d: float = (n as Node3D).global_position.distance_to(Vector3(-3.2, 0, 6.6))
			if d < best:
				best = d
				base = (n as Node3D).global_position
	elif parts[0] == "spirit" and not _spirit.is_empty():
		base = (_spirit.node as Node3D).global_position
		base.y = float(_spirit.pos.y)
	elif parts[0] == "lady":
		base = m.ch7.fares["lady"].global_position
		base.y = 0.0
	elif parts[0] == "team" and m.get("winter"):
		base = m.winter._team.global_position if m.winter._team else Vector3(26, 23, 58)
	elif parts[0] == "mara" and m.get("mara_actor"):
		base = (m.get("mara_actor") as Node3D).global_position
	var f := parts[1].split_floats(",")
	return base + Vector3(f[0], f[1], f[2])


func _frame(st: float) -> void:
	if shot.get("free", false):
		return
	if shot.get("fp", false):
		_aim_fp(st)
		return
	if _horse_riding and m and m.get("horse"):
		var h: Node3D = m.get("horse")
		var k_h := clampf(st / maxf(float(shot.len), 0.001), 0.0, 1.0)
		var p_h := Vector3(100.0, 0.0, -6.0).lerp(Vector3(158.0, 0.0, -20.0), k_h)
		p_h.y = Frontier.height(p_h.x, p_h.z)
		h.global_position = p_h
		var dir_h := Vector3(58.0, 0.0, -14.0).normalized()
		h.look_at(p_h + dir_h * 4.0, Vector3.UP)
		cam.global_position = p_h + Vector3(-2.6, 1.7, 5.4)
		cam.fov = lerpf(40.0, 36.0, k_h)
		cam.look_at(p_h + Vector3(1.4, 1.15, -0.4), Vector3.UP)
		return
	if _ghosting:
		# On the near side of its line, low, panning with the engine.
		var g = m.ghost_train
		var ahead := Vector3(g._dir.x, 0, g._dir.y)
		var eng: Vector3 = g._cars[0].global_position
		if _ghost_eye == Vector3.ZERO:
			var side := Vector3(-ahead.z, 0, ahead.x)
			if (p.global_position - eng).dot(side) < 0.0:
				side = -side
			_ghost_eye = Vector3(g._from.x, 0, g._from.y) + ahead * 170.0 + side * 34.0
			_ghost_eye.y = Frontier.height(_ghost_eye.x, _ghost_eye.z) + 1.5
		cam.global_position = _ghost_eye
		cam.fov = 42.0
		cam.look_at(eng - ahead * 16.0 + Vector3(0, 2.0, 0), Vector3.UP)
		return
	var keys: Array = shot.cam
	var a: Array = keys[0]
	var b: Array = keys[keys.size() - 1]
	for i in keys.size() - 1:
		if st >= float(keys[i][0]) and st <= float(keys[i + 1][0]):
			a = keys[i]
			b = keys[i + 1]
	var span := maxf(0.001, float(b[0]) - float(a[0]))
	var k := clampf((st - float(a[0])) / span, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k) * 0.4 + k * 0.6
	cam.global_position = _resolve(a[1]).lerp(_resolve(b[1]), e)
	cam.fov = lerpf(float(a[3]), float(b[3]), e)
	cam.look_at(_resolve(a[2]).lerp(_resolve(b[2]), e), Vector3.UP)


## First person: turn Eli toward the nearest of the dead (or a fixed point) with a little lag.
func _aim_fp(_st: float) -> void:
	var target := Vector3.INF
	if p.body.busy() or is_instance_valid(p.study):      # his own body has the camera
		_last_aim = p.camera.global_position - p.camera.global_basis.z * 6.0
		return
	if shot.has("aim_fn"):
		target = shot.aim_fn.call()
	elif shot.get("aim_boss", false):
		target = boss.global_position + Vector3(0, 1.35, 0)
	elif shot.has("aim_at") and shot.aim_at is String:
		target = _resolve(shot.aim_at)
	elif shot.has("aim_at") and not shot.get("ride", false) and not (shot.get("aim_live", false) and not m._live_husks().is_empty()):
		target = shot.aim_at
	else:
		var best := 1e9
		for e in get_tree().get_nodes_in_group("enemy"):
			if e == boss or e.dead:
				continue
			if shot.get("ride", false) and (e.global_position - p.global_position).dot(-m.horse.global_basis.z) < 4.0:
				continue
			var dd: float = e.global_position.distance_to(p.global_position)
			if dd < best:
				best = dd
				target = e.global_position + Vector3(0, 1.35, 0)
	if target == Vector3.INF:
		target = _resolve(shot.get("aim_at", Vector3.INF))
	if target == Vector3.INF:
		return
	if _last_aim == Vector3.ZERO:
		_last_aim = target
	_last_aim = _last_aim.lerp(target, 0.12)
	var dir: Vector3 = (_last_aim - p.camera.global_position).normalized()
	p.rotation.y = atan2(-dir.x, -dir.z)
	p.set("look_pitch", asin(clampf(dir.y, -0.9, 0.9)))
	p.camera.rotation.x = asin(clampf(dir.y, -0.9, 0.9))


## Number Nine under way in the dark, nobody left on the platform.
func _n9_run(speed: float) -> void:
	var c7 = m.ch7
	c7._calling = true
	c7.run_at(speed, 0.0)
	# The platform goes once it is far behind: silence and hide it while it is still there.
	if is_instance_valid(c7.halt):
		c7._phone_ring.stop()
		c7.halt.visible = false
	c7.country.advance(600.0)
	if is_instance_valid(c7.mara):
		c7.mara.visible = false
	if c7.stage == "halt":
		c7.stage = "show"


func _fire_event(ev: Array) -> void:
	print("EV %.3f %s" % [t - roll, ev[1]])      # the cut lays its sounds by these
	match String(ev[1]):
		"do":
			(ev[2] as Callable).call(self)
		"part":
			m._bench.look_at_slot(ev[2])
			m._bench.try_on({ev[2]: ev[3]})
		"vault":
			p.body.vault(ev[2], ev[3])
		"key":
			var k := InputEventKey.new()
			k.keycode = ev[2]
			k.physical_keycode = ev[2]
			k.pressed = ev[3]
			Input.parse_input_event(k)
		"rise":
			var k := 0
			for pt in ev[2]:
				var e = m._make_husk(m._ground_at(pt), 400 + k)
				m._rise_from_grave(e, k * 0.4)
				if ev.size() > 3 and ev[3]:
					# Stand up and stay: sway in place facing the lens instead of walking off.
					get_tree().create_timer(3.4).timeout.connect(func() -> void:
						if is_instance_valid(e):
							e.set_active(false)
							e.look_at(Vector3(cam.global_position.x, e.global_position.y, cam.global_position.z), Vector3.UP))
				k += 1
		"rise_graves":
			var spots: Array = m.get("_grave_spots")
			for k in int(ev[2]):
				var e = m._make_husk(spots[(k * 2) % spots.size()], 420 + k)
				m._rise_from_grave(e, k * 0.35)
		"light":
			m.get("ch3").light_fire(int(ev[2]))
		"ring":
			var b = m.get("ash_bell_node")
			if b:
				b.ring(0.8, 2.5)
		"anim":
			boss.call("play_anim", String(ev[2]), 1.0, true)
		"change":
			boss.fury.begin_change(int(ev[2]))
		"move":
			var ms: Array = boss.fury._kind[2][maxi(0, boss.fury.phase - 2)]
			boss.state = ms[int(ev[2]) % ms.size()]
			boss.timer = boss.fury.begin(boss.state)
		"toll":
			m.late._toll()
		"boss_walk":
			boss.set("scripted", true)
			boss.call("play_anim", "walk", 0.9)
			var tw := create_tween()
			tw.tween_property(boss, "global_position", m._ground_at(shot.boss_to), float(ev[2]))
			tw.tween_callback(func() -> void: boss.call("play_anim", "idle"))
		"summon":
			m.get("ch3").summon_from_graves(4)
		"crypt":
			_hatch = m.get("_crypt_hatch_node") if is_instance_valid(m.get("_crypt_hatch_node")) else m._build_crypt_hatch(Chapter3.CRYPT_POS)
		"crypt_open":
			var left := _hatch.find_child("Door L", true, false) as Node3D
			var right := _hatch.find_child("Door R", true, false) as Node3D
			var tw := create_tween().set_parallel(true)
			if left:
				tw.tween_property(left, "rotation:z", deg_to_rad(118.0), 3.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			if right:
				tw.tween_property(right, "rotation:z", deg_to_rad(-118.0), 3.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			var glow := _hatch.get_node_or_null("Below") as OmniLight3D
			if glow:
				tw.tween_property(glow, "light_energy", 4.5, 4.2)
		"ch6_lit":
			var ch6 = m.get("ch6")
			if ch6:
				ch6.stage = 1
				ch6.feeder_thrown = true
				for i in 3:
					ch6.throw_switch(i)
		"horse_gallop":
			var h = m.get("horse")
			if h:
				_horse_riding = true
				h.set_physics_process(false)
				var hp := Vector3(100.0, Frontier.height(100.0, -6.0), -6.0)
				h.global_position = hp
				var dust = h.get("_dust")
				if dust is GPUParticles3D:
					dust.emitting = true
				for ap in h.find_children("*", "AnimationPlayer", true, false):
					var p_anim := ap as AnimationPlayer
					for cand in ["Gallop", "Run", "Trot"]:
						var found := ""
						for an in p_anim.get_animation_list():
							if String(an).to_lower().contains(cand.to_lower()):
								found = an
								break
						if found != "":
							var ares := p_anim.get_animation(found)
							if ares:
								ares.loop_mode = Animation.LOOP_LINEAR
							p_anim.play(found)
							break
		"rider":
			_rider = load("res://scripts/world/epilogue.gd").build_rider(m.level_root)
			for ap in _rider.find_children("*", "AnimationPlayer", true, false):
				for an in ap.get_animation_list():
					if "Gallop" in String(an) and not "Jump" in String(an):
						ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
						ap.speed_scale = 1.0
						ap.play(an)
						break
			var from: Vector3 = ev[2]
			var to: Vector3 = ev[3]
			_rider.rotation.y = atan2(to.x - from.x, to.z - from.z)
			var hoof := [0.0]
			var go := create_tween()
			go.tween_method(func(k: float) -> void:
				var q := from.lerp(to, k)
				q.y = Frontier.height(q.x, q.z)
				_rider.global_position = q
				if k * float(ev[4]) > hoof[0]:
					hoof[0] += 0.11
					for side in [-0.25, 0.25]:
						m._dust_puff(_rider.global_transform * Vector3(side, 0.08, -0.9), 0.55), 0.0, 1.0, float(ev[4]))
		"eli":
			_eli = Node3D.new()
			m.level_root.add_child(_eli)
			_eli.global_position = m._ground_at(ev[2])
			var look: Vector3 = ev[3]
			_eli.rotation.y = atan2(look.x - _eli.global_position.x, look.z - _eli.global_position.z)
			var file := "res://assets/models/actors/eli.glb"
			var man := ActorRig.load_character(file, 1.80)
			_eli.add_child(man)
			ActorRig.retarget_cached("res://assets/anim/ual1.glb", "Idle", man, file, "ual_idle")
			var ap := ActorRig.player_of(man)
			ap.get_animation("ual_idle").loop_mode = Animation.LOOP_LINEAR
			ap.play("ual_idle")
		"slab":
			m.chapel.shut_doors()
			m.chapel.open_slab(float(ev[2]))
		"turn_bell":  ## another part of the inscription faces the camera
			(m.level_root.get_node("The Great Bell").get_child(0) as Node3D).rotate_y(PI)
		"torches_now":
			m.chapel.light_torches()
		"torches":
			for k in m.chapel._torches.size():
				get_tree().create_timer(0.35 * k).timeout.connect(m.chapel._ignite.bind(m.chapel._torches[(k + 8) % m.chapel._torches.size()]))
		"pull":
			m.chapel.pull()
		"grab":
			p.hero.reach(m.chapel.rope_hand(), "pull")
		"n9_arrive":
			var c7 = m.ch7
			c7.stage_intro(CineDirector.new())   # borrows its carrying of everyone aboard
			var tw := create_tween()
			tw.tween_property(c7.train, "position:z", 0.0, float(ev[2])).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"n9_run":
			_n9_run(22.0)
		"n9_coach":
			m.ch7._start_coach()
		"n9_release":
			m.ch7._let_go(m.ch7.fares[ev[2]])
		"n9_jolt":
			m.ch7.train.jolt()
			m.ch7.train.braking = true
		"n9_fight":
			m.ch7.start_boss()
		"n9_tunnel":
			m.ch7.country.splice(["tunnel_in", "tunnel_mid", "tunnel_mid", "tunnel_out"], -120.0)
		"n9_brake":
			m.ch7.train.braking = true
			m.ch7.run_at(15.0, 2.0)
		"n9_ring":
			m.ch7.train.ring()
			Vfx.impact(m, NumberNine.BELL + Vector3(0.25, -0.2, 0.2), Vector3(0.4, 0.3, 1).normalized(), "metal")
			m.ch7._ring_wave()
		"n9_brink":
			_n9_run(22.0)
			var c7 = m.ch7
			c7._place_brink(77.0)
			c7.train.braking = true
			var tw := create_tween()
			tw.tween_property(c7.country, "speed", 0.0, 7.0)
			tw.tween_callback(func() -> void:
				c7.train.braking = false
				c7.train.set_smoke(false))
			create_tween().tween_method(func(v: float) -> void: c7._light(0.0, v), 0.0, 0.7, 9.0).set_delay(3.0)
		"n9_dawn":
			_n9_run(0.0)
			m.ch7._place_brink(0.0)
			m.ch7.stand_still()
			create_tween().tween_method(func(v: float) -> void: m.ch7._light(0.0, v), 0.35, 1.0, 8.0)
		"n9_ghost":
			m.ghost_train.start()
			_ghosting = true
		"win_night":
			var w = m.winter
			w._nightfall(1.0)
			w._set_lit(float(ev[2]) if ev.size() > 2 else 1.0)
			for k in w.ORDER.size():
				w._hang(k)
		"win_light":
			create_tween().tween_method(m.winter._set_lit, 0.0, 1.0, float(ev[2]))
		"win_finish":
			p.hero.wear_finish()
		"win_sleigh":
			m.winter._sleigh_t = 0.0
		"win_newyear":
			m.winter.new_year()
		"fire":
			p.call("_fire")
		"fan":
			p.hero.request_fan()
		"draw":
			p.hero.play_draw()
		"empty":
			for i in 6:
				p.hero.chambers[i] = p.hero.SPENT
			p.hero._update_rounds()
		"reload":
			p.hero.request_reload()
		"wake":
			for e in get_tree().get_nodes_in_group("enemy"):
				if e != boss:
					e.set_active(true)
		"ride":
			var h = m.get("horse")
			h.global_position = Vector3(100.0, Frontier.height(100.0, -6.0) + 0.05, -6.0)
			h.look_at(h.global_position + Vector3(58.0, 0.0, -14.0), Vector3.UP)
			h.mount(p)
			p.set_mount(h)
			h.speed = h.GALLOP
			Input.action_press("move_forward")
			Input.action_press("sprint")
		"inspect":
			p.hero.request_inspect()
		"fork":
			_fork_drive = true
			boss.visible = true
			m.ch5._pulse_t = 0.0
			m.ch5._pulse_left = -1.0
		"spirit_form":
			_spirit.reveal = 0.0
			_spirit.state = "forming"
