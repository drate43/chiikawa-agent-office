"""Shared Blender geometry. The palm and arm meet at one wrist in torso space."""
import math

import bpy
from mathutils import Matrix, Vector


def refine_silhouette(objects):
    # The face strokes and the high-density crown already follow the surface.
    # Smooth just the coarser curved pieces, before making their matching ink shells.
    curved = {"Ear", "Inner", "Tuft", "Puff", "Tail", "Paw", "Arm", "Foot",
              "Pointed folded ear", "Orange mane curl", "Curled tail stem", "Tuft at tail tip",
              "Small round ear", "Round ear", "Crab claw", "Belly", "Body"}
    for part in list(objects):
        if part.type != 'MESH' or part.name.split('.')[0] not in curved:
            continue
        if part.modifiers or len(part.data.vertices) > 6000:
            continue
        modifier = part.modifiers.new('Rounded contour', 'SUBSURF')
        modifier.levels = modifier.render_levels = 1
        graph = bpy.context.evaluated_depsgraph_get()
        smooth = bpy.data.meshes.new_from_object(part.evaluated_get(graph))
        part.modifiers.remove(modifier)
        part.data = smooth


def rounded_paw(fill, ink):
    # Leave the U open at the wrist so the stroke blends into the body.
    vertices, faces = [], []
    rings = [(-.207,.003),(-.195,.043),(-.167,.065),(-.128,.072),(-.067,.071)]
    rings += [(.073*math.sin(i*math.pi/20), .068*math.cos(i*math.pi/20)) for i in range(11)]
    for row,(z,r) in enumerate(rings):
        for k in range(24):
            a = math.tau*k/24
            vertices.append((r*math.cos(a),r*math.sin(a),z))
            if row:
                i = 24*row+k
                j = 24*row+(k+1)%24
                faces.append((i-24,j-24,j,i))
    skin = len(faces)
    for s in (-1,1):
        previous = len(vertices)
        for z,r,w in [(-.177,.062,0),(-.148,.071,.019),(-.087,.072,.030),(0,.068,.034)]:
            vertices.extend([(s*(r-.005),0,z),(s*(r+w),0,z)])
        for i in range(1,13):
            a = math.pi*i/24
            vertices.extend((s*r*math.cos(a),0,(r+.005)*math.sin(a)) for r in (.063,.102))
        for i in range(previous+2,len(vertices),2):
            faces.append((i-2,i-1,i+1,i))
    mesh = bpy.data.meshes.new("Rounded paw")
    mesh.from_pydata(vertices,[],faces)
    mesh.materials.append(fill)
    mesh.materials.append(ink)
    for poly in list(mesh.polygons)[skin:]:
        poly.material_index = 1
    mesh.update()
    return mesh


def arm_pose(shoulder, target, guide, view, walking=False):
    grip = Vector(target)
    # Turn the linework towards the orthographic camera without changing the contact point.
    along = grip-shoulder if walking else guide - view*guide.dot(view)
    assert along.length > .01, (shoulder, target, guide)
    along.normalize()
    cross = view.cross(along).normalized()
    palm_matrix = Matrix((cross,along.cross(cross),along)).transposed().to_4x4()
    palm_matrix.translation = grip
    wrist = grip - .137*along
    axis = wrist-shoulder
    arm = Matrix.LocRotScale((wrist+shoulder)*.5,axis.to_track_quat("Z","Y"),
                             Vector((.077,.077,axis.length*.5+.064)))
    assert (arm.inverted() @ wrist).length < 1
    return arm, palm_matrix
