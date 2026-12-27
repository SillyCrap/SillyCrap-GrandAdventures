"""Offline CPU Cycles teacher for actual current Larry. Source read-only.
Training includes genuine idle/walk pose samples. Render inputs exclude
teacher colour/material textures/normal maps. Outputs aligned EXRs from same
camera, same skinned geometry, same frame and lamp, then compressed NumPy.
"""
import bpy,sys,os,math,numpy as np,json
from pathlib import Path
from mathutils import Vector
w=Path(__file__).parent;source=Path(sys.argv[-1])
out=w/os.environ.get('CAPTURE_OUTPUT','data');(out/'exr').mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
sc=bpy.context.scene
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
acts={a.name.split('_larry')[0]:a for a in bpy.data.actions}
rig.animation_data_clear();rig.animation_data_create()
for o in list(sc.objects):
 if o.type=='MESH' and o.name=='Icosphere':bpy.data.objects.remove(o,do_unlink=True)
objs=[o for o in sc.objects if o.type=='MESH']
# Per-vertex stable rest coordinates from bind-space original geometry;
# interpolated on the same skinned triangles in all poses.
for o in objs:
 attr=o.data.attributes.new('RestLocal','FLOAT_VECTOR','POINT')
 for v in o.data.vertices:attr.data[v.index].vector=tuple(.5+.22*x for x in v.co)
# Explicit material classes; one original mixed body material spans
# coat/face/gear, separate neck fur repair and scarf.
classes={'Material':1,'Larry neck fur repair':2,'Larry scarf woven red':3,'larry_lid':4,'larry_lash':5,'larry_brow':6}
for material in bpy.data.materials:
 if material.name not in classes:continue
 material.pass_index=classes[material.name]
 n=material.node_tree.nodes;l=material.node_tree.links
 bs=next((z for z in n if z.type=='BSDF_PRINCIPLED'),None)
 if bs is None:continue
 if material.pass_index in (1,2,3):
  fabric=material.pass_index==3
  tex=n.new('ShaderNodeTexImage');tex.label='4K micro-relief original reference'
  tex.image=bpy.data.images.load(str(w/'reference4k'/('larry_red_wool_weave_height_4k.jpg' if fabric else 'larry_coat_fibre_height_4k.jpg')),check_existing=True);tex.image.colorspace_settings.name='Non-Color';tex.extension='REPEAT'
  uv=n.new('ShaderNodeUVMap');uv.uv_map='UVMap';l.new(uv.outputs['UV'],tex.inputs['Vector'])
  bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.33 if fabric else .17;bump.inputs['Distance'].default_value=.004 if fabric else .0016
  l.new(tex.outputs['Color'],bump.inputs['Height'])
  if bs.inputs['Normal'].is_linked:l.new(bs.inputs['Normal'].links[0].from_socket,bump.inputs['Normal'])
  l.new(bump.outputs['Normal'],bs.inputs['Normal'])
  # Very subtle fibre intensity while preserving Larry's actual marked-up
  # 2K paint, goggles/teeth/buckles and scarf colour original identity.
  ramp=n.new('ShaderNodeMapRange');ramp.inputs['From Min'].default_value=0;ramp.inputs['From Max'].default_value=1;ramp.inputs['To Min'].default_value=.87 if fabric else .91;ramp.inputs['To Max'].default_value=1.05
  l.new(tex.outputs['Color'],ramp.inputs['Value'])
  base=bs.inputs['Base Color'];mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
  if base.is_linked:l.new(base.links[0].from_socket,mix.inputs[1])
  else:mix.inputs[1].default_value=base.default_value
  l.new(ramp.outputs[0],mix.inputs[2]);l.new(mix.outputs[0],base)
  if fabric:
   if bs.inputs['Roughness'].is_linked:l.remove(bs.inputs['Roughness'].links[0])
   bs.inputs['Roughness'].default_value=.78;bs.inputs['Sheen Weight'].default_value=.25;bs.inputs['Sheen Roughness'].default_value=.65
  elif material.pass_index==2:
   bs.inputs['Sheen Weight'].default_value=.20
 # AOVs before any texture/bump shading. Neither teacher RGB, albedo,
 # roughness, shadows, nor mapped normal is exported as input.
 geo=n.new('ShaderNodeNewGeometry');attr=n.new('ShaderNodeAttribute');attr.attribute_name='RestLocal'
 for name,sock in [('CheapNormal',geo.outputs['Normal']),('RestPosition',attr.outputs['Vector'])]:
  a=n.new('ShaderNodeOutputAOV');a.aov_name=name;l.new(sock,a.inputs['Color'])
