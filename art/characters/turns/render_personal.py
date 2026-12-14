"""Build additional, editable performances from the eight local V2 motion rigs.

From the V2 root, use
  blender -b --factory-startup -t 4 --python-exit-code 1 \
      -P art/characters/turns/render_personal.py -- /absolute/staging [resident ...]
Only the staging folder receives output. Never save over the source motion library.
"""
from pathlib import Path
from math import cos, sin, pi, tau, radians
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from paws import arm_pose
from chestnut import can_model, can_transform
import rakko_profile


def at(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def turn(angle, axis='Y'):
    return Matrix.Rotation(radians(angle), 4, axis)


def pivot(center, matrix):
    return at(*center) @ matrix @ at(*(-Vector(center)))


def key(obj, matrix, frame):
    obj.matrix_basis = matrix
    for prop in ('location', 'rotation_euler', 'scale'):
        obj.keyframe_insert(data_path=prop, frame=frame)


def display(obj, visible, frame):
    obj.hide_render = obj.hide_viewport = not visible
    for prop in ('hide_render', 'hide_viewport'):
        obj.keyframe_insert(data_path=prop, frame=frame)


def color(name, rgb):
    mat = bpy.data.materials.new("Personal / " + name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    glow = nodes.new("ShaderNodeEmission")
    glow.inputs[0].default_value = (*rgb, 1)
    mat.node_tree.links.new(glow.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    mat.diffuse_color = (*rgb, 1)
    return mat


def control(name, parent=None):
    obj = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(obj)
    obj.empty_display_size = .1
    obj.parent = parent
    return obj


class Actor:
    """A frozen copy of the front rest pose. Both wrists follow local grip points."""

    def __init__(self, resident):
        self.id = resident
        self.main = resident in ('chiikawa', 'hachiware', 'usagi')
        library = Path.cwd() / 'art' / 'characters' / resident / 'solo_3d_v2' / 'motions.blend'
        bpy.ops.wm.open_mainfile(filepath=str(library))
        scene = self.scene = bpy.context.scene
        if resident == 'shisa':
            # Prop outlines have no transforms in frames where the prop is hidden.
            scene.frame_set(next(m.frame for m in scene.timeline_markers if m.name == 'shisa_v1_serve_S'))
            caps = {o.name:o.matrix_world.copy() for o in scene.objects
                    if o.name.partition('.')[0] in ('Head cloth', 'Band')}
        scene.frame_set(next(m.frame for m in scene.timeline_markers if m.name == 'idle_S'))
        bpy.context.view_layer.update()
        scene.camera.animation_data_clear()
        scene.camera.data.animation_data_clear()
        self.view = scene.camera.matrix_world.to_quaternion() @ Vector((0, 0, -1))
        self.parts, self.props = {}, {}
        self.root = control(resident + ' / weight')
        keep = ('Lid', 'Exhale')
        if resident == 'shisa':
            keep += ('Head cloth', 'Band')
        snapshots = [(o, o.matrix_world.copy(), o.hide_render) for o in scene.objects
                     if o.type in ('MESH', 'CURVE')]
        for obj, base, hidden in snapshots:
            kind = obj.name.partition('.')[0]
            if hidden and kind not in keep:
                bpy.data.objects.remove(obj, do_unlink=True)
                continue
            if resident == 'shisa' and obj.name in caps:
                base = caps[obj.name]
            obj.animation_data_clear()
            obj.rotation_mode = 'XYZ'
            obj.parent = self.root
            obj.matrix_parent_inverse = Matrix.Identity(4)
            obj.matrix_basis = base
            obj.hide_set(False)
            obj.hide_viewport = obj.hide_render = hidden
            self.parts.setdefault(kind, []).append((obj, base))
        for obj in list(scene.objects):
            if obj.type == 'EMPTY' and obj != self.root and not obj.children:
                bpy.data.objects.remove(obj, do_unlink=True)
        scene.timeline_markers.clear()
        scene.frame_start = 1
        scene.frame_end = 24 if resident == 'usagi' else 12
        scene.render.fps = 6
        scene.render.resolution_percentage = 100
        scene.render.resolution_x = scene.render.resolution_y = 608 if resident == 'momonga' else 512
        scene.render.image_settings.file_format = 'PNG'
        scene.render.image_settings.color_mode = 'RGBA'
        scene.render.film_transparent = True
        scene.cycles.samples = 8
        self.ink = color('Chestnut ink', (.056, .024, .023))
        self.paper = color('Rice paper', (1, .98, .935))
        self.gold = color('Honey', (1, .64, .153))
        self.red = color('Rose red', (.897, .131, .148))
        self.blue = color('Sky blue', (.138, .471, .857))
        self.cream = color('Custard', (1, .82, .395))
        self.mocha = color('Caramel', (.491, .163, .071))
        self.mint = color('Mint', (.256, .669, .441))
        self.cloud = color('Porcelain', (.675, .836, .924))

    def group(self, name):
        obj = self.props[name] = control(name, self.root)
        return obj

    def show(self, names, visible):
        for name in names:
            for obj, _ in self.parts.get(name, []):
                display(obj, visible, self.frame)

    def pose(self, name, matrix, visible=True):
        parent = self.props[name]
        key(parent, matrix, self.frame)
        for obj in parent.children:
            display(obj, visible, self.frame)

    def stand(self, lean=0, bow=0, sway=0, hop=0, yaw=0, blink=False):
        self.sway, self.hop = sway, hop
        self.body = at(sway, 0, hop) @ pivot((0, 0, .35), turn(yaw, 'Z') @ turn(lean) @ turn(bow, 'X'))
        key(self.root, self.body, self.frame)
        self.show(('Eye', 'Spark', 'Smile glint'), not blink)
        self.show(('Lid',), blink)
        self.feet(0, 0, 0, 0)
        if self.id == 'usagi':
            self.ears(0, 0)

    def feet(self, left, right, lift_l, lift_r):
        # Cancel upper-body tilt for the supporting foot, retaining translation in midair.
        for obj, rest in self.parts['Foot']:
            side = rest.translation.x < 0
            dx, dz = (left, lift_l) if side else (right, lift_r)
            place = at(self.sway + dx, 0, self.hop + dz)
            key(obj, self.body.inverted() @ place @ rest, self.frame)

    def ears(self, follow, spread):
        for name in ('Ear', 'Inner'):
            for obj, rest in self.parts[name]:
                side = -1 if rest.translation.x < 0 else 1
                roll = pivot((side * .148, 0, 2.04), turn(follow + side * spread))
                key(obj, roll @ rest, self.frame)

    def hands(self, left, right, guides=None):
        view = self.body.to_3x3().inverted() @ self.view
        for i, side in enumerate((-1, 1)):
            shoulder = Vector((side * .58, -.23, .728) if self.main else (side * .462, -.205, .661))
            guide = Vector(guides[i]) if guides else Vector((-side, 0, .15))
            if self.id == 'rakko':
                arm, palm = rakko_profile.dessert_paw(side, (left, right)[i], view)
            else:
                arm, palm = arm_pose(shoulder, (left, right)[i], guide, view)
            for name, transform in [('Paw' if self.main else 'Arm', arm), ('Palm', palm)]:
                obj, = [o for o, base in self.parts[name] if base.translation.x * side > 0]
                key(obj, transform, self.frame)

    def oval(self, g, p, radii, mat, rotation=0, edge=0):
        if edge:
            self.oval(g, (p[0], p[1] + edge * 1.25, p[2]),
                      (radii[0] + edge, radii[1], radii[2] + edge), self.ink, rotation)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20)
        obj = bpy.context.object
        obj.name = mat.name.partition(' / ')[2]
        obj.data.materials.append(mat)
        obj.parent = g
        obj.location, obj.scale = p, radii
        obj.rotation_euler.y = radians(rotation)
        return obj

    def box(self, g, p, size, mat, bevel=.025, edge=0):
        if edge:
            self.box(g, (p[0], p[1] + edge, p[2]), (size[0]+edge*2, size[1], size[2]+edge*2),
                     self.ink, bevel+edge)
        bpy.ops.mesh.primitive_cube_add(size=1)
        obj = bpy.context.object
        obj.name = mat.name.partition(' / ')[2]
        for v in obj.data.vertices:
            for i in range(3):
                v.co[i] *= size[i]
        obj.parent = g
        obj.location = p
        obj.data.materials.append(mat)
        mod = obj.modifiers.new('Rolled edges', 'BEVEL')
        mod.width, mod.segments = bevel, 5
        return obj

    def line(self, g, points, radius, mat, smooth=False):
        data = bpy.data.curves.new(mat.name, 'CURVE')
        data.dimensions = '3D'
        data.bevel_depth, data.bevel_resolution = radius, 3
        data.use_fill_caps = True
        curve = data.splines.new('BEZIER' if smooth else 'POLY')
        nodes = curve.bezier_points if smooth else curve.points
        nodes.add(len(points)-1)
        for node, point in zip(nodes, points):
            if smooth:
                node.co = point
                node.handle_left_type = node.handle_right_type = 'AUTO'
            else:
                node.co = (*point, 1)
        obj = bpy.data.objects.new(mat.name, data)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = g
        data.materials.append(mat)

    def spin(self, g, name, profile, materials):
        """Turn a cross section of the bowl or pudding around its vertical axis."""
        n = 64
        vertices, faces = [], []
        for row, (z, r) in enumerate(profile):
            for j in range(n):
                vertices.append((r*cos(tau*j/n), r*sin(tau*j/n), z))
                if row:
                    a, b = (row-1)*n+j, (row-1)*n+(j+1)%n
                    faces.append((a, b, b+n, a+n))
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        for mat in materials:
            mesh.materials.append(mat)
        for face in mesh.polygons:
            face.material_index = face.index // n
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = g

    def shine(self):
        g = self.group('Reflection')
        for angle in (0, 90):
            self.oval(g, (0, 0, 0), (.026, .02, .118), self.ink, angle, .011)
            self.oval(g, (0, -.025, 0), (.021, .02, .103), self.paper, angle)


def dance(a, i):
    # The meadow reference has two alternating accents but always the same
    # outstretched paw. The planted feet do not follow the head recoil.
    beat, phase = divmod(i, 6)
    weight = -1 if beat else 1
    reach = (0, .10, 1, .22, 0, 0)[phase]
    lean = weight * (0, .7, 4.8, 1.0, 0, 0)[phase]
    a.stand(lean, reach * 5.5)
    a.feet(.059, -.017, .012, 0)
    a.ears(weight * (0, -7, -12, 6, 2, 0)[phase], .2)
    a.hands((-.653, -.51, .626),
            (.413 + .741*reach, -.863 + .475*reach, .727 + .15*reach),
            ((.26, 0, -.85), (-1 + 2*reach, 0, -.23 + .35*reach)))


def dessert(a, i):
    rabbit = a.id == 'usagi'
    if i == 0:
        dish = a.group('Dessert')
        a.oval(dish, (0, 0, -.125), (.313, .266, .047), a.paper, edge=.016)
        if rabbit:
            a.spin(dish, 'Flan', [(-.105,.005),(-.105,.234),(-.08,.23),(.098,.174),
                    (.118,.164),(.121,.158),(.136,.139),(.136,.001)],
                   [a.ink, a.ink, a.cream, a.gold, a.ink, a.mocha, a.mocha])
            for side in (-1, 1):
                a.line(dish, [(.226*side, -.038, -.069), (.179*side, -.034, .105),
                              (.166*side, -.04, .121)], .014, a.ink, True)
            a.oval(dish, (-.116, -.153, .005), (.022, .018, .059), a.paper, 14)
            a.oval(dish, (-.008, -.169, .092), (.027, .013, .058), a.mocha)
        else:
            a.box(dish, (0, 0, .013), (.408, .265, .228), a.cream, .031, .016)
            a.box(dish, (0, -.004, .016), (.412, .273, .049), a.paper)
            for x in (-.11, -.015, .084):
                a.oval(dish, (x, -.141, .012), (.032, .014, .025), a.red)
            a.box(dish, (0, -.004, .111), (.431, .282, .067), a.paper, .028, .012)
            a.oval(dish, (-.068, -.026, .196), (.083, .079, .091), a.red, 21, .013)
            for s in (-1, 1):
                a.oval(dish, (-.084+s*.05, -.023, .266), (.066, .04, .022), a.mint, 29*s)
                a.oval(dish, (-.068+s*.032, -.106, .198), (.012, .008, .015), a.cream)
        tool = a.group('Spoon' if rabbit else 'Fork')
        for dz, r, mat in ((0, .035, a.ink), (-.027, .021, a.cloud)):
            a.line(tool, [(.055, dz, 0), (.197, dz, .009), (.394, dz, -.052)], r, mat, True)
        if rabbit:
            a.oval(tool, (0, 0, 0), (.122, .061, .044), a.cloud, edge=.015)
        else:
            for j in range(-1, 2):
                a.line(tool, [(-.089, -.015, .032*j), (.04, -.015, .032*j), (.083, -.015, 0)], .013, a.ink)
        bite = a.group('Bite')
        if rabbit:
            a.oval(bite, (0, 0, .076), (.118, .08, .085), a.cream, edge=.014)
            a.oval(bite, (0, 0, .134), (.096, .065, .03), a.mocha)
        else:
            a.box(bite, (-.015, -.036, .05), (.136, .117, .104), a.cream, .024, .012)
            a.box(bite, (-.015, -.04, .1), (.15, .124, .055), a.paper)
            a.shine()
    if rabbit:
        lead = (2, 0, -3, -3, -1, 1, 3, 1, -2, 0, 1, 2)[i]
        a.stand(lead, (0, 3, 5, 3, 0, -4, -6, -3, 1, -2, 2, 0)[i])
        a.ears(-lead, (1, 2, 4, 3, 1, 4, 7, 5, 1, 4, 1, 0)[i])
    else:
        a.stand((0, -1, -2, -2, -1, 0, 0, 0, 3, 4, 2, 0)[i],
                (1, 3, 4, 4, 2, 1, -1, -3, -3, -1, 0, 1)[i], blink=7 <= i <= 9)
        # The scar and forehead marks share the brow mesh. Relax only the eyes.
        a.pose('Reflection', at(.866, -.985, 1.442), i == 8)
        # A small plate stays level below the collar. The wrist follows the
        # right rim of the slice, not the centre of the cake or the far cheek.
        rise = (0, .008, .021, .025, .016, .007, 0, 0, 0, 0, 0, 0)[i]
        plate = at(-.155, -1.021, .547 + rise) @ Matrix.Diagonal((.88, .93, .86, 1))
        a.pose('Dessert', plate)
        x = (.00, .01, -.044, -.039, -.013, .017, .006, .01, .052, .067, .04, .00)[i]
        z = (.71, .747, .651, .623, .713, .842, .939, .904, .797, .714, .689, .71)[i]
        angle = (25, 31, 20, 16, 25, 35, 46, 42, 36, 32, 25, 25)[i]
        fork = at(x, -1.264, z) @ turn(angle)
        handle = fork @ Matrix.Diagonal((1.16, 1, 1, 1))
        a.pose('Fork', handle)
        a.pose('Bite', fork, 3 <= i <= 6)
        a.hands(plate @ Vector((-.198, -.25, -.073)), handle @ Vector((.334, -.058, -.026)))
        return
    height = .642
    plate = at(-.279, -1.021, height + (0,.012,.04,.058,.033,.018,.0,0,.019,0,.01,0)[i])
    a.pose('Dessert', plate)
    # The tip of the utensil is the origin. The free hand never loses the handle.
    x = (.29, .047, -.176, -.15, -.094, .045, .03, .051, .226, .283, .312, .29)[i]
    z = (.17, .249, .14, .104, .25, .36, .442, .421, .291, .157, .13, .17)[i]
    angle = (-22, -17, -14, -12, 5, 16, 22, 17, 9, -6, -16, -22)[i]
    spoon = at(x, -1.264, height + z) @ turn(angle)
    a.pose('Spoon', spoon)
    a.pose('Bite', spoon, 3 <= i <= 6)
    a.hands(plate @ Vector((-.213, -.25, -.082)), spoon @ Vector((.301, -.058, -.025)),
            ((.83, 0, .2), (-.91, 0, .31)))



def gift(a, i):
    if not i:
        bag = a.group('Cookie parcel')
        a.box(bag, (0, 0, 0), (.418, .145, .328), a.paper, .066, .018)
        for x, z in [(-.068, .041), (.067, -.035)]:
            a.oval(bag, (x, -.098+x*.4, z), (.114, .031, .115), a.gold, edge=.013)
            for k in range(4):
                a.oval(bag, (x+.062*cos(k*pi/2+.49), -.128+x*.4, z+.062*sin(k*pi/2+.49)),
                       (.015, .009, .015), a.mocha)
        for s in (-1, 1):
            a.oval(bag, (s*.063, .008, .195), (.062, .062, .109), a.paper, s*32, .014)
            tie = a.group('Tie ' + str(s))
            a.box(tie, (s*.152, 0, 0), (.32,.029,.052), a.blue, .013, .011)
            loop = a.group('Bow ' + str(s))
            a.oval(loop, (.087*s, 0, .027), (.104, .024, .064), a.blue, -s*23, .015)
            a.oval(loop, (.102*s, -.022, .038), (.045, .01, .023), a.cloud, -s*23)
            for depth, radius, c in ((.006,.039,a.ink),(-.017,.025,a.blue)):
                a.line(loop, [(0,depth,0), (.075*s,depth,-.081), (.138*s,depth,-.101)], radius, c, True)
        clasp = a.group('Knot')
        a.oval(clasp, (0, 0, 0), (.044, .028, .048), a.blue, edge=.011)
    lean = (0,-2,-3,-2,1,2,0,-2,-3,-5,-2,0)[i]
    a.stand(lean, (3,4,4,2,0,1,2,3,1,0,1,2)[i], blink=i in (8,9))
    z = (.483,.512,.528,.587,.622,.63,.613,.652,.693,.71,.689,.662)[i]
    parcel = at(0, -1.007, z) @ turn(lean*.64)
    a.pose('Cookie parcel', parcel)
    stretch = (.19,.283,.30,.19,.078,.012,0,0,0,0,0,0)[i]
    across = (0,16,24,0,-18,-5,5,0,0,0,0,0)[i]
    grips = []
    for s in (-1, 1):
        ribbon = parcel @ at(s*stretch, -.174, .166) @ turn(across*s)
        a.pose('Tie ' + str(s), parcel @ at(0,-.149,.166) @ Matrix.Diagonal((max(stretch,.03)/.30,1,1,1)), i < 5)
        a.pose('Bow ' + str(s), ribbon)
        if i <= 4:
            grip = ribbon @ Vector((s*.137, -.047, .019))
        else:
            grip = parcel @ Vector((s*(.241 if i < 8 else .163), -.186, (.068 if i == 5 else -.033)))
        grips.append(grip)
    a.pose('Knot', parcel @ at(0, -.209, .17), i >= 5)
    a.hands(*grips)


def photo(a, i):
    if i == 0:
        body = a.group('Pocket camera')
        a.box(body, (0,0,0), (.602,.215,.34), a.paper, .044, .021)
        a.box(body, (0,-.024,-.038), (.607,.187,.219), a.ink)
        a.box(body, (-.2,-.02,.179), (.104,.083,.048), a.ink)
        a.box(body, (.167,-.116,.11), (.119,.031,.059), a.cloud, .012, .013)
        glass = color('Lens', (.082,.16,.216))
        for j, (r, mat) in enumerate([(.167,a.ink),(.139,a.cloud),(.117,a.ink),(.084,glass)]):
            a.oval(body, (.009,-.135-j*.041,-.034), (r,.052,r), mat)
        a.oval(body, (-.019,-.31,-.005), (.026,.013,.026), a.paper)
        # The slack loop hangs from the body. It tilts with the housing.
        for y, width, mat in [(.022,.038,a.ink),(0,.025,a.blue)]:
            a.line(body, [(-.292,y,.072),(-.389,y,-.091),(-.255,y,-.254),(0,y,-.325),
                          (.238,y,-.281),(.384,y,-.096),(.285,y,.073)], width, mat, True)
        a.shine()
    a.stand((0,1,1,0,-1,-1,0,1,3,4,2,0)[i], (2,1,0,0,0,-1,0,2,4,6,3,1)[i],
            blink=i in (5, 6))
    camera = at((0,.031,.048,.079,.101,.095,.08,.03,0,-.016,-.01,0)[i], -1.14,
                (.601,.698,.844,1.005,1.147,1.154,1.097,.811,.661,.646,.615,.601)[i])
    camera = camera @ turn((0,0,-1,0,0,-1,0,6,14,17,9,0)[i], 'X')
    a.pose('Pocket camera', camera)
    a.pose('Reflection', camera @ at(.219, -.266, .209), i == 5)
    a.hands(camera @ Vector((-.27,-.18,.015 if i != 5 else .049)),
            camera @ Vector((.262,-.189,-.044)))


def bookmark(a, i):
    if i == 0:
        book = a.group('Clothbound book')
        a.box(book, (0,0,0), (.414,.155,.399), a.mint, .043, .019)
        a.box(book, (.017,.001,.18), (.371,.116,.05), a.paper, .013, .012)
        a.box(book, (-.168,-.069,0), (.042,.062,.384), a.cloud, .013)
        a.box(book, (.012,-.09,.049), (.229,.026,.117), a.paper, .017, .011)
        a.line(book, [(-.066,-.116,.05),(.078,-.116,.05)], .011, a.mocha)
        tag = a.group('Red bookmark')
        a.box(tag, (0,0,-.025), (.078,.035,.204), a.red, .012, .011)
        a.oval(tag, (0,0,.071), (.063,.036,.054), a.gold, edge=.012)
    a.stand((-2,-3,-3,-1,1,2,2,1,-2,-5,-3,-1)[i], (1,2,3,3,2,1,2,1,2,0,0,1)[i],
            blink=i in (8, 9))
    book = at((-.137,-.128,-.12,-.113,-.094,-.071,-.033,0,0,0,0,0)[i], -.972,
              (.526,.519,.511,.52,.533,.557,.575,.598,.62,.632,.622,.606)[i])
    book = book @ turn((9,9,9,9,8,6,4,0,-2,-5,-3,-1)[i]) @ turn(13 if i < 6 else 3, 'X')
    a.pose('Clothbound book', book)
    tag = book @ at((.546,.476,.34,.178,.087,.087,.087,.087,.087,.087,.087,.087)[i],
                    .005, (.212,.279,.337,.353,.306,.26,.196,.196,.196,.196,.196,.196)[i])
    tag = tag @ turn((36,30,19,9,1,0,0,0,0,0,0,0)[i])
    a.pose('Red bookmark', tag)
    right = tag @ Vector((.084,-.126,.019)) if i <= 5 else book @ Vector((.163,-.172,-.032))
    a.hands(book @ Vector((-.174,-.175,-.051)), right)


def polish(a, i):
    a.show(('Head cloth', 'Band'), True)
    if i == 0:
        bowl = a.group('Ramen bowl')
        a.spin(bowl, 'Porcelain', [(-.166,.001),(-.166,.146),(-.113,.149),(-.089,.19),
                  (-.041,.244),(.017,.296),(.099,.336),(.135,.349),(.151,.335),(.142,.316),
                  (.067,.281),(-.033,.205),(-.095,.122),(-.095,.001)],
               [a.ink, a.cloud, a.ink, a.paper, a.cloud, a.paper, a.red, a.ink, a.paper,
                a.paper, a.cloud, a.cloud, a.cloud])
        for s in (-1, 1):
            a.line(bowl, [(s*.145,-.199,-.033), (s*.208,-.202,.03), (s*.272,-.191,.117)], .015, a.ink, True)
        wipe = a.group('Folded tea towel')
        a.box(wipe, (0,0,0), (.206,.081,.19), a.cream, .034, .017)
        for x in (-.064,-.027):
            a.line(wipe, [(x,-.045,-.08), (x,-.045,.08)], .012, a.mint)
        a.shine()
    a.stand((0,1,-2,2,-2,2,-1,1,1,-1,-1,0)[i], (2,3,5,4,5,4,3,1,0,-2,1,2)[i], blink=i in (3, 4))
    lift = (0,0,.018,0,.015,.028,.034,.118,.209,.245,.108,0)[i]
    bowl = at(-.076, -1.058, .66+lift) @ turn((0,-2,-4,3,-5,6,-2,1,5,8,4,0)[i]) @ turn(13, 'X')
    a.pose('Ramen bowl', bowl)
    dx = (.426,.236,.012,.246,.004,.251,.08,.314,.493,.511,.44,.426)[i]
    dy = (.036,.015,.075,.013,.069,-.012,.093,.037,-.108,-.126,-.044,.036)[i]
    wipe = bowl @ at(dx,-.356,dy) @ turn(-13, 'X') @ turn((17,10,-14,12,-16,17,-10,11,25,23,20,17)[i])
    a.pose('Folded tea towel', wipe)
    a.pose('Reflection', bowl @ at(.244, -.289, .16), i in (8, 9))
    a.hands(bowl @ Vector((-.244, -.24, .049)), wipe @ Vector((.063,-.093,-.02)))


def expectant(a, i):
    a.stand((-2,-3,-2,0,3,5,4,3,1,-3,-4,-2)[i], (1,3,5,10,14,17,15,12,8,14,5,1)[i],
            (0,.023,.042,.053,.078,.104,.101,.087,.071,.045,.022,0)[i],
            yaw=(0,2,2,1,0,-1,-2,0,0,1,2,0)[i], blink=i in (5, 6, 9))
    angle = (0,-4,-8,-1,6,9,5,-5,-9,0,6,0)[i]
    tail = pivot((.28,.59,.46), turn(angle))
    for name in ('Bushy raised tail', 'Tail hatch', 'Tail curl'):
        for obj, rest in a.parts[name]:
            key(obj, tail @ rest, a.frame)
    clasp = (.257,.205,.135,.103,.081,.067,.063,.083,.069,.064,.137,.254)[i]
    z = (.571,.611,.655,.702,.741,.764,.76,.717,.693,.726,.617,.568)[i]
    a.hands((-clasp,-.961,z), (clasp,-.983,z-.016), ((.9,0,.4),(-.9,0,.352)))


def sip(a, i):
    if not i:
        can_model(a.group('Tangerine can'), {}, a.ink, a.paper, color)
        sausage = a.group('Grilled sausage')
        a.oval(sausage, (0,0,0), (.085,.088,.196), a.mocha, edge=.016)
        a.oval(sausage, (-.025,-.061,.015), (.048,.033,.151), a.red)
        for z in (-.047,.028,.104):
            a.line(sausage, [(-.055,-.077,z-.024), (.05,-.089,z+.025)], .014, a.cream)
        top = a.group('First bite')
        a.oval(top, (0,0,.154), (.086,.083,.092), a.mocha, edge=.014)
        bite = a.group('Bite mark')
        for s in (-1, 0, 1):
            a.oval(bite, (.039*s,-.051,.154+.01*abs(s)), (.031,.035,.022), a.cream)
    a.stand((0,1,2,1,0,-2,-4,-2,0,2,1,0)[i], (0,1,0,1,0,-4,-6,-2,0,3,1,0)[i])
    bite = (0,.49,1,.847,.19,.03,0,0,0,0,0,0)[i]
    lift = (0,0,0,.04,.324,.902,1,.589,.046,0,0,0)[i]
    glass = can_transform(lift)
    snack = at(.448-.279*bite, -1.112, .604+.201*bite) @ turn(-18-28*bite)
    a.pose('Tangerine can', glass)
    a.pose('Grilled sausage', snack)
    a.pose('First bite', snack, i <= 2)
    a.pose('Bite mark', snack, i > 2)
    a.hands(glass @ Vector((-.129,-1.145,.592)), snack @ Vector((.026,-.116,-.087)),
            ((1,0,.19+.43*lift), (-.839,0,.43)))
    a.show(('Smile','Lip'), i not in (8,9))
    a.show(('Exhale',), i in (8,9))



PROGRAMS = {'chiikawa': gift, 'hachiware': photo, 'usagi': dessert, 'rakko': dessert, 'kani': bookmark, 'shisa': polish, 'momonga': expectant, 'kurimanju': sip}

def render(resident, output):
    a = Actor(resident)
    clips = [('personal_S', PROGRAMS[resident])]
    if resident == 'usagi':
        clips.append(('dance_S', dance))
    folder = output / resident
    folder.mkdir(parents=True, exist_ok=True)
    for track, (name, perform) in enumerate(clips):
        a.scene.timeline_markers.new(name, frame=1 + 12*track)
        for i in range(12):
            a.frame = 1 + 12*track + i
            a.scene.frame_set(a.frame)
            if track:
                for obj in a.props.values():
                    for child in obj.children:
                        display(child, False, a.frame)
            perform(a, i)
    a.scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / 'personal.blend'), compress=True)
    for track, (name, _) in enumerate(clips):
        for i in range(12):
            a.scene.frame_set(1 + 12*track + i)
            a.scene.render.filepath = str(folder / f'{name}_{i}.png')
            bpy.ops.render.render(write_still=True)
    print('Rendered', resident, 12*len(clips), 'frames')


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--')+1:]
    for resident in args[1:] or PROGRAMS:
        render(resident, Path(args[0]).resolve())
