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
# An Olympic bar across the body, centered on c.
def barbell(c,plate=.19):
    def at(y):return V((c[0],y,c[2]))
    pin(at(-.925),at(.925),.018,chrome)
    for side in (-1,1):
        pin(at(.59*side),at(.91*side),.035,steel)
        pin(at(.62*side),at(.716*side),plate,iron)
        pin(at(.71*side),at(.736*side),.066,gold)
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
    if isM('rdl'):tilt=.04+1.07*u
    if isM('hack'):tilt=-.69
    if isM('bench','barbench'):tilt=-pi/2
    if isM('lateral','hammer','overhead'):tilt=0
    if isM('squat'):tilt=.07+.62*u
    if isM('deadlift'):
        # The knees open first so the bar stays close without passing through them.
        k=min(1,u/.62);k=k*k*(3-2*k);rise=u*u*(3-2*u)
        tilt=1.24-.12*k-1.1*rise
        hipX=-.37+.355*rise;reach=.68+.208*k
    if isM('bentrow'):tilt=1.02
    if isM('chestrow'):tilt=.92
    if isM('split'):tilt=.03+.1*u
    sine=sin(tilt);c=cos(tilt)
    def body(z,y=0,x=0):return base+V((z*sine+c*x,y,z*c-sine*x))
    base=V((.08,0,.612))
    if isM('calf'):base.z+=.058*u
    if isM('hip'):base=V((-.11-.465*sine,0,.607-.465*c))
    if isM('bench','barbench'):base=V((.25,0,.576))
    if isM('lateral','hammer','overhead'):base=V((0,0,.983))
    if isM('squat'):base=V((-.02-.24*u,0,.985-.415*u))
    if isM('deadlift'):base=V((hipX,0,.106+sqrt(reach**2-hipX**2)))
    if isM('bentrow'):base=V((-.27,0,.915))
    if isM('chestrow'):base=V((-.23,0,.80))
    if isM('split'):base=V((-.07,0,.89-.33*u))
    if isM('hack'):base=V((-.27,0,.865))-V((sine,0,c))*.39*u
    if isM('rdl'):
        # Keep both feet fixed while the hips travel back over soft knees.
        kneeX=.042-.061*u
        hipX=-.018-.275*u
        base=V((hipX,0,.106+sqrt(.465**2-kneeX**2)+sqrt(.43**2-(kneeX-hipX)**2)))
    if fly:base=V((0,0,.89))
    if isM('bench'):s.camera.location=(3,-5,3.2);target=(.08,0,.67)
    elif isM('hack'):s.camera.location=(2.4,-6,2.55);target=(-.14,0,.81)
    elif isM('lateral','hammer'):s.camera.location=(6,-2.8,2.25);target=(.07,0,.95)
    elif isM('rdl'):s.camera.location=(3.1,-6,2.3);target=(.06,0,.96)
    elif isM('barbench'):s.camera.location=(3.4,-5,3);target=(-.03,0,.68)
    elif isM('squat'):s.camera.location=(4.2,-5,2.3);target=(-.02,0,.91)
    elif isM('overhead'):s.camera.location=(4.6,-4.6,2.2);target=(.04,0,1.13)
    elif isM('deadlift','bentrow'):s.camera.location=(3.4,-6,2.3);target=(.02,0,.86)
    elif isM('chestrow'):s.camera.location=(2.2,-6,2.3);target=(-.05,0,.8)
    elif isM('split'):s.camera.location=(2.6,-6,2.2);target=(-.06,0,.9)
    elif isM('extension'):s.camera.location=(2.3,-6,2.2);target=(.37,0,.775)
    elif isM('row','lat','leg'):s.camera.location=(2,-6,2.4);target=(.29,0,1.04)
    elif isM('hip','incline'):s.camera.location=(1,-6,2.7);target=(.06,0,.8)
    elif isM('fly','shoulder','curl','dip'):s.camera.location=(5,-3,2.35);target=(.14,0,.95)
    else:s.camera.location=(1.7,-6,2.3);target=(.16,0,.93)
    s.camera.rotation_euler=(V(target)-s.camera.location).to_track_quat('-Z','Y').to_euler()
    if fly:s.camera.location=(6,-1.8,2.6);s.camera.rotation_euler=(V((.24,0,.91))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera.data.ortho_scale=2.38 if not isM('hip','incline','curl','dip','crunch','calf','ham') else 2.01
    if isM('rdl','lateral','hammer'):s.camera.data.ortho_scale=2.12
    if isM('bench','extension'):s.camera.data.ortho_scale=1.84
    if isM('squat','deadlift','bentrow','barbench'):s.camera.data.ortho_scale=2.2
    if isM('overhead'):s.camera.data.ortho_scale=2.66
    if isM('chestrow','split'):s.camera.data.ortho_scale=2.06
    if isM('hack'):
        s.camera.data.ortho_scale=2.29
        box((-.23,0,.046),(1.98,.12,.085),steel)
        box((.565,0,.296),(.62,.64,.079),iron,.018,tilt)
        box(body(.27,0,-.15),(.085,.34,.79),pad,.035,tilt)
        for side in (-1,1):
            y=.19*side
            rail=body(0,y,-.248)
            along=V((sine,0,c))
            bottom=rail-along*((rail.z-.06)/c)
            top=bottom+along*1.97
            pin(bottom,top,.032,chrome)
            beam(top,(top.x,y,.043),(.063,.063),steel)
            if side == 1:
                for x in (top.x,bottom.x):box((x,0,.046),(.106,.56,.087),iron)
            beam(bottom,(.59,y,.28),(.08,.08),steel)
            box(body(.26,y,-.24),(.11,.106,.65),steel,.018,tilt)
            box(body(.596,y,-.004),(.46,.13,.09),pad,.025,tilt)
            pin(body(.34,y,-.235),body(.34,side*.56,-.235),.032,chrome)
            pin(body(.34,side*.30,-.235),body(.34,side*.407,-.235),.18,iron)
            pin(body(.60,y,.18),body(.44,y,.317),.021,grip)
            pin(body(.6,y,.18),body(.6,side*.214,.18),.024,gold)
    elif isM('bench','barbench'):
        box((-.102,0,.419),(1.23,.305,.093),pad,.034)
        beam((-.62,0,.329),(.43,0,.329),(.08,.08),steel)
        for x in (-.546,.356):
            box((x,0,.19),(.09,.082,.34),steel)
            box((x,0,.039),(.095,.55 if move=='bench' or x>0 else 1.02,.072),iron)
        if isM('barbench'):
            for y in (-.45,.45):
                beam((-.546,y,.05),(-.546,y,1.17),(.066,.06),steel)
                box((-.505,y,1.03),(.12,.05,.03),iron,.008)
                box((-.452,y,1.052),(.018,.05,.07),iron,.006)
    elif isM('chestrow'):
        # The chest rests on the high side of the bench, so nothing loads the lower back.
        box(body(.33,0,.178),(.085,.29,.66),pad,.035,tilt)
        beam(body(.05,0,.25),body(.6,0,.25),(.07,.066),steel)
        beam(body(.34,0,.26),(.13,0,.09),(.074,.074),steel)
        beam((-.34,0,.056),(.52,0,.056),(.102,.1),steel)
        for x in (-.32,.5):box((x,0,.045),(.1,.5,.082),iron,.02)
    elif not isM('fly','lateral','hammer','rdl','squat','deadlift','bentrow','overhead','split'):
        box((.12,0,.056),(.95,.102,.108),steel)
        for x in [-.29,.52]:box((x,0,.049),(.13,.71,.095),iron,.025)
        seat=(.098,0,.477) if move!='hip' else (-.29,0,.485)
        box(seat,(.387,.382,.087),pad,.038)
        box((seat[0],0,.25),(.103,.117,.4),steel)
        if isM('leg','incline','ham','extension','shoulder','dip','curl'):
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
        if isM('rdl','hammer','lateral','overhead','deadlift','bentrow'):ankle=V((0,.125*j,.106))
        if isM('squat'):ankle=V((0,.17*j,.106))
        if isM('chestrow'):ankle=V((-.62,.15*j,.106))
        if isM('split'):
            ankle=V((.34,-.1,.106)) if j==-1 else V((-.52,.1,.205))
            rotation=0 if j==-1 else .72
        if isM('bench','barbench'):ankle=V((.691,.238*j,.106))
        if isM('hack'):ankle=V((.426,.148*j,.352));rotation=tilt
        knee=solve(hip,ankle,V((1,0,1)),.43,.465)
        if isM('split') and j==1:knee=solve(hip,ankle,V((1,0,-.6)),.43,.465)
        if isM('squat'):knee=solve(hip,ankle,V((1,.42*j,.3)),.43,.465)
        if isM('rdl'):knee=V((kneeX,.115*j,.106+sqrt(.465**2-kneeX**2)))
        if isM('ham','extension'):
            knee=V((.503,.125*j,.58))
            rotation=-1.31+1.42*u if move=='ham' else .025-1.535*u
            ankle=knee+V((-.46*sin(rotation),0,-.46*cos(rotation)))
            if j==-1:
                p=ankle.lerp(knee,.2)+V((-.085*cos(rotation),0,.085*sin(rotation)))*(1 if move=='ham' else -1)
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
        elif move=='hammer':
            elbow=a+V((.025,j*.09,-.294));ang=-1.36+2.53*u
            hand=elbow+V((.343*cos(ang),.028*j,.343*sin(ang)))
            dumb(hand,j,(-sin(ang),0,cos(ang)))
        elif move=='lateral':
            ang=.105+1.43*u
            elbow=a+V((.024,j*.309*sin(ang),-.309*cos(ang)))
            hand=elbow+V((.124,j*.32*sin(ang),-.32*cos(ang)))
            dumb(hand,j,(1,0,0))
        elif move=='rdl':
            barX=.15-.059*u+.055*sin(pi*u)
            hand=V((barX,.262*j,a.z-sqrt(.654**2-(a.x-barX)**2-.087**2)))
            elbow=a.lerp(hand,.31/.654)
            if j==-1:
                def bar(y):return V((barX,y,hand.z))
                pin(bar(-.925),bar(.925),.018,chrome)
                for side in (-1,1):
                    pin(bar(.59*side),bar(.91*side),.035,steel)
                    pin(bar(.62*side),bar(.716*side),.182,iron)
                    pin(bar(.71*side),bar(.736*side),.066,gold)
        elif move in ('squat','deadlift','bentrow','overhead','barbench'):
            pole=V((-.35,j*.4,-1))
            if move=='squat':
                grab=body(.515,0,-.135)
                y=.36
            elif move=='deadlift':
                y=.262
                x=.12
                grab=V((x,0,a.z-sqrt(.652**2-(a.x-x)**2-(y-.175)**2)))
            elif move=='bentrow':
                y=.27
                grab=V((a.x-.03,0,a.z-.63)).lerp(body(.2,0,.165),u)
                pole=V((-1,j*.3,.25))
            elif move=='overhead':
                y=.27
                # Clear the chin first, then finish over the shoulders.
                t=max(0,(u-.55)/.45)
                grab=V((.2-.17*t*t*(3-2*t),0,a.z+.05+.575*u))
                pole=V((.35,j*.5,-1))
            else:
                y=.33
                grab=V((a.x+.13-.12*u,0,a.z+.175+.435*u))
                pole=V((.45,j,-.7))
            hand=V((grab.x,j*y,grab.z))
            elbow=solve(a,hand,pole,.31,.344)
            if j==-1:barbell(grab,.205 if move=='deadlift' else .19)
        elif move=='chestrow':
            hand=V((a.x+.02,j*.235,a.z-.625)).lerp(body(.19,j*.29,.06),u)
            elbow=solve(a,hand,V((-1,j*.25,.35)),.31,.344)
            dumb(hand,j,(1,0,0))
        elif move=='split':
            hand=a+V((.02,j*.105,-.635))
            elbow=solve(a,hand,V((-1,j*.2,0)),.31,.344)
            dumb(hand,j,(1,0,0))
        elif move=='fly':
            ang=.10+1.32*u
            elbow=a+V((.03,j*.306*sin(ang),-.306*cos(ang)))
            hand=elbow+V((.13,j*.318*sin(ang),-.318*cos(ang)))
            dumb(hand,j,(1,0,0))
        else:
            hand=V((.29,.232*j,.572))
            if move=='hack':hand=body(.509,.19*j,.258);pole=V((.5,j,-1))
            if move=='bench':
                hand=V((a.x+.15-.15*u,j*(.436-.196*u),a.z+.29+.355*u))
                pole=V((.61,j,-.55))
                dumb(hand,j,(0,1,0))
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
guides='leg row ham shoulder curl crunch lat incline hip dip fly calf hack rdl extension bench lateral hammer squat deadlift barbench bentrow chestrow overhead split'.split()
args=sys.argv[sys.argv.index('--')+1:]
for i in map(int,args):
    for move in guides:
        scene(move,.5-.5*cos(pi*i/18))
        s.render.filepath=os.path.abspath('../scratch/poses/%s%02d.png'%(move,i))
        b.ops.render.render(write_still=True)
