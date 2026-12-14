"""Run from V2 root: blender -b -t 4 --factory-startup -P art/characters/armor_staff/build.py -- /absolute/stage
The original _clerk drawing uses a 128-unit, top-down grid. Depth increases toward camera.
Each Blender scene keeps one of the supplied clerk poses with its own camera and canvas.
"""

import hashlib
import json
from math import cos, sin, pi, sqrt
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Vector

BASE = Path("godot/assets/candidates/v2_labor_desk")
SOURCE = Path("art/characters/armor_staff")
INK = "492f2b"
CREAM = "fffaf1"
STEEL = dict(labor="c6bbae", pochette="d2d0cf", seated="d2d0cf", ramen="e8da64")


def rgb(hexcode):
    return tuple(
        (v / 12.92 if v < 0.04045 else ((v + 0.055) / 1.055) ** 2.4)
        for v in (n / 255 for n in bytes.fromhex(hexcode))
    )


def finish(color):
    if color in bpy.data.materials:
        return bpy.data.materials[color]
    mat = bpy.data.materials.new(color)
    if mat.node_tree is None:
        mat.use_nodes = True
    mat.diffuse_color = (*rgb(INK if color == "outline" else color), 1)
    tree = mat.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    emission = tree.nodes.new("ShaderNodeEmission")
    emission.inputs[0].default_value = mat.diffuse_color
    geo = tree.nodes.new("ShaderNodeNewGeometry")
    if color == "outline":
        # Show only the back-facing half of the offset shell.
        mix = tree.nodes.new("ShaderNodeMixShader")
        tree.links.new(geo.outputs["Backfacing"], mix.inputs[0])
        tree.links.new(tree.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[1])
        tree.links.new(emission.outputs[0], mix.inputs[2])
        tree.links.new(mix.outputs[0], output.inputs[0])
    else:
        if color != INK:
            light = tree.nodes.new("ShaderNodeVectorMath")
            light.operation = "DOT_PRODUCT"
            light.inputs[1].default_value = (-0.46, 0.56, 0.69)
            tree.links.new(geo.outputs["Normal"], light.inputs[0])
            ramp = tree.nodes.new("ShaderNodeValToRGB")
            ramp.color_ramp.interpolation = "EASE"
            stops = ramp.color_ramp.elements
            stops.remove(stops[1])
            for t, weight, white in [
                (0, 0.70, 0),
                (0.23, 0.85, 0),
                (0.45, 0.95, 0),
                (0.83, 1, 0.045),
                (0.962, 1, 0.24),
                (1, 1, 0.29),
            ]:
                (stops[0] if not t else stops.new(t)).color = (
                    *[weight * n + white * (1 - n) for n in rgb(color)],
                    1,
                )
            tree.links.new(light.outputs["Value"], ramp.inputs[0])
            tree.links.new(ramp.outputs[0], emission.inputs[0])
        tree.links.new(emission.outputs[0], output.inputs[0])
    return mat


def surface(name, verts, faces, color, rim=0):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -y, z) for x, y, z in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()
    cols = [(mesh, color)]
    if rim:
        edge = mesh.copy()
        for v, n in zip(edge.vertices, mesh.vertices):
            v.co += n.normal * rim
        edge.update()
        cols.append((edge, "outline"))
    for data, style in cols:
        obj = bpy.data.objects.new(name + (" · ink" if style == "outline" else ""), data)
        data.materials.append(finish(style))
        scene.collection.objects.link(obj)
        obj["outline"] = style == "outline"
        if obj["outline"]:
            obj.hide_set(True, view_layer=scene.view_layers[0])


