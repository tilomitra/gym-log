"""Cast-metal milestone plate with a machined rim."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root.parents[1]/"scratch"/"v3"
exec((root/'press.py').read_text().split('camera((1.05')[0])
s.render.film_transparent=True
s.render.image_settings.color_mode='RGBA'
s.render.resolution_x=s.render.resolution_y=680
s.cycles.samples=22
s.view_settings.look='AgX - Very High Contrast'
red=mat('Lacquer','CD0403',.58,.21)
dark=mat('Black chrome','101113',.88,.18)
metal=mat('Nickel','ADAFB1',.85,.27)
graph=mat('Carbon','0A0A0B',.52,.39)
bright=mat('Mirror','EEEEEE',.78,.21)
def disc(r,y,h,m,f=.016):
    b.ops.mesh.primitive_cylinder_add(vertices=192,radius=r,depth=h,location=(0,y,0),rotation=(pi/2,0,0))
    ob=finish(m);md=ob.modifiers.new('Rim','BEVEL');md.width=f;md.segments=5;ob.modifiers.new('Normal','WEIGHTED_NORMAL')
def ring(r,y,d,m):
    b.ops.mesh.primitive_torus_add(major_segments=192,minor_segments=20,major_radius=r,minor_radius=d,location=(0,y,0),rotation=(pi/2,0,0))
    finish(m)
disc(.97,0,.255,dark,.058)
disc(1,-.016,.162,metal,.031)
disc(1.008,-.028,.083,red,.013)
disc(.972,-.134,.137,bright,.042)
disc(.922,-.20,.043,graph)
ring(.93,-.212,.018,dark)
ring(.89,-.218,.011,metal)
disc(.723,-.227,.053,dark)
ring(.735,-.244,.02,red)
ring(.682,-.248,.016,bright)
for i in range(88):
    a=i*pi/44
    x=sin(a)*.807;z=cos(a)*.807
    box((x,-.225,z),(.016,.018,.08 if i%4==0 else .041),bright if i%4==0 else steel,.005,a)
for j in (-1,1):
    box((.353*j,-.304,0),(.14,.127,.712),bright,.042)
    box((.51*j,-.303,0),(.106,.101,.404),bright,.034)
box((0,-.305,0),(.60,.107,.131),bright,.03)
for ob in list(s.objects):
    ob.location=V((ob.location.x*.902-ob.location.z*.431,ob.location.y,ob.location.x*.431+ob.location.z*.902))
    ob.rotation_euler.rotate_axis('Y',-.445) if ob.type=='MESH' and ob.name.startswith('Cube') else None
camera((2.55,-6,1.64),(0,-.13,0))
s.camera.data.ortho_scale=2.13
w.node_tree.nodes['Background'].inputs[1].default_value=.35
def key(pos,power,width,height,c):
    b.ops.object.light_add(type='AREA',location=pos)
    ob=b.context.object;ob.data.energy=power;ob.data.shape='RECTANGLE';ob.data.size=width;ob.data.size_y=height;ob.data.color=c
    ob.rotation_euler=(-V(pos)).to_track_quat('-Z','Y').to_euler()
key((-2,-2,3),240,1.7,3,(1,1,1))
key((-4,-1,-1),340,1.5,1,(.78,.84,1))
key((2,1,1.5),510,1,4,(1,.034,.012))
key((3,-1,-2),160,.8,4,(1,1,1))
key((0,-3,-1),75,.5,2,(1,1,1))
if '--' in sys.argv and 'app' in sys.argv[sys.argv.index('--')+1:]:
    s.render.resolution_x=s.render.resolution_y=1024
    s.cycles.samples=40
    s.cycles.use_denoising=True
    s.cycles.filter_width=1.15
    out=root.parent/'GymLog/Resources'
s.render.filepath=str(out/'award.png')
b.ops.render.render(write_still=True)
