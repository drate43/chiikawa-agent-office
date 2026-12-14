"""V2. Run Blender from project root with -P art/characters/turns/render_stump.py -- <output>."""
from math import cos, sin, pi
from pathlib import Path
import sys
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render_personal import Actor, at, color, turn, pivot, can_transform, can_model


def cutout(parent, name, path, y, fill, a, edge=.012):
    mesh = bpy.data.meshes.new(name)
    points = [(x, y, z) for x, z in path]
    mesh.from_pydata(points, [], [list(range(len(path)))])
    mesh.materials.append(fill)
    obj = bpy.data.objects.new(name, mesh)
    a.scene.collection.objects.link(obj)
    obj.parent = parent
    if edge:
        a.line(parent, [(x, y-.011, z) for x, z in path+[path[0]]], edge, a.ink)


def stump(a):
    bark = color('Walnut bark', (.41, .222, .135))
    edge = color('Cut rings', (.58, .323, .19))
    wood = color('Cut wood', (.88, .583, .329))
    root = a.group('Seat')
    root.parent = None
    cutout(root, 'Roots', [(-.78,.31),(-.87,-.038),(-.968,-.146),(-.859,-.19),
        (-.682,-.15),(-.455,-.218),(-.213,-.189),(.023,-.243),(.182,-.175),
        (.46,-.208),(.628,-.153),(.823,-.193),(.979,-.106),(.879,-.022),(.78,.31)],
        .66, bark, a, .016)
    for i in range(-7, 8):
        x = .102*i
        z = .22 - .024*(i%4)
        a.line(root, [(x,.59,z), (x*1.025+.014,.59,z-.081), (x*1.09,.59,z-.184)], .007, a.ink, True)
    for i in [-6,-3,-1,3,5,7]:
        x = .105*i
        a.line(root, [(x,.59,-.04), (x*1.08,.59,-.143)], .008, edge)
    a.oval(root, (0,.54,.31), (.78,.043,.159), wood, edge=.016)
    for r in [.32, .57, .7]:
        a.line(root, [(cos(i*pi/36)*r,.47,.31+sin(i*pi/36)*r*.18) for i in range(73)],.006,edge,True)


def supper(a):
    stump(a)
    can = a.group('Silver can')
    can_model(can, {}, a.ink, a.paper, color)
    silver = color('Silver', (.699,.724,.756))
    shadow = color('Silver shadow', (.488,.509,.573))
    shell = next(x for x in can.children if x.name.startswith('Orange can'))
    shell.data.materials[2] = silver
    shell.data.materials[3] = shadow
    shell.data.materials[4] = silver
    border = shell.copy()
    border.data = shell.data.copy()
    a.scene.collection.objects.link(border)
    border.name = 'Can outline'
    border.data.materials.clear()
    border.data.materials.append(a.ink)
    border.matrix_basis = at(0,.026,0) @ pivot((0,-.99,.621), Matrix.Diagonal((1.108,1.,1.082,1.)))
    a.line(can, [(-.09,-1.075,.807),(-.122,-1.075,.884),(-.05,-1.075,.86),(-.024,-1.075,.811)],.013,a.ink,True)
    a.line(can, [(-.133,-1.1,.762), (0,-1.158,.751), (.133,-1.1,.762)],.008,a.ink,True)
    biscuit = a.group('Rice cracker')
    glaze = color('Toasted glaze', (.779,.329,.103))
    cutout(biscuit, 'Bite', [(-.136,-.13),(-.146,.173),(-.096,.209),(-.066,.181),(-.02,.174),
        (.018,.213),(.069,.189),(.111,.204),(.146,.171),(.135,-.13)], 0, glaze, a)
    a.line(biscuit, [(-.106,-.012,.072),(-.102,-.012,.127)], .012,a.cream)
    tip = a.group('Whole end')
    cutout(tip, 'First bite', [(-.146,.144),(-.13,.235),(.008,.247),(.126,.235),
        (.145,.146),(.076,.148),(-.01,.148)], -.015, glaze, a, 0)
    a.line(tip,[(-.146,-.027,.17),(-.13,-.027,.235),(.008,-.027,.247),(.126,-.027,.235),
        (.145,-.027,.17)],.012,a.ink,True)
    cutout(biscuit,'Paper',[(-.157,.005),(-.038,.023),(.107,.001),(.153,-.016),(.166,-.23),
        (.074,-.212),(-.041,-.25),(-.162,-.217)],-.036,a.paper,a)
    cutout(biscuit,'Fold',[(-.137,-.007),(-.046,.023),(.122,.003),(.155,-.015),(.148,-.174),
        (.042,-.124),(-.094,-.081)],-.054,a.red,a,.009)
    a.line(biscuit, [(-.017,-.071,-.044),(.066,-.071,-.201)],.009,a.ink)
    crumb = a.group('Crumbs')
    for x, z in ((-.161,.969), (.175,.988)):
        a.oval(crumb,(x,-1.26,z),(.02,.016,.018),glaze,edge=.008)