def loft(name, x, z, rings, color, rim=0.78, sides=56):
    # Ring dimensions are (y, half width, half depth, optional local x offset).
    points = [Vector((*r, 0) if len(r) == 3 else r) for r in rings]
    verts = []
    for i in range(len(points) - 1):
        a, b, c, d = (points[max(0, min(len(points) - 1, j))] for j in (i - 1, i, i + 1, i + 2))
        for k in range(4):
            t = k / 4
            y, w, depth, shift = 0.5 * (
                2 * b + t * ((c - a) + t * ((2 * a - 5 * b + 4 * c - d) + t * (3 * b - a - 3 * c + d)))
            )
            for j in range(sides):
                angle = 2 * pi * j / sides
                verts.append((x + shift + max(0.025, w) * cos(angle), y, z + max(0.025, depth) * sin(angle)))
    y, w, depth, shift = points[-1]
    verts.extend(
        (x + shift + w * cos(2 * pi * j / sides), y, z + depth * sin(2 * pi * j / sides))
        for j in range(sides)
    )
    faces = [tuple(range(sides)), tuple(range(len(verts) - sides, len(verts)))]
    for i in range(0, len(verts) - sides, sides):
        for j in range(sides):
            p, q = i + j, i + (j + 1) % sides
            faces.append((p, q, q + sides, p + sides))
    surface(name, verts, faces, color, rim)


def oval(name, x, y, z, w, h, depth, color, rim=0.75, tilt=0):
    n, m = 40, 22
    verts = []
    for i in range(1, m):
        a = i * pi / m
        for j in range(n):
            b = j * 2 * pi / n
            u, v = w * sin(a) * cos(b), h * cos(a)
            verts.append(
                (
                    x + cos(tilt) * u - sin(tilt) * v,
                    y + sin(tilt) * u + cos(tilt) * v,
                    z + depth * sin(a) * sin(b),
                )
            )
    size = len(verts)
    verts.extend([(x - sin(tilt) * dy, y + cos(tilt) * dy, z) for dy in (h, -h)])
    faces = []
    for j in range(n):
        k = (j + 1) % n
        faces.extend([(size, j, k), (size + 1, size - n + k, size - n + j)])
        for i in range(0, size - n, n):
            faces.append((i + j, i + k, i + n + k, i + n + j))
    surface(name, verts, faces, color, rim)


def line(name, xyz, width=0.60, color=INK, smooth=True):
    data = bpy.data.curves.new(name, type="CURVE")
    data.dimensions = "3D"
    data.bevel_depth = width
    data.bevel_resolution = 3
    data.use_fill_caps = True
    spl = data.splines.new("BEZIER" if smooth else "POLY")
    pts = spl.bezier_points if smooth else spl.points
    pts.add(len(xyz) - 1)
    for p, (x, y, z) in zip(pts, xyz):
        if smooth:
            p.co = (x, -y, z)
            p.handle_left_type = p.handle_right_type = "AUTO"
        else:
            p.co = (x, -y, z, 1)
    data.materials.append(finish(color))
    scene.collection.objects.link(bpy.data.objects.new(name, data))


def panel(name, points, z, color, rim=0.78, thick=1.6):
    n = len(points)
    vertices = [(x, y, d) for d in (z - thick, z) for x, y in points]
    faces = [tuple(range(n)), tuple(range(n, 2 * n))]
    faces.extend((i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n))
    surface(name, vertices, faces, color)
    if rim:
        line(name + " seam", [(x, y, z + 0.1) for x, y in points + [points[0]]], rim, smooth=False)


