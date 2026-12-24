import bpy,math,sys,numpy as np,json,pathlib
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]; asset=args[0]; root=pathlib.Path(args[1]); out=root/'rigs'/'niu_locomotion';out.mkdir(exist_ok=True)
source=root/'native'/(asset+'.glb')
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=obj;obj.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
assert not obj.data.validate(verbose=False,clean_customdata=False)
obj.data.update()
label={'niu_hu_crushing_chasm':'Niu Hu the Crushing Chasm'}[asset]
obj.name=label+' — Rigged Surface';obj.data.name=label+' — Rigged Surface Mesh'
N=len(obj.data.vertices);v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get('co',v.ravel())
print('COORDS',N,len(obj.data.polygons),v.min(0).tolist(),v.max(0).tolist(),flush=True)
B=[]
def add(n,h,t,p,area,r):B.append((n,np.array(h),np.array(t),p,area,r))
# The original model is posed asymmetrically, so joint placement explicitly
# matches the planted and raised paws rather than mirroring a generic T pose.
add('root',(0,.04,.03),(0,.04,.22),None,'root',.2)
add('pelvis',(-.10,.28,.04),(-.07,.06,.12),'root','body',.23)
add('spine',(-.07,.06,.12),(-.02,-.10,.19),'pelvis','body',.24)
add('chest',(-.02,-.10,.19),(.02,-.31,.20),'spine','body',.25)
add('neck',(.02,-.31,.20),(.03,-.49,.21),'chest','head',.16)
add('head',(.03,-.49,.21),(.06,-.77,.13),'neck','head',.19)
add('jaw',(.04,-.68,.06),(.02,-.80,-.12),'head','jaw',.07)
add('ear.L',(.22,-.56,.24),(.28,-.48,.29),'head','head',.045)
add('ear.R',(-.22,-.56,.24),(-.27,-.48,.30),'head','head',.045)
add('horn.L',(.24,-.52,.36),(.43,-.40,.57),'head','horn',.07)
add('horn.R',(-.23,-.53,.34),(-.24,-.45,.65),'head','horn',.07)
add('scapula.R',(-.28,-.22,.17),(-.37,-.35,-.03),'chest','fore.R',.13)
add('fore_upper.R',(-.37,-.35,-.03),(-.26,-.45,-.25),'scapula.R','fore.R',.12)
add('fore_lower.R',(-.26,-.45,-.25),(-.10,-.68,-.49),'fore_upper.R','fore.R',.10)
add('fore_paw.R',(-.10,-.68,-.49),(-.08,-.80,-.60),'fore_lower.R','fore.R',.10)
add('fore_claws.R',(-.08,-.80,-.60),(-.09,-.89,-.66),'fore_paw.R','fore.R',.065)
add('scapula.L',(.22,-.02,.16),(.35,.035,.035),'chest','fore.L',.13)
add('fore_upper.L',(.35,.035,.035),(.40,-.12,-.16),'scapula.L','fore.L',.11)
add('fore_lower.L',(.40,-.12,-.16),(.42,-.29,-.30),'fore_upper.L','fore.L',.10)
add('fore_paw.L',(.42,-.29,-.30),(.43,-.37,-.42),'fore_lower.L','fore.L',.10)
add('fore_claws.L',(.43,-.37,-.42),(.44,-.45,-.48),'fore_paw.L','fore.L',.06)
add('hip.R',(-.24,.25,.01),(-.31,.29,-.19),'pelvis','hind.R',.13)
add('hind_upper.R',(-.31,.29,-.19),(-.37,.12,-.38),'hip.R','hind.R',.13)
add('hind_lower.R',(-.37,.12,-.38),(-.41,.25,-.54),'hind_upper.R','hind.R',.10)
add('hind_paw.R',(-.41,.25,-.54),(-.41,.17,-.65),'hind_lower.R','hind.R',.09)
add('hind_claws.R',(-.41,.17,-.65),(-.42,.08,-.70),'hind_paw.R','hind.R',.055)
add('hip.L',(.09,.25,-.02),(.13,.24,-.25),'pelvis','hind.L',.13)
add('hind_upper.L',(.13,.24,-.25),(.10,.05,-.43),'hip.L','hind.L',.12)
add('hind_lower.L',(.10,.05,-.43),(.10,.33,-.55),'hind_upper.L','hind.L',.095)
add('hind_paw.L',(.10,.33,-.55),(.13,.28,-.66),'hind_lower.L','hind.L',.09)
add('hind_claws.L',(.13,.28,-.66),(.16,.20,-.70),'hind_paw.L','hind.L',.05)
add('tail_base',(-.22,.40,.12),(-.31,.55,.13),'pelvis','tail',.09)
add('tail_mid_01',(-.31,.55,.13),(-.37,.67,.23),'tail_base','tail',.075)
add('tail_mid_02',(-.37,.67,.23),(-.38,.75,.38),'tail_mid_01','tail',.065)
add('tail_mid_03',(-.38,.75,.38),(-.24,.84,.55),'tail_mid_02','tail',.06)
add('tail_tip',(-.24,.84,.55),(-.29,.92,.70),'tail_mid_03','tail',.065)
armdata=bpy.data.armatures.new(label+' — Anatomical Skeleton');arm=bpy.data.objects.new(label+' — Rig',armdata);bpy.context.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
for n,h,t,p,area,r in B:
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
x,y,z=v.T
def smooth(a,b,w):
 q=np.clip((w-a)/(b-a),0,1);return q*q*(3-2*q)
