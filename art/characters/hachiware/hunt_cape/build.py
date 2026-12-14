"""Hachiware's removable white cape, a local derivative of the V2 motion rig.

From the repository root:
  blender -b --factory-startup --python-exit-code 2 -P art/characters/hachiware/hunt_cape/build.py -- /tmp/hachi-cape
  python3 art/characters/hachiware/hunt_cape/pack.py /tmp/hachi-cape
The build directory receives the model and the Godot candidates, never the base rig.
"""
import math
import sys
from math import cos, sin, pi, tau
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

SOURCE = Path("art/characters/hachiware/solo_3d_v2/motions.blend").resolve()
OUT = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
RAW = OUT / "raw/hachiware"


def tuck_tail(scene, sample, step):
    # Fold the existing blue tail downward under the hem. Its outline follows
    # the camera as in the base rig. The foot and body transforms stay unchanged.
    head = sample[scene.objects["Head"]][0]
    tail, ink = (scene.objects[key] for key in ("Tail", "Tail.001"))
    rest = Vector((-.11,.53,.388-1.32))
    tip = Vector((-.25,.998,.178+.026*step-1.32))
    axis = tip-rest
    shaft = head @ Matrix.LocRotScale((rest+tip)*.5,axis.to_track_quat("Z","Y"),
                                      Vector((1,1,axis.length/.54)))
    rim = shaft @ Matrix.Diagonal((1.06,1.055,1.06,1))
    rim.translation += (sample[ink][0].translation-sample[tail][0].translation)
    sample[tail], sample[ink] = (shaft,False),(rim,False)


def bake_cast(scene):
    """Keep the original frames, including camera, ink passes, feet and blink timing."""
    samples, clips = [], []
    meshes = [obj for obj in scene.objects if obj.type == 'MESH']
    active = set()
    for marker in sorted(scene.timeline_markers, key=lambda item: item.frame):
        name = marker.name
        if not name.startswith(("idle_", "walk_", "hunting_")):
            continue
        count = 4 if name.startswith("idle_") else 8
        clips.append((name, len(samples) + 1, count))
        for f in range(count):
            scene.frame_set(marker.frame + f)
            active.update(obj for obj in meshes if not obj.hide_render)
            samples.append({obj: (obj.matrix_world.copy(), obj.hide_render)
                            for obj in [scene.camera, *meshes]})
            tuck_tail(scene,samples[-1],sin(f*tau/count-.78))
    assert len(samples) == 112 and len(clips) == 18
    for obj in meshes:
        if obj not in active:
            bpy.data.objects.remove(obj, do_unlink=True)
    for obj in [scene.camera, *active]:
        obj.animation_data_clear()
        for i, sample in enumerate(samples, 1):
            transform, hidden = sample[obj]
            obj.matrix_world = transform
            obj.hide_render = obj.hide_viewport = hidden
            for key in ("location", "rotation_euler", "scale", "hide_render", "hide_viewport"):
                obj.keyframe_insert(data_path=key, frame=i)
    scene.timeline_markers.clear()
    for name, first, _ in clips:
        scene.timeline_markers.new(name, frame=first)
    scene.frame_start, scene.frame_end = 1, len(samples)
    scene.frame_set(1)
    return clips


def fabric(name, tint):
    mat = bpy.data.materials.new(name)
    if mat.node_tree is None:
        mat.use_nodes = True
    mat.node_tree.nodes.clear()
    colour = mat.node_tree.nodes.new("ShaderNodeEmission")
    colour.inputs[0].default_value = (*tint, 1)
    output = mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
    mat.node_tree.links.new(colour.outputs[0], output.inputs[0])
    return mat


class Cloth:
    """A swept hem and seams share their parent's deformation, even on diagonals."""
    def __init__(self):
        self.verts, self.faces, self.paints = [], [], []

    def grid(self, rows, material):
        n = len(rows[0])
        offset = len(self.verts)
        self.verts.extend(p for row in rows for p in row)
        for i in range(len(rows)-1):
            for j in range(n-1):
                k = offset + i*n + j
                self.faces.append((k, k+1, k+n+1, k+n))
                self.paints.append(material)

    def line(self, path, radius=.018, shade=1):
        points = list(map(Vector, path))
        rows = []
        for i, p in enumerate(points):
            tangent = (points[min(i+1,len(points)-1)] - points[max(i-1,0)]).normalized()
            u = tangent.orthogonal().normalized()
            if rows:
                u = (last - tangent * last.dot(tangent)).normalized()
            v = tangent.cross(u)
            rows.append([p + radius*(u*cos(j*pi/4)+v*sin(j*pi/4)) for j in range(9)])
            last = u
        self.grid(rows, shade)

    def mesh(self, title, parent, materials):
        data = bpy.data.meshes.new(title)
        data.from_pydata(self.verts, [], self.faces)
        data.update()
        obj = bpy.data.objects.new(title, data)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = parent
        obj.location = (0, 0, -1.32)
        for material in materials:
            data.materials.append(material)
        for face, slot in zip(data.polygons, self.paints):
            face.material_index = slot
            face.use_smooth = True
        return obj