def helmet():
    loft(
        "Helmet",
        64,
        5,
        [
            (3.84, 0.3, 0.3),
            (4.8, 6.1, 6.2),
            (7.6, 11.7, 11),
            (12, 15.6, 14.1),
            (17, 17.4, 15.6),
            (22, 17.9, 15.9),
            (28, 16.7, 14.2),
            (33, 13.8, 12.7),
            (38, 9.4, 10),
            (41, 4.1, 5),
            (41.5, 0.4, 0.4),
        ],
        metal,
        1.03,
        80,
    )
    if vendor == "ramen":
        loft(
            "Head towel",
            64,
            5,
            [
                (2.7, 0.4, 0.5),
                (4.0, 7.2, 7.8),
                (7, 12.9, 12.4),
                (12, 16.8, 15.3),
                (17, 18.1, 16.6),
                (19, 18.4, 16.6),
                (21, 18.8, 16.8),
                (21.5, 17.9, 16.3),
            ],
            CREAM,
            0.89,
        )
        oval("Knot", 82.5, 20, 5, 3.5, 3, 3.3, CREAM, 0.75, 0.40)
        oval("Tie", 86, 21, 2, 5.3, 2.5, 2.5, CREAM, 0.75, 0.30)
        oval("Tie", 83.4, 25, 2, 2.8, 5.4, 2.7, CREAM, 0.68, -0.43)
        line("Towel fold", [(47, 19.3, 13), (55, 18.2, 21), (66, 18, 22), (80, 19, 16)], .46, "cdbcae")
        for sign in (-1, 1):
            line("Tuck", [(64 + sign * 13, 17, 18), (64 + sign * 16.5, 20, 15)], 0.6)
    else:
        for sign in (-1, 1):
            line(
                "Brow",
                [
                    (64, 7.7, 17),
                    (64 + sign * 6, 11.3, 19),
                    (64 + sign * 13.5, 14.4, 16),
                    (64 + sign * 17.1, 18.1, 11),
                ],
                0.83,
            )
        line("Ridge", [(64, 11.6, 20), (64, 18.8, 21.3)], 0.76)
        line("Brow light", [(53, 15.5, 18), (57, 14, 20.4), (60, 12.6, 20.8)], .62, CREAM)
    loft("Cheek guard", 64, 8,
         [(26, 15.9, 11.2), (29, 16.5, 11.6), (33.9, 14.3, 11.1),
          (38, 10.3, 9.3), (41.4, 5.3, 5.6), (41.7, .25, .25)], metal, .79)
    # The lower visor rim bends up at its centre and follows the curved cheek plates.
    visor = []
    for i in range(41):
        t = i / 20 - 1
        x = 64 + 17.45 * t
        z = 5.8 + 16.4 * sqrt(1 - 0.94 * t * t)
        visor.append((x, 21.7 + 0.66 * t * t, z))
        visor.append((x, 26.3 + 2.07 * sin(pi * t) ** 2 - 3.4 * t**6, z))
    surface(
        "Visor",
        visor + [(x, y, z - 2) for x, y, z in visor],
        [(i, i + 1, i + 3, i + 2) for i in range(0, 80, 2)]
        + [(i + 82, i + 83, i + 85, i + 84) for i in range(0, 80, 2)]
        + [(i, i + 2, i + 84, i + 82) for i in range(80)]
        + [(0, 1, 83, 82), (80, 81, 163, 162)],
        INK,
    )
    for edge in (0, 1):
        line("Visor lip", visor[edge::2], 0.73)
    for s in (-1, 1):
        line("Cheek", [(64 + s * 6, 31, 20), (64 + s * 10.5, 32.4, 17.6), (64 + s * 15.8, 29, 13.5)], 0.7)
    line("Chin seam", [(64, 37, 18.8), (64, 41.3, 14)], 0.58)
    panel(
        "Mouth guard",
        [(56.4, 32), (59.2, 30.6), (68.8, 30.6), (71.6, 32), (70.8, 36.4), (68, 37.2), (60, 37.2), (57.2, 36.4)],
        20.7,
        CREAM,
        0.78,
    )
    for x in (60.2, 64, 67.8):
        line("Vent", [(x, 31, 21), (x, 37.2, 21)], 0.57)
    line("Cross bar", [(57.2, 34, 21), (70.8, 34, 21)], 0.55)


