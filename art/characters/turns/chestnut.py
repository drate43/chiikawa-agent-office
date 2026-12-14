"""V2 sculpt adjustments on the supplied chestnut mesh. Coordinates are in body space."""
from math import cos, sin, pi, tau, radians, exp, sqrt, hypot
import bpy
from mathutils import Vector, Matrix


def sculpt(head):
    # Preserve the original rings and seams. Make the dome tangent through the temples;
    # leave a soft inward turn where the lower cheek flows into the flanks.
    source=head.data
    bottom=min(v.co.z for v in source.vertices)
    crown=max(v.co.z for v in source.vertices)
    control=[
        (0,.0,.0),(.028,.294,.294),(.075,.456,.451),(.143,.567,.56),
        (.207,.621,.607),(.263,.639,.621),(.302,.64,.619),(.327,.633,.616),
        (.371,.712,.672),(.431,.798,.752),(.508,.852,.797),
        (.573,.854,.797),(.637,.849,.791),(.705,.809,.768),(.775,.735,.714),
        (.838,.633,.634),(.902,.509,.510),(.95,.387,.381),(.985,.211,.198),(1,.0,.0)]
    def size(t,j):
        for k in range(1,len(control)):
            if t<=control[k][0]+.000001:
                a,b=control[k-1],control[k]
                dt=b[0]-a[0]
                r=(t-a[0])/dt
                if k==1:
                    return b[j]*sqrt(max(0,r))
                if k==len(control)-1:
                    return a[j]*sqrt(max(0,1-r))
                p,q=control[k-2],control[k+1]
                m0=(b[j]-p[j])*dt/(b[0]-p[0])
                m1=(q[j]-a[j])*dt/(q[0]-a[0])
                return (1-r)**2*((1+2*r)*a[j]+r*m0)+r*r*((3-2*r)*b[j]+(r-1)*m1)
        return 0
    for v in source.vertices:
        x,y,z=v.co
        t=(z-bottom)/(crown-bottom)
        # Use the supplied polar angle around the effective center of each ring.
        a=Vector((x,y-.034*(1-t)))
        if a.length>1.e-5:
            a.normalize()
        # The rear arc belongs to the torso, so the rump keeps its volume
        # when the camera passes through the diagonal views.
        rear=.019*max(0,a.y)**2*exp(-((t-.173)/.109)**2)
        v.co=(a.x*size(t,1),a.y*size(t,2)+.038*(1-t)+rear,.089+1.868*t)
    source.update()


def cap_height(x,y):
    # A softly curved chestnut crown. The side returns over the little ears.
    return 1.445+.44*x*x-.084*y


def can_model(parent,groups,ink,cream,material):
    # A rolled silver lid, recessed pull tab and warm orange enamel around the barrel.
    barrel=material('Tangerine glaze',(1,.295,.128))
    metal=material('Can aluminium',(.869,.86,.816))
    gold=material('Citrus line',(1,.59,.179))
    cx,cy,cz=0,-.99,.621
    def surface(name,rings,colors):
        points=[]
        faces=[]
        sides=48
        for i,(z,r) in enumerate(rings):
            for j in range(sides):
                a=j*tau/sides
                points.append((cx+cos(a)*r,cy+sin(a)*r,cz+z))
                if i:
                    ia=(i-1)*sides+j
                    ib=(i-1)*sides+(j+1)%sides
                    faces.append((ia,ib,ib+sides,ia+sides))
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(points,[],faces)
        for m in (ink,metal,barrel,cream,gold):
            mesh.materials.append(m)
        for f in mesh.polygons:
            f.material_index=colors[f.index//sides]
        o=bpy.data.objects.new(name,mesh)
        parent.users_collection[0].objects.link(o)
        o.parent=parent
        groups[o]='cup'
        return o
    surface('Orange can',[(-.185,.002),(-.185,.127),(-.167,.144),(-.144,.152),
        (-.105,.153),(-.083,.153),(-.061,.153),(.122,.153),(.153,.131),(.165,.131),
        (.166,.147),(.181,.147),(.185,.13),(.185,.119),(.175,.113),(.169,.001)],
        [0,1,2,2,4,3,2,2,1,0,0,1,1,0,1])
    def oval(name,x,y,z,radius,col):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=12,location=(x,y,z))
        o=bpy.context.object
        o.name=name
        o.scale=radius
        o.data.materials.append(col)
        o.parent=parent
        groups[o]='cup'
    oval('Opening',0,cy+.064,cz+.179,(.05,.039,.009),ink)
    oval('Pull ring',0,cy-.021,cz+.186,(.03,.045,.006),ink)
    oval('Pull ring light',0,cy-.021,cz+.194,(.016,.03,.005),metal)
    oval('Glaze glint',-.084,cy-.126,cz+.034,(.011,.012,.062),cream)


