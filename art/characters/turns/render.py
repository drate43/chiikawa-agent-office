"""Run with blender -b -P art/characters/turns/render.py -- OUTPUT_DIRECTORY."""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
for character in ("hachiware", "usagi", "chiikawa"):
    filename = "Chiikawa.blend" if character == "chiikawa" else f"{character}.blend"
    source = root / character / "solo_3d_v2" / filename
    bpy.ops.wm.open_mainfile(filepath=str(source))
    scene = bpy.context.scene
    camera = scene.camera
    scene.render.resolution_x = scene.render.resolution_y = 320
    scene.cycles.samples = 5
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    camera.data.ortho_scale = 3.96 if character == "usagi" else 3.52
    center = Vector((0, 0, 1.455 if character == "usagi" else 1.153))
    parts = {o: o.matrix_world.copy() for o in scene.objects if o.type == "MESH" and o.name != "Studio"}
    for direction, degrees in zip(("S","SE","E","NE","N","NW","W","SW"), (0,40,66,132,180,-132,-66,-40)):
        angle = math.radians(degrees)
        camera.location = center + Vector((-7*math.sin(angle), -7*math.cos(angle), 1.18))
        camera.rotation_euler = (center-camera.location).to_track_quat("-Z","Y").to_euler()
        for obj, matrix in parts.items():
            if obj.name.startswith(("Eye","Spark","Brow","Smile glint","Flush","Blush")):
                x = (matrix @ (sum((Vector(p) for p in obj.bound_box), Vector()) / 8)).x
                obj.hide_render = abs(degrees) >= 132 or (abs(degrees) == 66 and x*degrees > 0)
        for frame in range(5):
            phase = (frame-1)*math.pi/2
            for obj, matrix in parts.items():
                obj.matrix_world = matrix
                if not frame:
                    continue
                sign = 1 if obj.location.x > 0 else -1
                step = sign*math.cos(phase)
                if obj.name.startswith("Foot"):
                    obj.location.y -= .218*step
                    obj.location.z += .068*max(0,sign*math.sin(phase)) + .019*abs(step)
                    obj.rotation_euler.x = -.49*step
                else:
                    obj.location.z += .042*abs(math.sin(phase))
                    obj.location.x -= .024*math.sin(phase)
                    # The walking tail lifts behind the body while its root stays attached.
                    if obj.name == "Tail":
                        obj.rotation_euler.y = -.95
                        obj.rotation_euler.x = -.92 + .14*math.sin(phase)
                        obj.location.z += .23
                        obj.location.y += .09
                    if obj.name.startswith("Paw"):
                        obj.rotation_euler.x += .49*step
            scene.render.filepath = str(Path(sys.argv[-1]) / character / f"{direction}{frame}.png")
            bpy.ops.render.render(write_still=True)
