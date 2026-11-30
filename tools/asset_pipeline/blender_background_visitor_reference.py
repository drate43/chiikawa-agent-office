"""Build the lavender visitor reference model and render three orthographic views."""

import argparse
from math import cos, sin, sqrt, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_background_visitor import ASSET, ellipsoid
from blender_sprites import export, material

VIEWS = {"front": (0, -6, 0), "right": (-6, 0, 0), "rear": (0, 6, 0)}
TARGET = Vector((0, 0, 0.94))
PANEL_LIFT = 0.028

# z, half-width and half-depth of the continuous hood and suit.
PROFILE = [
    (0.133, 0.050, 0.060), (0.173, 0.236, 0.168),
    (0.245, 0.407, 0.247), (0.365, 0.516, 0.305),
    (0.527, 0.592, 0.345), (0.665, 0.634, 0.365),
    (0.805, 0.729, 0.399), (1.002, 0.782, 0.433),
    (1.174, 0.777, 0.451), (1.359, 0.712, 0.435),
    (1.521, 0.588, 0.371), (1.674, 0.414, 0.268),
    (1.732, 0.208, 0.142), (1.752, 0, 0),
]

# Clockwise face boundary as seen from the front. The lower edge is flatter
# than the crown, and the opening narrows quickly near the lower corners.
FACE = [
    (0, 1.637), (0.235, 1.608), (0.439, 1.530), (0.590, 1.401),
    (0.680, 1.229), (0.700, 1.049), (0.660, 0.888), (0.546, 0.768),
    (0.326, 0.689), (0, 0.666), (-0.326, 0.689), (-0.546, 0.768),
    (-0.660, 0.888), (-0.700, 1.049), (-0.680, 1.229), (-0.590, 1.401),
    (-0.439, 1.530), (-0.235, 1.608),
]


def interpolate(a, b, c, d, t):
    return tuple(
        y + 0.5 * t * (z - x + t * (2*x - 5*y + 4*z - w + t * (3*y - x - 3*z + w)))
        for x, y, z, w in zip(a, b, c, d)
    )


def mesh_object(collection, name, vertices, faces, paint):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    mesh.materials.append(paint)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return obj


def make_suit(collection, paint):
    steps = 8
    rings = [
        interpolate(PROFILE[max(i - 1, 0)], start, PROFILE[i + 1],
                    PROFILE[min(i + 2, len(PROFILE) - 1)], j / steps)
        for i, start in enumerate(PROFILE[:-1]) for j in range(steps)
    ]
    segments = 96
    vertices = [(width*cos(tau*j/segments), depth*sin(tau*j/segments), z)
                for z, width, depth in rings for j in range(segments)]
    faces = [(i*segments+j, i*segments+(j+1)%segments,
              (i+1)*segments+(j+1)%segments, (i+1)*segments+j)
             for i in range(len(rings)-1) for j in range(segments)]
    faces.append(tuple(reversed(range(segments))))
    top = len(vertices)
    vertices.append((0, 0, PROFILE[-1][0]))
    last = top - segments
    faces.extend((last+j, last+(j+1)%segments, top) for j in range(segments))
    mesh_object(collection, "Continuous hood and suit", vertices, faces, paint)
    return rings


def front_depth(rings, x, z):
    for (lower, w0, d0), (upper, w1, d1) in zip(rings, rings[1:]):
        if lower <= z <= upper:
            t = (z-lower)/(upper-lower)
            width = w0 + t*(w1-w0)
            depth = d0 + t*(d1-d0)
            return -depth * sqrt(max(0, 1-(x/width)**2))
    raise ValueError(f"Surface mark lies outside suit height: {z}")


def face_panel(collection, rings, ink, slate):
    count = len(FACE)
    outline = [
        interpolate(FACE[i-1], FACE[i], FACE[(i+1)%count], FACE[(i+2)%count], j/6)
        for i in range(count) for j in range(6)
    ]
    center = 1.142
    layers = [i/24 for i in range(1, 25)] + [1.036]
    vertices = [(0, front_depth(rings, 0, center)-PANEL_LIFT, center)]
    for radius in layers:
        for hx, hz in outline:
            x, z = hx*radius*0.946, center+(hz-center)*radius
            vertices.append((x, front_depth(rings, x, z)-PANEL_LIFT, z))
    size = len(outline)
    faces = [(0, 1+(j+1)%size, 1+j) for j in range(size)]
    for i in range(len(layers)-1):
        inner = 1+i*size
        outer = inner+size
        faces.extend((inner+j, inner+(j+1)%size, outer+(j+1)%size, outer+j)
                     for j in range(size))
    rim = 1+(len(layers)-1)*size
    # Close the binding against the hood so the panel has no floating edge in profile.
    inside = len(vertices)
    for x, _, z in vertices[rim:]:
        vertices.append((x, front_depth(rings, x, z)+0.012, z))
    faces.extend((rim+j, rim+(j+1)%size, inside+(j+1)%size, inside+j)
                 for j in range(size))
    obj = mesh_object(collection, "Slate face panel and dark binding", vertices, faces, slate)
    obj.data.materials.append(ink)
    for polygon in obj.data.polygons[-2*size:]:
        polygon.material_index = 1