sc.render.engine='CYCLES';sc.cycles.samples=int(os.environ.get('CAPTURE_SAMPLES','16'));sc.cycles.use_denoising=False
sc.cycles.max_bounces=6;sc.cycles.diffuse_bounces=3;sc.cycles.glossy_bounces=3
sc.render.resolution_x=int(os.environ.get('CAPTURE_WIDTH','320'));sc.render.resolution_y=int(os.environ.get('CAPTURE_HEIGHT','320'));sc.render.resolution_percentage=100
sc.render.film_transparent=True;sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=0;sc.view_settings.gamma=1
sc.world=bpy.data.worlds.new('Cold alpine ambient');sc.world.use_nodes=True;bg=sc.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.60,.73,.95,1);bg.inputs[1].default_value=.40
bpy.ops.object.camera_add();cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.24
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.angle=.11;sun.data.energy=2.3;sun.data.color=(1,.91,.78)
# No floor, so transparent background/ground-truth silhouettes remain exact;
# self shadows and multi-bounce shading are ray-traced.
for attr in ['use_pass_position','use_pass_uv','use_pass_material_index','use_pass_vector','use_pass_z']:setattr(sc.view_layers[0],attr,True)
for name in ['CheapNormal','RestPosition']:a=sc.view_layers[0].aovs.add();a.name=name;a.type='COLOR'
sc.use_nodes=True;nt=sc.node_tree;nt.nodes.clear();render=nt.nodes.new('CompositorNodeRLayers')
fo=nt.nodes.new('CompositorNodeOutputFile');fo.base_path=str(out/'exr');fo.format.file_format='OPEN_EXR';fo.format.color_depth='32';fo.format.color_mode='RGBA';fo.file_slots.clear()
channels={'rgb':'Image','pos':'Position','normal':'CheapNormal','rest':'RestPosition','uv':'UV','id':'IndexMA','depth':'Depth'}
for k,v in channels.items():fo.file_slots.new(k+'_');nt.links.new(render.outputs[v],fo.inputs[k+'_'])
comp=nt.nodes.new('CompositorNodeComposite');nt.links.new(render.outputs['Image'],comp.inputs[0])
W,H=sc.render.resolution_x,sc.render.resolution_y
def read(k):
 path=out/'exr'/f'{k}_{sc.frame_current:04d}.exr';im=bpy.data.images.load(str(path),check_existing=False);a=np.empty(W*H*4,np.float32);im.pixels.foreach_get(a);bpy.data.images.remove(im);path.unlink();return a.reshape(H,W,4)[::-1].copy()
