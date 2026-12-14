"""Editable faceless local passers. Run these from the V2 root, using a staging directory.

blender -b --factory-startup -t 4 --python-exit-code 1 \
    -P art/characters/gray_passers/render.py -- /absolute/stage
godot --headless --path godot --script "$PWD/art/characters/gray_passers/pack.gd" -- /absolute/stage

The optional trailing names round, point, long select individual models for rebuilding.
"""
from dataclasses import dataclass
from math import cos, sin, pi, tau, radians
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path.cwd() / "art/characters/turns"))
from gait import ANGLES


@dataclass(frozen=True)
class Build:
    width: float
    depth: float
    trunk: float
    crown: float
    shoulder: float
    arm: float
    stance: float
    foot: tuple
    span: float
    lift: float
    swing: float
    bounce: float
    passing: tuple
    raised: tuple


# A broad, measured shuffle, a longer confident step and a springy short step.
CAST = {
    "round": Build(.788, .678, .532, 1.790, .512, .344, .205, (.118, .152, .166),
                   .240, .091, .168, .029, (-.67, 0, .67), (.59, 1, .53)),
    "point": Build(.731, .638, .475, 1.817, .464, .385, .184, (.109, .171, .182),
                   .310, .131, .246, .041, (-.79, -.11, .65), (.79, 1, .4)),
    "long": Build(.665, .587, .427, 1.677, .417, .297, .168, (.103, .132, .153),
                  .215, .123, .189, .054, (-.53, .15, .76), (.45, 1, .74)),
}


def paint(name, srgb):
    def linear(v):
        return ((v/255 + .055)/1.055)**2.4
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*map(linear, srgb), 1)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    emission = tree.nodes.new('ShaderNodeEmission')
    emission.inputs[0].default_value = mat.diffuse_color
    output = tree.nodes.new('ShaderNodeOutputMaterial')
    tree.links.new(emission.outputs[0], output.inputs[0])
    return mat


def mass(name, pos, radius, color, parent=None, rim=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=28)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = pos
    for vertex in obj.data.vertices:
        vertex.co = Vector([a*b for a, b in zip(vertex.co, radius)])
    obj.data.materials.append(color)
    if rim:
        # A slim camera-facing rim stays on the visible end of each limb.
        # The village packer supplies the outer line at the final print size.
        shell = obj.copy()
        shell.name = name + " / rim"
        shell.data = obj.data.copy()
        shell.data.materials[0] = bpy.data.materials["Ink"]
        bpy.context.scene.collection.objects.link(shell)
        shell.parent = obj
        shell.scale = [(r+.033)/r for r in radius]
    return obj


def body_shape(spec, fill):
    # Cubic rings form one continuous rounded crown, cheek, waist and belly.
    w, d, r, top = spec.width, spec.depth, spec.trunk, spec.crown
    hip = spec.foot[2] * .92
    neck = .682 + (r-.47)*.43
    curves = [
        ((0, hip), (.41*r, hip), (r, hip+.031), (r, .468)),
        ((r, .468), (r, .565), (r*.915, neck-.025), (r*.94, neck)),
        ((r*.94, neck), (r*1.07, neck+.048), (w, neck+.139), (w, top-.569)),
        ((w, top-.569), (w, top-.235), (.65*w, top), (0, top)),
    ]
    vertices, faces = [], []
    for part, curve in enumerate(curves):
        for j in range(17 if part == 3 else 16):
            t = j/16
            u = 1-t
            blend = (u**3, 3*u*u*t, 3*u*t*t, t**3)
            x, z = (sum(a * b for a, b in zip(axis, blend)) for axis in zip(*curve))
            x = max(x, .0001)
            back = max(0, min(1, (z-neck+.09)/.51))
            back = back*back*(3-2*back)
            radius = x * (.902 + back*(d/w - .902))
            offset = .015 - .063*back - .033*sin(pi*z/top)
            start = len(vertices)
            for k in range(80):
                angle = tau*k/80
                vertices.append((x*cos(angle), radius*sin(angle)+offset, z))
                if start:
                    a, b = start + k, start + (k+1)%80
                    faces.append((a-80, b-80, b, a))
    faces += [tuple(reversed(range(80))), tuple(range(len(vertices)-80,len(vertices)))]
    mesh = bpy.data.meshes.new("Crown and belly")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    mesh.materials.append(fill)
    root = bpy.data.objects.new("Body", mesh)
    bpy.context.scene.collection.objects.link(root)
    return root


