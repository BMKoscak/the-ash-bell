"""Screenshots for the README, store page and website, taken straight from the recorded shots.

    python tools/trailer/stills_113.py
"""
import os, re, subprocess
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
shots = os.path.join(root, "..", "ashbell_build", "trailer", "shots113")
store = os.path.join(root, "..", "ashbell_build", "itch_1_13", "screenshots")
site = os.path.join(root, "..", "bds-home", "assets", "img", "games")
media = os.path.join(root, "docs", "media")
os.makedirs(store, exist_ok=True)
S = dict(hero=("n9_vail", 5.6), trailer_poster=("n9_vail_close", 4.6), n9_coach=("n9_coach", 5.05), n9_diner=("n9_diner", 1.2),
    n9_vail=("n9_vail", 4.4), n9_brink=("n9_brink", 9.6), win_tree=("win_tree", 5.0), win_fireworks=("win_fireworks", 5.8),
    boss_marshal=("marshal", 4.6), boss_foreman=("foreman", 3.6), boss_undertaker=("undertaker", 6.6), boss_deacon=("deacon", 3.4),
    boss_cantor=("cantor_fork", 4.4), boss_precentor=("ch6_precentor", 6.0), boss_conductor=("n9_vail_close", 2.0),
    shot_street=("fp_street", 1.55), shot_colt=("win_colt", 1.4), shot_frontier=("horse_ride", 2.2), shot_cinder_rest=("ch4_street", 1.5),
    shot_ch6_lamps=("ch6_lamps", 3.0), shot_spirit=("spirit", 2.4), shot_ghost_train=("n9_ghost", 6.4))
for name, (shot, t) in S.items():
    log = open(os.path.join(shots, shot + ".log"), encoding="utf8", errors="ignore").read()
    roll = int(re.search(r"ROLL frame (\d+)", log).group(1)) / 60
    src = os.path.join(shots, shot + ".avi")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-ss", "%.3f" % (roll + t), "-i", src, "-frames:v", "1", "-q:v", "2", os.path.join(store, name + ".jpg")], check=True)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(store, name + ".jpg"), "-vf", "scale=1600:-1:flags=lanczos", "-q:v", "3", os.path.join(media, name + ".jpg")], check=True)
for f, n in dict(hero="hero", rail="n9_vail", street="win_fireworks", frontier="shot_frontier", coach="n9_coach", winter="win_tree", mine="shot_cinder_rest").items():
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(store, n + ".jpg"), "-vf", "scale=%d:-1:flags=lanczos" % (640 if f == "rail" else 1920), "-c:v", "libwebp", "-quality", "82", os.path.join(site, "the-ash-bell-%s.webp" % f)], check=True)
print("ok", len(S))