def seated_pose(a):
    # Bind the seated feet to the seat, not to the leaning upper body. The
    # open upper rim joins the belly and the outside rim clears the bark.
    body = a.parts['Head, cheek and flank'][0][0].data.materials[0]
    seam = a.group('Hip contact')
    a.line(seam, [(x, -.365, z) for x,z in (
        (-.555,.33),(-.475,.222),(-.34,.168),(-.198,.129),(0,.104),
        (.194,.128),(.333,.167),(.464,.221),(.551,.319))],.015,a.ink,True)
    legs = a.group('Seated feet')
    legs.parent = None
    for side in (-1, 1):
        x = .068 + side*.231
        z = .318 + side*.014
        tilt = side*28 + 7
        a.oval(legs, (x, -.638, z), (.111,.129,.148), body, rotation=tilt)
        outline = at(x,-.727,z) @ turn(tilt)
        arc = [outline @ Vector((.114*cos(t),0,.149*sin(t)))
               for t in (2.65, 3.18, 3.72, 4.23, 4.72, 5.17, 5.72, 6.28, 6.68)]
        a.line(legs, arc, .015, a.ink, True)
    # Keep the glints inside the irises even when viewed at village scale.
    eyes = a.group('Open eyes')
    for side in (-1, 1):
        x = side*.244
        a.oval(eyes, (x,-.796,1.122), (.070,.025,.078), a.ink)
        a.oval(eyes, (x-.009,-.824,1.145), (.024,.009,.020), a.paper)
        a.line(eyes, [(x-.033,-.825,1.102),(x,-.827,1.093),(x+.033,-.825,1.103)],.009,a.paper,True)
    chew = a.group('Chew')
    for side in (-1, 1):
        a.line(chew, [(0,-.849,1.0),(.019*side,-.848,.951),
                      (.071*side,-.843,.943),(.100*side,-.838,.978)],.015,a.ink,True)
    a.oval(chew,(0,-.85,.905),(.031,.014,.017),a.ink)
    breath = a.group('Breath')
    for side in (-1, 1):
        for j in range(2):
            x = (.028+.055*j)*side
            z = 1.198-.020*j
            a.line(breath,[(x,-.845,z),(x-side*(.004+.014*j),-.847,z-.041)],.012,a.ink)
        a.line(breath,[(.024*side,-.85,1.092),(.023*side,-.85,1.065)],.011,a.ink)
        a.line(breath,[(.062*side,-.85,1.064),(.092*side,-.85,1.079)],.011,a.ink)
        a.line(breath,[(.079*side,-.85,1.035),(.116*side,-.85,1.04)],.011,a.ink)
    a.oval(breath,(0,-.854,.878),(.089,.018,.119),a.ink)
    for side in (-1, 1):
        a.line(breath,[(0,-.88,.987),(.041*side,-.88,.954),
                       (.079*side,-.88,.974),(.096*side,-.88,1.002)],.018,a.ink,True)
    a.line(breath,[(-.05,-.883,.928),(0,-.883,.941),(.05,-.883,.928)],.012,a.paper,True)
    tongue = color('Warm pink', (1,.32,.41))
    for side in (-1, 1):
        a.oval(breath,(side*.028,-.886,.867),(.028,.009,.033),tongue)
    a.line(breath,[(-.034,-.883,.814),(0,-.883,.806),(.034,-.883,.814)],.011,a.paper,True)
    a.line(breath,[(-.032,-.76,.727),(0,-.76,.717),(.032,-.76,.727)],.012,a.ink,True)


def pose(a, i):
    a.stand(lean=(-2,-2,-1,-2,-3,-3,-4,-4,-2,-2,-2,-2)[i], hop=.184)
    a.show(('Foot','Eye','Lid','Exhale'), False)
    bite = (0,.49,1,.84,.135,0,0,0,0,0,0,0)[i]
    lift = (0,0,0,0,.1,.77,1,.44,0,0,0,0)[i]
    glass = at(-.067*(1-lift),0,-.027*(1-lift)) @ can_transform(lift)
    food = at(.343-.241*bite, -1.185, .667+.150*bite) @ turn(-21-16*bite)
    a.pose('Silver can',glass)
    a.pose('Rice cracker',food)
    a.pose('Whole end',food,i<3)
    a.pose('Crumbs',at(),i in (3,4))
    a.hands(glass @ Vector((-.116,-1.164,.592)),food @ Vector((.128,-.143,-.067)),
        ((1,0,.19+.43*lift),(-.839,0,.23)))
    a.show(('Smile','Lip'),i in (0,1,10,11))
    a.pose('Chew', at(), 2 <= i <= 7)
    ease = pivot((0,-.85,.98), Matrix.Diagonal((1,1,.86,1))) if i == 9 else at()
    a.pose('Breath', ease, i in (8,9))


def render(output, preview):
    output = output / "kurimanju_stump"
    output.mkdir(exist_ok=True,parents=True)
    a = Actor('kurimanju')
    supper(a)
    seated_pose(a)
    a.scene.timeline_markers.new('kurimanju_stump_S',frame=1)
    for i in range(12):
        a.frame = i+1
        a.scene.frame_set(a.frame)
        pose(a,i)
    a.scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output/'stump.blend'),compress=True)
    for i in ([0,2,6,9] if preview else range(12)):
        a.scene.frame_set(i+1)
        a.scene.render.filepath = str(output / f'personal_S_{i}.png')
        bpy.ops.render.render(write_still=True)


if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:]
    render(Path(args[0]).resolve(), '--preview' in args)
