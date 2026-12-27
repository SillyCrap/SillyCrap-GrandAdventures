"""Offline matched geometry/shading dataset from unmodified game meshes and textures.
Run through Blender, not part of runtime. Geometry buffers and final colour are
from the same ray hits/camera; hold out whole camera and sun angles.
"""
import bpy, math, sys, os, time, numpy as np
from pathlib import Path
from mathutils import Vector
P=Path(sys.argv[sys.argv.index('--')+1]); out=Path(sys.argv[sys.argv.index('--')+2]); out.mkdir(parents=True,exist_ok=True)
count=int(sys.argv[sys.argv.index('--')+3]) if len(sys.argv)>sys.argv.index('--')+3 else 18
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=int(os.environ.get('CAPTURE_SAMPLES','32'))
s.cycles.use_denoising=False; s.render.threads_mode='FIXED'; s.render.threads=7
s.render.resolution_x=int(os.environ.get('CAPTURE_WIDTH','256')); s.render.resolution_y=int(os.environ.get('CAPTURE_HEIGHT','160')); s.render.resolution_percentage=100
s.render.film_transparent=not bool(os.environ.get('PHOTO_TEACHER_DIR'))
s.view_settings.view_transform='Standard'; s.view_settings.look='None'; s.view_settings.exposure=0; s.view_settings.gamma=1
s.world=bpy.data.worlds.new('Cold sky'); s.world.use_nodes=True
s.world.node_tree.nodes['Background'].inputs[0].default_value=(0.40,0.55,0.8,1)
s.world.node_tree.nodes['Background'].inputs[1].default_value=0.32
def asset(rel, pos, target_size, idx):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(P/rel))
    objs=[o for o in set(bpy.data.objects)-before if o.type=='MESH']
    coords=[o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    mn=Vector(tuple(min(c[i] for c in coords) for i in range(3))); mx=Vector(tuple(max(c[i] for c in coords) for i in range(3)))
    parent=bpy.data.objects.new('Fixture_'+str(idx),None); s.collection.objects.link(parent)
    for o in objs:
        mat=o.matrix_world.copy(); o.parent=parent; o.matrix_world=mat; o.pass_index=idx
    scale=target_size/max(mx-mn); center=Vector(((mn.x+mx.x)/2,(mn.y+mx.y)/2,mn.z))
    parent.scale=(scale,)*3; parent.location=Vector(pos)-scale*center
    s.view_layers[0].update()
    return objs
asset('assets/models/props/honey_jar.glb',(-.4,.1,0),1.05,1)
asset('assets/models/kit/boulders.glb',(1.05,.48,0),1.7,2)
asset('assets/models/kit/lantern_post.glb',(-1.15,.75,0),2.1,3)
bpy.ops.mesh.primitive_plane_add(size=24 if os.environ.get("PHOTO_TEACHER_DIR") else 8)
floor=bpy.context.object; floor.name='Snow ground'; floor.pass_index=4
m=bpy.data.materials.new('Snow procedural reference'); m.use_nodes=True
n=m.node_tree.nodes; l=m.node_tree.links; bs=n.get('Principled BSDF'); bs.inputs['Roughness'].default_value=.8
noise=n.new('ShaderNodeTexNoise'); noise.inputs['Scale'].default_value=22; noise.inputs['Detail'].default_value=3.5
ramp=n.new('ShaderNodeValToRGB'); ramp.color_ramp.elements[0].position=.15; ramp.color_ramp.elements[0].color=(.50,.63,.80,1); ramp.color_ramp.elements[1].position=.8; ramp.color_ramp.elements[1].color=(.82,.9,.99,1)
l.new(noise.outputs['Fac'],ramp.inputs[0]); l.new(ramp.outputs[0],bs.inputs['Base Color'])
bump=n.new('ShaderNodeBump'); bump.inputs['Strength'].default_value=.25; bump.inputs['Distance'].default_value=.05
l.new(noise.outputs['Fac'],bump.inputs['Height']); l.new(bump.outputs[0],bs.inputs['Normal']); floor.data.materials.append(m)
bpy.ops.object.camera_add(); cam=bpy.context.object; s.camera=cam; cam.data.lens=42
bpy.ops.object.light_add(type='SUN'); sun=bpy.context.object; sun.data.energy=2.4; sun.data.angle=.11; sun.data.color=(1,.9,.76)
if os.environ.get("HYPER_TEACHER"):
    import importlib.util
    path=Path(__file__).parent/'hyper_materials.py'
    spec=importlib.util.spec_from_file_location('hyper_materials',path)
    mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod);mod.apply_hyper(s)
    sun.data.energy=2.7
    sun.data.angle=.075