def neck():
    # Thin double edge. The fastener is tied cloth, with no metal clasp.
    cloth = Cloth()
    rows = []
    for j in range(7):
        t = j/6
        row = []
        for i in range(97):
            a = i*tau/96
            row.append(((.744+.066*t)*sin(a), .01-(.693+.068*t)*cos(a),
                        .676+.105*t+.032*(1-cos(a))+.014*sin(a)))
        rows.append(row)
    cloth.grid(rows, 0)
    cloth.line(rows[0])
    cloth.line(rows[-1])

    def leaf(dx, dz, length, width, depth):
        def point(t, side):
            bulge = sin(pi*t)**.69
            return (dx*t*length - dz*width*side*bulge, depth+.053*t*(dx<0)-.033*bulge*(1-side**2),
                    .722+dz*t*length + dx*width*side*bulge)
        panels = [[point(i/24,j/4) for j in range(-4,5)] for i in range(25)]
        cloth.grid(panels, 0)
        cloth.line([r[0] for r in panels]+[r[-1] for r in panels[-2::-1]], .018)
        cloth.line([point(.28,0),point(.51,.09)], .011)

    leaf(.91,.41,.335,.096,-.797)
    leaf(-.91,-.41,.335,.096,-.784)
    # Rounded central knot sits flush against the front of the collar.
    def knot(a,b):
        return (.062*cos(a)*cos(b),-.763+.098*sin(a),.722+.06*cos(a)*sin(b))
    cloth.grid([[knot(i*pi/24,j*tau/28) for j in range(29)] for i in range(-12,13)],0)
    cloth.line([(.06*cos(i*tau/28),-.852,.722+.06*sin(i*tau/28)) for i in range(29)],.016)
    cloth.line([knot(i*pi/24,pi/2) for i in range(0,-13,-1)]+
               [knot(i*pi/24,-pi/2) for i in range(-11,1)],.012)
    return cloth


def mantle(lift, trail):
    # One open, curved panel behind both arms. A moving hem lags the footfall.
    def position(u,t):
        a = u*1.47
        flutter = t*t * (.05*lift + .034*cos(3.5*pi*u))
        return ((.756 + .217*t + .057*t*t + .034*t*trail)*sin(a),
                .006 + (.692 + .26*t + .103*t*t + .091*t*trail)*cos(a)
                + .095*t*t + .021*cos(4*pi*u)*t,
                .781 - .516*t + .04*(1-abs(u)) + flutter)
    cloth = Cloth()
    folds = [[position(i/40, j/18) for i in range(-40,41)] for j in range(19)]
    cloth.grid(folds,0)
    cloth.line(folds[-1],.021)
    for side in (-1,1):
        cloth.line([position(side, j/18) for j in range(19)],.022)
        for u,t,h in ((.77,.61,.12),(.82,.66,.08),(.38,.46,.24)):
            cloth.line([position(side*(u-.018*j),t+h*j/3) for j in range(4)],.011,2)
    return cloth


def add_cape(scene, clips):
    colors = (fabric("White cotton",(.971,.966,.959)), bpy.data.materials["Cocoa"],
              fabric("Creases",(.43,.34,.31)))
    parent = scene.objects["Head"]
    neck().mesh("Tied cotton collar",parent,colors)
    skirt = mantle(0,0).mesh("Draped back",parent,colors)
    skirt.shape_key_add(name="Rest")
    motion = []
    for name,shape in (("Lift",mantle(1,0)),("Trail",mantle(0,1))):
        key = skirt.shape_key_add(name=name)
        key.slider_min = -1
        for point, coord in zip(key.data, shape.verts):
            point.co = coord
        motion.append(key)
    for name, first, count in clips:
        moving = name.startswith("walk_")
        amplitude = .78 if moving else .48 if name.startswith("hunting_") else .07
        for i in range(count):
            phase = i*tau/count*(2 if moving else 1)
            for key,value in zip(motion,(sin(phase-.83),.54-.4*cos(phase-.43))):
                key.value = amplitude*value
                key.keyframe_insert(data_path="value",frame=first+i)


def build():
    if not bpy.app.background:
        raise RuntimeError("Use a separate background Blender process.")
    RAW.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
    scene = bpy.context.scene
    clips = bake_cast(scene)
    add_cape(scene, clips)
    scene.frame_set(1)
    scene.render.filepath = "//preview/"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"hunt_cape.blend"),compress=True)
    for name, first, count in clips:
        for i in range(count):
            scene.frame_set(first+i)
            scene.render.filepath = str(RAW/f"{name}_{i}.png")
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build()
