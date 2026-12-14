"""Run Blender in background from project root with -- OUTPUT [only resident_id] [sample]."""
import bpy, math, sys, json
from pathlib import Path
from mathutils import Vector, Matrix


sys.path.insert(0,str(Path(__file__).resolve().parent))
from portrait import portrait
import chestnut
import chestnut_meals
from paws import arm_pose, rounded_paw, refine_silhouette
from gait import ANGLES, walk_cycle
import details
import momonga
import shisa_profile
import rakko_profile
import kani_books
import expressions

args=sys.argv[sys.argv.index('--')+1:]
out=Path(args[0])
sample='sample' in args
root=Path.cwd()
base=root/'art/source/cast-broadcast-front-side.blend'
content=json.loads((root/'godot/data/idle_game/village.json').read_text())
roster=json.loads((root/'godot/data/idle_game/roster_additions.json').read_text())
angles=dict(S=0,SE=42,E=78,NE=135,N=180,NW=-135,W=-78,SW=-42)

def mat(name, rgb):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    nodes.clear()
    a=nodes.new('ShaderNodeEmission')
    a.inputs[0].default_value=(*rgb,1)
    m.node_tree.links.new(a.outputs[0],nodes.new('ShaderNodeOutputMaterial').inputs[0])
    return m

def ball(name,xyz,scale,color,group='',tilt=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40,ring_count=24,location=xyz)
    o=bpy.context.object
    o.name=name
    o.scale=scale
    o.rotation_euler.y=tilt
    o.data.materials.append(color)
    o.parent=body
    if group: groups[o]=group
    return o

def crease(name,points,radius=.016):
    # Attach the line to the sculpt. The same stroke remains visible as the camera turns.
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D'
    data.bevel_depth=radius
    data.bevel_resolution=3
    spline=data.splines.new('BEZIER')
    spline.bezier_points.add(len(points)-1)
    for i,(v,xyz) in enumerate(zip(spline.bezier_points,points)):
        v.co=xyz
        v.handle_left_type=v.handle_right_type='AUTO'
        v.radius=.62 if i in (0,len(points)-1) else 1
    data.materials.append(ink)
    o=bpy.data.objects.new(name,data)
    scene.collection.objects.link(o)
    o.parent=body
    return o

