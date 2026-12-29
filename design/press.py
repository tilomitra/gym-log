# Blender 4.3, metric units. Render sample frames or a loop.
import bpy as b, math, sys, os
from mathutils import Vector as V
from math import pi,cos,sin,sqrt
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=16
s.cycles.max_bounces=3
s.cycles.use_denoising=False
s.cycles.use_adaptive_sampling=True
s.render.resolution_x=600
s.render.resolution_y=600
s.render.resolution_percentage=100
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
w=s.world=b.data.worlds.new("Studio")
w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(0.88,0.9,1,1)
w.node_tree.nodes['Background'].inputs[1].default_value=0.62
def mat(name,color,metal=0,rough=.5):
    m=b.data.materials.new(name);m.use_nodes=True
    n=m.node_tree.nodes.get('Principled BSDF')
    n.inputs['Base Color'].default_value=(*[v/255 for v in bytes.fromhex(color)],1)
    n.inputs['Roughness'].default_value=rough
    n.inputs['Metallic'].default_value=metal
    return m
clay=mat('Porcelain','807973')
shirt=mat('Slate','182E50')
pants=mat('Midnight','0C1220')
sole=mat('Outsole','525863')
gold=mat('Adjustments','FF8400',.23,.3)
grip=mat('Rubber','080809')
steel=mat('Powdercoat','101117',.58,.34)
iron=mat('Weight','12141B',.45)
pad=mat('Seat','15171C',0,.73)
chrome=mat('Chrome','858B90',.75,.26)
paper=mat('Backdrop','FFFFFF')
def finish(m,sm=True):
    ob=b.context.object;ob.data.materials.append(m)
    if sm:
        for f in ob.data.polygons:f.use_smooth=True
    return ob
def ball(loc,size,m,tilt=0):
    b.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=20,radius=1,location=loc)
    o=finish(m)
    o.scale=(size,size,size) if isinstance(size,float) else size
    o.rotation_euler[1]=tilt
    return o
def box(loc,size,m,r=.014,angle=0):
    b.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=finish(m,False)
    o.dimensions=size
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler[1]=angle
    if r:
        md=o.modifiers.new('Soft edges','BEVEL');md.width=r;md.segments=4
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o
def beam(a,z,d,m,r=.01):
    u=V(z)-V(a);o=box((V(z)+V(a))/2,(*d,u.length),m,r)
    o.rotation_euler=u.to_track_quat('Z','Y').to_euler()
    return o
def rod(a,z,d,m,r=0):
    u=V(z)-V(a)
    b.ops.mesh.primitive_cylinder_add(vertices=32, radius=d,depth=u.length,location=(V(z)+V(a))/2)
    o=finish(m)
    o.rotation_euler=u.to_track_quat('Z','Y').to_euler()
    if r:
        md=o.modifiers.new('Fillet','BEVEL');md.width=r;md.segments=3
    o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o
# Smooth loft along the segment between joints, with variable cross sections.
def loft(a,z,profile,m):
    ax=V(z)-V(a);ex=ax.normalized()
    ref=V((0,1,0));ey=ex.cross(ref).normalized();ez=ey.cross(ex)
    vv=[];ff=[];N=24
    for i,row in enumerate(profile):
        t,r,*rest=row;w=rest[0] if rest else r
        ctr=V(a)+ax*t+(ey*rest[1] if len(rest)>1 else V((0,0,0)))
        for j in range(N):
            f=j*2*pi/N;vv.append(ctr+ey*r*cos(f)+ez*w*sin(f))
            if i:
                k=i*N+j;n=i*N+(j+1)%N;ff.append((k-N,n-N,n,k))
    ff+=[tuple(reversed(range(N))),tuple(range(len(vv)-N,len(vv)))]
    mesh=b.data.meshes.new('Loft');mesh.from_pydata(vv,[],ff);mesh.materials.append(m)
    obj=b.data.objects.new('Form',mesh);s.collection.objects.link(obj)
    for f in mesh.polygons:f.use_smooth=True
    md=obj.modifiers.new('Smooth','SUBSURF');md.levels=1;md.render_levels=1
    return obj
def camera(pos,to):
    b.ops.object.camera_add(location=pos);cam=s.camera=b.context.object
    cam.rotation_euler=(V(to)-V(pos)).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO';cam.data.ortho_scale=2.42
camera((1.05,-6,2.45),(.015,0,1.01))
def light(pos,power,size):
    b.ops.object.light_add(type='AREA',location=pos)
    o=b.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size
    o.rotation_euler=(V((0,0,1))-V(pos)).to_track_quat('-Z','Y').to_euler()
light((2,-3,5),320,4)
light((-2,1,4),280,3)
light((2,3,3),160,3)
box((0,0,-.055),(80,80,.1),paper,0)
# Base, stack, sliding guides and adjustment pin
for x in [-.65,.18]:
    box((x,0,.07),(.12,.82,.095),steel,.02)
    for j in [-1,1]:box((x,j*.345,.034),(.155,.155,.067),grip,.02)
box((-.245,0,.094),(1.03,.115,.106),steel,.02)
for x in [-.79,-.415]:
    box((x,0,1.02),(.095,.13,1.95),steel,.02)
    box((x,0,.13),(.125,.166,.16),iron,.022)