tail=smooth(.38,.55,y);front=(1-smooth(-.12,.15,y));back=smooth(-.16,.18,y);leg=1-smooth(-.26,.08,z)
rside=1-smooth(-.17,.04,x);lside=smooth(-.19,.03,x)
head=(1-smooth(-.60,-.25,y))*(.12+.88*smooth(-.25,-.05,z))
jaw=(1-smooth(-.65,-.56,y))*(1-smooth(-.025,.095,z))*smooth(-.20,-.13,z)*(1-smooth(.14,.22,abs(x)))
horn=smooth(.30,.46,z)*(1-smooth(-.30,-.15,y))
gates={'root':np.full(N,.00001),'body':(.02+.98*(1-tail))*(1-.80*leg)*(1-.78*head),
 'head':(.025+.975*head)*(1-.82*jaw)*(1-.75*horn)*(1-.90*tail),
 'jaw':.0002+.9998*jaw,'horn':.002+.998*horn,'tail':.002+.998*tail}
fore_r=front*(1-smooth(.16,.29,x))
fore_l=smooth(.16,.30,x)*(1-smooth(.14,.30,y))
hind_r=back*(1-smooth(-.26,-.14,x))
hind_l=back*smooth(-.25,-.10,x)
for area,base in [('fore.R',fore_r),('fore.L',fore_l),('hind.R',hind_r),('hind.L',hind_l)]:
 gates[area]=(.001+.999*base)*(.12+.88*leg)*(1-.97*head)*(1-.95*tail)
# Fit by distance to actual joint segments. Normalize, smooth across welded
# positions plus topology, then retain eight influences. UV seams remain intact.
scores=[]
for n,h,t,p,area,r in B:
 d=t-h;q=np.clip(((v-h)@d)/(d@d),0,1);dist=np.sum((v-(h+q[:,None]*d))**2,axis=1)
 scores.append((dist+r*r*.20+.0003)**-2.2*gates[area])
w=np.array(scores,dtype=np.float32).T.copy();w/=w.sum(1,keepdims=True)
paw_region={
 'fore.R':(1-smooth(-.59,-.47,y))*(1-smooth(.13,.23,x))*(1-smooth(-.49,-.35,z)),
 'fore.L':smooth(.25,.34,x)*(1-smooth(-.15,-.07,y))*(1-smooth(-.33,-.24,z)),
 'hind.R':(1-smooth(-.26,-.18,x))*smooth(-.10,.02,y)*(1-smooth(-.53,-.40,z)),
 'hind.L':smooth(-.18,-.07,x)*smooth(.06,.16,y)*(1-smooth(-.53,-.40,z))}
