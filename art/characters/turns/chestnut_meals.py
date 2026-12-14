"""Table and river meals. Geometry uses the same coordinates as the front paws."""
from mathutils import Matrix, Vector


def model(ball, mat, ink, cream, green):
    cap = mat('Roasted shiitake', (.36, .131, .055))
    cut = mat('Grilled edge', (.91, .58, .285))
    pan = mat('Iron grey', (.151, .141, .147))
    stone = mat('Clam shell', (.735, .625, .555))
    soup = mat('Miso', (.96, .57, .235))

    def piece(group, name, center, radius, paint, tilt=0):
        return ball(name, center, radius, paint, group, tilt)
    # Dark shallow pan with two mushrooms left in it. The third is in the free paw.
    for paint, y, z, width, height in [(ink,0,-.044,.355,.143),(pan,-.021,-.045,.332,.115),
                                       (ink,-.071,.019,.362,.105),(pan,-.087,.022,.336,.076)]:
        piece('pan', 'Skillet', (0,y,z), (width,.075,height), paint)
    piece('pan', 'Handle', (-.419,0,-.007), (.194,.044,.043), ink)
    for dx in (-.15,.107):
        piece('pan','Grilled cap',(dx,-.139,.069),(.121,.064,.084),ink)
        piece('pan','Grilled cap',(dx,-.154,.075),(.10,.063,.067),cap)
        piece('pan','Scoring',(dx,-.217,.087),(.044,.009,.011),cut,.41)
    # The paw grips the pale stem, not the hot cap.
    piece('shiitake','Stem',(0,0,.067),(.059,.06,.15),ink)
    piece('shiitake','Stem',(0,-.021,.068),(.044,.06,.144),cream)
    for name, y, z, w, h, color in [('Gills',0,.193,.196,.079,ink),('Gills',-.016,.19,.173,.064,cut),
                                    ('Cap',-.025,.245,.203,.131,ink),('Cap',-.045,.251,.184,.113,cap)]:
        piece('shiitake',name,(0,y,z),(w,.105,h),color)
    for sign in (-1,1):
        piece('shiitake','Star cut',(0,-.145,.267),(.091,.014,.013),cut,.65*sign)
    # A light shell with a pointed underside, ridges and a visible broth surface.
    for paint, y, w, h in [(ink,0,.398,.231),(stone,-.025,.373,.211)]:
        shell=piece('clam','Shell',(0,y,-.023),(w,.17,h),paint)
        for v in shell.data.vertices:
            v.co.x *= 1+.35*min(0,v.co.z)
    for sign in (-1,1):
        for radius in (.105,.211):
            piece('clam','Ridge',(sign*radius,-.167+radius*.16,-.136+radius*.18),
                  (.012,.012,.09),cream,sign*.52)
    for paint, y, z, w, h in [(ink,-.09,.064,.403,.164),(cream,-.121,.062,.375,.146),
                                (soup,-.136,.049,.336,.109)]:
        piece('clam','Rim',(0,y,z),(w,.14,h),paint)
    for x,z in [(-.155,.076),(.051,.03),(.191,.092)]:
        piece('clam','Scallion',(x,-.274,z),(.034,.014,.022),green,-.35)
    piece('clam','Broth glint',(-.101,-.272,.111),(.065,.008,.014),cream)


def pose(name, frame, prop, hold, guides):
    if name=='kurimanju_v1_shell':
        lift=(0,.18,.62,.97,1,.93,.4,0)[frame]
        prop('clam')
        shell=Matrix.Translation((0,-1.014,.489+.375*lift)) @ Matrix.Rotation(-.18*lift,4,'X')
        for side in (-1,1):
            hold[side]=shell @ Vector((side*.385,-.184,.017))
            guides[side]=(-side,0,-.27)
        return {'clam':shell}
    lift=(0,.17,.72,1,.96,.54,.16,0)[frame]
    prop('pan')
    prop('shiitake')
    pan=Matrix.Translation((.061,-1.038,.441-.03*lift))
    hold[-1]=pan @ Vector((-.487,-.09,0))
    guides[-1]=(1,0,-.24)
    cap=Matrix.Translation((.515-.247*lift,-1.077,.582+.14*lift)) @ Matrix.Rotation(-.29-.55*lift,4,'Y')
    hold[1]=cap @ Vector((0,-.103,.003))
    guides[1]=(-1,0,-.44)
    if frame>=5:
        # The top half has been bitten off. Keep the stem anchored in the paw.
        cap=cap @ Matrix.Diagonal((.89,1,.59,1))
    return {'pan':pan, 'shiitake':cap}