def setup(c):
    global face,body,groups,scene,cam,parts,skin,ink,white,eyes,arms,legs,tail,props,palms
    bpy.ops.wm.open_mainfile(filepath=str(base))
    scene=bpy.context.scene
    col=bpy.data.collections[c.title()+' • two views']
    body=col.objects[0]
    body.location=(0,0,0)
    cam=scene.camera
    for s in list(bpy.data.scenes):
        if s!=scene:bpy.data.scenes.remove(s)
    for o in list(bpy.data.objects):
        if o!=cam and o.parent!=body and o!=body:bpy.data.objects.remove(o,do_unlink=True)
    groups={}
    arms={}
    legs={}
    eyes=[]
    tail=[]
    ink=mat('Cocoa ink',(.012,.007,.009) if c=='momonga' else (.054,.024,.024))
    white=mat('Cream',(1,.977,.925))
    pink=mat('Rose',(.97,.30,.32))
    red=mat('Berry',(.85,.08,.105))
    tea=mat('Amber',(.65,.29,.11))
    green=mat('Leaf',(.27,.58,.21))
    sky=mat('Ceramic',(.31,.65,.84))
    gold=mat('Custard',(1,.66,.18))
    skin=bpy.data.materials[dict(kani='Peach cream',shisa='Buttercream',rakko='Biscuit',momonga='Ivory white',kurimanju='Biscuit')[c]]
    for o in list(body.children):
        if c=='momonga':
            bpy.data.objects.remove(o,do_unlink=True)
            continue
        n=o.name
        if c=='rakko' and n.startswith(('Scabbard','Sword guard','Bound hilt','Cloak tie end')):
            bpy.data.objects.remove(o,do_unlink=True)
            continue
        if n.startswith(('Observed frontal','Profile edge','Documented front','Pink forehead','Crab claw outline','Rolled collar seam')):
            bpy.data.objects.remove(o,do_unlink=True)
            continue
        if n.startswith(('Eye','Blush','Cheek hatch','Double brow','Mouth corner','Lower lip','Muzzle line','Curled orange brow','Fold in brow','Small nose','Star shaped scar','Scar border','White catchlight','Blue nose','Lower sparkle')):
            bpy.data.objects.remove(o,do_unlink=True)
            continue
        if n.startswith(('Bushy raised','Tail hair')):tail.append(o)
        if n.startswith('Near/Far hand'):
            bpy.data.objects.remove(o,do_unlink=True)
            continue
        if n.startswith('Foot'):legs[1 if o.location.x>0 else -1]=o
        if n.startswith('Crab claw'):
            # The flat cutout in the front study has no depth. Loft both lobes in the same shell.
            side=1 if o.data.vertices[0].co.x>0 else -1
            claw=ball('Claw',(.533*side,0,1.864),(.238,.192,.245),o.data.materials[0],tilt=side*.133)
            details.claw(claw,side)
            bpy.data.objects.remove(o,do_unlink=True)
            claw.name='Crab claw'
    if c=='momonga':
        skin=mat('Snow white',(1,1,1))
        sky_fur=mat('Winter blue',(.588,.82,.969))
        # Keep the inner ear a flat wash. The packer only inks the tail blue.
        ear_wash=mat('Ear blue',(.659,.857,.975))
        momonga.build(body,skin,sky_fur,ear_wash,ball,crease,legs,tail,groups,details)
    # Bake subdivision for the render copy only.
    graph=bpy.context.evaluated_depsgraph_get()
    for o in body.children:
        if o.type=='MESH' and o.modifiers:
            mesh=bpy.data.meshes.new_from_object(o.evaluated_get(graph))
            o.modifiers.clear()
            o.data=mesh
    if c=='kani':
        skin=mat('Porcelain pink',(1,.843,.788))
        # Unobserved back and feet are a game reconstruction.
        ball('Body',(0,0,1.075),(.827,.739,.775),skin)
        ball('Belly',(0,.02,.565),(.592,.551,.49),skin)
    head=next(o for o in body.children if o.name.startswith(('Body','Head, cheek')))
    if c=='kani':
        head.scale.y *= .94
        head.data.materials.append(mat('Shell pink',(1,.496,.495)))
    # Rebuild the dome above the cheek line without moving the lower jaw or the feet.
    if c=='kurimanju':
        chestnut.sculpt(head)
        for v in head.data.vertices:
            if v.co.y > 0:
                v.co.y *= 1-.034*min(1,max(0,(v.co.z-.63)/.52))
        head.data.update()
    crown={'shisa':.226,'rakko':.245}.get(c,0)
    if crown:
        top=max(v.co.z for v in head.data.vertices)
        for v in head.data.vertices:
            x,y,z=v.co
            v.co.z+=crown*max(0,(z-1.18)/(top-1.18))**1.8
            if y>0:
                # Ease the back into the nape without pushing out the lower torso.
                v.co.y*=1-{'shisa':.028,'rakko':.014}[c]*min(1,max(0,(z-.73)/.45))
            # Give the temples more volume. Keep the collar and legs fixed.
            v.co.x*=1+{'shisa':.035,'kurimanju':.016,'rakko':.048}[c]*math.exp(-((z-1.37)/.39)**2)
        head.data.update()
    if c=='shisa':
        shisa_profile.shape(head)
    for o in list(body.children):
        n=o.name
        if n.startswith('Foot') and c!='momonga':
            o.scale.x*=.75 if c=='kurimanju' else .66
            if c=='shisa':
                o.location.x=math.copysign(.25,o.location.x)
                o.scale.x*=1.105
            if c=='kurimanju':
                o.location.x=math.copysign(.211,o.location.x)
                o.location.z=.119
        if n.startswith(('Cheek tuft','Cheek fur','Tail hair','Guard hair','Mane fold')):
            if o in tail:tail.remove(o)
            bpy.data.objects.remove(o,do_unlink=True)
            continue
        if n.startswith('Small round ear'):
            side=1 if o.location.x>0 else -1
            chestnut.create_ear(o,side,crease)
        if c=='shisa' and n.startswith(('Pointed folded ear','Inner fold of ear')):
            shisa_profile.ear(o)
        if n.startswith('Crown hair'):
            o.location.z+=.11
            o.data.bevel_depth=.014
        if n.startswith('Ear fleck'):o.location.z+=.055
        if n.startswith('Orange mane curl'):
            shisa_profile.mane(o,crease)
        if n.startswith(('Curled tail stem','Tuft at tail tip')):
            shisa_profile.curled_tail(o,crease,tail)
        if n.startswith('Rolled cloak collar'):
            o.scale=(.843,.779,.155)
            o.location.z=.748
            for v in o.data.vertices:
                h=v.co.z*v.co.z
                fullness=math.sqrt(1+h+h*h+h**3)
                v.co.x*=fullness
                v.co.y*=fullness
                v.co.z+=.61*v.co.x*v.co.x
        if n.startswith('Cloak with rounded hem'):
            for v in o.data.vertices:
                x,y,z=v.co
                v.co.x*=1+.163*max(0,1-z/.53)**2
                v.co.z+=.067*x*x+.016*math.cos(17*x)*max(0,1-z/.55)
            o.data.update()
    if c=='rakko':
        for side in (-1,1):
            ball('Round ear',(side*.845,-.041,1.392),(.084,.076,.072),ink)
            for j in range(3):
                ball('Hem stitch',(side*(.375+.097*j),-.645+.065*j,.207+.014*j),(.015,.016,.047),ink,tilt=side*.36)
        rakko_profile.sculpt(body, head, skin)
        rakko_profile.cloak_badge(body,white,mat)
        # Near mitten held against the rolled edge in the supplied side pose.
        ball('Folded mitten',(-.892,-.695,.754),(.072,.094,.132),ink,'side_mitten')
        ball('Mitten thumb',(-.892,-.763,.817),(.057,.073,.067),ink,'side_mitten')
        # The back seam follows the cloak rather than cutting across the walking feet.
        cloth=next(o for o in body.children if o.name.startswith('Cloak with rounded hem'))
        bpy.context.view_layer.update()
        for side in (-1,1):
            seam=[]
            for j in range(11):
                ray=Vector((side*(.454-.014*j),2,.212+.042*j))
                hit,point,normal,_=cloth.ray_cast(cloth.matrix_basis.inverted()@ray,Vector((0,-1,0)))
                if hit:seam.append(cloth.matrix_basis@(point+.006*normal))
            if len(seam)>2:crease('Back pleat',seam,.011)
        for z in (.633,.866):
            r=math.sqrt(1-((z-.748)/.155)**8)
            for side in (-1,1):
                crease('Collar edging',[(.843*r*math.sin(t),side*.779*r*math.cos(t)-.015,
                                         z+.095*(r*math.sin(t))**2) for t in (j*math.pi/16 for j in range(-8,9))],.019)
        bpy.context.view_layer.update()
        for side in (-1,1):
            for x,z in ((.093,1.994),(.26,1.954),(.45,1.87),(.589,1.757)):
                line=[]
                for k in range(5):
                    hit,v,_,_=head.ray_cast(Vector((side*(x-.007*k),3,z-.017*k)),Vector((0,-1,0)))
                    if hit:line.append(v+Vector((0,.011,0)))
                if len(line)>1:groups[crease('Nape',line)]='nape'
    if c != "momonga":
        refine_silhouette(body.children)
    face=portrait(c,head,body,mat)
    if c=="shisa":
        shisa_profile.sculpt(body,groups,ball,crease,skin)
    eyes.extend(o for o,k in face.items() if k=='Eye')
    for o,k in face.items():
        if k=='Exhale':groups[o]='sigh'
        if k=='Laugh':groups[o]='laugh'
        if k=='Lid':groups[o]='blink'
    if c=='kani':
        kani_books.model(body,groups,ink,mat)
    paw_color=skin
    for side in (-1,1):
        if not side in legs:legs[side]=ball('Foot',(.27*side,-.04,.13),(.078,.12,.121),skin)
        arms[side]=ball('Arm',(side*.61,-.13,.64),(.074,.08,.17),paw_color)
    if c=='kurimanju':
        chestnut.can_model(body,groups,ink,white,mat)
    for side in [-1,1]:
        # A paper block, folded cover and narrow spine remain distinct at village scale.
        for label,x,y,z,width,depth,height,material in (
            ('Pages',.177,-.940,.624,.334,.083,.355,white),
            ('Cover',.180,-.994,.587,.351,.038,.337,sky),
            ('Title',.180,-1.019,.643,.191,.018,.066,white),
            ('Rule',.180,-1.033,.643,.126,.009,.012,ink)):
            bpy.ops.mesh.primitive_cube_add(size=1, location=(x*side,y,z))
            leaf=bpy.context.object
            leaf.name=label
            for v in leaf.data.vertices:
                v.co=Vector((v.co.x*width,v.co.y*depth,v.co.z*height))
            leaf.rotation_euler.y=-side*.162
            leaf.data.materials.append(material)
            bevel=leaf.modifiers.new('Soft corners','BEVEL')
            bevel.width,bevel.segments=min(.018,depth*.42),4
            leaf.parent=body
            groups[leaf]='book'
    ball('Binding',(0,-1.008,.564),(.022,.021,.182),ink,'book')
    for i in range(3):
        ball('Spine',(.32,-.89,.22+.102*i),(.282,.12,.062),[tea,green,red][i],'stack')
    ball('Glass',(0,-.89,.56),(.166,.12,.24),sky,'parfait')
    ball('Cream',(0,-.92,.735),(.197,.154,.152),white,'parfait')
    ball('Strawberry',(-.05,-.98,.871),(.103,.084,.093),red,'parfait')
    ball('Leaf',(-.115,-.986,.957),(.06,.045,.026),green,'parfait',.34)
    ball('Spoon',(.33,-1.12,.70),(.026,.024,.206),tea,'spoon',-.74)
    ball('Scoop',(.20,-1.12,.84),(.069,.05,.067),tea,'spoon')
    ball('Scoop cream',(.192,-1.157,.856),(.055,.032,.05),white,'spoon')
    ball('Head cloth',(0,-.17,1.59+crown),(.72,.64,.318),white,'cap')
    ball('Band',(0,-.51,1.485+crown),(.648,.22,.102),white,'cap')
    ball('Bowl',(0,-.934,.52),(.399,.198,.218),red,'bowl')
    ball('Rim',(0,-.955,.646),(.441,.221,.094),white,'bowl')
    for i in range(-3,4):
        ball('Toppings',(i*.09,-1.019,.731+.052*math.cos(i)),(.09,.117,.073),gold if i%2 else tea,'bowl')
    for i in (-1,0,1):
        ball('Noodle',(.04*i,-1.04,.844),(.022,.02,.114),gold,'noodles',i*.13)
        blade=ball('Grass',(.129*i,-.944,.427-.012*abs(i)),(.047,.029,.184),green,'weed',.741*i)
        for v in blade.data.vertices:
            v.co.x*=1-.55*v.co.z
    ball('Root',(0,-.928,.197),(.021,.024,.111),tea,'root')
    ball('Parcel',(0,-.9,.53),(.273,.162,.282),white,'parcel')
    ball('Wrap',(0,-1.05,.41),(.144,.04,.13),green,'parcel')
    if c=='momonga':
        ball('Dish',(0,-1.01,.50),(.408,.151,.138),sky,'fried_rice')
        ball('Porcelain',(0,-1.03,.574),(.428,.165,.058),white,'fried_rice')
        ball('Rice mound',(0,-1,.627),(.35,.134,.178),gold,'fried_rice')
        for i in range(11):
            a=math.pi*i/10
            ball('Rice grain',(.279*math.cos(a),-1.093,.603+.14*math.sin(a)),
                 (.041,.04,.032),[red,white,gold,green][i%4],'fried_rice')
    ball('Work card',(0,-.901,.55),(.39,.066,.225),gold,'card')
    ball('Ink mark',(.128,-.974,.61),(.081,.021,.078),red,'card')
    if c=='kurimanju':
        chestnut.skewer(ball,ink,tea,white)
        chestnut_meals.model(ball,mat,ink,white,green)
    else:
        ball('Oden',(0,-.98,.58),(.183,.15,.143),tea,'bite')
        ball('Oden',(0,-.98,.735),(.137,.13,.111),gold,'bite')
    scene.render.engine='CYCLES'
    scene.render.use_freestyle=False
    scene.render.use_compositing=False
    scene.render.use_persistent_data=False
    scene.cycles.samples=6
    scene.cycles.use_denoising=False
    scene.render.resolution_x=scene.render.resolution_y=608 if c=='momonga' else 512
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGBA'
    scene.view_settings.view_transform='Standard'
    cam.data.type='ORTHO'
    # Preserve the same field across the full cycle, including the raised fan.
    cam.data.ortho_scale=4.65 if c=='momonga' else 3.35
    bpy.context.view_layer.update()
    parts={o:o.matrix_local.copy() for o in body.children}
    props={}
    palms={}
    tip=rounded_paw(paw_color,ink)
    if c=="momonga":details.paw_tips(tip)
    for side in arms:
        palm=bpy.data.objects.new('Palm',tip)
        scene.collection.objects.link(palm)
        palm.parent=body
        palms[side]=palm
    for o in list(legs.values())+[o for o in groups if (groups[o] in ('book','parfait','parcel','bowl','cap','card','fried_rice') or o.name.startswith('Orange can'))]:
        edge=o.copy()
        edge.data=o.data.copy()
        edge.data.materials.clear()
        edge.data.materials.append(ink)
        scene.collection.objects.link(edge)
        props[edge]=o
    scene.timeline_markers.clear()