def body():
    if vendor == "seated":
        oval("Folded lap", 64, 82.5, -2, 22, 10.8, 8, metal, .76)
        for s in (-1, 1):
            oval("Folded knee", 64 + s * 26, 84, 0, 21.2, 12.3, 10, metal, 0.94, -s * 0.22)
            oval("Kneecap", 64 + s * 39.4, 82, 6, 7.9, 9.9, 6, metal, 0.84, s * 0.17)
            oval("Folded shin", 64 + s * 22, 91, 9, 18, 6.6, 8, metal, 0.85, -s * 0.19)
            oval("Foot", 64 + s * 9, 95, 15 + s * 2.3, 12.3, 5.23, 5.9, metal, 0.85, -s * 0.09)
    else:
        for s in (-1, 1):
            x = 64 + s * 10
            loft("Cuisses", x, 0, [(71, 7, 7), (78, 10.3, 9), (87, 9.8, 8.7), (93, 8.5, 7.1)], metal, 0.88)
            loft(
                "Greaves",
                x,
                0,
                [(91, 7.4, 6.8), (99, 8.4, 8), (106, 7.6, 7.5), (116, 6.1, 6.1), (121, 6.1, 6.3)],
                metal,
                0.88,
            )
            oval("Kneecap", x, 91, 5, 8.7, 6.9, 6, metal, 0.85)
            line("Shin joint", [(x - 7.2, 105, 4), (x, 106, 8.2), (x + 7.2, 105, 4)], 0.59)
            loft(
                "Sabatons",
                x,
                1,
                [
                    (116, 5.6, 5.8, 0),
                    (118, 6.4, 8, s * 0.4),
                    (121, 8.5, 10, s * 2.4),
                    (124, 9.3, 10.1, s * 3.1),
                    (125.16, 8.7, 9.4, s * 3.1),
                ],
                metal,
                0.94,
            )
    loft(
        "Hip plates",
        64,
        1,
        [(65, 15, 10), (71, 19.5, 11), (76, 18.8, 10), (81, 11, 9), (83, 5, 6)],
        metal,
        0.85,
    )
    loft("Waist", 64, 0, [(57, 16, 11), (63, 16.5, 11), (69, 17.8, 12), (70.6, 17.3, 12)], metal, 0.75)
    loft(
        "Cuirass",
        64,
        0,
        [
            (35, 9.6, 7.6),
            (38, 18, 10),
            (43, 22.9, 12.3),
            (51, 21.6, 14.8),
            (60, 17, 13.7),
            (64, 15.8, 12.6),
            (65, 14, 11.4),
        ],
        metal,
        0.87,
    )
    line(
        "Breast seam",
        [(47.3, 62.7, 6.2), (55, 64.3, 12.8), (64, 62.7, 14.2), (73, 64.3, 12.8), (80.7, 62.7, 6.2)],
        0.62,
    )
    oval("Gorget", 64, 38, 7, 12.8, 5.9, 5.8, metal, 0.78)
    for s in (-1, 1):
        oval("Upper arm", 64 + s * 23, 54, -1, 7.5, 13, 7, metal, 0.92, -s * 0.13)
        oval("Elbow", 64 + s * 23.65, 62, 1, 7.3, 7.2, 7.2, metal, 0.8)
        loft("Pauldron", 64 + s * 21, 3,
             [(36.3, 1.7, 1.5, -s * 4), (37.5, 6.3, 5.1, -s * 3), (41, 9.3, 8.6, -s),
              (46, 10.2, 9.5, s), (50, 7.1, 7.7, s * 3.3), (51.1, 2.2, 1.5, s * 4.6)], metal, .96)
        line(
            "Rolled edge",
            [
                (64 + s * 13, 42.5, 11),
                (64 + s * 20, 46.3, 13),
                (64 + s * 26, 47, 12.6),
                (64 + s * 30.4, 45.6, 8),
            ],
            0.60,
        )
    helmet()
    line(
        "Gorget rim",
        [(52, 39.3, 12), (57.1, 42.8, 13), (64, 43.8, 13.1), (70.9, 42.8, 13), (76, 39.3, 12)],
        0.60,
    )
    line(
        "Belt",
        [(46.6, 68.5, 5.8), (55, 69.8, 11.3), (64, 70.1, 12.6), (73, 69.8, 11.3), (81.4, 68.5, 5.8)],
        0.65,
    )
    for s in (-1, 1):
        line(
            "Armhole",
            [
                (64 + s * 15.2, 48, 10.6),
                (64 + s * 19.9, 51.3, 10.2),
                (64 + s * 18.8, 57, 8.6),
                (64 + s * 16.8, 61.9, 8),
            ],
            0.64,
        )
        line(
            "Pauldron rim",
            [
                (64 + s * 13, 46.1, 9.5),
                (64 + s * 19, 50.3, 10.3),
                (64 + s * 25, 51.6, 9.1),
                (64 + s * 30, 50.4, 7.5),
            ],
            0.67,
        )
        line("Hip seam", [(64 + s * 2, 82.2, 10), (64 + s * 9, 79, 10), (64 + s * 16.8, 70.8, 8)], 0.69)
        if vendor == "seated":
            line("Bent knee", [(64 + s * 35.7, 73.6, 8), (64 + s * 32, 82, 13), (64 + s * 34, 90, 10)], 0.71)
            line("Folded foot", [(64 + s * 18, 90, 20), (64 + s * 20, 94, 22), (64 + s * 17, 99, 20)], 0.68)
            line(
                "Crossed leg seam",
                [(64 + s * 32, 85, 15), (64 + s * 23, 86.5, 17), (64 + s * 13, 89.8, 20), (64, 91.9, 21)],
                0.58,
            )
        else:
            x = 64 + s * 10
            for side in (-1, 1):
                line(
                    "Kneecap edge",
                    [
                        (x - 8, 91, 7),
                        (x - 6, 91 + side * 5, 7.6),
                        (x, 91 + side * 6.5, 8.6),
                        (x + 6, 91 + side * 5, 7.6),
                        (x + 8, 91, 7),
                    ],
                    0.69,
                )
            line("Shoe seam", [(x - 5.8, 118.8, 7), (x, 117.6, 8.3), (x + 5.8, 118.8, 7)], 0.60)
    if vendor == "seated":
        line("Ankle overlap", [(64, 92, 22), (61, 95.4, 23.3), (63, 99, 21.5)], .66)


