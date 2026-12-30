"""Render the black dumbbell rack for the workout header with Blender 4.3."""
import bpy as b
import sys
from pathlib import Path
app = "--" in sys.argv and "app" in sys.argv[sys.argv.index("--")+1:]
from math import pi
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=48
s.cycles.use_denoising=False
s.cycles.max_bounces=3
s.render.resolution_x=1060
s.render.resolution_y=600
s.render.resolution_percentage=100
s.view_settings.look='AgX - Very High Contrast'
w=s.world=b.data.worlds.new("Studio")
w.use_nodes=True
w.node_tree.nodes['Background'].inputs['Strength'].default_value=.18
def material(name,v,m,r):
    mat=b.data.materials.new(name)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    bs=nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(v,v,v*1.02,1)
    bs.inputs['Metallic'].default_value=m
    bs.inputs['Roughness'].default_value=r
    if name in ['rubber','grip']:
        n=nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value=128
        bump=nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.5
        bump.inputs['Distance'].default_value=.012
        mat.node_tree.links.new(n.outputs['Fac'],bump.inputs['Height'])
        mat.node_tree.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
    return mat
rubber=material('rubber',.044,.1,.47)
band=material('band',.023,.19,.28)
chrome=material('grip',.4,.91,.26)
ink=material('ink',.42,.28,.37)
def cylinder(x,y,r,depth,mat,bevel=.014):
    b.ops.mesh.primitive_cylinder_add(vertices=128,radius=r,depth=depth,location=(x,y,0),rotation=(pi/2,0,0))
    o=b.context.object
    o.data.materials.append(mat)
    for f in o.data.polygons:f.use_smooth=True
    m=o.modifiers.new('Bevel','BEVEL');m.width=bevel;m.segments=6
    o.modifiers.new('Normals','WEIGHTED_NORMAL')
for i in range(-4,4):
    x=i*1.075
    cylinder(x,0,.112,1.15,chrome)
    for j in [-1,1]:
        cylinder(x,.769*j,.504,.59,rubber,.065)
        cylinder(x,.459*j,.167,.072,band)
        cylinder(x,.41*j,.122,.035,chrome,.006)
        cylinder(x,1.07*j,.407,.024,band,.01)
        cylinder(x,1.08*j,.378,.022,rubber,.009)
        cylinder(x,.77*j,.509,.032,band,.006)
    for label,size,z in [(str(30+5*i),.364,.042),('L B',.084,-.16)]:
        b.ops.object.text_add(location=(x,-1.095,z),rotation=(pi/2,0,0))
        t=b.context.object.data;t.align_x='CENTER';t.align_y='CENTER';t.body=label;t.size=size
        t.offset=.001 if app and label=="L B" else .004;t.extrude=.002;t.materials.append(ink)
def light(pos,target,energy,size,width,color=(1,1,1)):
    b.ops.object.light_add(type='AREA',location=pos)
    o=b.context.object;o.data.energy=energy;o.data.shape='RECTANGLE';o.data.size=size;o.data.size_y=width;o.data.color=color
    o.rotation_euler=(Vector(target)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
light((-1,2,3),(0,0,0),435,4,.52)
light((3,-2,2),(0,0,0),180,2,.55)
light((.9,-2.7,0),(0,-1,0),35,1.7,1.5)
light((-2,-.1,1),(0,0,0),210,2,.32,(1,.035,.02))
focus=Vector((-1.23,-.57,-.72))
b.ops.object.camera_add(location=focus+Vector((3.8,-5,4.9)))
cam=s.camera=b.context.object
cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=92
cam.data.dof.use_dof=True
cam.data.dof.focus_distance=(cam.location-Vector((0,-1,0))).length
cam.data.dof.aperture_fstop=.65
if app:
    # The full-bleed dark header crops this wide image to fill its height.
    cam.data.dof.use_dof=False
    s.render.resolution_x=2544
    s.render.resolution_y=1440
    s.cycles.filter_width=1.15
    s.cycles.use_denoising=True
    s.render.filepath=str(Path(__file__).resolve().parents[1]/'GymLog/Resources/cover.png')
else:
    s.render.filepath=b.path.abspath('cover.png')
b.ops.render.render(write_still=True)
