"""Native packed StumpHome scene -> genuine teacher + reduced geometry/cheap shading cues.
Run Blender -b <packed.blend> --python render_pairs.py. Safe offline only."""
import bpy, os, json, math, pathlib, collections
from mathutils import Vector
S=pathlib.Path(__file__).resolve().parent
OUT=pathlib.Path(os.environ.get('DATASET_DIR',str(S/'pairs')));OUT.mkdir(parents=True,exist_ok=True)
sc=bpy.context.scene;vl=bpy.context.view_layer
N=int(os.environ.get('NUM_VIEWS','12'));W=int(os.environ.get('WIDTH','160'));H=int(os.environ.get('HEIGHT','90'));samples=int(os.environ.get('SAMPLES','12'))
sc.render.resolution_x=W;sc.render.resolution_y=H;sc.render.resolution_percentage=100
sc.render.use_persistent_data=True;sc.cycles.use_denoising=os.environ.get('DENOISE')=='1'
if os.environ.get('CYCLES_GPU')=='1':
 pref=bpy.context.preferences.addons['cycles'].preferences
 for bk in ['OPTIX','CUDA','HIP','METAL','ONEAPI']:
  try:
   pref.compute_device_type=bk;pref.get_devices();ds=[d for d in pref.devices if d.type!='CPU']
   if ds:
    for d in pref.devices:d.use=d in ds
    sc.cycles.device='GPU';print('GPU selected',bk,[d.name for d in ds],flush=True);break
  except Exception:pass