def strap():
    path = [(46, 38.5, 11.8), (51, 45, 14), (63, 56, 16), (79, 67, 19)]
    line("Pochette piping", path, 2.0, INK)
    line("Pochette strap", [(x, y, z + 1.1) for x, y, z in path], 1.22, "f8d5d0")


def bag():
    x = 87 if action == "work" else 83
    for s in (-1, 1):
        oval("Bag ear", x + s * 6.1, 62, 21, 3.7, 4.2, 2.3, "f5a4ad", 0.72, s * 0.41)
        oval("Ear inset", x + s * 6.3, 61.2, 23.3, 1.7, 2.2, .7, "ec868d", 0, s * 0.41)
    oval("Pochette", x, 70, 22, 11.1, 9.1, 5, "faafb7", 0.9)
    oval("Muzzle", x, 73.2, 26.3, 5.2, 3.1, 1.4, "fff0df", 0)
    for s in (-1, 1):
        oval("Eye", x + s * 4.6, 68.9, 26.9, 0.91, 1.13, 0.7, INK, 0)
        line("Smile", [(x, 72.7, 28), (x + s * 1.2, 73.7, 28), (x + s * 2.6, 72.8, 28)], 0.43)
    oval("Nose", x, 72.1, 27.9, 1.2, 0.74, 0.6, INK, 0)


def forearm(a, b, z=17, elbow_z=4):
    # Run the shell from the elbow joint to the glove, including foreshortened grips.
    elbow = Vector((*a, elbow_z))
    span = Vector((*b, z)) - elbow
    axis = span.normalized()
    across = Vector((-axis.y, axis.x, 0)).normalized()
    front = axis.cross(across)
    sides = 32
    rings = [(-.12, .6), (-.10, 3.1), (-.04, 5.5), (.02, 6.15), (.12, 6.55), (.40, 6.4), (.69, 5.2),
             (.73, 5.55), (.78, 5.5), (.84, 4.9), (1, 4.1)]
    verts = []
    faces = []
    for t, radius in rings:
        center = elbow + span * t
        for i in range(sides):
            angle = i * 2 * pi / sides
            verts.append(center + radius * (cos(angle) * across + sin(angle) * front))
    for start in range(0, len(verts) - sides, sides):
        for i in range(sides):
            j = start + (i + 1) % sides
            faces.append((start + i, j, j + sides, start + i + sides))
    faces.extend((tuple(range(sides)), tuple(range(len(verts) - sides, len(verts)))))
    surface("Gauntlet", verts, faces, metal, .85)
    line("Cuff", [elbow + span * .73 + 5.75 * (cos(i*pi/10)*across + sin(i*pi/10)*front)
                  for i in range(11)], .62)
    line("Elbow seam", [elbow + span * .10 + 6.65 * (cos(i*pi/10)*across + sin(i*pi/10)*front)
                         for i in range(2, 9)], .56)


def grip(x, y, z, s, angle=0):
    oval("Glove", x, y, z, 6.2, 5.7, 5, metal, 0.91, angle)
    for d in (-.6, 1.8):
        line("Knuckle", [(x + s * 5.7, y + d + .2, z + 3.4), (x + s * 4, y + d, z + 4.5),
                          (x + s * 1.6, y + d + .3, z + 5.1)], .46)
    oval("Thumb", x + s * 2.6, y - 3.5, z + 4, 3.5, 2.1, 2.1, metal, .58, -s * .25)


