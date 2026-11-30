"""Create and export an original hooded background visitor from three orthographic views."""

import argparse
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_sprites import export

ASSET = "background_visitor"
VIEWS = {
    "front": (0, -6, 0.55),
    "right": (-6, 0, 0.55),
    "rear": (0, 6, 0.55),
}
CAMERA_TARGET = Vector((0, 0, 0.94))


def aim_camera(camera, direction):
    camera.location = CAMERA_TARGET + Vector(direction)
    camera.rotation_euler = (CAMERA_TARGET - camera.location).to_track_quat("-Z", "Y").to_euler()


def material(name, color):
    def linear(channel):
        value = int(channel, 16) / 255
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4

    rgb = tuple(linear(color[i : i + 2]) for i in (0, 2, 4))
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*rgb, 1)
    result.use_nodes = True
    surface = result.node_tree.nodes.get("Principled BSDF")
    surface.inputs["Base Color"].default_value = (*rgb, 1)
    surface.inputs["Emission Color"].default_value = (*rgb, 1)
    surface.inputs["Emission Strength"].default_value = 0.94
    surface.inputs["Roughness"].default_value = 1
    surface.inputs["Specular IOR Level"].default_value = 0
    return result


def ellipsoid(collection, name, position, size, surface, lean=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, location=position)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    obj.rotation_euler.y = lean
    obj.data.materials.append(surface)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    for previous in list(obj.users_collection):
        previous.objects.unlink(obj)
    collection.objects.link(obj)
    return obj


def fuse(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.remesh_voxel_size = 0.012
    bpy.ops.object.voxel_remesh()
    soften = obj.modifiers.new("Soften cloth joins", "SMOOTH")
    soften.factor = 1.2
    soften.iterations = 6
    bpy.ops.object.modifier_apply(modifier=soften.name)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True


def seed(source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    collection = bpy.data.collections.new(ASSET)
    scene.collection.children.link(collection)
    lavender = material("Soft lavender hood", "BEB0DA")
    plum = material("Heather jumpsuit", "A294C2")
    binding = material("Pale lilac binding", "DDD0EE")
    slate = material("Muted slate opening", "758899")
    ink = material("Dark plum", "423D51")
    gold = material("Brass tab", "E1B981")

    # The hood nubs, opening, clasp and back tab are original shapes.
    hood = [
        ellipsoid(collection, "Hood volume", (0, 0.035, 1.26), (0.68, 0.46, 0.55), lavender),
        ellipsoid(collection, "Tall hood nub", (-0.38, 0.08, 1.73), (0.13, 0.115, 0.20), lavender, -0.40),
        ellipsoid(collection, "Short hood nub", (0.40, 0.085, 1.70), (0.16, 0.12, 0.16), lavender, 0.67),
    ]
    fuse(hood, "Hood and cloth nubs")
    suit = [ellipsoid(collection, "Jumpsuit", (0, 0.035, 0.52), (0.54, 0.37, 0.49), plum)]
    for side in (-1, 1):
        suit.append(ellipsoid(collection, f"Sleeve {side}", (side * 0.46, -0.01, 0.60),
                              (0.16, 0.135, 0.235), plum, side * -0.43))
        suit.append(ellipsoid(collection, f"Boot {side}", (side * 0.18, -0.10, 0.14),
                              (0.152, 0.175, 0.144), plum))
    fuse(suit, "Jumpsuit, sleeves and boots")

    ellipsoid(collection, "Opening binding", (0.015, -0.315, 1.25), (0.604, 0.20, 0.416), binding, -0.08)
    ellipsoid(collection, "Face inset", (0.022, -0.399, 1.245), (0.536, 0.143, 0.366), slate, -0.08)
    for side in (-1, 1):
        ellipsoid(collection, f"Eye {side}", (0.026 + side * 0.146, -0.536, 1.275),
                  (0.035, 0.016, 0.046), ink, 0.08)
    ellipsoid(collection, "Mouth", (0.024, -0.539, 1.147), (0.045, 0.015, 0.019), ink)
    ellipsoid(collection, "Offset brass clasp", (0.16, -0.33, 0.62), (0.109, 0.038, 0.050), gold, -0.25)
    ellipsoid(collection, "Back neck cloth tab", (0.10, 0.413, 0.94), (0.085, 0.043, 0.116), binding, -0.15)

    pivot = bpy.data.objects.new("Ground pivot", None)
    pivot["sprite_pivot"] = True
    collection.objects.link(pivot)

    camera = bpy.data.objects.new("Orthographic sprite camera", bpy.data.cameras.new("Visitor camera"))
    scene.collection.objects.link(camera)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 2.46
    scene.camera = camera
    aim_camera(camera, VIEWS["front"])

    light = bpy.data.objects.new("Soft overhead light", bpy.data.lights.new("Soft overhead light", type="AREA"))
    scene.collection.objects.link(light)
    light.location = (0, 0, 5)
    light.data.energy = 40
    light.data.shape = "DISK"
    light.data.size = 5
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.world = bpy.data.worlds.new("Soft ambient")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.24
    scene.view_settings.view_transform = "Standard"
    scene.render.use_freestyle = True
    lines = scene.view_layers[0].freestyle_settings.linesets[0]
    lines.linestyle = bpy.data.linestyles.new("Soft plum contour")
    lines.select_crease = False
    lines.linestyle.color = (0.054, 0.045, 0.076)
    lines.linestyle.thickness = 2.6
    source.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(source))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path, help="Write a new editable .blend")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    if args.seed:
        source = args.seed.resolve()
        if source.suffix != ".blend" or source.exists():
            parser.error("--seed requires a new .blend file")
        seed(source)
    for name, direction in VIEWS.items():
        aim_camera(bpy.context.scene.camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], [1], 256, "front")


if __name__ == "__main__":
    main()