if os.environ.get('CYCLES_GPU')=='1' and sc.cycles.device!='GPU': raise RuntimeError('Requested GPU unavailable; refusing CPU run')
# Same physical camera poses and light conditions per pair; heldout trajectory is contiguous.
cam=sc.camera;eye=cam.location.copy();rot=cam.rotation_euler.copy();sun=bpy.data.objects['Winter soft key'];sunrot=sun.rotation_euler.copy()
fog=bpy.data.objects['Offline finite winter air'];warm=bpy.data.objects.get('StumpHome warm practical')
# Separate camera holdout at intermediate position, not a duplicate.
views=[]
for i in range(N):
 t=(i-(N-1)/2)/((N-1)/2)
 hold=i in range(N-3,N);val=i in (N//3,) and not hold
 # training spans broader nearby viewpoints; heldout continuous segment stays interpolative but unobserved.
 u=t if not hold else .12+.12*(i-(N-3))
 if not hold:u=-1+2*i/max(N-4,1)
 e=eye+Vector((.45*u,2.3*u,.18*math.sin(u*2.2)))
 if hold:e+=Vector((.82,.18,.55))
 r=[rot[0]+math.radians(1.0*u+(.9 if hold else 0)),rot[1],rot[2]+math.radians(4.4*u+(1.8 if hold else 0))]
 sr=[sunrot[0]+math.radians(5*u),sunrot[1],sunrot[2]+math.radians(8*u)]
 views.append({'i':i,'split':'test' if hold else ('validation' if val else 'train'),'eye':list(e),'rotation':r,'sun_rotation':sr,'u':u})
def set_view(q):
 cam.location=q['eye'];cam.rotation_euler=q['rotation'];sun.rotation_euler=q['sun_rotation']
 bpy.context.view_layer.update()
 # Actual camera extrinsics, normalized ray directions recovered outside Blender.
 q['camera_matrix']=[list(r) for r in cam.matrix_world];q['projection']=[list(r) for r in cam.calc_matrix_camera(bpy.context.evaluated_depsgraph_get(),x=W,y=H)]
 q['sun_direction']=list(sun.matrix_world.to_quaternion()@Vector((0,0,-1)))
def semantic_data():
 sem={}
 for category,i in [('land',1),('building',2),('pot',3),('tree',4),('scatter',5)]:
  co=bpy.data.collections.get(category)
  if co:
   for o in co.objects:o.pass_index=i;sem[o.name]=category
 for o in bpy.data.objects:
  if o.type=='MESH' and not o.pass_index and o!=fog:o.pass_index=6;sem[o.name]='hero'
 return sem
sem=semantic_data()
origm=list(bpy.data.materials)
# Teacher materials frozen and rendered before mutating any cue scene.
for i,m in enumerate(origm):m.pass_index=i+1
sc.cycles.samples=samples;sc.cycles.use_adaptive_sampling=False
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_depth='8'
for q in views[:int(os.environ.get("PILOT_MAX",str(N)))]:
 path=OUT/(f"{q['i']:03d}_teacher.png")
 set_view(q)
 if not path.exists():
  sc.render.filepath=str(path);bpy.ops.render.render(write_still=True)
 print("TEACHER",q['i'],q['split'],flush=True)
# Reduced source geometry, unique datablock once, no arbitrary scene replacement.
def tri_count(mesh):
 mesh.calc_loop_triangles();return len(mesh.loop_triangles)
before=after=0;counts=[]
for mesh in list(bpy.data.meshes):
 users=[o for o in bpy.data.objects if o.type=='MESH' and o.data==mesh and o!=fog]
 if not users:continue
 n=tri_count(mesh); before+=n*len(users)
 cat=sem.get(users[0].name,'')
 ratio=.46 if cat=='tree' else (.62 if cat=='land' else (.56 if cat=='building' else (.62 if cat=='scatter' else 1.)))
 if n<250 or cat in ('hero','pot'):ratio=1.
 if ratio<1:
  # Reduce real mesh with preserved UV/material IDs; instances remain shared.
  holder=users[0];mod=holder.modifiers.new('Offline cue decimation','DECIMATE');mod.ratio=ratio
  dg=bpy.context.evaluated_depsgraph_get();ev=holder.evaluated_get(dg)
  new=bpy.data.meshes.new_from_object(ev,preserve_all_data_layers=True,depsgraph=dg)
  holder.modifiers.remove(mod)
  for o in users:o.data=new
  new.name=mesh.name+'_cheap'
  nn=tri_count(new)
 else:nn=n
 after+=nn*len(users)
 counts.append({'mesh':mesh.name,'class':cat,'n':n,'cheap':nn,'instances':len(users)})
print('geometry triangles expanded',before,'->',after,flush=True)
# Cheap material palette using original game vertex paint/low colors; retains genuine foliage alpha cutouts.
# No teacher material textures except low-resolution source albedo for original props/heroes and foliage opacity.
def low_image(img,size=32):
 if img is None:return None
 c=img.copy();c.scale(size,size);c.name=img.name+'_cue_low';return c
for i,m in enumerate(origm):
 if not m.use_nodes:continue
 old=m.node_tree
 origp=next((n for n in old.nodes if n.type=='BSDF_PRINCIPLED'),None)
 base=tuple(origp.inputs['Base Color'].default_value) if origp else (.46,.42,.32,1)
 alpha_img=None;albedo_img=None
 if origp:
  if origp.inputs['Alpha'].is_linked:
   src=origp.inputs['Alpha'].links[0].from_node
   if src.type=='TEX_IMAGE':alpha_img=src.image
  if origp.inputs['Base Color'].is_linked:
   src=origp.inputs['Base Color'].links[0].from_node
   if src.type=='TEX_IMAGE':albedo_img=src.image
 # recognize native encoded source material family
 name=m.name;kind=name.split('_')[-1]
 L=old.links;old.nodes.clear();out=old.nodes.new('ShaderNodeOutputMaterial');d=old.nodes.new('ShaderNodeBsdfDiffuse');d.inputs['Roughness'].default_value=0.6
 pal={'ground':(.66,.69,.71,1),'plant_bark':(.24,.16,.10,1),'plant_needles':(.16,.24,.19,1),'plant_snow':(.78,.83,.88,1),'plant_solid':(.33,.30,.18,1),'7':(.79,.84,.9,1),'27':(.45,.49,.52,1),'8':(.65,.34,.12,1),'16':(.26,.17,.11,1)}
 if kind in pal:d.inputs['Color'].default_value=pal[kind]
 elif name.startswith('mat_') and kind.isdigit():
  vc=old.nodes.new('ShaderNodeVertexColor');vc.layer_name='native_color';L.new(vc.outputs['Color'],d.inputs['Color'])
 elif albedo_img:
  tx=old.nodes.new('ShaderNodeTexImage');tx.image=low_image(albedo_img,32);L.new(tx.outputs['Color'],d.inputs['Color'])
 else:d.inputs['Color'].default_value=base
 if alpha_img:
  # Game's actual foliage alpha; cheap diffuse color, no learned/detailed teacher color.
  tx=old.nodes.new('ShaderNodeTexImage');tx.image=alpha_img
  trans=old.nodes.new('ShaderNodeBsdfTransparent');mix=old.nodes.new('ShaderNodeMixShader')
  L.new(tx.outputs['Alpha'],mix.inputs[0]);L.new(trans.outputs[0],mix.inputs[1]);L.new(d.outputs[0],mix.inputs[2]);L.new(mix.outputs[0],out.inputs['Surface'])
 else:L.new(d.outputs[0],out.inputs['Surface'])
 m.pass_index=i+1
fog.hide_render=True
if warm:warm.hide_render=True
world=sc.world;world.use_nodes=True;nodes=world.node_tree.nodes;bg=nodes.get('Background')
if bg:
 for l in list(bg.inputs['Color'].links):world.node_tree.links.remove(l)
 bg.inputs['Color'].default_value=(.58,.67,.76,1);bg.inputs['Strength'].default_value=.75
sun.data.energy=1.4;sc.cycles.samples=2;sc.cycles.use_denoising=False;sc.cycles.max_bounces=1;sc.cycles.diffuse_bounces=0;sc.cycles.glossy_bounces=0;sc.cycles.transparent_max_bounces=8
vl.use_pass_z=True;vl.use_pass_normal=True;vl.use_pass_object_index=True;vl.use_pass_material_index=True
if hasattr(sc.render.image_settings,'media_type'): sc.render.image_settings.media_type='MULTI_LAYER_IMAGE'
sc.render.image_settings.file_format='OPEN_EXR_MULTILAYER';sc.render.image_settings.color_depth='32';sc.render.image_settings.exr_codec='NONE'
for q in views[:int(os.environ.get("PILOT_MAX",str(N)))]:
 set_view(q);path=OUT/(f"{q['i']:03d}_cheap.exr")
 if not path.exists():sc.render.filepath=str(path);bpy.ops.render.render(write_still=True)
 print("CUES",q['i'],q['split'],flush=True)
manifest={'views':views,'size':[W,H],'teacher_samples':samples,'geometry_triangle_instances_before':before,'geometry_triangle_instances_after':after,'geometry':counts,'materials':[{'id':i+1,'name':m.name} for i,m in enumerate(origm)],'teacher':'Actual native StumpHome Cycles PBR; synthetic scene teacher, not real photo','cues':'Reduced native geometry, palette/source vertex paint, 32x32 source albedos, genuine foliage alpha only, simple light, no teacher RGB, no PBR textures/normal/fog/reflections; actual EXR passes'}
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