names=[b[0] for b in B]
for key,mask in paw_region.items():
 pre,side=key.split('.');a=names.index(pre+'_paw.'+side);b=names.index(pre+'_claws.'+side)
 sub=np.column_stack([w[:,a],w[:,b]]);sub/=np.maximum(sub.sum(1,keepdims=True),1e-9)
 hard=np.zeros_like(w);hard[:,a]=sub[:,0];hard[:,b]=sub[:,1]
 blend=mask*.97;w=(1-blend[:,None])*w+blend[:,None]*hard
w/=w.sum(1,keepdims=True)

edges=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get('vertices',edges.ravel())
# weld only identical position rows, no topology/UV modification.
keys=np.round(v*1e6).astype(np.int32);uniq,inv=np.unique(keys,axis=0,return_inverse=True);V=len(uniq)
cnt=np.bincount(inv,minlength=V).astype(np.float32);ww=np.empty((V,w.shape[1]),np.float32)
for j in range(w.shape[1]):ww[:,j]=np.bincount(inv,weights=w[:,j],minlength=V)/cnt
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]]
p=uniq.astype(np.float32)/1e6;r=np.linalg.norm(p[we[:,0]]-p[we[:,1]],axis=1)
srcid=np.concatenate([we[:,0],we[:,1]]);dstid=np.concatenate([we[:,1],we[:,0]])
ew=np.tile(1/np.maximum(.0025,r),2);den=np.bincount(dstid,weights=ew,minlength=V).astype(np.float32);orig=ww.copy()
for it in range(10):
 new=np.empty_like(ww)
 for j in range(ww.shape[1]):
  sums=np.bincount(dstid,weights=ew*ww[srcid,j],minlength=V)
  new[:,j]=np.where(den>0,sums/np.maximum(den,1e-8),ww[:,j])
 ww=.2*orig+.65*new+.15*ww;ww/=ww.sum(1,keepdims=True)
w=ww[inv];ids=np.argpartition(w,-8,axis=1)[:,-8:];vals=np.take_along_axis(w,ids,1);vals/=vals.sum(1,keepdims=True)
groups=[obj.vertex_groups.new(name=b[0]) for b in B]
for vi in range(N):
 for j,s in zip(ids[vi],vals[vi]): 
  if s>1e-7:groups[j].add([vi],float(s),'REPLACE')
obj.parent=arm;mod=obj.modifiers.new('Anatomical Skin','ARMATURE');mod.object=arm;mod.use_deform_preserve_volume=True
arm.show_in_front=True;obj['asset_id']=asset;obj['asset_role']='capturable_dimension_beast';obj['rig_status']='first_pass_rigged';arm['asset_id']=asset
scene=bpy.context.scene;scene.render.fps=24
footsets=[]
for key,mask in paw_region.items():
 inds=np.flatnonzero(mask>.55)
 zcut=np.quantile(v[inds,2],.08)
 contact=inds[v[inds,2]<=zcut]
 # Unique geometry positions avoid UV seam weighting of the contact centroid.
 _,ii=np.unique(inv[contact],return_index=True);contact=contact[ii]
 print('FIT_CONTACT',key,len(contact),v[contact].mean(0),v[contact].min(0),v[contact].max(0),flush=True)
 footsets.append(contact)
rest=np.array([np.array(b.matrix_local) for b in arm.data.bones],dtype=np.float64)
parents=np.array([list(arm.data.bones).index(b.parent) if b.parent else -1 for b in arm.data.bones])
np.savez_compressed(out/'niu_locomotion_fit.npz',v=v,ids=ids,vals=vals,edges=edges,rest=rest,parents=parents,names=np.array([b.name for b in arm.data.bones]),foot0=footsets[0],foot1=footsets[1],foot2=footsets[2],foot3=footsets[3],footnames=np.array(list(paw_region.keys())))