def welcome():
    sign = 1 if vendor == "ramen" else -1
    x = 97 if sign == 1 else 25
    forearm((64 + sign * 24, 63), (x, 46))
    oval("Palm", x, 43, 17, 6.9, 7, 4.6, metal, 0.86)
    for offset, length, tilt in [(-4.3, 5.6, -0.31), (0, 7.3, 0.03), (4.2, 6.2, 0.22)]:
        oval("Finger", x + sign * offset, 39 - length * 0.68, 17, 2.35, length, 2.2, metal, 0.69, sign * tilt)
    for offset in (-2.1, 2.1):
        line("Finger fold", [(x + offset * 1.39, 32.5, 19.4), (x + offset, 35, 19.7),
                              (x + offset, 38.7, 20.8)], .51)
    oval("Thumb", x - sign * 5.7, 43, 18, 3.2, 5.4, 3, metal, 0.65, -sign * 0.68)
    line("Palm seam", [(x - 4.4, 43.3, 21), (x, 42.4, 22), (x + 4.4, 43.8, 21)], 0.55)
    xx, yy = (45, 71) if sign == 1 else (96, 78)
    forearm((64 - sign * 24, 62), (xx, yy))
    grip(xx, yy, 17, sign)


def labor():
    if action == "point":
        forearm((41, 60), (26, 49))
        grip(24, 47, 17, 1, 0.53)
        oval("Index", 17, 40.7, 18, 8.55, 2.82, 2.8, metal, 0.8, 0.69)
        line("Finger joint", [(16, 38, 20.4), (15.4, 39.7, 21), (14, 40.6, 20.1)], .47)
        forearm((88, 61), (85, 67), 22)
        panel("Dispatch folder", [(60, 52), (84, 50), (86, 76), (62, 78)], 19, "8ecad8", 0.88, 3)
        line("Folder spine", [(63, 52, 19.5), (65, 77, 19.5)], .7, "56899e")
        for i in range(2):
            line("Label", [(65 + i, 58 + i * 6, 19.2), (79 - i * 4, 57 + i * 6, 19.2)], 1.23, CREAM)
        grip(85, 67, 22, -1)
        return
    if action == "ticket":
        forearm((88, 63), (86, 56), 24)
        forearm((40, 63), (55, 68))
        panel("Wood ticket", [(79, 37), (94, 32), (100, 53), (85, 58)], 22, "e6b671", 0.96, 3.4)
        line("Cut edge", [(80, 38, 22.4), (93, 33.6, 22.4)], .53, "ffe9bb")
        for i in range(2):
            line("Stamp", [(84 + i * 2, 42 + i * 5, 22.3), (92 + i * 2, 39 + i * 5, 22.3)], 0.93)
        grip(86, 56, 24, -1)
        grip(55, 68, 16, 1)
        return
    if action == "paper":
        panel("Report", [(44, 51), (79, 48), (82, 75), (48, 79)], 19, "fff3d2")
        panel("Turned corner", [(73, 48.5), (79.7, 54.4), (73.5, 55)], 19.6, "f5ce99", .52, .6)
        for i, n in enumerate((70, 73, 66)):
            line("Ink", [(51 + i, 57 + i * 6, 19.2), (n, 55 + i * 6, 19.2)], 0.72)
        oval("Seal", 74, 69, 19.5, 3.1, 3.1, 0.6, "d46f53", 0)
    if action == "reward":
        loft(
            "Pouch",
            64,
            20,
            [(49, 8, 5), (51, 8.2, 5.3), (55, 5, 4), (61, 12, 9), (69, 15, 10.5), (75, 12, 9), (78, 4, 3)],
            "c98f62",
            0.84,
        )
        oval("Tie", 64, 55, 20, 7.3, 1.7, 6.1, "76503f", 0.68)
        for sign in (-1, 1):
            line("Drawstring", [(64,55,26.4), (64+sign*6,52,26.4), (64+sign*8,54,26.4),
                                  (64+sign*3,56,26.4), (64+sign*5,60,28.7)], .85, "f6d67b")
        oval("Knot", 64, 55, 27, 1.9, 1.9, 1.3, "f6d67b", .4)
        oval("Coin", 64, 67, 30, 5.2, 5.3, 1.6, "ffd76b", 0.7)
        oval("Coin centre", 64, 67, 31.7, 3.5, 3.6, .55, "f8b84f", 0)
    for s in (-1, 1):
        x, y = {
            "paper": (64 + s * 18, 61.5 - s * 1.5),
            "reward": (64 + s * 16, 66),
            "idle": (64 + s * 6.7, 69),
        }[action]
        z = 17 if action == "idle" else 23
        forearm((64 + s * 24, 62), (x, y), z)
        grip(x, y, z, -s)