def ear_shape(kind, side, root, fill):
    x, y, z, rx, ry, rz = {
        "round": (.432, .022, 1.718, .146, .126, .150),
        "point": (.477, .035, 1.684, .192, .151, .225),
        "long":  (.203, .054, 1.772, .107, .110, .278),
    }[kind]
    ear = mass("Ear", (side*x, y, z), (rx, ry, rz), fill, root)
    if kind == "point":
        for v in ear.data.vertices:
            f = v.co.z/rz
            v.co.x *= 1-.577*f
            v.co.y *= 1-.435*f
            v.co.x += side*.068*(f+.35)
    elif kind == "long":
        for v in ear.data.vertices:
            f = v.co.z/rz
            v.co.x *= 1+.21*f*f
            v.co.y += .046*(1+f)*.5
    return ear


def key(obj, frame):
    for attr in ("location", "rotation_euler"):
        obj.keyframe_insert(data_path=attr, frame=frame)


def walk(spec, feet, paws, ears, root, i):
    # Four equal grounded intervals followed by the toe-off, pass and landing.
    # The moving arm swings opposite the advancing leg. Body roll is unnecessary.
    idle = i is None
    phase = 0 if idle else tau*i/8
    root.location.z = spec.bounce*sin(phase)**2
    for side in (-1, 1):
        k = 0 if idle else (i + (4 if side < 0 else 0)) % 8
        reach = 0 if idle else (1, .5, 0, -.5, -1, *spec.passing)[k]
        toe = 0 if idle else (-.116, 0, 0, 0, .13, .32, .068, -.244)[k]
        lift = (0, 0, 0, 0, 0, *spec.raised)[k] * spec.lift
        foot = feet[side]
        foot.rotation_euler.x = toe
        axis = foot.rotation_euler.to_matrix().row[2].copy()
        low = min(axis.dot(v.co) for v in foot.data.vertices)
        foot.location = (side*spec.stance, -.038-spec.span*reach, lift-low)
        swing = 0 if idle else side*cos(phase-.121)
        arm = paws[side]
        elbow = Vector((side*spec.shoulder, -.091, .660+spec.arm*.094))
        tip = Vector((side*(spec.shoulder+.12+.017*swing), -.185+spec.swing*swing,
                      elbow.z - spec.arm*(.79-.213*swing*swing)))
        arm.location = (elbow+tip)*.5
        arm.rotation_euler = (tip-elbow).to_track_quat("Z", "Y").to_euler()
        ears[side].rotation_euler.x = -.044 + (0 if idle else .051*sin(2*phase-.51))


def bake(kind, stage):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.view_settings.view_transform = 'Standard'
    scene.render.fps = 12
    fill = paint("Blue gray", (167, 190, 203))
    paint("Ink", (67, 43, 42))
    spec = CAST[kind]
    root = body_shape(spec, fill)
    ears, feet, paws = {}, {}, {}
    for side in (-1, 1):
        ears[side] = ear_shape(kind, side, root, fill)
        feet[side] = mass("Foot", (0,0,0), spec.foot, fill, rim=True)
        paws[side] = mass("Arm", (0,0,0), (.086, .092, spec.arm*.61), fill, root, rim=True)
    mass("Tail", (0, spec.trunk*.922 + .026, .422), (.107, .099, .103), fill, root, rim=True)
    rims = [o for o in scene.objects if " / rim" in o.name]
    bpy.ops.object.camera_add()
    camera = scene.camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 4.0
    camera.data.clip_end = 100
    folder = stage / "raw" / kind
    folder.mkdir(parents=True, exist_ok=True)
    frame = 0
    targets = []
    for direction, degrees in ANGLES.items():
        angle = radians(degrees)
        sight = Vector((sin(angle), cos(angle), -.068)).normalized()
        camera.location = Vector((0,0,1)) - 8*sight
        camera.rotation_euler = sight.to_track_quat('-Z', 'Y').to_euler()
        for i in [None, *range(8)]:
            frame += 1
            name = ("idle_" if i is None else "walk_") + direction
            if i is None or i == 0:
                scene.timeline_markers.new(name, frame=frame)
            walk(spec, feet, paws, ears, root, i)
            bpy.context.view_layer.update()
            for rim in rims:
                depth = .045 if rim.parent.name == 'Tail' else .104
                rim.location = rim.parent.matrix_world.to_quaternion().inverted() @ (depth*sight)
            for obj in [root, camera, *ears.values(), *feet.values(), *paws.values(), *rims]:
                key(obj, frame)
            targets.append(folder / f"{name}_{i or 0}.png")
    scene.frame_start, scene.frame_end = 1, frame
    scene.frame_set(1)
    scene.render.filepath = "//preview/"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(stage / f"{kind}.blend"), compress=True)
    for frame, path in enumerate(targets, 1):
        scene.frame_set(frame)
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
    print("Baked", kind, len(targets), "frames", flush=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:]
    for body in args[1:] or CAST:
        bake(body, Path(args[0]).resolve())
