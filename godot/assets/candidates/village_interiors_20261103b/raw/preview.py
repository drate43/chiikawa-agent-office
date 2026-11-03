# Offline preview: each room with its owner's context_sleeping frame on the sleep_spot point (floor) (data/house_interiors.json),
# drawn the way village_house_interior.gd draws it (foot pivot 64,114 on the point, display_scale x sleeper_scale,
# flip), then the whole picture shrunk to the 900x600 room (0.538) like the game. Usage: run from godot/.
import json
from PIL import Image
houses = json.load(open("data/house_interiors.json"))["houses"]
SLEEP = {"chiikawa": ("chiikawa_sleep_context_v1/sleep_S_0.png", 1.088235), "hachiware": ("hachiware_sleep_context_v1/sleeping.png", 1.0), "usagi": ("usagi_sleep_context_v1/sleeping_S_0.png", 1.0)}
rows = []
for house in houses:
    room = Image.open(house["image"].replace("res://", "")).convert("RGBA")
    who = house["owners"][0] if house["owners"] else "usagi"
    path, ds = SLEEP[who]
    frame = Image.open("assets/candidates/" + path).convert("RGBA")
    k = ds * house["sleeper_scale"]
    sprite = frame.resize((round(128 * k), round(128 * k)), Image.LANCZOS)
    if house["flip"]:
        sprite = sprite.transpose(Image.FLIP_LEFT_RIGHT)
    bx, by = house["sleep_spot"]
    room.alpha_composite(sprite, (round(bx - 64 * k), round(by - 114 * k)))
    scale = min(900 / room.width, 600 / room.height)
    rows.append(room.resize((round(room.width * scale), round(room.height * scale)), Image.LANCZOS))
sheet = Image.new("RGBA", (rows[0].width, sum(r.height for r in rows) + 10 * (len(rows) - 1)), (40, 40, 40, 255))
y = 0
for r in rows:
    sheet.alpha_composite(r, (0, y)); y += r.height + 10
sheet.convert("RGB").save("assets/candidates/village_interiors_20261103b/contact.png")
print(sheet.size)