def sleeve_seam(collection, rings, side, paint):
    # Keep the stitch on the visible side of both intersecting cloth surfaces.
    points = [(0.691, 0.799), (0.658, 0.798), (0.625, 0.786),
              (0.599, 0.768), (0.574, 0.745)]
    curve = bpy.data.curves.new(f"Sleeve seam {side}", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = 0.011
    curve.bevel_resolution = 3
    curve.use_fill_caps = True
    line = curve.splines.new("BEZIER")
    line.bezier_points.add(len(points)-1)
    for point, (distance, z) in zip(line.bezier_points, points):
        x = side*distance
        dx, dz = x-side*0.626, z-0.728
        angle = -side*0.48
        u = cos(angle)*dx-sin(angle)*dz
        v = sin(angle)*dx+cos(angle)*dz
        sleeve = -0.139-0.161*sqrt(max(0, 1-(u/0.156)**2-(v/0.093)**2))
        point.co = (x, min(sleeve, front_depth(rings, x, z))-0.004, z)
        point.handle_left_type = point.handle_right_type = "AUTO"
    obj = bpy.data.objects.new(curve.name, curve)
    collection.objects.link(obj)
    curve.materials.append(paint)


def seed(source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    collection = bpy.data.collections.new(ASSET)
    scene.collection.children.link(collection)
    paints = {}
    for name, hex_rgb in [("Lavender cloth", "DFD8FB"), ("Slate panel", "69797E"),
                          ("Dark outline", "101015"), ("Ivory buttons", "F1ECEF")]:
        srgb = [int(hex_rgb[i:i+2], 16)/255 for i in (0, 2, 4)]
        linear = [v/12.92 if v <= 0.04045 else ((v+0.055)/1.055)**2.4 for v in srgb]
        paints[name] = material(name, linear)
        paints[name].diffuse_color = (*linear, 1)
    cloth, slate, ink, ivory = paints.values()
    rings = make_suit(collection, cloth)
    for side in (-1, 1):
        ellipsoid(collection, f"Round hood tip {side}", (side*0.394+0.014, 0.025, 1.752),
                  (0.113, 0.129, 0.128), cloth, side*0.32)
        ellipsoid(collection, f"Short foot {side}", (side*0.075, -0.019, 0.118),
                  (0.069, 0.153, 0.118), cloth, side*0.09)
        ellipsoid(collection, f"Sleeve {side}", (side*0.626, -0.139, 0.728),
                  (0.156, 0.161, 0.093), cloth, side*-0.48)
        sleeve_seam(collection, rings, side, ink)
        for index in range(4):
            x = side*0.536 + (index-1.5)*0.061
            z = 1.015
            ellipsoid(collection, f"Cheek stitch {side} {index+1}",
                      (x, front_depth(rings, x, z)-PANEL_LIFT-0.004, z),
                      (0.014, 0.014, 0.037), ink, 0.49)
    face_panel(collection, rings, ink, slate)
    for index, z in enumerate((0.516, 0.393), start=1):
        y = front_depth(rings, 0, z)
        ellipsoid(collection, f"Button rim {index}", (0, y-0.006, z),
                  (0.048, 0.028, 0.048), ink)
        ellipsoid(collection, f"Button center {index}", (0, y-0.031, z),
                  (0.022, 0.008, 0.022), ivory)

    pivot = bpy.data.objects.new("Ground pivot", None)
    pivot["sprite_pivot"] = True
    collection.objects.link(pivot)
    camera = bpy.data.objects.new("Orthographic sprite camera", bpy.data.cameras.new("Visitor camera"))
    scene.collection.objects.link(camera)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 2.46
    scene.camera = camera
    aim_camera(camera, VIEWS["front"])

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 256
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.use_freestyle = True
    lines = scene.view_layers[0].freestyle_settings.linesets[0]
    lines.select_crease = False
    lines.select_silhouette = False
    lines.select_border = False
    lines.select_external_contour = True
    lines.linestyle = bpy.data.linestyles.new("Dark cloth outline")
    lines.linestyle.color = (0.005, 0.005, 0.008)
    lines.linestyle.thickness = 3.6

    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_perspective = "CAMERA"
                area.spaces.active.shading.color_type = "MATERIAL"
    source.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(source))


def aim_camera(camera, direction):
    camera.location = TARGET + Vector(direction)
    camera.rotation_euler = (TARGET-camera.location).to_track_quat("-Z", "Y").to_euler()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path, help="Write a new editable .blend")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    if args.seed:
        source = args.seed.resolve()
        if source.suffix != ".blend" or source.exists():
            parser.error("--seed requires a new .blend file")
        seed(source)
    for name, direction in VIEWS.items():
        aim_camera(bpy.context.scene.camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve()/name, [ASSET], [1], 256, "front")


if __name__ == "__main__":
    main()
