"""Render selected close-ups from a resident's existing, keyed V2 Blender file.

blender -b art/characters/<id>/solo_3d_v2/motions.blend --python-exit-code 1 \
    -P art/characters/turns/render_room_poses.py -- /absolute/staging
"""
import json
from pathlib import Path
import sys

import bpy


def render():
    scene = bpy.context.scene
    resident = Path(bpy.data.filepath).parents[1].name
    out = Path(sys.argv[sys.argv.index("--") + 1]) / resident
    out.mkdir(exist_ok=True, parents=True)
    markers = {marker.name: marker.frame for marker in scene.timeline_markers}
    # The receipt and return desks can be approached from different directions.
    actions = [name for name in markers if name.startswith("idle_")]
    meals = {"chiikawa": "ramen_dining", "usagi": "ramen_dining", "hachiware": "ramen_dining",
             "shisa": "shisa_v1_noodles", "momonga": "momonga_v1_ramen", "rakko": "rakko_v1_ramen"}
    actions += [meals.get(resident, "eating") + "_S", "context_sleeping_S", "studying_S"]
    actions += {"shisa": ["shisa_v1_study_S", "shisa_v1_serve_S"],
                "kani": ["kani_v1_book_S", "kani_v1_sort_books_S", "kani_v1_offer_S"], "rakko": ["rakko_v1_mentor_S", "rakko_v1_read_S", "rakko_v1_dessert_S"],
                "momonga": ["context_studying_S", "momonga_v1_signature_reaction_S",
                            "momonga_v1_tail_S", "momonga_v1_cute_pose_S"], "kurimanju": ["kurimanju_v1_sip_S", "kurimanju_v1_snack_S", "kurimanju_v1_shell_S"]}.get(resident, [])
    # The two extra bowl performances have separate editable files and just one marker.
    if Path(bpy.data.filepath).stem == "ramen":
        actions = [f"{resident}_v1_ramen_S"]
    elif len([a for a in actions if a.startswith("idle_")]) != 8:
        raise ValueError("Incomplete V2 turns for " + resident)
    scene.render.resolution_x = scene.render.resolution_y = 768
    scene.render.resolution_percentage = 100
    scene.render.use_persistent_data = False
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    clips = {}
    for action in actions:
        start = markers[action]
        count = 4 if action.startswith("idle_") else 8
        for offset in range(count):
            scene.frame_set(start + offset)
            scene.render.filepath = str(out / f"{action}_{offset}.png")
            bpy.ops.render.render(write_still=True)
        clips[action] = count
    (out / "poses.json").write_text(json.dumps(clips, indent=2) + "\n")
    print(f"Rendered {resident} {sum(clips.values())} room frames")


render()
