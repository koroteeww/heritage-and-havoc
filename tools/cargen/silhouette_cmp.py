"""Compare side silhouettes: forma --view right render vs reference (photo mask or another render).
Usage: python silhouette_cmp.py render.png reference.png [--flip] [--out diff.png]
Both images are thresholded against their corner background colour, cropped to the silhouette bbox,
scaled to the same length (car length = bbox width), and compared: IoU, roofline/bottom-line error per column."""
import sys
import numpy as np
from PIL import Image
def mask(path, flip=False, tol=28):
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    h, w, _ = a.shape
    a = a[int(h * 0.04):, :]                       # drop the view label strip
    bg = np.median(np.concatenate([a[:5, :5].reshape(-1, 3), a[:5, -5:].reshape(-1, 3)]), axis=0)
    m = np.abs(a - bg).sum(axis=2) > tol
    ys, xs = np.nonzero(m)
    m = m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return m[:, ::-1] if flip else m
def norm(m, W=800):
    H = max(1, round(m.shape[0] * W / m.shape[1]))
    return np.asarray(Image.fromarray(m.astype(np.uint8) * 255).resize((W, H), Image.NEAREST)) > 127
args = [x for x in sys.argv[1:] if not x.startswith("--")]
a, b = norm(mask(args[0])), norm(mask(args[1], "--flip" in sys.argv))
H = max(a.shape[0], b.shape[0])
pad = lambda m: np.pad(m, ((H - m.shape[0], 0), (0, 0)))   # align at the ground (bottom)
a, b = pad(a), pad(b)
iou = (a & b).sum() / max(1, (a | b).sum())
def top(m): return np.array([np.argmax(c) if c.any() else m.shape[0] for c in m.T])
dt = (top(a) - top(b)) / a.shape[1] * 100   # roofline error in % of car length
print(f"IoU={iou:.3f}  height/length ratio A={a.shape[0]/a.shape[1]:.3f}  roofline |err| mean={np.abs(dt).mean():.2f}% max={np.abs(dt).max():.2f}% of length")
for q in range(10):
    s = slice(q * 80, (q + 1) * 80)
    print(f"  x {q*10:3d}-{q*10+10:3d}%: roofline err {dt[s].mean():+.2f}% (+ = model lower)")
if "--out" in sys.argv:
    o = sys.argv[sys.argv.index("--out") + 1]
    img = np.zeros(a.shape + (3,), np.uint8) + 255
    img[a & ~b] = (220, 40, 40); img[b & ~a] = (40, 90, 220); img[a & b] = (150, 150, 150)
    Image.fromarray(img).save(o); print("diff image:", o)
