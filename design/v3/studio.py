"""Art only for the review prototype. Use the approved exercise rig."""
import os, sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root.parents[1]/"scratch"/"v3"
out.mkdir(parents=True,exist_ok=True)
press=(root/'press.py').read_text().split('args=sys.argv')[0]
exec(press)
def studio():
    s.render.film_transparent=True
    s.render.image_settings.color_mode='RGBA'
    s.cycles.samples=12
    for ob in s.objects:
        if ob.type=='MESH' and ob.active_material==paper:ob.hide_render=True
    def surface(m,rgb,metal=.05,rough=.49):
        n=m.node_tree.nodes.get('Principled BSDF')
        n.inputs['Base Color'].default_value=(*rgb,1)
        n.inputs['Metallic'].default_value=metal
        n.inputs['Roughness'].default_value=rough
    surface(shirt,(.76,.015,.022),.05,.54)
    surface(clay,(.66,.66,.67))
    surface(gold,(1,.015,.006),.24,.27)
    surface(steel,(.158,.173,.208),.69,.34)
    surface(pad,(.026,.03,.037))
    surface(pants,(.024,.028,.042))
    surface(iron,(.044,.05,.062),.58,.4)
    s.view_settings.look='AgX - High Contrast'
    for ob in s.objects:
        if ob.type=='LIGHT':ob.data.energy *=.65
    light((0,2,2.9),180,1.45)
    light((-1.2,-.3,1.7),65,.9)
def export(name,res,quality):
    s.render.resolution_x=s.render.resolution_y=res
    s.cycles.samples=quality
    s.render.filepath=str(out/(name+'.png'))
    b.ops.render.render(write_still=True)
def pressCam():
    s.camera.location=(2.55,-6,2.65)
    s.camera.rotation_euler=(V((.005,0,1.005))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera.data.ortho_scale=2.27
studio();pressCam()
opts=sys.argv[sys.argv.index('--')+1:]
if 'app' in opts:
    for i in range(19):
        pose(i/36)
        export('chest%02d'%i,480,6)
    __file__=str(root/'guides.py')
    exec((root/'guides.py').read_text().split('args=sys.argv')[0])
    studio()
    fixed=set(b.data.objects)
    for m in 'leg row ham shoulder curl crunch lat incline hip dip fly calf'.split():
        for i in range(19):
            scene(m,.5-.5*cos(pi*i/18))
            export(m+'%02d'%i,480,6)
elif 'loop' in opts:
    for i in range(25):
        pose(i/48);export('p%02d'%i,480,7)
else:
    pose(.34);export('press',720,24)
    __file__=str(root/'guides.py')
    exec((root/'guides.py').read_text().split('args=sys.argv')[0])
    studio()
    fixed=set(b.data.objects)
    for m in ['leg','row','lat','curl','shoulder','crunch','ham','incline','hip','dip','fly','calf']:
        scene(m,.58)
        export(m,340 if m not in ('leg','row','curl') else 480,9)