def render(c,name,direction,i,N):
    t=i/N
    w=math.sin(math.tau*t)
    b=.5-.5*math.cos(math.tau*t)
    q=math.sin(2*math.tau*t)
    blink=i==N-1
    lean,turn,up,squash=0,0,0,1
    nap=0.0
    hold={}
    guides={}
    visible={}
    prop_poses={}
    def prop(k,x=0,z=0):visible[k]=Vector((x,0,z))
    def pair(x,z):hold.update({s:(s*x,-1.08,z) for s in (-1,1)})
    if name=='walk':
        step=cycle[i]
        lean,up,hold=step.roll,step.rise,step.hands
        blink=False
    elif name=='idle':
        squash=1-.023*b
        blink=i==2
    elif 'serve' in name or 'ramen' in name or 'noodles' in name:
        # The shared closed-eye arc reads as a smile, even on the last noodle frame.
        if c=='kurimanju':blink=False
        serving='serve' in name
        h=.17*b if serving else .086*b
        if serving:prop('cap')
        prop('bowl',0,h)
        pair(.354,.58+h)
        if not serving and b>.54:prop('noodles')
        squash=1-.065*b
    elif c=='rakko' and name in ('rakko_v1_dessert','eating'):
        hold=rakko_profile.parfait(prop,i)
        blink=i in (3,4)
    elif 'sip' in name:
        sip=(0,.36,.93,1,.44,.02,0,0)[i]
        prop('cup')
        hold[-1]=chestnut.can_transform(sip) @ Vector((-.129,-1.145,.592))
        guides[-1]=(1,0,.19+.43*sip)
        # The creased exhale belongs only to the two frames after a sip.
        if i in (5,6):prop('sigh')
        lean=(0,.024,.039,.025,0,-.033,-.026,0)[i]
        squash=(1,1,1.033,1.051,.98,.95,1,1)[i]
        blink=False
    elif c=='kurimanju' and name in ('eating','kurimanju_v1_shell'):
        prop_poses=chestnut_meals.pose(name,i,prop,hold,guides)
        blink=False
    elif 'snack' in name or 'rice_ball' in name or name=='eating':
        if c=='kurimanju':
            prop('bite')
            if i<4:prop('skewer_top')
            pick,hold[1],guides[1]=chestnut.snack_pose(i)
            blink=False
        elif c=='momonga':
            lift=(0,.39,1,.83,1,.34,.02,0)[i]
            prop('fried_rice',0,.267*lift)
            hold={s:(s*.311,-1.28,.526+.267*lift) for s in (-1,1)}
            guides={s:(-s,0,-.22) for s in (-1,1)}
            blink=i in (2,4,5)
        else:
            bite=(0,.16,.64,1,.68,.12,0,0)[i] if c=='shisa' else (0,0,.36,.92,1,.28,.12,0)[i]
            x=(-.067 if c=='shisa' else .112)*(1-bite)
            prop('parcel',x,.217*bite)
            hold={s:(x+s*.223,-1.128,.526+.217*bite) for s in (-1,1)}
            blink=i in ((3,4,5) if c=='shisa' else (4,5))
    elif c=='kani' and name in kani_books.CLIPS:
        turn,blink=kani_books.pose(name,i,hold,guides,prop_poses)
        for label in prop_poses:prop(label)
    elif any(k in name for k in ('study','_read','_book','exam')):
        prop('book',0,.09*b)
        if c in ('rakko','shisa'):
            # Keep the page-turning paw over the cover while its wrist still reaches the edge.
            hold={-1:(-.344,-1.16,.54+.09*b),1:(.339-.107*b,-1.16,.56+.15*b)}
        else:
            pair(.345,.54+.09*b)
            hold[1]=(.33-.24*b,-1.085,.56+.15*b)
    elif 'grass' in name or 'field_work' in name or name=='gathering':
        # Pull first, then show the root. The mentor holds the plant up on beat four.
        h=(0,.021,.263,.418,.31,.16,.045,0)[i] if name=='rakko_dir05_grass_pull' else (0,0,.04,.226,.38,.345,.21,.061)[i]
        shift=dict(momonga=-.15,kani=.04,rakko=.15,kurimanju=-.08,shisa=.1)[c]
        prop('weed',shift,h)
        if h>.115:prop('root',shift,h)
        hold={s:(s*.108+shift,-1.05,.305+h) for s in (-1,1)}
        guides={s:(-s,0,-.38+.58*h) for s in (-1,1)}
        squash=1-.17*max(0,w)
    elif name in ('sticker_work','receive_reward','waiting'):
        prop('card')
        pair(.342,.56)
        hold[1]=(.25-.14*b,-1,.85-.25*b)
    elif name in ('context_sleeping','waking_up','resting'):
        # Only a nap uses the side-lying pose. Bench rest keeps a seated silhouette.
        if name!='resting':
            rise=min(1,max(0,(i/(N-1)-.11)/.81)) if name=='waking_up' else 0
            nap=.5+.5*math.cos(math.pi*rise)
            lean={'momonga':1.43,'shisa':-1.45,'rakko':1.39,'kurimanju':-1.48,'kani':1.44}[c]*nap
            up=(1-math.cos(lean))*(1.16 if c=='momonga' else 1.01)
        elif c in ('kani','kurimanju'):
            lean=.16
        squash=1-.17*(1 if name=='resting' else nap)+.023*b
        blink=name=='resting' or nap>.32
        pair(.17,.72)
    elif 'hunting' in name or 'mentor' in name:
        turn=0 if c in ('shisa','kurimanju') else .19*w
        if direction=='S':
            hold[1]=(.67,-.53,.74+.22*b)
        else:
            # Keep the near arm on the torso in profile.
            side=-1 if direction=='E' else 1
            hold[side]=(.64*side,-.31,.66+.14*b)
            if c in ('shisa','kurimanju'):guides[side]=(0,-1,-.33+.8*b)
    elif 'surprised' in name or 'disappointed' in name:
        pair(.37,.75+.22*b)
        squash=1-.13*b
    elif c=='momonga':
        pair(.17+.22*b,.75+.25*b)
    elif c=='rakko':
        hold[1]=(.72,-.57,.61+.31*b)
        if name!='codex_idle': turn=.25*w
    elif c=='kurimanju':
        if 'signature' in name and i in (3,4,5):
            hold[1]=(.816,-.355,.648+.06*b)
            guides[1]=(1,0,.05)
        blink=i==6
    elif c=='shisa':
        pair(.17,.74)
        squash=1-.14*b
    else:
        hold[-1]=(-.67,-.62,.79+.16*q)
    if name=='gathering' and c=='shisa':
        prop('parcel',.26,.09*b)
        hold[1]=(.4,-1.08,.50+.09*b)
    if name in ('studying','qualification_exam'):
        if c=='shisa':
            pair(.33,.56+.09*b)
        elif c=='kurimanju':
            blink=i in (4,5)
        elif c=='rakko':
            hold[-1]=(-.36,-1.08,.59+.09*b)
            hold[1]=(.17+.11*w,-1.085,.62+.12*b)
    if name in ('context_sleeping','waking_up','resting'):
        if c=='momonga':
            pair(.25,.89)
        elif c=='kurimanju':
            hold.clear()
        elif c=='shisa':
            pair(.14,.52)
        elif c=='rakko':
            hold.clear()
        if nap>0:
            # Fold the paws in front, without the raised props used in other actions.
            if c=='rakko':
                pair(.36,.477)
            elif c=='kurimanju':
                pair(.235,.61)
            elif c=='shisa':
                # Curl the paws back to the chest when lying on one shoulder.
                hold={s:(s*.164,-1.08+.352*nap,.657+.021*b) for s in (-1,1)}
            elif c=='momonga':
                pair(.223,.732+.023*b)
        if name=='waking_up':
            # The first frame is the sleeping contact, the last is an open-eyed stretch.
            hand=hold.get(1,(.56,-.381,.54))
            hold[1]=Vector(hand).lerp(Vector((.33,-.8,.84+.19*b)),1-nap)
    if name in ('codex_idle','waiting'):
        if c=='kani':pair(.12,.64)
        if c=='rakko':hold[1]=(.26,-.84,.83)
    if name in ('grass_pull','grass_pull_hard','gathering') or 'field_work' in name or 'grass_pull' in name:
        if c in ('rakko','momonga'):
            hold[-1]=(-.68,-.469,.566+.207*b)
            guides[-1]=(-.34,0,-1)
        if name=='grass_pull_hard':squash-=.08*max(0,q)
    if name=='momonga_v1_signature_reaction':
        # Pause at the cheek with the near hand while the other paw stays down.
        lift=(0,.16,.64,.97,1,1,.72,.15)[i]
        lean=.082*lift
        hold[-1]=(-.681-.219*lift,-.843,.537+.442*lift)
        hold[1]=(.696+.08*lift,-.556,.519+.001*lift)
        guides[-1]=(-.72,0,-.45+1.29*lift)
        guides[1]=(.51,0,-.735)
        blink=i==7
    if name=='momonga_v1_tail':
        # Draw attention with one raised paw; the feet stay planted as the tail turns.
        lift=(0,.25,.79,1,.97,.93,.51,.08)[i]
        hold[-1]=(-.624+.304*lift,-.885,.557+.271*lift)
        hold[1]=(.679+.054*lift,-.756,.517+.56*lift)
        guides[-1]=(.3,0,.74)
        guides[1]=(.09,0,.91)
        blink=i==7
    if name=='momonga_v1_cute_pose':
        # Turn the palms up on each cheek, with the second one a beat behind.
        for side in (-1,1):
            lift=.5-.5*math.cos(math.tau*(t-.094*side))
            hold[side]=(side*(.328+.111*lift),-.915,.795+.252*lift)
            guides[side]=(-side*.32,0,1)
        lean=0
        # Hold the cheek pose a beat, eyes smiling as the paws meet the blush.
        blink=i in (4,5)
        squash=1-.044*b
        up=.037*b
    if name=='celebrating' or 'signature' in name:
        if c=='kani':pair(.28,.82+.18*b)
        if c=='shisa':hold[1]=(.74,-.51,.64+.33*b)
        if c=='rakko':lean=.14*b
    if name=='rakko_v1_mentor':
        turn=rakko_profile.point_way(hold,guides,i)
    if name=='context_sleeping':blink=True
    if name=='codex_disappointed':turn=-.19*b
    if name=='waiting':visible.clear();hold.clear()
    reaction=expressions.reaction(c,name,i,blink)
    blink=reaction.blink
    if c=='kani' and direction=='S' and ((name=='celebrating' and blink) or (name=='kani_v1_sort_books' and i==5)):
        prop('laugh')
        blink=True
    elif blink:prop('blink')
    if 'book' in visible or 'bowl' in visible or 'parcel' in visible:
        for side in hold:
            guides[side]=(-side,0,.08)
    # Pivot at the feet so the head and props retain their proportions.
    body.rotation_euler=(.54*(1-squash),lean,turn)
    if c=='shisa' and nap>0:
        # Roll onto the shoulder before reclining. Ease the same roll out on waking.
        roll=Matrix.Rotation(.59*nap,3,'Z')
        body.rotation_euler=(body.rotation_euler.to_matrix() @ roll).to_euler()
    pivot=.8+(.36 if c=='momonga' else .205)*nap
    body.location=(-pivot*math.sin(lean),0,up)
    alpha=math.radians((ANGLES if name=='walk' else angles)[direction])
    profile=direction in ('E','W') and (name in ('walk','idle') or (c in ('shisa','kurimanju') and name=='hunting'))
    if profile:
        alpha=math.radians(ANGLES[direction])
    elif direction in ('E','W'):
        alpha=math.copysign(math.radians({'shisa':68,'rakko':72,'momonga':69,'kani':66,'kurimanju':70}[c]),alpha)
    target=Vector((0,0,1.065))
    cam.location=target+Vector((-7*math.sin(alpha),-7*math.cos(alpha),.56))
    cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    view=body.rotation_euler.to_matrix().transposed() @ (target-cam.location).normalized()
    if c=='momonga' and direction in ('N','NE','NW'):
        prop('upright_fan')
        prop('back_'+direction)
        tail_pose=momonga.upright_motion(w,name=='walk')
    elif c=='momonga' and profile:
        prop('side_fan')
        prop('ear_overlap')
        tail_pose=momonga.side_motion(w,name=='walk')
    elif tail:
        tail_pose=details.tail_motion(c,w,b,name)
        if c=='momonga':
            prop('raised_fan')
            prop('rim_'+str(135 if direction=='SE' else ANGLES[direction]%180))
            if direction in ('SE','SW'):
                # Compress the front fan into the intervening three-quarter depth.
                tail_pose=Matrix.Diagonal((.81,.85,.90,1)) @ tail_pose
            if direction=='SE':
                tail_pose=Matrix.Diagonal((-1,1,1,1)) @ tail_pose
    if c=='rakko' and abs(ANGLES[direction])>90:prop('nape')
    if c=='rakko':
        folded=profile and name=='idle'
        if folded:prop('side_mitten')
        for palm in palms.values():palm.hide_render=folded
    if c=="shisa":
        shisa_profile.turn(prop,direction,profile)
    asking=name in ('momonga_v1_signature_reaction','momonga_v1_cute_pose','momonga_v1_tail','celebrating')
    meal=name in ('eating','ramen_dining','momonga_v1_ramen')
    for o,m in parts.items():
        o.hide_render=(o in groups and groups[o] not in visible) or (blink and o in eyes)
        if c=='momonga' and profile and o.name.startswith('Ear '):
            ear_pose=momonga.profile_ear(o,direction)
            o.hide_render=ear_pose is None
            if not o.hide_render:o.matrix_basis=ear_pose @ m
            continue
        if c=='rakko' and folded and o in arms.values():
            o.hide_render=True
        if c=='rakko' and o.name.startswith('Cloak badge'):
            o.hide_render=direction=='S' or name=='hunting' or nap>.32
        if o in face:
            label=face[o]
            if c=='momonga':
                if label=='RoundEye':o.hide_render=not meal or blink
                if label=='Eye' and meal:o.hide_render=True
                show_tongue=asking or (name=='idle' and not blink)
                if label=='Lip':o.hide_render=not show_tongue
                if label=='Chin':o.hide_render=show_tongue
            if label in ('Startle','Hesitate','QuietChin','Greeting'):
                o.hide_render=label!=reaction.mouth
            elif label in ('Lip','Chin') and reaction.mouth:
                o.hide_render=True
            elif label=='Smile' and reaction.mouth in ('Startle','Hesitate'):
                o.hide_render=True
            active_eye='RoundEye' if c=='momonga' and meal else reaction.eyes or 'Eye'
            if label in ('RoundEye','Eye','Watch'):
                o.hide_render=blink or label!=active_eye
            if label.endswith('Profile'):
                o.hide_render=not profile or (label=='ScarProfile' and direction=='W') or (label=='EyeProfile' and blink) or (label=='LidProfile' and not blink)
            elif profile or (label!='Head' and name=='walk' and abs(ANGLES[direction])>90):
                o.hide_render=True
        if 'sigh' in visible and o.name.startswith(('Lip','Smile')):o.hide_render=True
        if nap>.32 and o.name.startswith('Lip'):o.hide_render=True
        if o.name.startswith('Crown outline'):o.hide_render=True
        if o.hide_render:continue
        z=m.copy()
        if c=='rakko' and o.name.startswith('Cloak badge'):
            z=rakko_profile.badge_view(direction) @ z
        if profile and c=='kani' and o.name.startswith('Crab claw'):
            # Show the cleft of the near claw, with the far claw hidden behind it.
            side=-1 if direction=='E' else 1
            if side*m.translation.x < 0:
                o.hide_render=True
                continue
            z=Matrix.Rotation(side*math.pi/2,4,'Z') @ m
            z.translation=Vector((side*.346,.151,1.926))
        if profile and c=='kurimanju' and o.name.startswith(('Small round ear','Ear fold')):
            # The profile has its own open ear line below the chestnut seam.
            o.hide_render=True
            continue
        if profile and c=='rakko' and o.name.startswith('Round ear'):
            z.translation.y+=.078
            z.translation.z+=.002
            z=z @ Matrix.Diagonal((.93,.71,.688,1))
        if profile and c=='rakko' and o.name.startswith(('Rolled cloak collar','Collar edging')):
            # The layered collar curves down in front of the chin.
            z=Matrix.Translation((0,0,.193)) @ Matrix.Rotation(.069,4,'X') @ Matrix.Diagonal((1,1,.793,1)) @ z

        if profile and c=='kurimanju' and o in face:
            # Use the same profile depth for the chestnut, ear and face ink.
            z=Matrix.Diagonal((1,1.065,1,1)) @ z
        if o in face and profile and direction=='W':
            z=Matrix.Diagonal((-1,1,1,1)) @ z
        if groups.get(o)=='side_mitten' and direction=='W':
            z.translation.x*=-1
        if o in groups:z.translation+=visible[groups[o]]
        if c=='rakko' and 'parfait' in visible and groups.get(o) in ('spoon','parfait'):
            z=rakko_profile.parfait_prop(o,z,hold[1],i)
        if groups.get(o) in prop_poses:
            z=prop_poses[groups[o]] @ z
        if c=='kurimanju' and groups.get(o) in ('bite','skewer_top'):
            z=pick @ z
        if c=='kurimanju' and groups.get(o)=='cup':
            z=chestnut.can_transform(sip) @ z
        if o in tail:
            z=tail_pose @ z
        if o in legs.values() and name=='walk':
            side=1 if o==legs[1] else -1
            z=body.matrix_basis.inverted() @ step.foot(o,m,side)
        if o in arms.values():
            side=1 if o==arms[1] else -1
            shoulder=Vector((side*.462,-.205,.661))
            if c=='momonga':
                shoulder=Vector((side*.541,-.29,.706))
            if c=='rakko' and name=='walk':
                # Swing beneath the collar instead of burying the upper arm in the cloak.
                shoulder=Vector((side*.709,-.338,.68))
            if side in hold:
                grip=Vector(hold[side])
                guide=Vector(guides.get(side,(grip.x-side*.594,0,grip.z-.737)))
            else:
                grip=Vector((side*.676,-.285,.537))
                if c=='kurimanju':
                    grip=Vector((side*.735,-.235,.524))
                if c=='momonga' and name=='idle':
                    grip=Vector((side*.697,-.27,.548))
                    if direction in ('SE','SW','NE','NW'):grip.y=-.094
                if direction in ('E','W'):
                    grip.x=.71*side
                if c=='rakko':
                    grip=Vector((side*.678,-.477,.499))
                guide=Vector((side*.15,-.058,-.136)) if c=='kurimanju' else Vector((side*.057,-.071,-.183))
            if c=='momonga' and profile:
                shoulder,grip=momonga.side_paw(side,hold)
                guide=grip-shoulder
            if c=='kurimanju' and name in ('idle','walk'):
                shoulder,grip=chestnut.paw(side,hold)
            if c=='shisa' and name in ('idle','walk'):
                shoulder,grip=shisa_profile.paw(side,hold)
            if profile and name=='idle' and c=='kurimanju':
                # In the supplied profile the near paw rests by the cheek.
                # Keep the walking swing and every food contact independent.
                shoulder=Vector((side*.673,-.412,.515))
                grip=Vector((side*.778,-.543,.718))
                guide=Vector((0,.027,.18))
            if profile and name=='idle' and c in ('shisa','momonga','kani'):
                # Match the small cheek-side paw in the supplied profile.
                near = side == (1 if direction=='W' else -1)
                reach,height = {'momonga':(.626,.758),'shisa':(.584,.788),'kani':(.626,.757)}[c]
                grip=Vector((side*.726,-reach if near else -.32,height))
                guide=Vector((0,-.103,.24))
            if c=='rakko' and side==1 and 'weed' in visible:
                # Keep the pulling hand on the stems, clear of the toe below.
                grip.z+=.083
                z,palms[side].matrix_basis=rakko_profile.hold_paw(side,grip,view)
            elif c=='rakko' and 'parfait' in visible:
                z,palms[side].matrix_basis=rakko_profile.dessert_paw(side,grip,view)
            elif c=='rakko' and (visible.keys() & {'book','bowl','card'} or nap>0):
                z,palms[side].matrix_basis=rakko_profile.hold_paw(side,grip,view)
            else:
                z,palms[side].matrix_basis=arm_pose(shoulder,grip,guide,view,name=='walk')
        o.matrix_basis=z
    for edge,o in props.items():
        edge.hide_render=o.hide_render
        outline=(1.022,1.015,1.046,1) if groups.get(o)=='cap' else (1.14,1.115,1.06,1)
        if o.name.startswith('Orange can'):
            center=Vector((0,-.99,.621))
            edge.matrix_basis=o.matrix_basis@Matrix.Translation(center)@Matrix.Diagonal((1.113,1.115,1.078,1))@Matrix.Translation(-center)
        else:
            edge.matrix_basis=o.matrix_basis@Matrix.Diagonal(outline)
        edge.location+=(target-cam.location).normalized()*.042