if os.environ.get("PHOTO_TEACHER_DIR"):
    import importlib.util
    path=Path(__file__).parent/'photo_materials.py'
    spec=importlib.util.spec_from_file_location('photo_materials',path)
    mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod);mod.apply_photo(s,os.environ['PHOTO_TEACHER_DIR'])
    sun.data.energy=2.8
    sun.data.angle=.09
layer=s.view_layers[0]
for attr in ['use_pass_position','use_pass_normal','use_pass_uv','use_pass_object_index','use_pass_z']:
    setattr(layer,attr,True)
# Geometry normal comes before any normal-map/bump shader. No texture-derived
# features are allowed at inference.
aov=layer.aovs.add(); aov.name="CheapNormal"; aov.type='COLOR'
albedo_aov=layer.aovs.add();albedo_aov.name="TeacherAlbedo";albedo_aov.type='COLOR' 
for material in bpy.data.materials:
    if not material.use_nodes: continue
    nodes=material.node_tree.nodes; geo=nodes.new('ShaderNodeNewGeometry')
    output=nodes.new('ShaderNodeOutputAOV'); output.aov_name="CheapNormal"
    material.node_tree.links.new(geo.outputs['Normal'], output.inputs['Color'])
    bs=next((z for z in nodes if z.type=='BSDF_PRINCIPLED'),None)
    if bs:
        a=nodes.new('ShaderNodeOutputAOV');a.aov_name="TeacherAlbedo"
        base=bs.inputs['Base Color']
        if base.is_linked:material.node_tree.links.new(base.links[0].from_socket,a.inputs['Color'])
        else:a.inputs['Color'].default_value=base.default_value
s.use_nodes=True; nt=s.node_tree; nt.nodes.clear()
render=nt.nodes.new('CompositorNodeRLayers')
fo=nt.nodes.new('CompositorNodeOutputFile'); fo.base_path=str(out/'exr'); fo.format.file_format='OPEN_EXR'; fo.format.color_depth='32'; fo.format.color_mode='RGBA'; fo.file_slots.clear()
channels={'rgb':'Image','pos':'Position','normal':'CheapNormal','uv':'UV','id':'IndexOB','depth':'Depth','albedo':'TeacherAlbedo'}
for k,v in channels.items():
    fo.file_slots.new(k+'_'); nt.links.new(render.outputs[v],fo.inputs[k+'_'])
comp=nt.nodes.new('CompositorNodeComposite'); nt.links.new(render.outputs['Image'],comp.inputs[0])
W,H=s.render.resolution_x,s.render.resolution_y
def read(k):
    f=out/'exr'/f'{k}_{s.frame_current:04d}.exr'; im=bpy.data.images.load(str(f),check_existing=False)
    a=np.empty(W*H*4,dtype=np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im)
    f.unlink(); return a.reshape(H,W,4)[::-1].copy()
for i in (list(map(int,os.environ['CAPTURE_INDICES'].split(','))) if os.environ.get('CAPTURE_INDICES') else range(count)):
    f=out/f'frame_{i:03d}.npz'
    if f.exists(): continue
    s.frame_set(i+1)
    # Held-out indices use independently shifted camera and lights.
    theta=2*math.pi*((i*.38196601125+.17)%1) if not os.environ.get('PHOTO_TEACHER_DIR') else 2*math.pi*(((i//5)*.38196601125+.17+(0.075 if i%5==4 else 0.0))%1)
    altitude=1.6 + .45*math.sin(i*1.5); radius=4.5 + .40*math.cos(i*1.2)
    if os.environ.get('PHOTO_TEACHER_DIR') and i%5!=4:
        altitude=1.6+.45*math.sin((i//5)*1.5);radius=4.5+.4*math.cos((i//5)*1.2)
    if os.environ.get('PHOTO_TEACHER_DIR'): altitude+=.8
    loc=Vector((radius*math.sin(theta),radius*math.cos(theta),altitude))
    cam.location=loc; cam.rotation_euler=(Vector((0,.15,.72))-loc).to_track_quat('-Z','Y').to_euler()
    phi=2*math.pi*((i*.61803398875+.10)%1); z=.42+.35*(.5+.5*math.sin(i*1.71))
    light=Vector((math.sqrt(1-z*z)*math.cos(phi),math.sqrt(1-z*z)*math.sin(phi),z))
    sun.rotation_euler=(-light).to_track_quat('-Z','Y').to_euler()
    bpy.ops.render.render()
    d={k:read(k) for k in channels}
    # Preserve unmodified scene colours in scene-linear HDR, no tone mapping.
    np.savez_compressed(f,**d,light=np.array(light),camera=np.array(loc),heldout=(i%5==4))
    print('CAPTURE',i,'rgb',d['rgb'].min(),d['rgb'].max(),'ids',np.unique(d['id'][...,0])[:20],flush=True)
