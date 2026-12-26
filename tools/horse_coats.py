"""Five more coats for the horse, painted from his own hide so every vein and whorl stays:
python -I tools/horse_coats.py <project>  ->  assets/models/sk/horse/coats/<name>.jpg
Patterns are laid in the space of his body, not of the picture, so nothing breaks at a seam."""
import json, struct, sys, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
R = sys.argv[1] + "/assets/models/sk/horse/"; S = 1024
b = open(R + "horse.glb", "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); base = 28 + n
def acc(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; t = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
    st = v.get("byteStride") or w * np.dtype(t).itemsize; o = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.stack([np.frombuffer(b, t, w, o + k * st) for k in range(a["count"])])
pr = next(m for m in j["meshes"] if m["name"].startswith("Stallion_Horse"))["primitives"][0]
P, U, I = acc(pr["attributes"]["POSITION"]), acc(pr["attributes"]["TEXCOORD_0"]) % 1.0001, acc(pr["indices"]).reshape(-1, 3)
lo, hi = P.min(0), P.max(0); print("bounds", lo, hi)
pos = np.zeros((S, S, 3), np.float32); hit = np.zeros((S, S), bool)
for t in I:
    uv = U[t] * S; x0, y0 = np.floor(uv.min(0)).astype(int) - 1; x1, y1 = np.ceil(uv.max(0)).astype(int) + 1
    if x1 - x0 > 600 or y1 - y0 > 600: continue
    X, Y = np.meshgrid(np.arange(max(0, x0), min(S, x1)), np.arange(max(0, y0), min(S, y1)))
    A, B, C = uv; d = (B[0] - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (B[1] - A[1])
    if abs(d) < 1e-9: continue
    px, py = X + .5, Y + .5
    u = ((px - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (py - A[1])) / d; v = ((B[0] - A[0]) * (py - A[1]) - (px - A[0]) * (B[1] - A[1])) / d
    e = .6 / max(1.0, abs(d) ** .5); m = (u >= -e) & (v >= -e) & (u + v <= 1 + e)
    q = P[t[0]] + u[..., None] * (P[t[1]] - P[t[0]]) + v[..., None] * (P[t[2]] - P[t[0]])
    pos[Y[m], X[m]] = q[m]; hit[Y[m], X[m]] = True
i2 = nd.distance_transform_edt(~hit, return_distances=False, return_indices=True); pos = pos[i2[0], i2[1]]
size = (hi - lo).max(); up = int(np.argsort(hi - lo)[1]); N = (pos - lo) / size; print("covered", hit.mean(), "up axis guess", up, (hi - lo) / size)
def vnoise(f, seed):
    r = np.random.default_rng(seed); g = r.random((32, 32, 32)); q = (N * f) % 32
    return nd.map_coordinates(g, [q[..., k].ravel() for k in range(3)], order=1, mode="wrap").reshape(S, S)
im = np.asarray(Image.open(R + "horse_6.png").convert("RGB").resize((S, S)), np.float32) / 255
L = im @ np.array([.3, .59, .11]); sat = im.max(2) - im.min(2)
white = nd.gaussian_filter(((sat < .09) & (L > .33)).astype(float), 1.0) > .5
pink = (im[..., 0] > .55) & (im[..., 0] - im[..., 2] > .18) & (im[..., 0] - im[..., 1] > .18)
pink = nd.gaussian_filter(nd.binary_dilation(pink, iterations=4).astype(float), 2)[..., None]
def flatten(mask, s=26):
    w = nd.gaussian_filter(mask.astype(float), s) + 1e-4; m = nd.gaussian_filter(np.where(mask, L, 0), s) / w; return L / np.maximum(m, .02)
edge = nd.gaussian_filter((nd.binary_dilation(white, iterations=3) & ~nd.binary_erosion(white, iterations=3)).astype(float), 1.5)
det = np.where(white, flatten(white), flatten(~white)); det = det * (1 - edge) + edge; det = np.clip(det, .55, 1.5)
np.save(os.environ.get("TEMP", ".") + "/hpos.npy", N)
h = N[..., up]; h = (h - h.min()) / np.ptp(h)       # 0 hoof .. 1 poll
low = np.clip((.34 - h) / .12, 0, 1)                # what a bay has black: from the knee down
darkeye = np.clip((.10 - L) / .05, 0, 1) * (~nd.binary_dilation(white, iterations=2))
def coat(name, body, points, mix=1.0, dapple=0.0, belly=1.15):
    c = np.ones((S, S, 3)) * np.array(body); shade = .86 + .28 * vnoise(9, 3); c = c * shade[..., None]
    c *= (1 + (belly - 1) * np.clip((.62 - h) / .15, 0, 1) * np.clip((h - .42) / .1, 0, 1))[..., None]
    if dapple:
        # ringed spots, strongest over the barrel and the quarter
        r = np.random.default_rng(7); g = .030; q = np.stack(np.meshgrid(*[np.arange(0, 1.05, g)] * 3, indexing="ij"), -1).reshape(-1, 3); pts = q + r.uniform(-.40, .40, q.shape) * g; from scipy.spatial import cKDTree
        d = cKDTree(pts).query(N.reshape(-1, 3))[0].reshape(S, S); ring = np.clip(1 - d / .0175, 0, 1); k = dapple * np.clip((h - .45) / .15, 0, 1)
        c = c * (1 - k[..., None] * .34 + (ring[..., None] ** .7) * k[..., None] * .50)
    k = (low * mix)[..., None]; c = c * (1 - k) + np.array(points) * k
    o = c * (det ** .9)[..., None]; o = o * (1 - pink) + im * pink; o = o * (1 - darkeye[..., None] * .7)
    Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8)).save(R + "coats/%s.jpg" % name, quality=92)
os.makedirs(R + "coats", exist_ok=True)
coat("bay", (.255, .125, .066), (.045, .037, .032)); coat("black", (.056, .050, .048), (.032, .029, .028)); coat("chestnut", (.315, .152, .080), (.28, .14, .08), .6)
coat("palomino", (.56, .425, .255), (.60, .52, .40), .8, 0, 1.10); coat("grey", (.44, .44, .445), (.13, .13, .14), .85, .85)
