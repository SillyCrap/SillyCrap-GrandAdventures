import bpy,math,sys,numpy as np,json,pathlib
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]; asset=args[0]; root=pathlib.Path(args[1]); out=root/'rigs'
source=root/'native'/(asset+'.glb')
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=obj;obj.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
assert not obj.data.validate(verbose=False,clean_customdata=False)
obj.data.update()
label='Tusker Boar Demon Fengxi'
obj.name=label+' — Rigged Surface';obj.data.name=label+' — Rigged Surface Mesh'
N=len(obj.data.vertices);v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get('co',v.ravel())
print('COORDS',N,len(obj.data.polygons),v.min(0).tolist(),v.max(0).tolist(),flush=True)
B=[]
def add(n,h,t,p,area,r):B.append((n,np.array(h),np.array(t),p,area,r))
# Fit the original heavy boar's short four-legged frame and tall back armor.
add('root',(0,.04,.00),(0,.04,.20),None,'root',.2)
add('pelvis',(-.02,.37,.02),(-.01,.15,.10),'root','body',.22)
add('spine',(-.01,.15,.10),(0,-.06,.16),'pelvis','body',.22)
add('chest',(0,-.06,.16),(0,-.29,.17),'spine','body',.23)
add('neck',(0,-.29,.17),(.02,-.48,.02),'chest','head',.15)
add('head',(.02,-.48,.02),(.05,-.78,-.09),'neck','head',.14)
add('jaw',(.03,-.60,-.12),(.06,-.78,-.25),'head','jaw',.065)
add('ear.L',(.23,-.42,.13),(.34,-.30,.27),'head','ear',.07)
add('ear.R',(-.24,-.42,.13),(-.36,-.31,.27),'head','ear',.07)
add('tusk.L',(.19,-.67,-.15),(.25,-.80,.03),'jaw','tusk',.07)
add('tusk.R',(-.14,-.69,-.15),(-.20,-.87,.04),'jaw','tusk',.07)
# Shoulder plates and paired dangling strap/chain controls stay distinct
# from the body skin. Three mane sections preserve the tall bristled profile.
for n,s in [('L',1),('R',-1)]:
 add('shoulder_armor.'+n,(.23*s,-.12,.20),(.37*s,-.12,.08),'chest','armor',.13)
 add('harness_chain.'+n,(.35*s,.03,-.11),(.44*s,.10,-.28),'shoulder_armor.'+n,'chain',.06)
 add('back_plate.'+n,(.19*s,.14,.27),(.24*s,.36,.16),'spine','armor',.15)
add('mane_front',(0,-.31,.33),(0,-.27,.59),'chest','mane',.10)
add('mane_mid',(0,-.03,.37),(0,.04,.62),'spine','mane',.10)
add('mane_rear',(0,.23,.30),(0,.26,.49),'pelvis','mane',.10)
for n,s,yoff in [('L',1,.01),('R',-1,-.04)]:
 add('fore_shoulder.'+n,(.24*s,-.19,.02),(.24*s,-.24,-.22),'chest','fore',.125)
 add('fore_upper.'+n,(.24*s,-.24,-.22),(.25*s,-.28,-.40),'fore_shoulder.'+n,'fore',.10)
 add('fore_lower.'+n,(.25*s,-.28,-.40),(.24*s,-.33+yoff,-.57),'fore_upper.'+n,'fore',.085)
 add('fore_hoof.'+n,(.24*s,-.33+yoff,-.57),(.24*s,-.43+yoff,-.63),'fore_lower.'+n,'fore',.065)
 add('hind_hip.'+n,(.21*s,.34,.00),(.23*s,.39,-.21),'pelvis','hind',.13)
 add('hind_upper.'+n,(.23*s,.39,-.21),(.24*s,.36,-.40),'hind_hip.'+n,'hind',.11)
 add('hind_lower.'+n,(.24*s,.36,-.40),(.25*s,.54+yoff,-.56),'hind_upper.'+n,'hind',.085)
 add('hind_hoof.'+n,(.25*s,.54+yoff,-.56),(.25*s,.47+yoff,-.63),'hind_lower.'+n,'hind',.06)
add('tail_base',(0,.57,.12),(.025,.68,.06),'pelvis','tail',.055)
add('tail_mid',(.025,.68,.06),(.055,.80,-.05),'tail_base','tail',.045)
add('tail_tip',(.055,.80,-.05),(.08,.92,-.22),'tail_mid','tail',.055)
armdata=bpy.data.armatures.new(label+' — Anatomical Skeleton');arm=bpy.data.objects.new(label+' — Rig',armdata);bpy.context.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
for n,h,t,p,area,r in B:
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
x,y,z=v.T
def smooth(a,b,w):
 q=np.clip((w-a)/(b-a),0,1);return q*q*(3-2*q)
