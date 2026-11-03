# Cut a Gemini row image (flat mint background) into transparent RGBA pieces. Background removal follows
# ../../usagi_sleep_canon_pose_20261103/raw/postprocess_bold.py (green-dominant pixels, two fringe passes,
# 8-connected figures; no painted pixels). Before downscaling, brown outline pixels are grown inside each
# silhouette (MaxFilter) so the line stays about 2 px at the stored size; the silhouette is unchanged.
# Pillow only.
#   props:    python3 postprocess.py props <raw.png> <out_dir> name:height ...   (one piece per name, left to right)
#   creature: python3 postprocess.py creature <raw.png> <sheet.png> <widest_px> [flip]
# Props are stored at 2x their in-game height (scale 0.5 in world_events.json); the creature sheet is
# 4 cells of 160 px with every figure's bottom on y=130 and one common scale.
import json, sys
from collections import deque
from PIL import Image, ImageFilter

GREEN = 18


def figures(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    # Background = green-dominant pixels near the border colour that connect to the image edge, so green
    # inside a figure (watermelon rind, mint scoop) stays.
    edge = [px[x, y] for x in range(w) for y in (0, h - 1)]
    bg = tuple(sorted(c[i] for c in edge)[len(edge) // 2] for i in range(3))
    near = lambda c: c[1] - max(c[0], c[2]) >= GREEN and sum((c[i] - bg[i]) ** 2 for i in range(3)) < 50 ** 2
    fg = [[True] * w for _ in range(h)]
    q = deque((x, y) for x in range(w) for y in (0, h - 1) if near(px[x, y]))
    for x, y in q:
        fg[y][x] = False
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and fg[ny][nx] and near(px[nx, ny]):
                fg[ny][nx] = False
                q.append((nx, ny))
    for _ in range(2):
        drop = []
        for y in range(h):
            for x in range(w):
                if fg[y][x]:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if not (0 <= nx < w and 0 <= ny < h) or not fg[ny][nx]:
                            r, g, b = px[x, y]
                            if g > max(r, b) + 6:
                                drop.append((x, y))
                            break
        for x, y in drop:
            fg[y][x] = False
    seen = [[False] * w for _ in range(h)]
    found = []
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
                found.append(pts)
    found.sort(key=len, reverse=True)
    return px, found


def cut(px, pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    x0, y0 = min(xs), min(ys)
    img = Image.new("RGBA", (max(xs) + 1 - x0, max(ys) + 1 - y0), (0, 0, 0, 0))
    ip = img.load()
    for x, y in pts:
        ip[x - x0, y - y0] = px[x, y] + (255,)
    return img, [x0, y0, max(xs) + 1, max(ys) + 1]


def bold(img, factor, line_px=5, target=4):
    # brown outline only (dark and red-leaning), so dark green stripes are not turned into lines
    k = max(1, round(target / factor - line_px + 1)) | 1
    if k == 1:
        return img, k
    dark = Image.new("L", img.size, 0)
    dp, ip = dark.load(), img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = ip[x, y]
            if a and (r * 299 + g * 587 + b * 114) / 1000 < 90 and r > g + 15:
                dp[x, y] = 255
    grown = Image.composite(dark.filter(ImageFilter.MaxFilter(k)), Image.new("L", img.size, 0), img.getchannel("A"))
    return Image.composite(Image.new("RGBA", img.size, (95, 58, 40, 255)), img, grown), k


def finish(img):
    img.putalpha(img.getchannel("A").point(lambda v: 0 if v < 64 else v))
    return img


mode = sys.argv[1]
px, found = figures(sys.argv[2])
if mode == "props":
    specs = [a.split(":") for a in sys.argv[4:]]
    pieces = sorted(found[: len(specs)], key=lambda pts: min(p[0] for p in pts))  # the watermark star drops out
    report = []
    for (name, height), pts in zip(specs, pieces):
        img, box = cut(px, pts)
        factor = 2 * float(height) / img.height
        img, k = bold(img, factor)
        img = finish(img.resize((round(img.width * factor), round(img.height * factor)), Image.LANCZOS))
        out = Image.new("RGBA", (img.width + 4, img.height + 2), (0, 0, 0, 0))  # 2 px side margins, bottom flush
        out.alpha_composite(img, (2, 2))
        out.save(f"{sys.argv[3]}/{name}.png")
        report.append({"name": name, "raw_bbox": box, "factor": round(factor, 4), "bold_kernel": k, "size": list(out.size)})
    print(json.dumps(report))
else:
    CELL, FOOT = 160, 130
    pieces = sorted(found[:4], key=lambda pts: min(p[0] for p in pts))
    cuts = [cut(px, pts) for pts in pieces]
    factor = float(sys.argv[4]) / max(img.width for img, _ in cuts)
    sheet = Image.new("RGBA", (CELL * 4, CELL), (0, 0, 0, 0))
    report = []
    for i, (img, box) in enumerate(cuts):
        img, k = bold(img, factor)
        img = finish(img.resize((round(img.width * factor), round(img.height * factor)), Image.LANCZOS))
        if len(sys.argv) > 5 and sys.argv[5] == "flip":
            img = img.transpose(Image.FLIP_LEFT_RIGHT)  # the engine's stand-in faces west and flips east
        x, y = i * CELL + (CELL - img.width) // 2, FOOT - img.height
        assert y > 0 and img.width < CELL - 2, (i, img.size)
        sheet.alpha_composite(img, (x, y))
        report.append({"frame": i, "raw_bbox": box, "bold_kernel": k, "size": list(img.size)})
    sheet.save(sys.argv[3])
    print(json.dumps({"factor": round(factor, 4), "frames": report}))
