# Cut a 3-pose Gemini sheet (mint background) into a 4-frame 160 px sheet (640x160) with the gray mob's
# foot pivot (80, 130). Background removal is the same as ../../pochette_armor_poses_20261103/raw/postprocess.py
# (green-dominant pixels, two fringe passes, three largest 8-connected figures; no painted pixels).
# Scale: one factor for all poses, the hold pose's height = the idle frame's body height, so the body
# keeps its in-game size. Pillow only. Usage: python3 postprocess.py <raw.png> <idle_frame.png> <out_dir>
import json, sys
from collections import deque
from statistics import median
from PIL import Image

CELL = 160
PIVOT = (80, 130)
GREEN = 18
ORDER = [0, 1, 0, 2]  # hold, drink, hold, chew

src, idle_path, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]
idle = Image.open(idle_path).convert("RGBA")
ix0, iy0, ix1, iy1 = idle.getbbox()
im = Image.open(src).convert("RGB")
w, h = im.size
px = im.load()
border = [px[x, y] for x in range(w) for y in list(range(6)) + list(range(h - 6, h))]
bg = tuple(median(c[i] for c in border) for i in range(3))
fg = [[px[x, y][1] - max(px[x, y][0], px[x, y][2]) < GREEN for x in range(w)] for y in range(h)]


def is_bg(x, y):
    return not (0 <= x < w and 0 <= y < h) or not fg[y][x]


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
figs = sorted(comps, key=len, reverse=True)[:3]  # motion lines and the watermark star drop out
figs.sort(key=lambda pts: min(p[0] for p in pts))


def bbox(pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


scale = (iy1 - iy0) / (bbox(figs[0])[3] - bbox(figs[0])[1])
idle_head = [x for y in range(iy0, iy0 + round((iy1 - iy0) * 0.15)) for x in range(ix0, ix1) if idle.getpixel((x, y))[3] > 16]
head_target = (min(idle_head) + max(idle_head) + 1) / 2.0
meta = {"source": src.split("/")[-1], "background_rgb": list(bg), "green_threshold": GREEN, "scale": round(scale, 5), "idle_bbox": [ix0, iy0, ix1, iy1], "order": ORDER, "poses": []}
cells = []
for pts in figs:
    x0, y0, x1, y1 = bbox(pts)
    cut = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    cp = cut.load()
    for x, y in pts:
        cp[x - x0, y - y0] = px[x, y] + (255,)
    head_x = [x for x, y in pts if y < y0 + (y1 - y0) * 0.15]  # ears and head top: a lifted bowl does not shift the body
    head_cx = (min(head_x) + max(head_x) + 1) / 2.0 - x0
    nw, nh = round(cut.width * scale), round(cut.height * scale)
    cut = cut.resize((nw, nh), Image.LANCZOS)
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    x, y = round(head_target - head_cx * scale), iy1 - nh
    assert x >= 0 and x + nw <= CELL and y >= 0, (x, nw, y)
    cell.alpha_composite(cut, (x, y))
    cell.putalpha(cell.getchannel("A").point(lambda v: 0 if v < 64 else v))
    cells.append(cell)
    meta["poses"].append({"raw_bbox": [x0, y0, x1, y1], "cell_bbox": list(cell.getbbox())})
sheet = Image.new("RGBA", (CELL * len(ORDER), CELL), (0, 0, 0, 0))
for i, pose in enumerate(ORDER):
    sheet.alpha_composite(cells[pose], (CELL * i, 0))
    cells[pose].save(f"{out_dir}/frame_{i:02d}.png")
sheet.save(f"{out_dir}/sheet.png")
print(json.dumps(meta))
