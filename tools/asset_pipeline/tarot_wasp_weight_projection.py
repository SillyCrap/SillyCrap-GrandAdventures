import bpy, numpy as np, math, os, json, collections
from mathutils import Vector
label='tarot_03_swarm_blight_queen'
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(label+'_v2_editable.blend'))
scene=bpy.context.scene;arm=next(o for o in scene.objects if o.type=='ARMATURE');obj=next(o for o in scene.objects if o.type=='MESH')
for track in arm.animation_data.nla_tracks:track.mute=True
N=len(obj.data.vertices);bones=list(arm.data.bones);names=[b.name for b in bones]
v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get('co',v.ravel());h=np.column_stack([v,np.ones(N,np.float32)])
e=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get('vertices',e.ravel());e0,e1=e.T
base=np.linalg.norm(v[e0]-v[e1],axis=1)
w=np.zeros((N,len(bones)),np.float32)
gmap={g.index:names.index(g.name) for g in obj.vertex_groups}
for vertex in obj.data.vertices:
 for g in vertex.groups:w[vertex.index,gmap[g.group]]=g.weight
w/=np.maximum(w.sum(1,keepdims=True),1e-10)
init=w.copy();matrices=[]
for name,frames in [('Idle',[1,7]),('Six_Wing_Razor_Surge_Preview',[18,22]),('Venom_Stinger_Dive_Preview',[12,22])]:
 act=bpy.data.actions[name];arm.animation_data.action=act
 for frame in frames:
  scene.frame_set(frame);bpy.context.view_layer.update()
  mats=np.array([np.array(arm.pose.bones[b.name].matrix@b.matrix_local.inverted())[:3] for b in bones],np.float32)
  matrices.append((name,frame,mats))
arm.animation_data.action=None
src=np.r_[e0,e1];dst=np.r_[e1,e0]
# Only severe transition neighborhoods receive extra smoothing. For tiny edges
# inverse length helps keep genuinely connected seam rows synchronized.
edge_w=1/np.maximum(base,.003)
ew=np.tile(edge_w,2);den=np.bincount(dst,weights=ew,minlength=N)
def sparse(w):
 ids=np.argpartition(w,-8,axis=1)[:,-8:]
 vals=np.take_along_axis(w,ids,axis=1);vals/=np.maximum(vals.sum(1,keepdims=True),1e-9)
 return ids,vals
def evaluate(w,report=False):
 ids,a=sparse(w);bad=np.zeros(len(e),np.float32); worst=[]
 for n,f,M in matrices:
  p=np.zeros_like(v)
  for k in range(8):p+=np.einsum('nij,nj->ni',M[ids[:,k]],h)*a[:,k,None]
  lengths=np.linalg.norm(p[e0]-p[e1],axis=1)
  bad=np.maximum(bad,np.maximum(0,np.minimum(lengths-base*1.6,lengths-base-.010)))
  wrong=(lengths>base*1.6)&(lengths-base>.010)
  worst.append((n,f,int(wrong.sum()),float((lengths-base).max())))
 if report:print('SEVERITIES',worst,flush=True)
 return bad
bad=evaluate(w,True)
# Preserve sparse original weight provenance. Expand only around defective rows.
activeness=np.zeros(N,np.float32)
for iteration in range(14):
 active=bad>0
 if not active.any():break
 aa=e0[active];bb=e1[active]
 if iteration==0:
  worst_e=np.argsort(bad)[-12:]
  print('WORST MIDPOINTS',np.round((v[e0[worst_e]]+v[e1[worst_e]])*.5,3).tolist(),flush=True)
 idx=np.unique(np.r_[aa,bb])
 # Pairwise project the worst connected seam edges onto shared weights; unlike
 # graph diffusion, this specifically attacks the offending relative motion.
 av=(w[aa]+w[bb])*.5
 degree=np.bincount(np.r_[aa,bb],minlength=N)[idx]
 sums=np.zeros((len(idx),len(bones)),np.float32)
 np.add.at(sums,np.searchsorted(idx,aa),av)
 np.add.at(sums,np.searchsorted(idx,bb),av)
 w[idx]=.15*w[idx]+.85*sums/degree[:,None]
 w[idx]/=w[idx].sum(1,keepdims=True)
 # One graph-ring relaxation releases newly arriving transition tension.
 focus=np.zeros(N,np.float32);focus[idx]=1
 extend=np.zeros(N,np.float32);np.maximum.at(extend,dst,focus[src]*.4)
 extra=np.where(extend>0)[0]
 for j in range(len(bones)):
  avg=(np.bincount(dst,weights=ew*w[src,j],minlength=N)/np.maximum(den,1e-7))[extra]
  w[extra,j]=.70*w[extra,j]+.30*avg
 w[extra]/=w[extra].sum(1,keepdims=True)
 bad=evaluate(w)
 print('iteration',iteration,'remaining bad edges',int((bad>0).sum()),'worst excess',float(bad.max()),'modified vertices',len(idx),flush=True)
evaluate(w,True)
ids,a=sparse(w)
# Rewrite only changed rows to preserve original elsewhere; all weights
# normalized again by glTF. Bone groups and source geometry untouched.
changed=np.where(np.max(abs(w-init),axis=1)>1e-7)[0]
print('changed skin rows',len(changed),'of',N,flush=True)
for gid,g in enumerate(obj.vertex_groups):g.remove(changed.tolist())
for vi in changed:
 for bi,val in zip(ids[vi],a[vi]):
  if val>.00001:obj.vertex_groups[names[bi]].add([int(vi)],float(val),'REPLACE')
# render selected native poses and inspect geometry.
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=900;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE';scene.display.shading.show_cavity=True
def aim(obj,v):obj.rotation_euler=(Vector(v)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(2,-4,1.6));cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=2.35;scene.camera=cam;aim(cam,(0,0,1.0))
for name,frame in [('Idle',7),('Six_Wing_Razor_Surge_Preview',18),('Venom_Stinger_Dive_Preview',22)]:
 arm.animation_data.action=bpy.data.actions[name];scene.frame_set(frame)
 for index,loc in enumerate([(0,-4,1.0),(2,-4,1.6)]):
  cam.location=loc;aim(cam,(0,0,1.0));scene.render.filepath=os.path.abspath(name+'_preview'+str(index)+'.png');bpy.ops.render.render(write_still=True)
arm.animation_data.action=None
for b in arm.pose.bones:b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0)
scene.frame_set(1)
for track in arm.animation_data.nla_tracks:track.mute=False
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(label+'_production_editable.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(label+'_production.glb'),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
