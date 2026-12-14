"""Project toon ink onto the supplied face mesh, in model coordinates."""
import bpy
from math import sin,cos,tau,pi,exp
from mathutils import Vector
import chestnut
import shisa_profile
from mathutils.bvhtree import BVHTree

def portrait(c,head,parent,material):
    bpy.context.view_layer.update()
    import bmesh
    mesh=head.data.copy()
    head.data=mesh
    bm=bmesh.new()
    bm.from_mesh(mesh)
    # Subdivide the chestnut before cutting its two cap boundaries. The
    # profile inherits the finer surface, including the cheek and forehead.
    cuts=3 if c=='kurimanju' else 1
    bmesh.ops.subdivide_edges(bm,edges=list(bm.edges),cuts=cuts,use_grid_fill=True,smooth=.45)
    if c in ('kurimanju','kani','hachiware'):
        # Cut the curved hairline through faces, instead of assigning whole rings to the band.
        def boundary(x,y):
            if c=='hachiware':
                # Rounded stripe over the nape; the white blaze only rises at the brow.
                front=max(0,min(1,(-.39-y)/.32))
                blaze=max(0,1-abs(x)/.595)
                return 1.676+.211*front*blaze**1.7+.51*max(abs(x)-.57,0)**2-.057*max(0,y)
            return chestnut.cap_height(x,y) if c=='kurimanju' else 1.644-.407*x*x+.034*y
        def height(v):
            return (boundary(v.co.x*head.scale.x,v.co.y*head.scale.y)-head.location.z)/head.scale.z
        for v in bm.verts:v.co.z-=height(v)
        bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                               plane_co=(0,0,0),plane_no=(0,0,1),dist=.00001)
        for v in bm.verts:v.co.z+=height(v)
    bm.to_mesh(mesh)
    bm.free()
    # Keep the forehead markings on the curved mesh, including in profile.
    if c in ('hachiware','kurimanju','kani'):
        for face in mesh.polygons:
            x,y,z=head.matrix_local @ face.center
            face.material_index=int(z>boundary(x,y))
    mesh.update()
    mesh.calc_loop_triangles()
    print("Surface",c,len(mesh.loop_triangles))
    bpy.context.view_layer.update()
    src=head.evaluated_get(bpy.context.evaluated_depsgraph_get())
    verts=[src.matrix_local @ v.co for v in src.data.vertices]
    tree=BVHTree.FromPolygons(verts,[p.vertices[:] for p in src.data.polygons])
    ink=material('Espresso',(.002,.001,.002) if c=='momonga' else (.054,.024,.024))
    pink=material('Rose tint',(1,.561,.618))
    glint=material('Pearl',(1,1,1))
    # The nose on the supplied pose has no outline. Keep it distinct from tail ink.
    blue=material('Cloud blue',(.535,.81,.969) if c=='momonga' else (.59,.82,.935))
    orange=material('Tangerine',(.99,.39,.15))
    cream=material('Vanilla',(1,.866,.65))
    batches={}
    profile=False
    def paint(group,col,pts,tri,depth):
        if profile:group+="Profile"
        vv,ff=batches.setdefault((group,col),([],[]))
        for indices in tri:ff.append(tuple(i+len(vv) for i in indices))
        for x,z in pts:
            if profile:
                hit=tree.ray_cast(Vector((-3,-x,z)),Vector((1,0,0)))[0]
            else:
                hit=tree.ray_cast(Vector((x,-3,z)),Vector((0,1,0)))[0]
            if hit is None:raise RuntimeError((c,group,x,z))
            vv.append((hit.x-depth,-x,z) if profile else (x,hit.y-depth,z))
    def oval(group,col,x,z,rx,rz,depth=.011,angle=0):
        p=[(x,z)]
        f=[]
        for j in range(1,6):
            for i in range(36):
                u=rx*j/5*cos(i*tau/36)
                v=rz*j/5*sin(i*tau/36)
                p.append((x+u*cos(angle)-v*sin(angle),z+u*sin(angle)+v*cos(angle)))
                a=(j-1)*36+i+1
                b=(j-1)*36+(i+1)%36+1
                if j==1:f.append((0,a,b))
                else:f.extend([(a-36,a,b),(a-36,b,b-36)])
        paint(group,col,p,f,depth)
    def stroke(group,col,pts,r=.017,depth=.023):
        path=[Vector(v) for v in pts]
        v=[]
        for i in range(17):
            q=path
            while len(q)>1:q=[a.lerp(b,i/16) for a,b in zip(q,q[1:])]
            v.append(q[0])
        p=[]
        f=[]
        for j,a in enumerate(v):
            dx,dz=(v[min(16,j+1)]-v[max(0,j-1)]).normalized()
            p.extend([(a.x+dz*r,a.y-dx*r),(a.x-dz*r,a.y+dx*r)])
            k=2*j
            if j:f.extend([(k-2,k,k+1),(k-2,k+1,k-1)])
        paint(group,col,p,f,depth)
        for x,z in [path[0],path[-1]]:oval(group,col,x,z,r,r,depth)
    # Eye separation, eye level, pupil radii and cheek offset vary by resident.
    ex,ez,rx,rz,cx,cz,mz={
      'shisa':(.287,1.222,.092,.095,.525,1.119,1.069),
      'chiikawa':(.293,1.345,.105,.109,.552,1.173,1.139),
      'hachiware':(.299,1.332,.108,.11,.551,1.168,1.13),
      'usagi':(.287,1.398,.095,.102,.524,1.242,1.197),
      'kani':(.247,1.189,.089,.094,.491,1.045,1.036),
      'kurimanju':(.244,1.123,.064,.069,.463,.991,.966),
      'momonga':(.296,1.246,.147,.099,.489,1.047,1.111),
      'rakko':(.269,1.211,.126,.083,.528,1.088,1.068)
    }[c]
    main=c in ('chiikawa','hachiware','usagi')
    wide=c in ('momonga','rakko')
    def eye(x,rx):
        if c=='momonga':
            # A shallow white oval and a tapered crescent share one flattened eye.
            slope=-.042 if x<0 else .019
            oval('Eye',ink,x,ez,rx,rz,.022,slope)
            oval('Eye',glint,x-.002,ez+.030,rx*.608,.034,.039,slope)
            stroke('Eye',glint,[(x-.49*rx,ez-.027),(x-.16*rx,ez-.056),
                                 (x+.22*rx,ez-.059),(x+.50*rx,ez-.029)],.009,.042)
            stroke('Lid',ink,[(x-rx*.79,ez-.015),(x,ez+.055),(x+rx*.79,ez-.011)],.016)
            return
        oval('Eye',ink,x,ez,rx,rz,.02)
        oval('Eye',glint,x-.005,ez+rz*.263,rx*(.647 if wide else .565 if main else .509),rz*(.333 if wide else .405 if main else .388),.036)
        stroke('Eye',glint,[(x-rx*.419,ez-rz*(.45 if main else .366)),(x,ez-rz*(.693 if main else .658)),(x+rx*.419,ez-rz*(.45 if main else .366))],.006 if main else .007,.04)
        stroke('Lid',ink,[(x-rx*.86,ez-.012),(x,ez+.049),(x+rx*.86,ez-.012)],.019)
    for s in (-1,1):
        x=s*ex
        eye(x,rx)
        if c=='momonga':
            # The two light reflections separate when the eyes open over a meal.
            oval('RoundEye',ink,x,ez,.139,.123,.023)
            oval('RoundEye',glint,x-.006,ez+.032,.091,.068,.039)
            stroke('RoundEye',glint,[(x-.075,ez-.053),(x,ez-.108),(x+.071,ez-.056)],.009,.042)
        oval('Blush',pink,cx*s,cz,.18 if main or c=='shisa' else .158,.131 if main else .106,.012,-s*.16)
        for j in ((-1.5,-.5,.5,1.5) if main or c in ('kurimanju','momonga') else (-1,0,1)):
            xx=cx*s+j*(.072 if main else .057)
            zz=cz-j*s*(.009 if main else .012)
            if main:stroke('Blush',ink,[(xx-.024,zz-.043),(xx+.023,zz+.039)],.013,.027)
            else:stroke('Blush',ink,[(xx-.021,zz-.043),(xx+.019,zz+.039)],.014,.027)
        if c=='chiikawa':
            # The outer tip is higher while working through a question (TV 349).
            stroke('FocusBrow',ink,[(x-.081*s,ez+.214),(x+.082*s,ez+.292)],.017)
        if c=='hachiware':
            # Two short waves above the open eyes (TV 291, 343).
            stroke('SpeakingBrow',ink,[(x-.093*s,ez+.211),(x-.034*s,ez+.196),
                                      (x+.047*s,ez+.277),(x+.099*s,ez+.237)],.016)
        if c=='chiikawa':stroke('Brow',ink,[(x-s*.103,ez+.292),(x+s*.012,ez+.31),(x+s*.093,ez+.243)],.014)
        if c=='hachiware':stroke('Brow',ink,[(x-s*.064,ez+.271),(x-s*.044,ez+.286),(x-s*.022,ez+.273)],.013)
        if c=='usagi':stroke('Brow',ink,[(s*.219,1.876),(s*.476,1.977),(s*.658,1.737),(s*.663,1.443)],.016)
        if c=='kani':
            stroke('Laugh',ink,[(x-.082,ez-.002),(x-.012,ez+.046),(x+.081,ez+.012)],.018)
            for y in (1.386,1.44):stroke('Brow',ink,[(x-.039,y+.011*s),(x+.04,y-.011*s)],.014)
        if c=='shisa':
            shisa_profile.eyebrow(paint,stroke,ink,orange,x,ez,s)
        if c=='rakko':stroke('Brow',ink,[(x-.063*s,ez+.098),(x-.097*s,ez+.068)],.015)
    if c=='kurimanju':
        chestnut.breath(stroke,oval,material,ink,cream,pink,ez,mz)
    if c=='rakko':
        for side in (-1,1):
            for i in range(3):
                stroke('Blush',ink,[(side*.661,1.169-.056*i),(side*.736,1.192-.065*i)],.012)
            for x,z in [(.087,1.973),(.25,1.927),(.415,1.83),(.59,1.689)]:
                stroke('Brow',ink,[(side*x,z),(side*(x-.026),z-.065)],.016)
        for col,k,depth in [(ink,1,.014),(cream,.56,.034)]:
            p=[]
            for i in range(8):
                a=i*pi/4+.78
                radius=[.202,.058,.103,.054,.186,.054,.107,.06][i]*k
                p.append((-.391+radius*cos(a),1.504+radius*sin(a)))
            paint('Brow',col,[(-.391,1.504)]+p,[(0,i+1,(i+1)%8+1) for i in range(8)],depth)
    if c=='momonga':
        oval('Brow',blue,.002,1.235,.103,.092,.034)
        for side in (-1,1):
            stroke('Brow',ink,[(side*.137,1.338),(side*.164,1.358)],.0125)
            for width,z,tilt in ((.889,1.208,.003),(.906,1.096,-.026),(.877,.98,-.078),(.779,.844,-.077)):
                stroke('Blush',ink,[(side*(width-.174),z),(side*(width-.103),z+.044+tilt*.5),(side*width,z+tilt)],.0135)
    if c in ('shisa','rakko'):
        oval('Nose',ink,0,mz+.061,.047,.031,.036)
    # Usagi's resting smile closes over a short chin mark (TV 319).
    # The separate voice and reaction poses supply the open mouth.
    opening={'kani':.112,'rakko':.075}.get(c,0)
    if opening:
        oval('Lip',ink,0,mz-opening*.51,.064,opening*.66,.021)
        oval('Lip',pink,0,mz-opening*.70,.041,opening*.34,.034)
    for s in (-1,1):
        if c=='kurimanju':
            stroke('Smile',ink,[(0,mz+.031),(s*.003,mz-.018),(s*.069,mz-.045),(s*.095,mz+.006)],.018,.046)
        elif c=='momonga':
            stroke('Smile',ink,[(0,mz+.018),(s*.002,mz-.036),(s*.091,mz-.054),(s*.098,mz+.012)],.0135,.046)
        else:
            width=.107 if main else .084
            stroke('Smile',ink,[(0,mz+.037),(s*.005,mz-.038),(s*width*.93,mz-.052),(s*width,mz+.018)],.022,.046)
    if c=='momonga':
        oval('Lip',ink,0,mz-.070,.063,.074,.033)
        oval('Lip',pink,0,mz-.083,.035,.038,.039)
        stroke('Chin',ink,[(-.026,mz-.095),(.002,mz-.108),(.029,mz-.092)],.012)
        stroke('Lip',ink,[(-.018,mz-.195),(.003,mz-.206),(.020,mz-.196)],.013)
    else:
        z=mz-max(.102,opening*1.43)
        if c=='kurimanju':
            stroke('Lip',ink,[(-.039,z+.013),(0,z-.015),(.039,z+.013)],.015)
        else:
            stroke('Lip',ink,[(-.032,z+.013),(0,z-.017),(.032,z+.013)],.013)
    if not main:
        import expressions
        expressions.sculpt(c, oval, stroke, ink, pink, glint, ex, ez, mz)
    # The supplied side study has a single tall eye, a small cheek set
    # behind it, and a short muzzle which breaks the forehead silhouette.
    profile=True
    def front(z):
        return -tree.ray_cast(Vector((0,-3,z)),Vector((0,1,0)))[0].y
    # Inset from the silhouette, eye level and radii, cheek offset and muzzle.
    inset,ez,rx,rz,blush_dx,blush_dz,mz={
        'chiikawa': (.184,1.363,.059,.108,.196,.158,1.152),
        'hachiware':(.162,1.322,.058,.107,.215,.152,1.093),
        'usagi':    (.176,1.377,.056,.103,.207,.155,1.144),
        'kurimanju':(.112,1.232,.049,.079,.223,.145,1.015),
        'momonga':  (.162,1.122,.063,.110,.193,.139,.948),
        'kani':     (.152,1.182,.052,.098,.181,.145,.999),
        'rakko':    (.151,1.229,.052,.092,.182,.102,1.047),
        'shisa':    (.173,1.216,.060,.102,.204,.168,1.031),
    }[c]
    x=front(ez)-inset
    cheek=x-blush_dx
    cz=ez-blush_dz
    oval('Eye',ink,x,ez,rx,rz,.024)
    oval('Eye',glint,x-.002,ez+rz*.25,rx*.53,rz*.45,.041)
    stroke('Eye',glint,[(x-rx*.34,ez-rz*.49),(x,ez-rz*.67),(x+rx*.35,ez-rz*.49)],.006,.044)
    stroke('Lid',ink,[(x-rx*.91,ez-.014),(x,ez+.045),(x+rx*.85,ez-.005)],.017)
    oval('Blush',pink,cheek,cz,.143 if c=='momonga' else .125,.102,.016,.09)
    marks=(-1.5,-.5,.5,1.5) if c=='kurimanju' else (-1,0,1)
    for j in marks:
        xx=cheek+j*(.052 if c=='kurimanju' else .059)
        stroke('Blush',ink,[(xx-.018,cz-.036),(xx+.016,cz+.037)],.012,.03)
    if c=='kurimanju':
        # A small open curl under the cap in the supplied picnic profile.
        stroke('EarFold',ink,[(.229,1.536),(.093,1.576),(.102,1.445),(.194,1.416)],.014,.036)
    if c=='usagi':
        stroke('Brow',ink,[(.613,1.828),(.484,1.843),(.330,1.633),(.338,1.475)],.017)
    elif c=='chiikawa':
        stroke('Brow',ink,[(x-.089,ez+.218),(x-.037,ez+.247),(x+.007,ez+.266)],.015)
    elif c=='hachiware':
        stroke('Brow',ink,[(x-.003,ez+.251),(x+.021,ez+.268)],.013)
    elif c=='shisa':
        shisa_profile.eyebrow(paint,stroke,ink,orange,x,ez,-1,profile=True)
    elif c=='kani':
        for z in (ez+.146,ez+.196):
            stroke('Brow',ink,[(x-.064,z-.016),(x+.008,z+.012)],.014)
    elif c=='momonga':
        stroke('Brow',ink,[(x+.018,ez+.133),(x+.039,ez+.16)],.013)
        for start,z,end,bend in [(-.295,1.31,-.604,.065),(-.339,1.152,-.647,.015),
                                 (-.328,.983,-.624,-.083),(-.301,.827,-.480,-.102)]:
            stroke('Blush',ink,[(start,z),((start+end)*.5,z+.039+bend*.4),(end,z+bend)],.015)
    elif c=='rakko':
        stroke('Brow',ink,[(x+.013,ez+.122),(x+.045,ez+.084)],.012)
        for col,k,h in [(ink,1,.021),(cream,.55,.039)]:
            p=[]
            for j,r in enumerate((.158,.042,.089,.045,.16,.042,.089,.045)):
                a=j*pi/4+.79
                p.append((x-.073+r*k*cos(a),ez+.227+r*k*sin(a)))
            paint('Scar',col,[(x-.073,ez+.227)]+p,[(0,j+1,(j+1)%8+1) for j in range(8)],h)
        # Rakko's short hairs follow the outline, with bare fur between
        # them. Start each one at the silhouette rather than the forehead.
        center=Vector((0,0,1.272))
        for angle in (-72,-54,-35,-15,5,25,45,65):
            a=angle*pi/180
            ray=Vector((0,sin(a),cos(a)))
            edge=tree.ray_cast(center+2*ray,-ray)[0]
            p=edge-.013*ray
            q=p-.035*ray
            stroke('Brow',ink,[(-p.y,p.z),(-q.y+.009,q.z)],.012,.045)

    tip=front(mz)-.074
    if c in ('shisa','rakko'):
        oval('Smile',ink,tip+.028,mz+.062,.033,.029,.029)
    if c=='momonga':
        oval('Brow',blue,front(mz+.105)-.045,mz+.105,.04,.059,.025)
    stroke('Smile',ink,[(tip+.043,mz-.019),(tip+.004,mz-.043),(tip-.033,mz-.022),(tip-.047,mz+.01)],.014,.032)
    result={}
    if c!='rakko':
        # A small solid lobe meets the jaw. Both cameras use the same
        # centreline; the near eye and cheek follow their own side.
        bm=bmesh.new()
        bmesh.ops.create_uvsphere(bm,u_segments=36,v_segments=24,radius=1)
        anchor=front(mz+.047)-.038
        for v in bm.verts:
            u,vv,z=v.co
            v.co=(.128*u, -.088*vv-anchor, mz+.047+.078*z)
        muzzle=bpy.data.meshes.new("MuzzleProfile")
        bm.to_mesh(muzzle)
        bm.free()
        muzzle.materials.append(head.data.materials[0])
        snout=bpy.data.objects.new("MuzzleProfile",muzzle)
        bpy.context.scene.collection.objects.link(snout)
        snout.parent=parent
        result[snout]='MuzzleProfile'

    if c in ('hachiware','kurimanju','kani'):
        # A profile uses the nape line in the supplied drawing. Keep the
        # front blaze and the three-quarter temples on the original mesh.
        side_head=head.copy()
        side_head.data=head.data.copy()
        side_head.name="CrownProfile"
        bpy.context.scene.collection.objects.link(side_head)
        def seam(y):
            if c=='hachiware':return 1.562+.266*y*y-.038*y
            if c=='kurimanju':return 1.569+.032*y-.056*cos(5.95*y-2.06)
            return 1.612-.207*y-.17*y*y
        bm=bmesh.new()
        bm.from_mesh(side_head.data)
        for v in bm.verts:v.co.z-=(seam(v.co.y*head.scale.y)-head.location.z)/head.scale.z
        bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                               plane_co=(0,0,0),plane_no=(0,0,1),dist=.00001)
        for f in bm.faces:f.material_index=int(f.calc_center_median().z>0)
        for v in bm.verts:v.co.z+=(seam(v.co.y*head.scale.y)-head.location.z)/head.scale.z
        if c=='kurimanju':
            # Keep the lower cheek round before the nape turns out into
            # the shoulder. The reference shows a small notch at the neck.
            for v in bm.verts:
                y,z=v.co.y,v.co.z
                if y<=0:continue
                v.co.y+=y*(.107*exp(-((z-.442)/.205)**2)-.022*exp(-((z-.922)/.149)**2))
        bm.to_mesh(side_head.data)
        bm.free()
        side_head.data.update()
        result[head]='Head'
        result[side_head]='CrownProfile'

    for (group,col),(vv,ff) in batches.items():
        mesh=bpy.data.meshes.new(group)
        mesh.from_pydata(vv,[],ff)
        mesh.materials.append(col)
        obj=bpy.data.objects.new(group,mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent=parent
        result[obj]=group
    return result
