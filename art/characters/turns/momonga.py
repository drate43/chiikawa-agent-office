"""Momonga. Rebuild the supplied front silhouette as closed cross sections.
One local unit is 135 pixels in the supplied view; depth is a V2 reconstruction.
"""
import bpy
from math import cos, sin, exp, pi
from mathutils import Matrix, Vector


def _shell(name, parent, material, sections, turn=0.0, fur=False):
    # The outline, profile depth, spine and occasional tuft are independent.
    points, faces = [], []
    # Sample the cheek tips, outer ear and fan along both axes before inking.
    count, rings = 160, 8
    intervals = rings * (len(sections) - 1)
    for k in range(intervals + 1):
        i = min(k // rings, len(sections) - 2)
        t = k / rings - i
        a,b,c,d = [Vector(sections[max(0, min(j,len(sections)-1))]) for j in (i-1,i,i+1,i+2)]
        z,rx,ry,x,y = b + .5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*(b-c)+d-a)))
        if k in (0, intervals):
            points.append((x,y,z))
            continue
        for j in range(count):
            u = 2*pi*j/count
            around = cos(u)
            width = rx*around
            depth = ry*sin(u)
            if fur:
                # Four distinct little cheek lobes soften toward the nape.
                cheek = sum(strength*exp(-((z-h)/span)**2) for h,span,strength in
                            ((1.214,.064,.065),(1.092,.063,.077),(.949,.082,.079),(.794,.089,.059)))
                width += cheek*around**7
                if depth > 0:
                    depth *= .945 + .069*exp(-((z-1.26)/.34)**2)
            points.append((x+width*cos(turn)-depth*sin(turn), y+width*sin(turn)+depth*cos(turn),z))
    top = len(points)-1
    for j in range(count):
        following = (j+1)%count
        faces.append((0,1+following,1+j))
        for k in range(intervals-2):
            a = 1 + k*count + j
            b = 1 + k*count + following
            faces.append((a,b,b+count,a+count))
        faces.append((top-count+j,top-count+following,top))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    return obj


def build(body, snow, sky, ear_wash, ball, crease, legs, tail, groups, details):
    # The cheek is part of the main surface. There is no neck seam or separate jaw.
    head=_shell("Head, cheeks and belly", body, snow, [
        (.123,0,0,0,0),(.131,.182,.194,0,0),(.163,.321,.317,0,0),
        (.229,.453,.411,0,-.015),(.348,.565,.502,0,-.02),(.498,.628,.568,0,-.016),
        (.603,.65,.563,0,-.018),(.688,.744,.581,0,-.026),(.84,.816,.713,0,-.02),
        (1.037,.856,.772,0,-.014),(1.19,.862,.764,0,0),(1.265,.819,.747,0,0),
        (1.302,.738,.726,0,0),(1.402,.696,.694,0,0),(1.538,.569,.576,0,0),
        (1.648,.418,.38,0,.005),(1.714,.233,.229,0,.005),(1.742,0,0,0,0)],fur=True)
    for s in (-1,1):
        # The low inner rim joins the crown, while the round cap leans outward.
        _shell("Ear rim", body, snow, [
            (1.49,0,0,s*.483,.01),(1.529,.174,.128,s*.502,.01),
            (1.64,.248,.178,s*.542,.014),(1.763,.275,.201,s*.55,.014),
            (1.915,.259,.199,s*.564,.012),(2.019,.202,.155,s*.546,.012),
            (2.072,.104,.084,s*.535,.012),(2.087,0,0,s*.524,.012)])
        _shell("Ear lining", body, ear_wash, [
            (1.595,0,0,s*.504,-.164),(1.62,.084,.038,s*.503,-.164),
            (1.714,.126,.074,s*.531,-.157),(1.816,.119,.075,s*.544,-.158),
            (1.902,.076,.049,s*.526,-.157),(1.934,0,0,s*.507,-.155)])
        for n,path in [
            ("Ear fold",[(.504,1.918),(.522,1.827),(.499,1.745),(.433,1.684)]),
            ("Ear notch",[(.433,1.684),(.495,1.711),(.583,1.69)]),
            ("Ear crease",[(.433,1.684),(.492,1.665),(.523,1.639)])]:
            crease(n,[(s*x,-.245,z) for x,z in path],.014)
        rim=crease("Ear overlap", [
            (s*x,-.217,z) for x,z in ((.391,1.605),(.344,1.722),(.336,1.859),
                                       (.375,1.975),(.45,2.05),(.517,2.064))],.016)
        groups[rim]="ear_overlap"
        foot=ball("Foot",(s*.268,-.041,.102),(.10,.112,.107),snow)
        details.toe_pad(foot)
        legs[s]=foot
    # The tip arches in above the right ear. The foot of the fan starts on the
    # back and tucks under the belly rather than projecting past the heels.
    fan=_shell("Bushy raised tail",body,sky,[
        (.164,0,0,.433,.6),(.192,.244,.177,.499,.624),(.285,.441,.316,.577,.67),
        (.497,.676,.432,.645,.733),(.823,.819,.509,.717,.803),
        (1.178,.881,.562,.774,.835),(1.54,.862,.573,.768,.853),
        (1.838,.762,.518,.745,.869),(2.1,.584,.443,.726,.876),
        (2.244,.371,.299,.705,.878),(2.316,.17,.133,.697,.881),
        (2.332,0,0,.695,.88)],turn=.83)
    groups[fan]="raised_fan"
    tail.append(fan)
    bpy.context.view_layer.update()
    for angle in (0,45,90,135):
        for line in details.plume_marks(fan, angle):
            item=crease("Tail hatch",line,.0135)
            groups[item]="rim_"+str(angle)
            tail.append(item)
    for line in details.inner_curl(fan):
        item=crease("Tail curl",line,.012)
        groups[item]="rim_0"
        tail.append(item)


    # The profile tucks the plume behind the spine. A narrow root curves up to
    # forehead height instead of using the off-axis front fan over the near arm.
    profile=_shell("Side plume", body, sky, [
        (.196,0,0,0,.497),(.225,.171,.196,0,.584),(.304,.326,.366,0,.678),
        (.513,.435,.485,0,.797),(.825,.491,.526,0,.886),
        (1.167,.442,.454,0,.947),(1.424,.367,.377,0,.982),
        (1.535,.293,.301,0,1.001),(1.614,.167,.175,0,1.015),
        (1.648,0,0,0,1.017)])
    groups[profile]="side_fan"
    tail.append(profile)
    bpy.context.view_layer.update()
    for line in details.plume_marks(profile, 90):
        item=crease("Side plume hatch",line,.015)
        groups[item]="side_fan"
        tail.append(item)

    # Looking away, the tail stands up between the shoulders. Keep the narrow
    # root on the body's centre line for all three views, including turns.
    rear=_shell("Upright tail",body,sky,[
        (.19,0,0,0,.352),(.218,.121,.102,0,.445),(.266,.218,.21,0,.527),
        (.375,.307,.247,0,.655),(.6,.397,.323,0,.779),
        (.914,.455,.396,0,.86),(1.194,.47,.411,0,.891),
        (1.436,.43,.396,0,.883),(1.607,.336,.334,0,.86),
        (1.715,.208,.222,0,.835),(1.763,.098,.113,0,.816),
        (1.777,0,0,0,.807)])
    groups[rear]="upright_fan"
    tail.append(rear)
    bpy.context.view_layer.update()
    for direction,angle in (("N",0),("NE",-45),("NW",45)):
        for line in details.plume_marks(rear,angle,full_rim=True):
            item=crease("Upright tail hatch",line,.0175)
            groups[item]="back_"+direction
            tail.append(item)
        for line in _back_cheeks(head,angle):
            groups[crease("Nape tufts",line,.015)]="back_"+direction


