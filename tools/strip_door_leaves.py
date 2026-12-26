"""Takes the door leaves that were modelled standing open out of the town kits, in place, so real doors
can hang there (scripts/world/doors.gd). python -I tools/strip_door_leaves.py <project>; safe to run again."""
import json, struct, sys
import numpy as np
P = sys.argv[1] + "/assets/models/town/"
WALL, F = .2, .3
# building: (file, [(x, z, outward normal, width)])
DOORS = {"general_store": ("red_hollow_town.glb", [(0, 5.0, (0, 1), 1.6)]), "sheriff": ("red_hollow_town.glb", [(-.72, 4.5, (0, 1), 1.3)]),
         "hotel": ("rooms.glb", [(0, 5.5, (0, 1), 1.6)]), "gunsmith": ("rooms.glb", [(-2.18, 4.3, (0, 1), 1.3)]),
         "depot": ("rooms.glb", [(3.5, 2.1, (1, 0), 1.6), (-3.5, 2.1, (-1, 0), 1.4)])}
T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
for f in ("red_hollow_town.glb", "rooms.glb"):
    raw = bytearray(open(P + f, "rb").read()); n = struct.unpack("<I", raw[12:16])[0]; j = json.loads(raw[20:20 + n]); base = 20 + n + 8
    def view(i, w):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; assert v.get("byteStride", 0) in (0, 4 * w)
        return np.frombuffer(raw, T[a["componentType"]], a["count"] * w, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w), a, v
    for name, (file, doors) in DOORS.items():
        if file != f: continue
        root = next(x for x in j["nodes"] if x.get("name") == name)
        for c in root["children"]:
            nd = j["nodes"][c]
            if "mesh" not in nd: continue
            assert not any(k in nd for k in ("rotation", "scale", "translation")), nd
            for pr in j["meshes"][nd["mesh"]]["primitives"]:
                pos = view(pr["attributes"]["POSITION"], 3)[0]; idx, a, v = view(pr["indices"], 1); tri = idx.reshape(-1, 3); gone = np.zeros(len(tri), bool)
                for x, z, nm, w in doors:
                    out = pos[:, 0] * nm[0] + pos[:, 2] * nm[1] - (x * nm[0] + z * nm[1]); along = np.abs((pos[:, 0] - x) * nm[1] + (pos[:, 2] - z) * nm[0])
                    ins = (out < -WALL - .052) & (out > -WALL - .175) & (along > w / 2 + .10) & (along < w / 2 + .15 + (w if w <= 1.3 else w / 2)) & (pos[:, 1] > F) & (pos[:, 1] < 2.8)
                    gone |= ins[tri].all(axis=1)
                if gone.any():
                    keep = tri[~gone].reshape(-1); off = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
                    b = keep.tobytes(); raw[off:off + len(b)] = b; a["count"] = len(keep)
                    print(f, name, nd["name"], j["materials"][pr["material"]]["name"], "took", int(gone.sum()), "of", len(tri))
    for m in j["meshes"]: m["primitives"] = [p for p in m["primitives"] if j["accessors"][p["indices"]]["count"]]
    for a in j["accessors"]:      # nobody reads these any more, but an importer turns an empty one away
        if a["count"] == 0:
            a["count"] = 1; [a.pop(k, None) for k in ("bufferView", "byteOffset", "min", "max")]
    js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    body = bytes(raw[20 + n:]); out = struct.pack("<4sII", b"glTF", 2, 20 + len(js) + len(body) - 0) + struct.pack("<I4s", len(js), b"JSON") + js + body
    open(P + f, "wb").write(out)
j = json.loads((lambda b: b[20:20 + struct.unpack("<I", b[12:16])[0]])(open(P + "lootables.glb", "rb").read()))
for m in j["meshes"]:
    if "oor_" in m["name"].lower(): print(m["name"], [j["accessors"][p["attributes"]["POSITION"]][k] for p in m["primitives"] for k in ("min", "max")])
