# Gemini 1024x572 canvas copy -> 1672x941 background: remove the bottom-right sparkle watermark, crop 4 px a side
# to the room_shell aspect (1016x572 = 1.776), Lanczos upscale. Pillow only.
# Usage: python3 postprocess.py <raw.png> <out.png>
import json, sys
from PIL import Image, ImageFilter

BOX = (908, 455, 964, 512)  # watermark search box on the 1024x572 canvas (sparkle measured at 917..953 x 465..502)
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
med = im.filter(ImageFilter.MedianFilter(41)).load()
px = im.load()
x0, y0, x1, y1 = BOX
lum = lambda c: sum(c) / 3.0
# the sparkle is a light translucent overlay: brighter than the local median
mask = {(x, y) for x in range(x0, x1) for y in range(y0, y1) if lum(px[x, y]) - lum(med[x, y]) > 8}
for _ in range(2):  # grow 2 px for the soft edge, inside the box
    mask |= {(x + dx, y + dy) for x, y in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if x0 <= x + dx < x1 and y0 <= y + dy < y1}
def row_fill(x, y):  # linear between the nearest unmasked pixels left and right on the row
    l = x
    while (l, y) in mask: l -= 1
    r = x
    while (r, y) in mask: r += 1
    t = (x - l) / (r - l)
    return tuple(px[l, y][i] * (1 - t) + px[r, y][i] * t for i in range(3))
fill = {p: row_fill(*p) for p in mask}
get = lambda p: fill[p] if p in fill else px[p]
for _ in range(150):  # diffusion from the unmasked neighbours
    fill = {(x, y): tuple(sum(get(q)[i] for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) / 4 for i in range(3)) for x, y in mask}
for p, c in fill.items():
    px[p] = tuple(int(round(v)) for v in c)
im.crop((4, 0, 1020, 572)).resize((1672, 941), Image.LANCZOS).save(out)
print(json.dumps({"source": src.split("/")[-1], "masked_pixels": len(mask), "crop": [4, 0, 1020, 572], "size": [1672, 941]}))
