"""Blender 5.3. Run from V2 root with -b -P art/characters/turns/render_flight.py -- <staging>.

These are editable single poses. The village draws the paws, prop and headgear.
"""
from math import radians
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector

DEST = Path(sys.argv[sys.argv.index('--') + 1]).resolve()
DEST.mkdir(exist_ok=True, parents=True)
T = Matrix.Translation


def around(point, transform):
    return T(point) @ transform @ T(-Vector(point))


def stroke(name, points, material, radius=.016):
    line = bpy.data.curves.new(name, 'CURVE')
    line.dimensions = '3D'
    line.bevel_depth = radius
    line.bevel_resolution = 4
    line.use_fill_caps = True
    path = line.splines.new('BEZIER')
    path.bezier_points.add(len(points) - 1)
    for knot, point in zip(path.bezier_points, points):
        knot.co = point
        knot.handle_left_type = knot.handle_right_type = 'AUTO'
    item = bpy.data.objects.new(name, line)
    line.materials.append(material)
    bpy.context.scene.collection.objects.link(item)
    return item


def contour(part, ink, width=.031):
    # Narrow emission shell behind the part, including the inner ear edge.
    outline = part.copy()
    outline.data = part.data.copy()
    outline.name = part.name + ' ink'
    outline.data.materials.clear()
    outline.data.materials.append(ink)
    bpy.context.scene.collection.objects.link(outline)
    points = [part.matrix_world @ v.co for v in part.data.vertices]
    half = [(max(p[k] for p in points) - min(p[k] for p in points)) / 2 for k in range(3)]
    center = Vector([min(p[k] for p in points)+half[k] for k in range(3)])
    line = Matrix.Diagonal((1+width/half[0],1,1+width/half[2],1))
    outline.matrix_world = T((0,.155,0)) @ around(center,line) @ part.matrix_world


def cape(ink, blue):
    # A folded blue scarf catches the air behind the left shoulder.
    for z,bend,length in ((.88,.08,1.35),(.78,-.12,1.28)):
        path = [(-.54,.19,z),(-.84,.20,z+.04),(-1.10,.19,z+bend-.038),(-length,.18,z+bend+.045)]
        stroke('Scarf border', path, ink, .090)
        stroke('Scarf fold', [(x,y-.056,h) for x,y,h in path], blue, .062)
        for x,h in ((-.963,z+.024),(-1.1,z+bend-.038),(-length+.059,z+bend+.013)):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=.023, location=(x,.036,h))
            bpy.context.object.data.materials.append(bpy.data.materials['Milk'])
    points=[(-.716,-.92,.584),(-.41,-.95,.491),(.09,-.96,.454),(.677,-.91,.593)]
    stroke('Scarf collar ink',points,ink,.076)
    stroke('Scarf collar',[(x,y-.055,h) for x,y,h in points],blue,.05)


def render(who):
    source = Path('art/characters')/who/'solo_3d_v2/motions.blend'
    bpy.ops.wm.open_mainfile(filepath=str(source.resolve()))
    scene = bpy.context.scene
    scene.frame_set(next(m.frame for m in scene.timeline_markers if m.name == 'idle_S'))
    camera = scene.camera
    ink = bpy.data.materials['Espresso']
    rabbit = who == 'usagi'
    cat = who == 'hachiware'
    pitch = .54 if cat else -.08 if rabbit else .48
    tilt = around((0,0,1.34),Matrix.Rotation(pitch,4,'X'))
    # Freeze only the original front turn. Neither the action library nor
    # its camera keys should follow the one-frame flight model.
    pieces = []
    for ob in list(scene.objects):
        kind = ob.name.split('.')[0]
        if ob == camera:
            camera.animation_data_clear()
            continue
        if ob.type!='MESH' or ob.hide_render or kind in ('Palm','Paw','Tuft','Puff') or ob.data.materials[0].name=='Cocoa':
            bpy.data.objects.remove(ob,do_unlink=True)
            continue
        ob.animation_data_clear()
        pieces.append((ob,kind,ob.matrix_world.copy()))
    for ob,kind,base in pieces:
        side = 1 if base.translation.x>0 else -1
        if kind=='Head':
            # The head and body share a continuous mesh. Blend the neck into
            # the unchanged belly to keep the feet hanging below the face.
            inv = base.inverted()
            for v in ob.data.vertices:
                p=base @ v.co
                weight=max(0,min(1,(p.z-.18)/.82))
                v.co=inv @ p.lerp(tilt @ p, weight*weight*(3-2*weight))
            ob.data.update()
            contour(ob,ink,.032)
        elif kind in ('Ear','Inner'):
            if rabbit:
                anchor = (.166*side,0,2.02)
                swing = Matrix.Rotation(side*radians(115),4,'Y')
                ob.matrix_world = T((side*.31,-.63,.026)) @ around(anchor,swing) @ base
            elif cat:
                ob.matrix_world = T((side*.47,-.04,-.27)) @ around((.42*side,0,2.0),Matrix.Rotation(side*1.28,4,'Y')) @ tilt @ base
            else:
                ob.matrix_world = T((side*.30,.10,-.133-.074*side)) @ tilt @ base
            if kind=='Inner':
                if side>0:
                    bpy.data.objects.remove(ob,do_unlink=True)
                else:
                    ob.matrix_world = T((-.012,.007,-.027)) @ ob.matrix_world
            if kind=='Ear':
                contour(ob,ink,.031)
        elif kind=='Tail':
            ob.matrix_world = Matrix.LocRotScale(Vector((.10,.54,-.037)),Vector((.03,0,-1)).to_track_quat('Z','Y'),base.to_scale())
            contour(ob,ink,.035)
        elif kind=='Foot':
            ob.matrix_world = T((side*(.12 if rabbit else .083),0,.035)) @ base
            contour(ob,ink)
        else:
            # Keep the rounded pupils readable when looking down. The face
            # is a set of editable meshes on the camera-facing cheek.
            dx = -.13 if rabbit else 0
            dz = .221 if rabbit else -.359 if cat else -.38
            ob.matrix_world = T((dx,-.49,dz)) @ base
            if rabbit and kind=='Brow':
                ob.matrix_world = T((-.13,-.49,.918)) @ Matrix.Diagonal((.84,1,.53,1)) @ base
            if rabbit and kind=='Lip':
                bpy.data.objects.remove(ob,do_unlink=True)
                stroke('Cheek', [(-.181,-1.44,1.394),(-.181,-1.44,1.333),(-.138,-1.44,1.294),(-.099,-1.44,1.290)],ink,.013)
    if cat:
        for side in (-1,1):
            rim = [(x*side,-1.03,z) for x,z in ((0,1.443),(.21,1.35),(.41,1.294),(.58,1.315),(.735,1.41),(.826,1.511))]
            stroke('Blue cap rim', rim, ink, .013)
        cape(ink,bpy.data.materials['SkyBlue'])
    camera.location=(0,-7,.85 if cat else 1.07)
    camera.rotation_euler=(radians(90),0,0)
    camera.data.ortho_scale=3.4
    bpy.data.orphans_purge(do_recursive=True)
    scene.timeline_markers.clear()
    scene.frame_start=scene.frame_end=1
    scene.render.resolution_x=scene.render.resolution_y=768
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.render.image_settings.color_mode='RGBA'
    scene.render.image_settings.file_format='PNG'
    scene.cycles.samples=12
    bpy.context.preferences.filepaths.save_version=0
    scene.render.filepath='//'+who+'.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(DEST / (who+'.blend')),compress=True)
    bpy.ops.render.render(write_still=True)


for name in ('usagi','hachiware','chiikawa'):
    render(name)
