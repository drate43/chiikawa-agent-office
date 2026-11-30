"""Revise the saved visitor model and export the original orthographic views."""

import argparse
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_background_visitor_reference import ASSET, VIEWS, aim_camera, interpolate
from blender_sprites import export

REFERENCE = "background-visitor-reference.blend"
SCORED = "background-visitor-scored.blend"

# Height, change in silhouette half-width, and additional depth at the back.
# The lower rim of the hood rolls in above the shorter, nearly upright torso.
CONTOUR = [
    (0.27, 0.0, 0.0),
    (0.42, -0.017, 0.0),
    (0.58, -0.047, -0.026),
    (0.72, -0.082, -0.058),
    (0.80, -0.056, -0.032),
    (0.91, 0.013, 0.038),
    (1.04, 0.0, 0.051),
    (1.23, 0.0, 0.034),
    (1.46, 0.0, 0.0),
]


def revise():
    objects = bpy.data.collections[ASSET].objects
    suit = objects["Continuous hood and suit"].data
    ring_widths = [suit.vertices[i].co.x for i in range(0, len(suit.vertices), 96)]
    for vertex in suit.vertices:
        x, y, z = vertex.co
        for i, (low, _, _) in enumerate(CONTOUR[:-1]):
            high = CONTOUR[i + 1][0]
            if low <= z < high:
                _, width, depth = interpolate(
                    CONTOUR[max(0, i - 1)], CONTOUR[i], CONTOUR[i + 1],
                    CONTOUR[min(i + 2, len(CONTOUR) - 1)], (z - low) / (high - low),
                )
                # Reuse the angular fractions of the original elliptical ring.
                angle_x = x / ring_widths[vertex.index // 96]
                vertex.co.x += width * angle_x
                vertex.co.y += depth * max(y, 0) / 0.45
                break
    suit.update()

    # The camera at +Y reverses world X. Recess the opposite sleeve and its
    # stitch into the torso, and keep the exposed cuff short and rounded.
    sleeve = objects["Sleeve -1"]
    sleeve.location = (-0.596, -0.105, 0.674)
    sleeve.scale = (0.112, 0.165, 0.074)
    sleeve.rotation_euler.y = 0.26
    objects["Sleeve seam -1"].location = (0.078, 0.005, -0.058)
    objects["Sleeve 1"].location.x -= 0.199
    objects["Sleeve seam 1"].location.x -= 0.199


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path, help="Save the revision as a new scored .blend")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source = Path(bpy.data.filepath)
    if args.seed:
        if source.name != REFERENCE or args.seed.name != SCORED or args.seed.exists():
            parser.error("Open the reference .blend and provide a new scored .blend path")
        revise()
        bpy.ops.wm.save_as_mainfile(filepath=str(args.seed.resolve()))
    elif source.name != SCORED:
        parser.error("Open the saved scored .blend for rendering")

    for name, direction in VIEWS.items():
        aim_camera(bpy.context.scene.camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], [1], 256, "front")


if __name__ == "__main__":
    main()
