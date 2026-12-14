"""From the V2 root, run blender -b -t 4 --factory-startup --python-exit-code 2 -P art/creatures/build.py
Append -- followed by one or more creature IDs to rebuild individual animations.
"""
import hashlib
import importlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile

import bpy

BASE = Path(__file__).resolve().parent
OUT = BASE.parents[1] / "godot/assets/candidates/v2_encounter_models"
sys.path.insert(0, str(BASE))
sys.dont_write_bytecode = True
MODULES = {
    "anoko": ["anoko"],
    "forest": ["dekatsuyo", "mask", "ode", "goblin"],
    "meadow": ["moss_pebble", "wild_beast", "bug", "kabuto"],
    "visitors": ["star_trio", "elephant"],
    "kendama": ["kendama"],
    "yamanba": ["yamanba"],
}
MODELS = {key: mod for mod, keys in MODULES.items() for key in keys}


def render(key):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    scene = bpy.context.scene
    scene.name = key
    scene.frame_start, scene.frame_end = 1, 8
    scene.render.fps = 6
    camera = bpy.data.cameras.new("Front")
    camera.type = "ORTHO"
    camera.ortho_scale = 320
    camera.clip_end = 1800
    scene.camera = bpy.data.objects.new("Field guide", camera)
    scene.collection.objects.link(scene.camera)
    scene.camera.location = (160,-160,800)
    scene.unit_settings.scale_length = .005
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.transparent_max_bounces = 32
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = 320
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.file_format = "PNG"
    scene.render.dither_intensity = 0
    getattr(importlib.import_module(MODELS[key]), key)()
    scene.frame_set(1)
    scene.render.filepath = "//renders/" + key + "/"
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.region_3d.view_location = (160,-160,0)
            view.region_3d.view_distance = 430
            view.region_3d.view_perspective = "ORTHO"
            view.region_3d.view_rotation = (1,0,0,0)
            view.shading.color_type = "MATERIAL"
            view.overlay.show_overlays = False
    bpy.ops.wm.save_as_mainfile(filepath=str(BASE / (key + ".blend")), compress=True)
    with tempfile.TemporaryDirectory() as frames:
        scene.render.filepath = frames + "/"
        bpy.ops.render.render(animation=True)
        # Join original RGBA frames without resizing or re-encoding through a video format.
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-start_number", "1",
                        "-i", frames+"/%04d.png", "-vf", "tile=8x1",
                        "-pix_fmt", "rgba", "-frames:v", "1", str(OUT / (key+".png"))],check=True)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def catalog():
    repo = BASE.parents[1]
    sources = {
        "moss_pebble": "moss_pebble_v2/sheet.png",
        "wild_beast": "event_creature_20261103/sheet.png",
    }
    generators = [BASE / (mod+".py") for mod in ("forms", *MODULES)]
    generators.append(BASE.parent / "characters/armor_staff/build.py")
    data = {
        "status": "unapproved_temporary_candidate",
        "distribution_allowed": False,
        "source": str(Path(__file__).relative_to(repo)),
        "source_sha256": sha(Path(__file__)),
        "dependencies": {str(path.relative_to(repo)): sha(path) for path in generators},
        "scope": "V2 조우 후보에 보이는 특징을 바탕으로 입체 조형을 제작했습니다. 가려진 부분과 몸짓은 마을용으로 구성했습니다.",
        "columns": 8, "cell_size": [320,320], "foot_pivot": [160,304], "fps": 6,
        "sprites": [],
    }
    for key, module in MODELS.items():
        original = OUT.parent / sources.get(key, f"tv_encounter_{key}_v2/sprite.png")
        model = BASE / (key+".blend")
        sprite = OUT / (key+".png")
        data["sprites"].append({
            "path": "res://" + str(sprite.relative_to(repo / "godot")), "sha256": sha(sprite),
            "model": str(model.relative_to(repo)), "model_sha256": sha(model),
            "generator": str((BASE / (module+".py")).relative_to(repo)),
            "reference": str(original.relative_to(repo)), "reference_sha256": sha(original),
        })
    (OUT/"SOURCE.json").write_text(json.dumps(data, ensure_ascii=False, indent=2)+"\n")


OUT.mkdir(exist_ok=True, parents=True)
selection = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
if selection != ["--catalog"]:
    for key in selection or MODELS:
        render(key)
if all((OUT / (key+".png")).is_file() for key in MODELS):
    catalog()
