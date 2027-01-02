"""Bodyweight holds. Coordinates in metres, facing +X, anatomical right at -Y."""
from pathlib import Path
exec(Path(__file__).with_name('guides.py').read_text().split('args=sys.argv')[0])
from mathutils import Matrix

stretches='stretchfold stretchquad stretchsquat stretchhip stretchdog stretchcat stretchthread stretchbutterfly stretchwide stretchfour stretchchild'.split()
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
THIGH,SHIN=.43,.465
UPPER,FOREARM,PALM=.31,.27,.074
ANKLE=.0925
KNEE=.067

def pitch(angle):
    return Matrix.Rotation(angle,3,'Y')

def axes(forward,up):
    side=up.cross(forward).normalized()
    return Matrix((side.cross(up).normalized(),side,up.normalized())).transposed()

def orient(obj,rotation):
    obj.rotation_euler=rotation.to_euler()
    return obj

def shoe(ankle,rot):
    def at(x,z):return ankle+rot@V((x,0,z))
    orient(box(at(.064,-.07),(.273,.11,.045),sole,.022),rot)
    orient(box(at(.064,-.045),(.27,.111,.047),clay,.022),rot)
    orient(ball(at(.034,-.015),(.096,.059,.06),clay),rot@pitch(.24))

def leg(hip,knee,ankle,rot,kneeling=False):
    loft(hip,knee,[(.34,.093),(.66,.08),(1,.071),(1.13,.04)],clay)
    loft(hip,knee,[(-.08,.076),(.08,.109),(.5,.095),(.73,.087),(.74,.087)],pants)
    ball(knee,KNEE,clay)
    # Keep the calf on the back of the shin, even if the leg turns out.
    calf=loft(V(),SHIN*Z,[(-.085,.047),(0,.068),(.18,.062),(.32,.068,.055,.015),
                          (.6,.043,.043,.01),(.88,.032),(1,.038)],clay)
    calf.location=knee
    orient(calf,axes(-Z if kneeling else rot@X,ankle-knee))
    shoe(ankle,rot)

def arm(a,wrist,pole,fingers=None,normal=None):
    # Resolve the wrist separately for a planted palm. For closed grips
    # solve all the way to the grip centre, as in guides.py.
    length=FOREARM if fingers is not None else FOREARM+PALM
    elbow=solve(a,wrist,pole,UPPER,length)
    ball(a,.084,shirt)
    loft(a,elbow,[(0,.077),(.18,.084),(.46,.072),(.47,.071)],shirt)
    loft(a,elbow,[(.24,.061),(.5,.06),(.77,.054),(1,.048)],clay)
    ball(elbow,.047,clay)
    loft(elbow,wrist,[(0,.046),(.23,.056),(.48,.05),(.87,.032),(1,.032)],clay)
    if fingers is None:
        ball(wrist,(.053,.049,.06),clay,-.3)
    else:
        ball(wrist,.032,clay)
        rot=axes(fingers,normal)
        center=wrist+rot@X*PALM
        orient(ball(center,(.088,.047,.032),clay),rot)
        # Smooth transition from the wrist to the heel of the palm.
        orient(ball(wrist+rot@X*.032,(.052,.042,.032),clay),rot)

def trunk(base,tilt,bend=0,twist=0,head=None,roll=0,seated=False):
    # Bend the shirt rings along a constant-length arc. The shoulder
    # and neck frames follow its tangent and the local rib cage rotation.
    def frame(h):
        t=h/.473
        angle=tilt+bend*(2*t-1)
        if abs(bend)<1e-6:
            center=base+pitch(tilt)@Z*h
        else:
            center=base+V((cos(tilt-bend)-cos(angle),0,sin(angle)-sin(tilt-bend)))*(.473/(2*bend))
        return center,pitch(angle)@Matrix.Rotation(twist*min(1,max(0,t)),3,'Z')
    top=loft(-.055*Z,.55*Z,[(0,.11,.162),(.16,.122,.163),(.29,.104,.147),(.53,.107,.154),
                            (.71,.121,.18),(.87,.112,.202),(.945,.087,.19),(1,.06,.085)],shirt)
    for v in top.data.vertices:
        x,y,h=v.co
        if seated and h<0:h=-.015
        center,rot=frame(h)
        v.co=center+rot@V((x,y,0))
    orient(ball(base,(.133,.176,.109),pants),pitch(0 if seated else tilt-bend))
    center,rot=frame(.473)
    neck,_=frame(.54)
    face=rot if head is None else pitch(head)@Matrix.Rotation(roll,3,'Z')
    origin=neck+face@V((.028,0,.063))
    rod(center+rot@Z*.034,origin+face@Z*.055,.063,clay)
    skull=loft(V(),.272*Z,[(0,.03,.048,-.04),(.08,.069,.068,-.027),(.33,.104,.092,-.003),
                            (.62,.115,.097),(.88,.09,.082),(1,.036,.035)],clay)
    skull.location=origin
    orient(skull,face)
    return {j:center+rot@Y*(.175*j) for j in (-1,1)}

