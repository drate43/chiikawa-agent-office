"""Rakko's cloak, paws and dessert contacts for the supplied V2 rig."""
import math

from mathutils import Matrix, Vector
from paws import arm_pose


def sculpt(body, head, skin):
    # Leave enough space under the hem for both the heel and the leading toe.
    # Keep the hidden torso above that opening even during the two passing steps.
    for vertex in head.data.vertices:
        vertex.co.z += .115 * max(0, 1 - vertex.co.z / .46)
    head.data.update()
    for obj in body.children:
        name = obj.name.partition('.')[0]
        if name == 'Foot':
            obj.data.materials[0] = skin
            obj.scale.x *= 1.27
            obj.location.x = math.copysign(.232, obj.location.x)
        elif name == 'Cloak with rounded hem':
            for vertex in obj.data.vertices:
                p = vertex.co
                p.z += .106 * max(0, 1 - p.z / .5)
            obj.data.update()
        elif name == 'Hem stitch':
            obj.location.z += .069


def parfait(prop, i):
    # Both utensil ends travel together, including the empty return to the glass.
    lift = (0, .11, .65, 1, .97, .67, .21, 0)[i]
    prop('parfait', -.197, -.047)
    tip_x, tip_z = -.054 + .078*lift, .754 + .235*lift
    prop('spoon', tip_x - .20, tip_z - .84)
    wrist_x = .335
    wrist_z = tip_z - math.sqrt(.475**2 - (wrist_x - tip_x)**2)
    return {-1: (-.298, -1.082, .498), 1: (wrist_x, -1.204, wrist_z)}


def parfait_prop(obj, pose, grip, frame):
    if obj.name == 'Glass':
        pose.col[2] *= .85
    elif obj.name == 'Spoon':
        # Rotate the handle about the scoop. Keep its other end inside the palm.
        tip = pose.translation + Vector((-.13, 0, .14))
        end = Vector((grip[0], tip.y, grip[2]))
        axis = tip - end
        pose = Matrix.LocRotScale((tip + end) * .5, axis.to_track_quat('Z', 'Y'),
                                  Vector((.023, .024, axis.length * .5 + .023)))
    elif obj.name == 'Scoop cream':
        obj.hide_render = frame in (4, 5, 6)
    return pose


def dessert_paw(side, grip, view):
    # The short forearm comes through the cape fold. Anchor the curved wrist
    # there in camera space, with the rounded tip fixed to the cup or handle.
    grip = Vector(grip)
    fold = Vector((side * .713, -.684, .568))
    reach = grip - fold
    reach -= view * reach.dot(view)
    return arm_pose(fold, grip, reach, view)


def hold_paw(side, grip, view):
    # A folded arm comes through the same opening in the cape as it reaches
    # for the page or spoon. Leave the prop contact unchanged as the wrist turns.
    grip = Vector(grip)
    opening = Vector((side*.569, -.774, .572))
    guide = grip - opening
    guide -= view * guide.dot(view)
    guide.x = -side * max(.152, -side*guide.x)
    guide.normalize()
    shoulder = grip - .159*guide + .48*view
    return arm_pose(shoulder, grip, guide, view)


def point_way(hold, guides, i):
    # Look first, briefly show the direction, lower the paw, then face forward.
    reach = (0, .08, .42, .91, 1, .81, .34, 0)[i]
    angle = -.028 + 1.69*reach
    dx, dz = math.sin(angle), -math.cos(angle)
    hold[1] = (.673 + .235*dx, -.525, .706 + .235*dz)
    guides[1] = (dx, 0, dz)
    return (0, .063, .076, .04, .037, .023, .009, 0)[i]


# The supplied cloak study places the prop across the entire back, from
# above the collar to just above the hem. The coloured panels turn with
# the torso. Keep the contour separate from the existing dark coat folds.
def cloak_badge(body, white, mat):
    import bpy
    cocoa = mat('Cloak badge cocoa', (.365, .229, .157))
    umber = mat('Cloak badge outline', (.056, .018, .014))
    # Paint in the tangent plane behind the left shoulder. Extruded ink
    # keeps an outline at the two end-on camera angles as well.
    axis = Vector((.70,.714,0)).normalized()
    normal = Vector((-axis.y,axis.x,0))
    center = normal*.849 + Vector((0,0,.837))

    def patch(points, fill, front, depth):
        mesh = bpy.data.meshes.new('Cloak badge')
        obj = bpy.data.objects.new('Cloak badge',mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = body
        vs = [center + normal*h + axis*(.94*x) + Vector((0,0,.91*z))
              for h in (front,front-depth) for x,z in points]
        n = len(points)
        facets = [tuple(range(n)), tuple(reversed(range(n,2*n)))]
        facets += [(i,(i+1)%n,n+(i+1)%n,i+n) for i in range(n)]
        mesh.from_pydata(vs,[],facets)
        mesh.materials.append(fill)
        mesh.update()

    def panel(points, fill, layer, inset):
        patch(points, umber, layer, .063)
        patch(inset, fill, layer + .007, .007)

    panel([(.13,.27),(.473,.034),(-.246,-.632),(-.52,-.61),(-.602,-.388)],
          cocoa,.020,
          [(.15,.213),(.397,.036),(-.264,-.588),(-.482,-.569),(-.541,-.396)])
    patch([(.135,.283),(.334,.484),(.49,.54),(.603,.434),(.554,.339),(.337,.137)],
          umber, .025, .072)
    for x,z in ((.418,.424),(.381,.351),(.318,.281)):
        patch([(x-.051,z+.033),(x+.04,z-.028),(x+.019,z-.056),(x-.075,z+.005)],
              white,.037,.010)
    panel([(-.004,.272),(.121,.39),(.568,.054),(.464,-.065)],white,.052,
          [(.069,.266),(.13,.33),(.495,.05),(.449,.001)])


def badge_view(direction):
    # Orient the painted patch around the same collar in each turn. Only
    # the accessory turns over in the opposite profile, never the scar.
    angle = {'E':0, 'NE':-24, 'N':-48, 'NW':-24, 'W':0, 'SE':29, 'SW':29}
    view = Matrix.Rotation(math.radians(angle[direction]),4,'Z')
    if direction in ('W','SW','NW'):
        view = Matrix.Diagonal((-1,1,1,1)) @ view
    return view