tail=smooth(.58,.73,y)*(1-smooth(.18,.30,z))
head=(1-smooth(-.50,-.23,y))
jaw=(1-smooth(-.61,-.50,y))*(1-smooth(-.08,.05,z))*smooth(-.34,-.24,z)
ear=smooth(.03,.23,z)*head*smooth(.14,.25,abs(x))
tusk=jaw*smooth(.10,.19,abs(x))
mane=smooth(.30,.45,z)*(1-smooth(.10,.23,abs(x)))
armor=smooth(.12,.23,abs(x))*smooth(-.10,.04,z)*(1-head)
chain=smooth(.30,.40,abs(x))*(1-smooth(-.02,.12,z))*(1-smooth(.35,.52,y))*smooth(-.36,-.25,y)
leg=(1-smooth(-.28,.04,z))*(1-.95*tail)*(1-.86*head)
front=1-smooth(-.06,.12,y);back=smooth(.10,.28,y)
gates={'root':np.full(N,.00001),'body':(.025+.975*(1-tail))*(1-.75*leg)*(1-.70*head)*(1-.7*mane)*(1-.65*armor),
 'head':(.02+.98*head)*(1-.8*jaw)*(1-.8*ear)*(1-.8*tusk)*(1-.95*tail),
 'jaw':.002+.998*jaw,'ear':.001+.999*ear,'tusk':.001+.999*tusk,
 'mane':.002+.998*mane,'armor':.012+.988*armor,'chain':.002+.998*chain,'tail':.001+.999*tail,
 'fore':(.005+.995*leg)*(.12+.88*front),'hind':(.005+.995*leg)*(.12+.88*back)}
# Fit by distance to actual joint segments. Normalize, smooth across welded
# positions plus topology, then retain eight influences. UV seams remain intact.
scores=[]
for n,h,t,p,area,r in B:
 d=t-h;q=np.clip(((v-h)@d)/(d@d),0,1);dist=np.sum((v-(h+q[:,None]*d))**2,axis=1)
 scores.append((dist+r*r*.20+.0003)**-2.2*gates[area])
w=np.array(scores,dtype=np.float32).T.copy();w/=w.sum(1,keepdims=True)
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
def clip(name,poses):
 act=bpy.data.actions.new(name);arm.animation_data_create();arm.animation_data.action=act
 for f,rot in poses:
  for b in arm.pose.bones:
   b.rotation_mode='XYZ';b.rotation_euler=tuple(math.radians(t) for t in rot.get(b.name,(0,0,0)));b.keyframe_insert(data_path='rotation_euler',frame=f,group=b.name)
 track=arm.animation_data.nla_tracks.new();track.name=name;strip=track.strips.new(name,1,act);strip.name=name;track.mute=True
 arm.animation_data.action=None
 return act
# Heavy breathing/snort posture, subtle mane sway and tail flick. The second
# clip isolates stance motion, leaving gameplay attacks undefined.
breathe={'chest':(1.0,0,.4),'neck':(-1.4,0,.4),'head':(.9,0,-.5),'jaw':(.55,0,0),'mane_front':(0,0,.9),'mane_mid':(0,0,-1.0),'tail_mid':(0,0,2.2),'tail_tip':(0,0,-3)}
shift={'fore_upper.L':(2.5,0,.8),'fore_lower.L':(-3,0,0),'fore_hoof.L':(1.5,0,0),'shoulder_armor.L':(0,0,1.4),'harness_chain.L':(0,0,-1.8),'neck':(0,0,1.1),'head':(-.8,0,-.7)}
idle=clip('Tusker Boar Demon Fengxi — Idle Snort',[(1,{}),(17,breathe),(33,{'chest':(.2,0,-.3),'neck':(.5,0,0),'tail_mid':(0,0,-2.2),'tail_tip':(0,0,3)}),(49,{})])
pose=clip('Tusker Boar Demon Fengxi — Stance Shift Preview',[(1,{}),(17,shift),(33,{})])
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
original=next((root/'external_multi').glob(asset+'_original_albedo.png'))
image=bpy.data.images.load(str(original),check_existing=False);image.name=label+' — Original 2K Color';print('IMAGE_SIZE',tuple(image.size),len(image.pixels),flush=True);image.pack()
assert tuple(image.size)==(2048,2048)
for mat in obj.data.materials:
 for node in mat.node_tree.nodes:
  if node.type=='TEX_IMAGE':node.image=image
bpy.ops.wm.save_as_mainfile(filepath=str(out/(asset+'_editable.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/(asset+'_rig.glb')),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
result={'id':asset,'bones':len(B),'triangles':len(obj.data.polygons),'welded_positions':V,'bone_names':[b[0] for b in B],'metrics':metrics}
(out/(asset+'_rig_metrics.json')).write_text(json.dumps(result,indent=2));print('RIG_METRICS',json.dumps(result),flush=True)