def bowl():
    loft(
        "Rice bowl",
        64,
        21,
        [(57, 22, 10), (61, 21.4, 10), (68, 17.5, 9), (73.8, 9.1, 6), (76.5, 8.6, 5.8), (77, 8.8, 6.2)],
        CREAM,
        0.9,
    )
    loft("Red stripe", 64, 21, [(60.6, 21.7, 10.2), (63.1, 21.2, 10.2)], "d76653", 0)
    oval("Soup", 64, 57, 21, 22, 2.6, 10.8, "f0bc75", 0.78)
    oval("Noodles", 64, 54.3, 21, 16.8, 5.7, 7, "ffe19a", 0.72)
    for i in range(4):
        x = 51 + i * 4
        line("Noodle", [(x, 56, 28), (x + 1.2, 52 + i % 2, 28), (x + 3.1, 55.7, 28)], 0.8, "cb8740")
    for i in range(3):
        oval("Chopped greens", 53 + i * 5, 51.5 - i % 2 * 3, 23, 4.6, 2.6, 3, "96bd68", 0.52, -0.6 + i * 0.6)
    oval("Slice", 73, 53, 24, 6.5, 4.1, 4, "b27252", 0.65, 0.24)
    line("Slice swirl", [(69, 54, 28.2), (72, 50.7, 28.2), (76, 52.6, 28.2),
                         (74.8, 54.8, 28.2), (72.5, 53.2, 28.2)], .63, "f5cb95")
    line("Bowl lip", [(42, 57, 23), (52, 59, 30), (64, 59.5, 32), (76, 59, 30), (86, 57, 23)], 0.58)


def pajamas():
    # The clasp points are fixed at (42, 56) and (86, 56) for both shop views.
    cotton = "aadef3"
    # Sew the two folded sleeves behind a softly gathered bodice. The hems
    # straddle the centre fold and clear the crossed ankles of the seated pose.
    loft("Cotton bodice", 64, 27.2, [(51, 11, 1), (54, 17, 2.6), (61, 15, 3),
         (69, 14.9, 3.4), (76, 15.2, 3.3), (80, 14.7, 3)], cotton, .76)
    for sign in (-1, 1):
        panel("Folded sleeve", [(64+sign*u,v) for u,v in [(12,52),(23,54),(29,65),
              (28.9,67),(20,71.4),(18.6,71.1),(12,62)]], 28.7, cotton, .76, 3)
        loft("Trouser leg", 64+sign*8, 27.2, [(75, 7.2, 3.17), (81, 7.1, 3),
             (85, 6.7, 2.7), (87, 6.5, 2.4)], cotton, .72)
        panel("Ear fold", [(64+sign*u,v) for u,v in [(6,47),(15.5,42.1),(15.5,49),(12,52)]],
              30.8, cotton, 0.64, 2.4)
        line("Sleeve band", [(64+sign*17.4,67.5,29.1),(64+sign*27.4,62.5,29.1)],.88,CREAM)
        loft("Ankle band", 64+sign*8, 27.2, [(83, 6.99, 2.93), (84.9, 6.83, 2.84)], CREAM, 0)
        line("Crease", [(64+sign*11,75,30.6),(64+sign*13,73,30.6)],.48,"6795b7")
    oval("Hood",64,53.5,31.4,15.6,8.5,3.2,cotton,.76)
    oval("Hood lining",64,54,34.4,11.5,5.7,1.5,"7aa5c8",.54)
    line("Fold",[(55,55,36),(64,53,36),(73,55,36)],.58,"97c5de")
    line("Placket", [(64,62,30.7),(64,80,30.7)],.48,"6386a2")
    for y in (65,71,77):
        oval("Button",64,y,30.9,1.23,1.23,.7,CREAM,.19)


