# Use the approved mannequin, materials and studio from press.py.
from pathlib import Path
src=Path(__file__).with_name("press.py").read_text()
exec(src.split('# Base, stack')[0])
s.cycles.samples=5
s.render.resolution_x=s.render.resolution_y=384
fixed=set(b.data.objects)
def pin(a,c,r,m):
    rod(a,c,r,m,.004)
def dumb(p,j,axis):
    e=V(axis).normalized()
    pin(p-.19*e,p+.19*e,.019,chrome)
    for k in (-1,1): pin(p+k*.09*e,p+k*.185*e,.092,iron)
def solve(a,b,pole,l1,l2):
    axis=b-a;d=axis.length;axis.normalize()
    p=(pole-axis*axis.dot(pole)).normalized()
    l=(l1*l1-l2*l2+d*d)/(2*d)
    return a+l*axis+p*sqrt(max(0,l1*l1-l*l))
def scene(move,u):
    for ob in set(b.data.objects)-fixed:b.data.objects.remove(ob,do_unlink=True)
    def isM(*vals):return move in vals
    fly=isM('fly')
    tilt={'crunch':.04+.55*u,'fly':1.13,'incline':-.70,'hip':-1.15-.37*u,'leg':-.33,'dip':.05}.get(move,-.10)
    sine=sin(tilt);c=cos(tilt)
    def body(z,y=0,x=0):return base+V((z*sine+c*x,y,z*c-sine*x))
    base=V((.08,0,.612))
    if isM('calf'):base.z+=.058*u
    if isM('hip'):base=V((-.11-.465*sine,0,.607-.465*c))
    if fly:base=V((0,0,.89))
    if isM('row','lat','leg'):s.camera.location=(2,-6,2.4);target=(.29,0,1.04)
    elif isM('hip','incline'):s.camera.location=(1,-6,2.7);target=(.06,0,.8)
    elif isM('fly','shoulder','curl','dip'):s.camera.location=(5,-3,2.35);target=(.14,0,.95)
    else:s.camera.location=(1.7,-6,2.3);target=(.16,0,.93)
    s.camera.rotation_euler=(V(target)-s.camera.location).to_track_quat('-Z','Y').to_euler()
    if fly:s.camera.location=(6,-1.8,2.6);s.camera.rotation_euler=(V((.24,0,.91))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera.data.ortho_scale=2.38 if not isM('hip','incline','curl','dip','crunch','calf','ham') else 2.01
    if not fly:
        box((.12,0,.056),(.95,.102,.108),steel)
        for x in [-.29,.52]:box((x,0,.049),(.13,.71,.095),iron,.025)
        seat=(.098,0,.477) if move!='hip' else (-.29,0,.485)
        box(seat,(.387,.382,.087),pad,.038)
        box((seat[0],0,.25),(.103,.117,.4),steel)
        if isM('leg','incline','ham','shoulder','dip','curl'):
            beam(body(-.13,0,-.186),body(.66,0,-.186),(.066,.078),steel)
            box(body(.33,0,-.141),(.089,.331,.773),pad,.04,tilt)
            beam((.12,0,.18),body(0,0,-.18),(.073,.072),steel)
    if isM('row','lat'):
        tower=1.02 if move=='row' else .74
        for x in [tower-.143,tower+.143]:box((x,0,1.02),(.055,.096,2),steel)
        box((tower,0,.055),(.48,.6,.097),iron)
        box((tower,0,1.997),(.365,.136,.08),iron)
        for x in [tower-.06,tower+.06]:pin((x,0,.05),(x,0,2),.013,chrome)
        for n in range(18):
            z=.133+n*.048+(.22*u if n>11 else 0)
            box((tower,0,z),(.218,.237,.043),iron,.007)
            if n==12:pin((tower,-.12,z),(tower,-.145,z),.022,gold)
        if move=='lat':
            box((.439,0,1.987),(.76,.09,.079),steel)
            pin((.13,0,2),(.13,0,1.68-.59*u),.009,grip)
            pin((.13,-.49,1.68-.59*u),(.13,.49,1.68-.59*u),.022,iron)
            pin((.373,-.23,.744),(.373,.23,.744),.067,pad)
        else:
            x=.628-.433*u;pin((x,0,.88),(tower-.15,0,.88),.009,grip)
            pin((x,-.249,.88),(x,.249,.88),.019,steel)
            box((.99,0,.25),(.04,.55,.39),steel,.014,-.18)
    if isM('leg'):
        foot=.76+.228*u
        box((foot,0,.529),(.08,.56,.65),iron,.024)
        for y in (-.247,.247):
            pin((.42,y,.165),(1.25,y,.165),.034,chrome)
            box((foot,y,.18),(.19,.091,.113),steel)
            box((1.245,y,.107),(.097,.09,.214),steel)
            pin((foot,y,.5),(foot,1.55*y,.5),.047,chrome)
            pin((foot,y*1.15,.5),(foot,1.4*y,.5),.213,iron)
    if isM('ham','calf'):
        pin((.397,-.234,.745 if move=='ham' else base.z+.123),(.397,.234,.745 if move=='ham' else base.z+.123),.067,pad)
    if isM('hip','calf'):
        X,Z=(base.x,base.z+.148) if move=='hip' else (.398,base.z+.19)
        pin((X,-.51,Z),(X,.51,Z),.03,chrome)
        for j in [-1,1]:pin((X,j*.32,Z),(X,j*.414,Z),.199,iron)
        if move=='hip':pin((X,-.2,Z),(X,.2,Z),.075,pad)
    if isM('crunch'):
        box((-.24,0,.69),(.08,.09,1.32),steel)
        pin(body(.38,-.32,.19),body(.38,.32,.19),.073,pad)
        for j in [-1,1]:beam((-.24,j*.296,1.185),body(.38,j*.296,.19),(.043,.038),steel)
        pin((-.24,-.33,1.185),(-.24,.33,1.185),.05,iron)
    loft(body(-.055),body(.55),[(0,.11,.162),(.16,.122,.163),(.29,.104,.147),(.53,.107,.154),(.71,.121,.18),(.87,.112,.202),(.945,.087,.19),(1,.06,.085)],shirt)
    ball(base,(.133,.176,.109),pants,tilt)
    rod(body(.51),body(.656,0,.022),.063,clay)
    loft(body(.603,0,.028),body(.875,0,.028),[(0,.03,.048,-.04),(.08,.069,.068,-.027),(.33,.104,.092,-.003),(.62,.115,.097),(.88,.09,.082),(1,.036,.035)],clay)
    for j in [-1,1]:
        hip=body(0,.09*j);ankle=V((.555,.139*j,.106));rotation=0
        if move=='leg':ankle=V((foot-.134,.159*j,.49));rotation=-1.57
        if move=='row':ankle=V((.86,.14*j,.23));rotation=-1.21
        if move=='hip':ankle.x=.796
        if move=='calf':ankle.z+=.058*u;rotation=.35*u
        if fly:ankle.x=.046
        knee=solve(hip,ankle,V((1,0,1)),.43,.465)
        if move=='ham':
            knee=V((.503,.125*j,.58));rotation=-1.31+1.42*u
            ankle=knee+V((-.46*sin(rotation),0,-.46*cos(rotation)))
            if j==-1:
                p=ankle.lerp(knee,.2)+V((-.085*cos(rotation),0,.085*sin(rotation)))
                pin((p.x,-.266,p.z),(p.x,.266,p.z),.069,pad)
                beam((knee.x,-.262,knee.z),(p.x,-.262,p.z),(.046,.046),steel)
                box((.50,-.263,.303),(.061,.07,.581),steel)
                pin((.50,-.228,.58),(.50,-.31,.58),.058,gold)
        loft(hip,knee,[(.34,.093),(.66,.08),(1,.071),(1.13,.04)],clay)
        loft(hip,knee,[(-.08,.076),(.08,.109),(.5,.095),(.73,.087),(.74,.087)],pants)
        loft(knee,ankle,[(-.085,.047),(0,.068),(.18,.062),(.32,.068,.055,.015),(.6,.043,.043,.01),(.88,.032),(1,.038)],clay)
        def shoe(x,z):return ankle+V((x*cos(rotation)+z*sin(rotation),0,z*cos(rotation)-x*sin(rotation)))
        box(shoe(.064,-.07),(.273,.11,.045),sole,.022,rotation)
        box(shoe(.064,-.045),(.27,.111,.047),clay,.022,rotation)
        ball(shoe(.034,-.015),(.096,.059,.06),clay,rotation+.24)
        a=body(.473,j*.175)
        pole=V((-.37,j*.3,-1))
        if move=='curl':
            elbow=a+V((.032,j*.066,-.302));ang=-1.32+2.58*u
            hand=elbow+V((.343*cos(ang),.03*j,.343*sin(ang)))
            dumb(hand,j,(0,1,0))
        elif move=='fly':
            ang=.10+1.32*u
            elbow=a+V((.03,j*.306*sin(ang),-.306*cos(ang)))
            hand=elbow+V((.13,j*.318*sin(ang),-.318*cos(ang)))
            dumb(hand,j,(1,0,0))
        else:
            hand=V((.29,.232*j,.572))
            if move=='leg':hand=V((.165,.236*j,.534))
            if move=='lat':hand=V((.13,.378*j,1.68-.59*u));pole=V((-.3,j,-1))
            if move=='row':hand=V((.628-.433*u,.199*j,.88))
            if move=='crunch':hand=body(.385,j*.208,.251)
            if move=='hip':hand=body(0,j*.238,.15)
            if move=='calf':hand=V((X,j*.207,Z))
            if move=='dip':
                hand=V((.133,j*.273,.78-.318*u))
                pin((-.09,j*.273,hand.z),(.258,j*.273,hand.z),.027,iron)
                box((-.09,j*.273,.43),(.078,.073,.74),steel)
                pin((-.09,j*.273,.13),(-.09,j*.273,hand.z),.029,chrome)
            if move in ('incline','shoulder'):
                hand=V((.125,.285*j,1.21+.357*u)) if move=='incline' else V((.102,.323*j,1.29+.407*u))
                pole=V((-.36,j*.96,-.96))
                pivot=V((-.52,j*.448,1.29))
                beam((-.52,j*.448,.05),pivot,(.07,.069),steel)
                beam(pivot,(hand.x,j*.448,hand.z),(.056,.056),steel)
                pin((hand.x,j*.461,hand.z),(hand.x,j*.185,hand.z),.025,iron)
                pin((hand.x,j*.384,hand.z),(hand.x,j*.23,hand.z),.026,gold)
                pin(pivot,pivot+V((0,.114*j,0)),.104,iron)
            elbow=solve(a,hand,pole,.31,.344)
        ball(a,.084,shirt)
        loft(a,elbow,[(0,.077),(.18,.084),(.46,.072),(.47,.071)],shirt)
        loft(a,elbow,[(.24,.061),(.5,.06),(.77,.054),(1,.048)],clay)
        ball(elbow,.047,clay)
        loft(elbow,hand,[(0,.046),(.18,.056),(.38,.05),(.76,.032),(.93,.034)],clay)
        ball(hand,(.053,.049,.06),clay,-.3)
args=sys.argv[sys.argv.index('--')+1:]
for i in map(int,args):
    for move in 'leg row ham shoulder curl crunch lat incline hip dip fly calf'.split():
        scene(move,.5-.5*cos(pi*i/18))
        s.render.filepath=os.path.abspath('../scratch/poses/%s%02d.png'%(move,i))
        b.ops.render.render(write_still=True)