def kneel(hip,knee,y):
    dz=.0475-KNEE
    ankle=V((knee.x-sqrt(SHIN**2-(knee.y-y)**2-dz**2),y,.0475))
    leg(hip,knee,ankle,axes(ankle-knee,-Z),True)

def stretch(move,u):
    for ob in set(b.data.objects)-fixed:b.data.objects.remove(ob,do_unlink=True)
    sides=(-1,1)
    def hip(j):return base+.09*j*Y
    def stand(j,y,yaw=0):
        ankle=V((0,y*j,ANKLE))
        knee=solve(hip(j),ankle,V((cos(yaw),j*sin(yaw),.2)),THIGH,SHIN)
        leg(hip(j),knee,ankle,Matrix.Rotation(j*yaw,3,'Z'))
    def plant(j,x,y,pole=None):
        arm(shoulders[j],V((x,y,.032)),pole if pole is not None else V((-1,j*.38,.3)),X,-Z)

    if move=='stretchfold':
        tilt=.72+.86*u
        x=-.14-.095*u
        base=V((x,0,ANKLE+sqrt((.875-.007*u)**2-x*x-.033**2)))
        shoulders=trunk(base,tilt,head=tilt+.12)
        for j in sides:
            stand(j,.123)
            reach=pitch(tilt+.60+.68*u)@(-Z)
            a=shoulders[j]
            arm(a,a+reach*sqrt(.6539**2-.136**2)-Y*(.136*j),j*Y)

    elif move=='stretchquad':
        base=V((0,-.074,.981))
        shoulders=trunk(base,.045)
        stand(1,0)
        knee=hip(-1)-pitch(-.06+.10*u)@Z*sqrt(THIGH**2-.029**2)+.029*Y
        ankle=knee+pitch(-.72+.286*u)@Z*SHIN
        leg(hip(-1),knee,ankle,pitch(2.24+.24*u))
        arm(shoulders[-1],ankle-.073*Y,V((-1,-.4,.2)))
        a=shoulders[1]
        arm(a,a+V((.18,.48,-.39)),V((-.5,.1,-1)))

    elif move=='stretchsquat':
        base=V((-.132-.014*u,0,.406-.05*u))
        tilt=.42+.09*u
        shoulders=trunk(base,tilt,head=.18)
        for j in sides:
            stand(j,.31,.82)
            wrist=base+pitch(tilt)@V((.217,j*.028,.324+.084*u+.025*sin(pi*u)))
            arm(shoulders[j],wrist,V((.48-.49*u,j,-1)),Z,j*Y)

    elif move=='stretchhip':
        x=.03+.15*u
        base=V((x,0,KNEE+sqrt(THIGH**2-x*x)))
        shoulders=trunk(base,.025-.07*u)
        kneel(hip(-1),V((0,-.09,KNEE)),-.09)
        ankle=V((.605,.115,ANKLE))
        knee=solve(hip(1),ankle,X+Z,THIGH,SHIN)
        leg(hip(1),knee,ankle,pitch(0))
        arm(shoulders[-1],shoulders[-1]+pitch(.18-.30*u)@V((0,-.136+.064*u,.636+.012*u)),V((-.6,-1,0)))
        arm(shoulders[1],knee+V((-.105,.025,.101)),V((-.5,1,-.4)))

    elif move=='stretchdog':
        foot=ANKLE*Z
        palm=V((1.355,0,.032))
        base=solve(foot,palm,Z,.857+.036*u,1.05)
        tilt=math.atan2(palm.x-base.x,palm.z-base.z)-.055*(1-u)
        shoulders=trunk(base,tilt,head=tilt-.08+.16*u)
        for j in sides:
            stand(j,.122)
            plant(j,palm.x,.205*j,V((0,j,1)))

    elif move=='stretchcat':
        base=V((0,0,KNEE+THIGH))
        bend=-.61+1.32*u
        chord=.473*(sin(bend)/bend if bend else 1)
        shoulders=trunk(base,math.acos(.113/chord),bend,head=.51+2.42*u)
        for j in sides:
            kneel(hip(j),hip(j)-THIGH*Z,.09*j)
            plant(j,.443,.187*j)

    elif move=='stretchthread':
        base=V((0,0,KNEE+THIGH))
        tilt=1.88+.296*u
        shoulders=trunk(base,tilt,twist=.74+.804*u,head=1.89+.10*u,roll=1.57)
        for j in sides:kneel(hip(j),hip(j)-THIGH*Z,.09*j)
        plant(1,.795,.314,V((-.2,1,.2)))
        # The back of the hand glides along the floor as the ribs turn.
        a=shoulders[-1]
        elbow=a+V((0,sqrt(UPPER**2-(a.z-.07)**2),.07-a.z))
        wrist=elbow+V((.046,sqrt(FOREARM**2-.046**2-.038**2),-.038))
        arm(a,wrist,elbow-a,wrist-elbow,Z)

    elif move=='stretchbutterfly':
        tilt=.12+.76*u
        base=V((0,0,.109))
        shoulders=trunk(base,tilt,head=tilt+.19,seated=True)
        for j in sides:
            ankle=V((.4,j*ANKLE,.059))
            knee=solve(hip(j),ankle,V((0,j,.39-.27*u)),THIGH,SHIN)
            leg(hip(j),knee,ankle,axes(X,j*Y))
            arm(shoulders[j],ankle+V((.033,j*.018,.096)),V((-.6,j,-.6)))

    elif move=='stretchwide':
        tilt=.63+.64*u
        base=V((0,0,.109))
        shoulders=trunk(base,tilt,head=tilt+.09,seated=True)
        for j in sides:
            direction=V((cos(1.01),j*sin(1.01),0))
            ankle=hip(j)+direction*.893-.0365*Z
            knee=solve(hip(j),ankle,Z,THIGH,SHIN)
            leg(hip(j),knee,ankle,axes(Z,-direction))
            # Walk each palm ahead twice. Both the lift and the forward
            # motion ease to zero velocity before each planted interval.
            x=.60
            lift=0
            for start,end,step in ((0,.419,.15),(.485,.904,.19)):
                t=max(0,min(1,(math.acos(1-2*u)/pi-start-(.096 if j==1 else 0))/(end-start)))
                x+=step*(.5-.5*cos(pi*t))
                lift+=.026*sin(pi*t)**2
            arm(shoulders[j],V((x,.175*j,.032+lift)),V((-.3,j,-.46)),X,-Z)

    elif move=='stretchfour':
        base=V((0,0,.133))
        shoulders=trunk(base,-pi/2,head=-1.57-.24)
        thigh=pitch(-.25-.20*u)
        knee=hip(1)+thigh@Z*sqrt(THIGH**2-.041**2)+Y*.041
        ankle=knee+pitch(1.62+.035*u)@Z*SHIN
        leg(hip(1),knee,ankle,pitch(-1.36+.035*u))
        cross=knee+thigh@V((-.111-.014*u,.071,-.060))
        opened=solve(hip(-1),cross,V((-.18,-1,.52)),THIGH,SHIN)
        leg(hip(-1),opened,cross,axes(-X,opened-cross))
        for j in sides:
            # Reach around either side of the left thigh. The right elbow
            # threads between the thighs, below the crossed shin.
            wrist=hip(1).lerp(knee,.565)+thigh@V((.09,j*.142,0))
            pole=V((0,1,.54-.38*u)) if j<0 else V((.2,1,-.2))
            arm(shoulders[j]+.056*Z,wrist,pole,-j*Y,thigh@V((-1,-j*.42,0)))

    elif move=='stretchchild':
        z=.316-.052*u
        base=V((-sqrt(THIGH**2-.188**2-(z-KNEE)**2),0,z))
        shoulders=trunk(base,1.805-.023*u,head=1.68-.045*u)
        for j in sides:
            y=.278*j
            knee=V((0,y,KNEE))
            kneel(hip(j),knee,j*.094)
            plant(j,.69,.215*j,V((0,j,.28)))

    direction,target,scale=cameras[move]
    # Work in floor coordinates above, then put the rig on the paper.
    for ob in set(b.data.objects)-fixed:ob.location.z-=.005
    target=V(target)-.005*Z
    s.camera.location=V(target)+V(direction)
    s.camera.rotation_euler=(-V(direction)).to_track_quat('-Z','Y').to_euler()
    s.camera.data.ortho_scale=scale

# Eye offset, centre and orthographic span. Keep the framing fixed through a hold.
cameras={
    'stretchfold':((2.5,-6,1.9),(.04,0,.79),1.94),
    'stretchquad':((2,-6,1.5),(-.09,0,.92),2.13),
    'stretchsquat':((6,-3.4,1.8),(.07,0,.55),1.47),
    'stretchhip':((2.6,-6,1.6),(.08,0,.805),1.91),
    'stretchdog':((2,-6,2),(.72,0,.385),1.92),
    'stretchcat':((2,-6,1.85),(.074,0,.40),1.78),
    'stretchthread':((5,3.4,5),(.133,.09,.105),1.405),
    'stretchbutterfly':((6,-3,2.9),(.205,0,.415),1.29),
    'stretchwide':((6,-2.2,3.6),(.445,0,.19),2.18),
    'stretchfour':((2,6,8.7),(-.18,.032,.35),1.59),
    'stretchchild':((2,-6,2.5),(.117,0,.177),1.91),
}