def pose():
    body()
    if vendor == "labor":
        labor()
        return
    if vendor != "ramen":
        strap()
        bag()
    if action == "welcome":
        welcome()
    elif action == "work":
        ramen = vendor == "ramen"
        bowl() if ramen else pajamas()
        for s in (-1, 1):
            hand = (64 + s * 22, 65 if ramen else 56)
            z = 28 if ramen else 32
            forearm((64 + s * 24, 62), hand, z)
            grip(*hand, z, -s)
    elif vendor == "ramen":
        forearm((41, 61), (79, 70), 19, 14)
        grip(79, 70, 20, 1)
        forearm((87, 62), (47, 70), 30, 19)
        grip(47, 70, 31, -1)
    else:
        for s in (-1, 1):
            hand = (53, 81) if s < 0 else (96, 80)
            forearm((64 + s * 24, 62), hand)
            grip(*hand, 18, -s)


def camera_and_render_settings(height):
    cam = bpy.data.cameras.new("Desk")
    cam.type = "ORTHO"
    cam.ortho_scale = 128
    scene.camera = bpy.data.objects.new("Orthographic front", cam)
    scene.collection.objects.link(scene.camera)
    scene.camera.location = (64, -height / 2, 300)
    cam.clip_end = 550
    scene.unit_settings.scale_length = 0.015
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 768
    scene.render.resolution_y = 6 * height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.file_format = "PNG"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main(stage):
    global scene, vendor, action, metal
    bpy.ops.wm.read_factory_settings(use_empty=True)
    manifest = json.loads((BASE / "SOURCE.json").read_text())
    output = stage / BASE
    blend = stage / SOURCE / "staff.blend"
    blend.parent.mkdir(parents=True, exist_ok=True)
    scenes = []
    for sprite in manifest["sprites"]:
        path = Path(sprite["path"].split("v2_labor_desk/")[1])
        vendor = path.parent.name or "labor"
        action = path.stem
        metal = STEEL[vendor]
        scene = bpy.data.scenes.new("Pose") if scenes else bpy.context.scene
        scene.name = f"{vendor} · {action}"
        scenes.append(scene)
        bpy.context.window.scene = scene
        camera_and_render_settings(104 if vendor == "seated" else 128)
        pose()
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        counts = [0, 0]
        for obj in scene.objects:
            if obj.type == "CAMERA":
                continue
            evaluated = obj.evaluated_get(dg)
            mesh = evaluated.to_mesh()
            counts[int(bool(obj.get("outline")))] += len(mesh.loop_triangles)
            evaluated.to_mesh_clear()
        sprite.update(triangles=counts[0], outline_triangles=counts[1], scene=scene.name)
        target = output / path
        target.parent.mkdir(parents=True, exist_ok=True)
        scene.render.filepath = str(target)
        bpy.ops.render.render(write_still=True, scene=scene.name)
        sprite["sha256"] = sha(target)
        scene.render.filepath = "//renders/" + str(path)
    bpy.context.window.scene = scenes[0]
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.region_3d.view_location = (64, -64, 0)
            view.region_3d.view_distance = 185
            view.region_3d.view_perspective = "ORTHO"
            view.region_3d.view_rotation = (1, 0, 0, 0)
            view.shading.color_type = "MATERIAL"
            view.overlay.show_overlays = False
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend), compress=True)
    ref = "https://www.anime-chiikawa.jp/images/episodes/128.jpg"
    if ref not in manifest["references"]:
        manifest["references"].append(ref)
    manifest.update(
        source=str(SOURCE / "build.py"),
        generation_sha256=sha(Path(__file__)),
        model=str(SOURCE / "staff.blend"),
        model_sha256=sha(blend),
        scope="V2의 기존 갑옷 직원 세 명을 바탕으로 투구, 턱 가리개, 어깨, 장갑과 소품을 다시 모델링했습니다. 14개 자세의 정면 캔버스와 발 위치, 잠옷을 쥐는 두 지점을 유지했습니다. 가려진 부분의 깊이와 옷 주름은 게임용으로 구성했습니다.",
        base_generator="tools/asset_pipeline/draw_v2_neighborhood.gd",
        base_generator_sha256=sha(Path("tools/asset_pipeline/draw_v2_neighborhood.gd")),
    )
    (output / "SOURCE.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(Path(sys.argv[-1]).resolve())