box((-.14,0,1.952),(1.4,.15,.105),steel,.024)
for x in [-.695,-.515,-.605]:rod((x,0,.14),(x,0,1.94),.014,chrome)
for n in range(14):
    box((-.605,0,.185+n*.045),(.252,.217,.04),iron,.009)
    rod((-.605,-.108,.185+n*.045),(-.605,-.111,.185+n*.045),.009,grip)
# Seat, backrest
beam((-.41,0,.34),(.05,0,.34),(.08,.09),steel)
box((.105,0,.28),(.125,.115,.32),steel,.02)
box((.105,0,.412),(.09,.09,.17),chrome)
rod((.105,-.04,.347),(.105,-.108,.347),.032,gold,.006)
box((.147,0,.48),(.41,.354,.082),pad,.04,-.04)
beam((-.04,0,.28),(-.225,0,1.32),(.07,.08),steel)
box((-.114,0,.955),(.087,.321,.804),pad,.042,-.175)
beam((-.425,0,1.03),(-.17,0,1.03),(.085,.08),steel)
rod((.43,-.436,1.94),(.43,.436,1.94),.041,steel)
rod((-.605,0,1.815),(.43,0,1.815),.009,grip)
rod((-.605,-.045,1.865),(-.605,.045,1.865),.06,iron,.01)
rod((.43,-.05,1.88),(.43,.05,1.88),.078,iron,.01)
# neutral figure
loft((.079,0,.56),(-.012,0,1.155),[(0,.11,.162),(.16,.122,.163),(.29,.104,.147),(.53,.107,.154),(.71,.121,.18),(.87,.112,.202),(.945,.087,.19),(1,.06,.085)],shirt)
ball((.082,0,.613),(.133,.176,.109),pants)
rod((-.01,0,1.125),(.007,0,1.274),.063,clay)
loft((.018,0,1.206),(.018,0,1.482),[(0,.03,.048,-.04),(.08,.069,.068,-.027),(.33,.104,.092,-.003),(.62,.115,.097),(.88,.09,.082),(1,.036,.035)],clay)
for j in [-1,1]:
    hip=(.09,.09*j,.61);knee=(.515,.123*j,.565);ankle=(.563,.139*j,.106)
    loft(hip,knee,[(.34,.093),(.66,.08),(1,.071),(1.13,.04)],clay)
    loft(hip,knee,[(-.08,.076),(.08,.109),(.5,.095),(.73,.087),(.74,.087)],pants)
    loft(knee,ankle,[(-.085,.047),(0,.068),(.18,.062),(.32,.068,.055,.015),(.6,.043,.043,.01),(.88,.032),(1,.038)],clay)
    y=ankle[1]
    rod((.55,y,.205),(.564,y,.103),.039,sole,.004)
    box((.637,y,.036),(.286,.117,.047),sole,.021)
    box((.636,y,.061),(.28,.113,.052),clay,.022)
    ball((.596,y,.09),(.095,.059,.061),clay,.24)
    ball((.693,y,.069),(.081,.055,.034),clay)
    rod((.43,.371*j,1.94),(.43,.446*j,1.94),.074,iron,.008)
    rod((.43,.44*j,1.94),(.43,.455*j,1.94),.038,gold,.005)
fixed=set(b.data.objects)
def pose(t):
    for o in set(b.data.objects)-fixed:b.data.objects.remove(o,do_unlink=True)
    u=.5-.5*cos(2*pi*t)
    theta=-.217+.438*u
    x=.43+.91*sin(theta);z=1.94-.91*cos(theta)
    # The selector rod lifts only the plates above the pin.
    for n in range(6):
        h=.185+(14+n)*.045+.16*u
        box((-.605,0,h),(.252,.217,.04),iron,.009)
        rod((-.605,-.11,h),(-.605,-.126,h),.009,grip)
        if n==0:rod((-.605,-.11,h),(-.605,-.158,h),.022,gold,.004)
    for j in [-1,1]:
        y=.402*j
        beam((.43,y,1.94),(x,y,z),(.059,.055),steel,.014)
        rod((x,.422*j,z),(x,.182*j,z),.018,chrome,.004)
        rod((x,.365*j,z),(x,.199*j,z),.024,gold,.005)
        a=V((-.004,.175*j,1.084));hand=V((x,.272*j,z))
        axis=hand-a;d=axis.length;axis.normalize()
        # Analytic two-link IK with an outward, downward elbow pole.
        pole=V((0,.82*j,-.62));p=(pole-axis*axis.dot(pole)).normalized()
        shoulder_to_elbow=.31;elbow_to_grip=.344
        l=(shoulder_to_elbow**2-elbow_to_grip**2+d*d)/(2*d)
        elbow=a+l*axis+p*sqrt(max(0,shoulder_to_elbow**2-l*l))
        ball(a,.084,shirt)
        loft(a,elbow,[(0,.077),(.18,.084),(.46,.072),(.47,.071)],shirt)
        loft(a,elbow,[(.24,.061),(.5,.06),(.77,.054),(1,.048)],clay)
        ball(elbow,.047,clay)
        loft(elbow,hand,[(0,.046),(.18,.056),(.38,.05),(.76,.032),(.93,.034)],clay)
        ball(hand,(.053,.049,.06),clay,-.3)
        ball((x-.021,.24*j,z+.013),(.033,.029,.041),clay,-.35)
args=sys.argv[sys.argv.index('--')+1:]
for i in map(int,args):
    pose(i/72)
    s.render.filepath=os.path.abspath('../../scratch/frames/%03d.png'%i)
    b.ops.render.render(write_still=True)