for r in roster['residents']:
    c=r['id']
    if 'only' in args and args[args.index('only')+1]!=c: continue
    setup(c)
    dest=out/c
    dest.mkdir(parents=True,exist_ok=True)
    if c=='kani':kani_books.render_volume(scene,groups,dest)
    clips=[(a,d,n) for d in angles for a,n in [('idle',4),('walk',8)]]
    for name in content['action_clip_ids']+r['action_clip_ids']:
        clips.extend((name,d,8) for d in (['E','W'] if name in ('hunting',) else ['S']))
    cycle=walk_cycle(c,dest,cam)
    timeline=[]
    for name,d,n in clips:
        scene.timeline_markers.new(name+'_'+d,frame=len(timeline)+1)
        for i in range(n):
            if sample and (i!=0 or name!='idle' or d not in ['S','E','N']):continue
            render(c,name,d,i,n)
            bpy.context.view_layer.update()
            timeline.append([(o,o.matrix_basis.copy(),o.hide_render) for o in [body,cam,*parts,*palms.values(),*props]])
            scene.render.filepath=str(dest/f'{name}_{d}_{i}.png')
            bpy.ops.render.render(write_still=True)
    if sample:continue
    scene.frame_start=1
    scene.frame_end=len(timeline)
    scene.render.fps=8
    for i,frame in enumerate(timeline,1):
        for o,m,hidden in frame:
            o.matrix_basis=m
            o.hide_render=o.hide_viewport=hidden
            for k in ('location','rotation_euler','scale','hide_render','hide_viewport'):
                o.keyframe_insert(data_path=k,frame=i)
    scene.frame_set(1)
    scene.render.filepath='//preview/'
    bpy.ops.wm.save_as_mainfile(filepath=str(dest/'motions.blend'),compress=True)
