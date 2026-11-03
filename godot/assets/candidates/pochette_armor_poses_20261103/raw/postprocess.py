# Cut a 3-pose Gemini sheet (mint background) into idle/work/welcome PNGs on one canvas. Pillow only.
# Usage: python3 postprocess.py <raw.png> <out_dir>
# Canvas 344x520 = 4x the layout display_size 86x130, so the stretched draw keeps the aspect.
import json, sys
from collections import deque
from statistics import median
from PIL import Image

CANVAS = (344, 520)
BODY_H = 480   # 120 px of the 130 px display rect (labor_armor: 118 of 128)
FEET_Y = 506   # 126.5 px of 130 (labor_armor: 126 of 128)
GREEN = 18     # background = green-dominant pixel (G - max(R, B) >= GREEN); light grey armour sits within 33 of the mint, so a distance test eats it
POSES = ["idle", "work", "welcome"]

src, out_dir = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
w, h = im.size
px = im.load()
border = [px[x, y] for x in range(w) for y in list(range(6)) + list(range(h - 6, h))]
bg = tuple(median(c[i] for c in border) for i in range(3))
fg = [[px[x, y][1] - max(px[x, y][0], px[x, y][2]) < GREEN for x in range(w)] for y in range(h)]


def is_bg(x, y):
    return not (0 <= x < w and 0 <= y < h) or not fg[y][x]


# Faintly green anti-alias fringe touching the background goes too (two passes); figure colours are not green-dominant.
for _ in range(2):
    drop = []
    for y in range(h):
        for x in range(w):
            if fg[y][x] and any(is_bg(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                r, g, b = px[x, y]
                if g > max(r, b) + 6:
                    drop.append((x, y))
    for x, y in drop:
        fg[y][x] = False

# 8-connected components
label = [[0] * w for _ in range(h)]
comps = []
for y0 in range(h):
    for x0 in range(w):
        if fg[y0][x0] and not label[y0][x0]:
            n = len(comps) + 1
            q = deque([(x0, y0)])
            label[y0][x0] = n
            pts = []
            while q:
                x, y = q.popleft()
                pts.append((x, y))
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and fg[ny][nx] and not label[ny][nx]:
                            label[ny][nx] = n
                            q.append((nx, ny))
            comps.append(pts)
figs = sorted(comps, key=len, reverse=True)[:3]  # three figures; watermark and specks drop out
figs.sort(key=lambda pts: min(p[0] for p in pts))


def bbox(pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


scale = BODY_H / (bbox(figs[0])[3] - bbox(figs[0])[1])  # one scale for all three poses, from idle height
meta = {"source": src.split("/")[-1], "background_rgb": list(bg), "green_threshold": GREEN, "scale": round(scale, 5), "poses": {}}
for pose, pts in zip(POSES, figs):
    x0, y0, x1, y1 = bbox(pts)
    cut = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    cp = cut.load()
    for x, y in pts:
        cp[x - x0, y - y0] = px[x, y] + (255,)
    # Horizontal anchor: centre of the helmet (top 10% of the figure; a waving hand reaches 12%), so raised arms do not shift the body.
    head_x = [x for x, y in pts if y < y0 + (y1 - y0) * 0.10]
    head_cx = (min(head_x) + max(head_x) + 1) / 2.0 - x0
    nw, nh = round(cut.width * scale), round(cut.height * scale)
    cut = cut.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    x, y = round(CANVAS[0] / 2 - head_cx * scale), FEET_Y - nh
    assert x >= 0 and x + nw <= CANVAS[0] and y >= 0, (pose, x, nw, y)
    canvas.alpha_composite(cut, (x, y))
    a = canvas.getchannel("A").point(lambda v: 0 if v < 64 else v)  # drop faint resize halo
    canvas.putalpha(a)
    canvas.save(f"{out_dir}/{pose}.png")
    meta["poses"][pose] = {"raw_bbox": [x0, y0, x1, y1], "canvas_bbox": list(canvas.getbbox())}
print(json.dumps(meta))