def skewer(ball, ink, glaze, white):
    """The bare bamboo crosses the palm at local z=0, below the lowest piece."""
    shaft = ball('Skewer', (0, 0, .15), (.024, .021, .30), ink, 'bite')
    # Flatten the tapers of the ellipsoid into a rounded, constant-width stem.
    for v in shaft.data.vertices:
        v.co.z = .06*v.co.z + .94*max(-1., min(1., 6.*v.co.z))
    for z in (.230, .375, .520):
        group = 'skewer_top' if z == .520 else 'bite'
        ball('Glaze edge', (0, 0, z), (.086, .084, .086), ink, group)
        ball('Glazed konnyaku', (0, -.024, z), (.069, .080, .069), glaze, group)
        ball('Glaze glint', (-.027, -.101, z+.023), (.024, .012, .014), white, group)


def snack_pose(frame):
    """Rotate the entire pick at the grip. Only the last piece reaches the lips."""
    lift = (0, .28, .84, 1., .73, .28, .055, 0)[frame]
    grip = Vector((.401-.055*lift, -1.06, .394+.091*lift))
    pick = Matrix.Translation(grip) @ Matrix.Rotation(-.237-.428*lift, 4, 'Y')
    # The front of the paw covers the shaft. Its centre stays on the same handle.
    palm = grip + Vector((0, -.042, 0))
    return pick, palm, (-1, 0, -.32-.15*lift)


def can_transform(lift):
    lip=Vector((0,-.90,.806))
    contact=Vector((-.331+.296*lift,-.926+.082*lift,.806+.145*lift))
    return Matrix.Translation(contact)@Matrix.Rotation(-.55*lift,4,'X')@Matrix.Rotation(.55*lift,4,'Y')@Matrix.Translation(-lip)


def breath(stroke,oval,material,ink,cream,pink,ez,mz):
    """Open smile, small teeth and nose creases visible only on the exhale."""
    lip=material('Exhale red',(.278,.052,.055))
    blush=material('Tongue rose',(1,.269,.368))
    for side in (-1,1):
        stroke('Exhale',ink,[(.025*side,ez+.022),(.042*side,ez+.001)],.010,.039)
        for n in range(3):
            x=(.028+.054*n)*side
            z=ez+.083-.013*n
            stroke('Exhale',ink,[(x,z),(x-side*.021,z-.026)],.010,.039)
        stroke('Exhale',ink,[(side*.075,ez-.097),(side*.086,ez-.077),(side*.108,ez-.072)],.008,.042)
    for i in range(2):
        z=ez-.041-i*.034
        stroke('Exhale',ink,[(-.033-i*.012,z),(.0,z+.016),(.033+i*.012,z)],.009,.04)
    oval('Exhale',ink,0,mz+.022,.026,.021,.049)
    oval('Exhale',ink,0,mz-.106,.096,.123,.030)
    oval('Exhale',lip,0,mz-.111,.075,.099,.046)
    oval('Exhale',blush,0,mz-.145,.053,.05,.053)
    for j in range(-2,3):
        x=.031*j
        oval('Exhale',ink,x,mz-.043,.019,.033,.056)
        oval('Exhale',cream,x,mz-.044,.012,.021,.060)
        oval('Exhale',cream,x*.78,mz-.192+.005*j*j,.010,.011,.061)
    for side in (-1,1):
        stroke('Exhale',ink,[(0,mz+.023),(side*.028,mz-.022),(side*.106,mz-.036),(side*.142,mz+.033)],.015,.076)
    stroke('Exhale',ink,[(-.039,mz-.265),(0,mz-.29),(.039,mz-.265)],.013,.049)


def create_ear(o,side,crease):
    o.location=(side*.667,.187,1.58)
    o.rotation_euler.y=.42*side
    o.scale=(.096,.098,.078)
    crease('Ear fold',[(side*.686,.100,1.61),(side*.72,.114,1.548),
                       (side*.764,.167,1.511),(side*.750,.222,1.515),
                       (side*.686,.254,1.544)],.013)


def paw(side,hold):
    shoulder = Vector((side*.553, .018, .673))
    grip = Vector((side*.731,-.033,.527))
    if side in hold:
        grip = Vector(hold[side])
        grip.x = side*.723
        grip.y += .194
    return shoulder, grip
