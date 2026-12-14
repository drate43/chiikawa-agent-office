"""Kani's open book, turning leaf and clothbound volumes in torso space."""
import math

import bpy
from mathutils import Matrix, Vector

READING = ('kani_v1_book', 'studying', 'qualification_exam')
SORTING = ('kani_v1_sort_books', 'gathering')
CLIPS = READING + SORTING + ('kani_v1_offer',)


def model(body, groups, ink, mat):
    paper = mat('Warm pages', (1, .952, .799))
    white = mat('Fanned leaves', (1, .989, .945))
    blue = mat('Sky binding', (.35, .674, .876))
    cloth = mat('Cloth spine', (.15, .425, .69))
    rose = mat('Rose binding', (.991, .612, .717))
    sage = mat('Sage binding', (.52, .739, .487))
    red = mat('Ribbon', (.85, .16, .13))

    def mesh(name, group, coords, faces, color):
        data = bpy.data.meshes.new(name)
        data.from_pydata(coords, [], faces)
        data.materials.append(color)
        data.update()
        obj = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = body
        groups[obj] = group
        return obj

    def block(name, group, position, dims, color, radius=.012):
        x, y, z = position
        dx, dy, dz = [n / 2 for n in dims]
        points = [(x + u*dx, y + v*dy, z + w*dz) for w in (-1, 1)
                  for u, v in ((-1,-1),(1,-1),(1,1),(-1,1))]
        sides = [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        obj = mesh(name, group, points, sides, color)
        edge = obj.modifiers.new('Soft corner', 'BEVEL')
        edge.width, edge.segments = min(radius, min(dims)*.48), 3

    def strip(name, group, color, sample):
        coords = []
        faces = []
        for i in range(19):
            coords.extend(sample(i/18))
            j = i*2
            if i:
                faces.append((j-2, j, j+1, j-1))
        mesh(name, group, coords, faces, color)

    # The gutter sits lower than the curved outer page edges. Layer the
    # jackets at the front, with two paper rims projecting above the cloth.
    for side in (-1, 1):
        def binding(name, color, width, z0, z1, depth):
            def section(t):
                x = side*width*t
                y = depth+.32*width*t
                rise = .071*t+.031*math.sin(math.pi*t)
                return [(x,y,z0+rise), (x,y,z1+rise)]
            strip(name, 'kani_open', color, section)
        binding('Page edge', ink, .394, -.170, .224, .018)
        binding('Fanned paper', white, .376, -.162, .202, .014)
        binding('Page seam', ink, .377, .151, .164, .005)
        binding('Jacket rim', ink, .411, -.229, .142, -.017)
        binding('Blue jacket', blue, .391, -.206, .122, -.022)
    block('Gutter', 'kani_open', (0,-.029,-.018), (.028,.023,.438), ink)
    block('Book ribbon', 'kani_open', (-.073,.017,-.24), (.045,.024,.105), red)
    # One small label on the front board. The back is left plain.
    for name, color, x, w, h, y in [('Bookplate',paper,.203,.206,.093,.021),
                                   ('Title',cloth,.203,.13,.025,.009)]:
        strip(name, 'kani_open', color, lambda t: [
            (x+w*(t-.5),y+.07*(t-.5),.059+dz+.024*t) for dz in (-h/2,h/2)])

    def leaf(t, width, height):
        return [(width*t, .031*math.sin(math.pi*t), z+.059*t+.042*math.sin(math.pi*t))
                for z in (-.137,height)]
    strip('Turning leaf', 'kani_leaf', white, lambda t: leaf(t,.348,.204))
    strip('Leaf top', 'kani_leaf', ink,
          lambda t: [leaf(t,.348,.204)[1], leaf(t,.348,.222)[1]])
    block('Leaf cut', 'kani_leaf', (.348,0,.10), (.018,.018,.353), ink)

    # Two closed books on the mat, set beside the foot rather than over it.
    for x, z, cover in [(.72,.196,rose), (.698,.322,sage)]:
        block('Shelf volume', 'kani_stack', (x,-.886,z), (.562,.305,.135), ink, .034)
        block('Rounded spine', 'kani_stack', (x,-.906,z), (.518,.298,.094), cover, .034)
        block('Spine label', 'kani_stack', (x-.067,-1.049,z), (.23,.024,.056), paper)
        block('Library band', 'kani_stack', (x+.15,-1.055,z), (.037,.018,.09), paper)

    # The same closed model is rendered separately for the moving handoff.
    group = 'kani_volume'
    block('Blue volume', group, (0,0,0), (.527,.137,.467), ink, .032)
    block('Top edge', group, (.025,0,.219), (.413,.096,.033), paper)
    block('Lower edge', group, (.017,0,-.223), (.431,.095,.029), paper)
    block('Cloth board', group, (0,-.066,0), (.486,.034,.417), blue)
    block('Hinge', group, (-.191,-.082,0), (.055,.023,.417), cloth)
    block('Paper label', group, (.031,-.087,.05), (.283,.018,.126), paper)
    block('Title', group, (.031,-.097,.062), (.175,.013,.024), ink)
    block('Subtitle', group, (.031,-.098,.022), (.098,.012,.015), cloth)


def pose(name, i, hold, guides, matrices):
    if name in READING:
        # Turn a single leaf around the gutter. The right paw catches
        # its upper corner, lets it fall, then returns to the cover.
        z = (.479,.483,.486,.478,.475,.476,.476,.479)[i]
        roll = (0,.014,.064,.088,.049,.015,-.008,0)[i]
        book = Matrix.Translation((0,-1.018,z)) @ Matrix.Rotation(roll,4,'Y')
        matrices['kani_open'] = book
        if 1 <= i <= 6:
            azimuth = (0,.36,.84,1.39,1.95,2.52,2.8,0)[i]
            tilt = (0,-.05,-.16,-.24,-.24,-.13,-.04,0)[i]
            matrices['kani_leaf'] = book @ Matrix.Translation((0,.036,.01)) @ (
                Matrix.Rotation(azimuth,4,'Z') @ Matrix.Rotation(tilt,4,'Y'))
        hold[-1] = book @ Vector((-.348,.013,-.035))
        right_x = (.353,.344,.293,.253,.246,.266,.321,.353)[i]
        right_z = (.018,.103,.174,.17,.142,.068,.028,.018)[i]
        hold[1] = book @ Vector((right_x,-.065,right_z))
        guides[-1] = (1,0,.16)
        guides[1] = (-1,0,(0,.31,.43,.31,.14,0,0,0)[i])
        return 0, i == 6

    if name in SORTING:
        matrices['kani_stack'] = Matrix.Identity(4)
        x = (.693,.645,.418,.167,.026,.026,.218,.581)[i]
        z = (.471,.522,.584,.618,.604,.604,.593,.518)[i]
        tilt = (-1.52,-1.25,-.69,-.26,-.12,-.12,-.45,-1.08)[i]
        book = Matrix.Translation((x,-.924,z)) @ Matrix.Rotation(tilt,4,'X')
        matrices['kani_volume'] = book
        hold[1] = book @ Vector(((.048,.107,.148,.204,.204,.204,.196,.086)[i],-.151,-.101))
        if 2 <= i <= 6:
            hold[-1] = book @ Vector((-.205,-.146,-.081))
        else:
            hold[-1] = Vector((-.266,-.772,.495))
        guides[-1] = (1,0,-.11)
        guides[1] = ((1,.89,-.73,-1,-1,-1,-1,.84)[i],0,(-.36,-.46,-.78,-.27,-.06,-.06,-.25,-.55)[i])
        return 0, i == 5

    # The game owns the single moving book. Reach to the left and release
    # after frame 3, while the buyer takes the book out of the two paws.
    turn = (-.14,-.29,-.51,-.72,-.72,-.62,-.39,-.18)[i]
    reach = (.15,.25,.37,.49,.49,.40,.28,.16)[i]
    for side in (-1,1):
        contact = Vector((-reach + side*.195,-.981,.447))
        hold[side] = Matrix.Rotation(-turn,3,'Z') @ contact
        guides[side] = Matrix.Rotation(-turn,3,'Z') @ Vector((-.4*side,0,-.35 if side==1 else -.22))
    return turn, i == 6


def render_volume(scene, groups, dest):
    """Export the closed volume once. The game carries it between the two actors."""
    camera = scene.camera
    render = scene.render
    size = render.resolution_x, render.resolution_y
    scale = camera.data.ortho_scale
    visibility = {o:o.hide_render for o in scene.objects}
    try:
        for o in visibility:
            o.hide_render = o != camera and groups.get(o) != 'kani_volume'
        camera.location = (0,-7,.56)
        camera.rotation_euler = (-camera.location).to_track_quat('-Z','Y').to_euler()
        camera.data.ortho_scale = .568
        render.resolution_x, render.resolution_y = 230, 210
        render.filepath = str(dest/'book.png')
        bpy.ops.render.render(write_still=True)
    finally:
        render.resolution_x, render.resolution_y = size
        camera.data.ortho_scale = scale
        for o,hidden in visibility.items():
            o.hide_render = hidden