def clip(name,poses):
 act=bpy.data.actions.new(name);arm.animation_data_create();arm.animation_data.action=act
 for f,rot in poses:
  for b in arm.pose.bones:
   b.rotation_mode='XYZ';b.rotation_euler=tuple(math.radians(t) for t in rot.get(b.name,(0,0,0)));b.keyframe_insert(data_path='rotation_euler',frame=f,group=b.name)
 track=arm.animation_data.nla_tracks.new();track.name=name;strip=track.strips.new(name,1,act);strip.name=name;track.mute=True
 arm.animation_data.action=None
 return act
# Different movement for this imposing stone beast: scale breath/neck motion
# reserved, tail and jaw distinct; no hitboxes, capture logic, or fictional attacks.
idle=clip('Niu Hu — Idle Breathing',[(1,{}),(17,{'chest':(1.4,0,.7),'neck':(-1.2,0,-.5),'head':(.65,0,.5),'jaw':(.55,0,0),'tail_mid_01':(0,0,2.5),'tail_mid_02':(0,0,-3.5),'tail_tip':(0,0,4)}),(33,{'chest':(.2,0,-.5),'neck':(.6,0,.3),'tail_mid_01':(0,0,-2),'tail_mid_02':(0,0,2.4),'tail_tip':(0,0,-3.5)}),(49,{})])
# Local limb joint test is a weight/pose readiness preview, not a walk cycle.
pose=clip('Niu Hu — Raised Paw Preview',[(1,{}),(17,{'fore_upper.L':(2.5,0,1),'fore_lower.L':(-4,1,0),'fore_paw.L':(3,0,-1),'head':(0,1,-1),'tail_tip':(0,0,3)}),(33,{})])
metrics=[];base=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);good=base>.002
for act in [idle,pose]:
 arm.animation_data.action=act
 for f in np.linspace(1,int(act.frame_range[1]),9).astype(int):
  scene.frame_set(int(f));bpy.context.view_layer.update();deps=bpy.context.evaluated_depsgraph_get();ev=obj.evaluated_get(deps);mesh=ev.to_mesh();outv=np.empty_like(v);mesh.vertices.foreach_get('co',outv.ravel());ev.to_mesh_clear()
  ratio=np.linalg.norm(outv[edges[:,0]]-outv[edges[:,1]],axis=1)[good]/base[good]
  metrics.append({'clip':act.name,'frame':int(f),'max_scale':float(ratio.max()),'p99':float(np.quantile(ratio,.99)),'over_1_6':int((ratio>1.6).sum()),'vert_max_motion':float(np.linalg.norm(outv-v,axis=1).max())})
arm.animation_data.action=None
for b in arm.pose.bones:b.rotation_euler=(0,0,0)
scene.frame_set(1);bpy.context.view_layer.update()
for track in arm.animation_data.nla_tracks:track.mute=False
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
original=next((root/'external').glob(asset+'_original_albedo.png'))
image=bpy.data.images.load(str(original),check_existing=False);image.name=label+' — Original 2K Color';print('IMAGE_SIZE',tuple(image.size),len(image.pixels),flush=True);image.pack()
assert tuple(image.size)==(2048,2048)
for mat in obj.data.materials:
 for node in mat.node_tree.nodes:
  if node.type=='TEX_IMAGE':node.image=image
bpy.ops.wm.save_as_mainfile(filepath=str(out/(asset+'_locomotion_editable.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/(asset+'_locomotion_initial.glb')),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
result={'id':asset,'bones':len(B),'triangles':len(obj.data.polygons),'welded_positions':V,'bone_names':[b[0] for b in B],'metrics':metrics}
(out/(asset+'_rig_metrics.json')).write_text(json.dumps(result,indent=2));print('RIG_METRICS',json.dumps(result),flush=True)