def _back_cheeks(head,angle):
    # Place short cheek strokes on the visible body surface beside the fan.
    a=angle*pi/180
    across=Vector((cos(a),-sin(a),0))
    eye=Vector((sin(a),cos(a),0))
    for side in (-1,1):
        if side*angle<0:
            continue
        for j,height in enumerate((1.20,1.075,.943,.803)):
            width=(.20 if angle else .144) + .007*j
            line=[]
            for k in range(22):
                t=k/21
                z=height+.035*sin(1.6*t)-.013*j*t
                origin=side*(.946-width*t)*across + Vector((0,0,z)) + 3*eye
                hit,p,n,_=head.ray_cast(origin,-eye)
                if hit:
                    line.append(p+.005*n)
            if len(line)>2:
                yield line


def upright_motion(w,walking):
    anchor=Vector((0,.43,.162))
    # The base stays planted. Allow just the tip to answer each step.
    angle=-.048*w if walking else 0
    return Matrix.Translation(anchor) @ Matrix.Rotation(angle,4,'Y') @ Matrix.Translation(-anchor)


def profile_ear(part, direction):
    # Both ears line up in the supplied profile. Rotate the near rim and
    # lining together so the inner fold follows the backward tilt.
    first = part.data.vertices[0] if part.type == 'MESH' else part.data.splines[0].bezier_points[0]
    side = 1 if first.co.x < 0 else -1
    if (side == 1) != (direction == 'E') or part.name.startswith(('Ear overlap', 'Ear crease')):
        return None
    anchor = Vector((-.55*side, .01, 1.77))
    center = Vector((-.53*side, .319, 1.838))
    return (Matrix.Translation(center) @ Matrix.Rotation(-.736, 4, 'X')
            @ Matrix.Rotation(-side*1.48, 4, 'Z')
            @ Matrix.Diagonal((.792,.79,1.065,1)) @ Matrix.Translation(-anchor))


def side_motion(w, walking):
    anchor = Vector((0, .45, .24))
    angle = -.051*w if walking else 0
    return Matrix.Translation(anchor) @ Matrix.Rotation(angle, 4, 'X') @ Matrix.Translation(-anchor)


def side_paw(side, hands):
    shoulder = Vector((side*.585, -.041, .742))
    grip = Vector((side*.697, -.038, .497))
    if hands:
        reach = hands[side]
        grip.y += .57*(reach.y+.296)
        grip.z += .49*(reach.z-.501)
    return shoulder, grip