# Optional cloth snapshots are derived from the actual Godot solver's
# captured transport skin, never a new hand-animated substitute.
cloth=None
if os.environ.get('MOVING_CLOTH'):
 cloth=json.loads((w/'native_cloth/cloth_teacher.json').read_text())
 scarf=next(o for o in objs if o.name=='LarryDetachedScarf')
 original=np.array([v.co[:] for v in scarf.data.vertices],dtype=np.float32)
 native=np.asarray(cloth['rest_vertices'],dtype=np.float64)
 converted=native[:,[0,2,1]]*np.array([1,-1,1])
 # Native and Blender import the same source topology; nearest original
 # vertex mapping is accepted only when every position agrees exactly.
 nearest=np.argmin(np.sum((original[:,None,:]-converted[None,:,:])**2,axis=-1),axis=1)
 error=np.max(np.linalg.norm(original-converted[nearest],axis=1))
 assert error<2e-5,error
 nv=len(native);weights=np.asarray(cloth['weights']).reshape(nv,8);bones=np.asarray(cloth['bone_ids']).reshape(nv,8)
 rest=np.asarray(cloth['transport_bind_rest'])
 def affine(t):
  m=np.broadcast_to(np.eye(4),(len(t),4,4)).copy();m[:,:3,:3]=t[:,:3,:].transpose(0,2,1);m[:,:3,3]=t[:,3,:];return m
 restinv=np.linalg.inv(affine(rest))
 def applycloth(row):
  transforms=affine(np.asarray(row['transport_pose']))@restinv
  points=(np.concatenate([native,np.ones((nv,1))],axis=1)[:,None,:,None])
  posed=(transforms[bones]@points)[...,:3,0]
  result=(posed*weights[...,None]).sum(1)
  result=result[:,[0,2,1]]*np.array([1,-1,1])
  scarf.data.vertices.foreach_set('co',np.asarray(result[nearest],dtype=np.float32).ravel());scarf.data.update();bpy.context.view_layer.update()
 print('AUTHENTIC cloth transport matched',nv,'vertices, max correspondence error',error,flush=True)
# 8 front/side/back azimuth clusters. Each heldout group gets an
# independently shifted camera, light, action phase. No heldout images
# or geometry pixels enter training. Motions alternate real clips.
frames=list(map(int,os.environ['CAPTURE_INDICES'].split(','))) if os.environ.get('CAPTURE_INDICES') else list(range(80))
for i in frames:
 file=out/f'frame_{i:03d}.npz'
 if file.exists():continue
 j=i//5;t=i%5;hold=t==4
 act='idle' if (j+t)%2==0 else 'walk'
 phase=((j*.137+t*.193+.07)%1) if not hold else ((j*.173+.381)%1)
 moving=i>=80 and cloth is not None
 if moving:
  take=(i-80)//8;slot=(i-80)%8
  row=cloth['recordings'][take]['records'][12+slot*21]
  act=row['action'];phase=float(row['phase']);hold=take==2
  # Different camera clusters but prioritize scarf-visible front and side.
  j=slot%8;t=take
  applycloth(row)
 animation=acts[act];rig.animation_data.action=animation
 frame=float(animation.frame_range[0]+phase*(animation.frame_range[1]-animation.frame_range[0]));sc.frame_set(int(frame),subframe=frame%1);bpy.context.view_layer.update()
 theta=(j/8*2*math.pi+.17+(t-1.5)*.045) if not hold else j/8*2*math.pi+.25
 angle=.12+.08*math.sin(j*1.9)+(0.045 if hold else .012*t)
 loc=Vector((math.sin(theta)*5,-math.cos(theta)*5,angle*5))
 cam.location=loc;cam.rotation_euler=(-loc).to_track_quat('-Z','Y').to_euler()
 az=2*math.pi*((i*.61803398875+.10)%1);alt=.30+.33*(.5+.5*math.sin(i*1.71));light=Vector((math.sqrt(1-alt*alt)*math.cos(az),math.sqrt(1-alt*alt)*math.sin(az),alt))
 sun.rotation_euler=(-light).to_track_quat('-Z','Y').to_euler()
 sc.render.filepath=str(out/f'unused_{i}');bpy.ops.render.render()
 d={k:read(k) for k in channels}
 np.savez_compressed(file,**d,light=np.array(light),camera=np.array(loc),phase=phase,action=0 if act=='idle' else 1,heldout=hold,frame=frame,moving_cloth=moving)
 a=d['rgb'];ids=d['id'][...,0];print('CAPTURE',i,act,phase,'rgb',a.shape,'ids',np.unique(ids[ids>0])[:12],flush=True)
