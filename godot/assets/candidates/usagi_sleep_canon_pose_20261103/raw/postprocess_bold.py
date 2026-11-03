# Cut a one-figure Gemini image (flat mint background) into a 128x128 RGBA sleeping frame that
# matches the current usagi sleeping_S_0.png: same body width (88 px), feet/bottom on y=114, same
# horizontal centre. Background removal follows ../../mob_ramen_eating_20261103/raw/postprocess.py
# (green-dominant pixels, two fringe passes, largest 8-connected figure; no painted pixels).
# Pillow only. Usage: python3 postprocess_bold.py <raw.png> <current_sleeping.png> <out.png> <kernel>
# Bold variant: the lying pose is ~2.7x wider than tall, so at the 88 px body width the raw outline
# shrinks below 1 px. Before downscaling, dark line pixels are grown inside the silhouette with a
# MaxFilter(<kernel>) so lines stay ~2 px; no new shapes are painted, the silhouette is unchanged.
import json, sys
from collections import deque
from statistics import median
from PIL import Image, ImageFilter

CELL = 128
GREEN = 18

src, cur_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
cx0, cy0, cx1, cy1 = Image.open(cur_path).convert("RGBA").getbbox()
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

seen = [[False] * w for _ in range(h)]
best = []
for y0 in range(h):
    for x0 in range(w):
        if fg[y0][x0] and not seen[y0][x0]:
            q = deque([(x0, y0)])
            seen[y0][x0] = True
            pts = []
            while q:
                x, y = q.popleft()
                pts.append((x, y))
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and fg[ny][nx] and not seen[ny][nx]:
                            seen[ny][nx] = True
                            q.append((nx, ny))
            if len(pts) > len(best):
                best = pts  # the watermark star and specks drop out
xs = [p[0] for p in best]
ys = [p[1] for p in best]
x0, y0, x1, y1 = min(xs), min(ys), max(xs) + 1, max(ys) + 1
# holes inside the figure (enclosed mint) are not in `best`; keep them only if they are not background-coloured
cut = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
cp = cut.load()
for x, y in best:
    cp[x - x0, y - y0] = px[x, y] + (255,)
K = int(sys.argv[4])
dark = cut.convert("L").point(lambda v: 255 if v < 110 else 0)
dark = Image.composite(dark, Image.new("L", cut.size, 0), cut.getchannel("A"))
line = tuple(median(c) for c in zip(*[p[:3] for p, d in zip(cut.getdata(), dark.getdata()) if d]))
grown = dark.filter(ImageFilter.MaxFilter(K))
inside = Image.composite(grown, Image.new("L", cut.size, 0), cut.getchannel("A"))
cut = Image.composite(Image.new("RGBA", cut.size, tuple(int(v) for v in line) + (255,)), cut, inside)
scale = (cx1 - cx0) / cut.width
nw, nh = round(cut.width * scale), round(cut.height * scale)
cut = cut.resize((nw, nh), Image.LANCZOS)
frame = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
x, y = round((cx0 + cx1) / 2 - nw / 2), cy1 - nh
assert x >= 0 and x + nw <= CELL and y >= 0, (x, nw, y)
frame.alpha_composite(cut, (x, y))
frame.putalpha(frame.getchannel("A").point(lambda v: 0 if v < 64 else v))
frame.save(out)
print(json.dumps({"source": src.split("/")[-1], "background_rgb": list(bg), "green_threshold": GREEN, "bold_kernel": K, "line_rgb": list(line), "raw_bbox": [x0, y0, x1, y1], "scale": round(scale, 5), "current_bbox": [cx0, cy0, cx1, cy1], "out_bbox": list(frame.getbbox()), "size": list(frame.size), "mode": frame.mode}))
