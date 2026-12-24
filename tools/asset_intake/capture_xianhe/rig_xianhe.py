import bpy,math,sys,numpy as np,json,pathlib
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]; asset=args[0]; root=pathlib.Path(args[1]); out=pathlib.Path(args[2]);out.mkdir(exist_ok=True,parents=True)
source=root/'native'/(asset+'.glb')
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=obj;obj.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
assert not obj.data.validate(verbose=False,clean_customdata=False)
obj.data.update()
label='Shadow-Wing Crane Xianhe'
obj.name=label+' — Rigged Surface';obj.data.name=label+' — Rigged Surface Mesh'
N=len(obj.data.vertices);v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get('co',v.ravel())
print('COORDS',N,len(obj.data.polygons),v.min(0).tolist(),v.max(0).tolist(),flush=True)
B=[]
def add(n,h,t,p,area,r):B.append((n,np.array(h),np.array(t),p,area,r))
# Source anatomy: raised, drooping wing silhouettes; long S-neck, nonmirrored
# dangling legs, broad swept tail and open sculpted beak. Y negative = front.
add('root',(0,0,-.18),(0,0,0),None,'root',.12)
add('pelvis',(0,.065,-.16),(0,.015,-.055),'root','body',.13)
add('spine',(0,.015,-.055),(0,-.03,.09),'pelvis','body',.13)
add('chest',(0,-.03,.09),(0,-.09,.245),'spine','body',.13)
add('neck_base',(0,-.09,.245),(0,-.135,.375),'chest','neck',.07)
add('neck_mid',(0,-.135,.375),(0,-.165,.505),'neck_base','neck',.065)
add('neck_upper',(0,-.165,.505),(0,-.20,.59),'neck_mid','neck',.06)
add('head',(0,-.20,.59),(0,-.27,.72),'neck_upper','head',.09)
add('upper_beak',(0,-.31,.62),(0,-.60,.33),'head','beak',.035)
add('lower_beak',(0,-.29,.57),(0,-.54,.31),'head','jaw',.028)
add('crest_base',(0,-.17,.73),(0,-.10,.82),'head','crest',.05)
add('crest_tip',(0,-.10,.82),(0,-.04,.94),'crest_base','crest',.045)
for sign,side in [(-1,'R'),(1,'L')]:
 def pt(a,b,c):return (a*sign,b,c)
 a='wing.'+side
 add('scapula.'+side,pt(.09,-.035,.17),pt(.24,-.07,.21),'chest',a,.08)
 add('wing_upper.'+side,pt(.24,-.07,.21),pt(.41,-.12,.29),'scapula.'+side,a,.085)
 add('wing_fore.'+side,pt(.41,-.12,.29),pt(.50,-.17,.51),'wing_upper.'+side,a,.08)
 add('wing_wrist.'+side,pt(.50,-.17,.51),pt(.52,-.18,.61),'wing_fore.'+side,a,.07)
 add('wing_claw.'+side,pt(.52,-.18,.61),pt(.65,-.18,.72),'wing_wrist.'+side,a,.045)
 add('secondary_feather.'+side,pt(.37,-.14,.20),pt(.42,-.17,-.20),'wing_upper.'+side,a,.075)
 add('primary_feather_01.'+side,pt(.55,-.19,.47),pt(.79,-.21,.15),'wing_wrist.'+side,a,.09)
 add('primary_feather_02.'+side,pt(.79,-.21,.15),pt(.87,-.24,-.24),'primary_feather_01.'+side,a,.08)
 add('primary_feather_03.'+side,pt(.87,-.24,-.24),pt(.69,-.25,-.60),'primary_feather_02.'+side,a,.06)
# Source legs: one forward-flexed and one extended behind at distinct poses.
add('hip.R',(-.095,.055,-.15),(-.12,.135,-.30),'pelvis','leg.R',.07)
add('thigh.R',(-.12,.135,-.30),(-.13,.16,-.43),'hip.R','leg.R',.052)
add('shin.R',(-.13,.16,-.43),(-.18,-.10,-.68),'thigh.R','leg.R',.048)
add('foot.R',(-.18,-.10,-.68),(-.18,-.14,-.76),'shin.R','leg.R',.043)
add('talons.R',(-.18,-.14,-.76),(-.18,-.20,-.83),'foot.R','leg.R',.045)
add('hip.L',(.095,.055,-.15),(.105,.13,-.28),'pelvis','leg.L',.07)
add('thigh.L',(.105,.13,-.28),(.12,.15,-.45),'hip.L','leg.L',.05)
add('shin.L',(.12,.15,-.45),(.125,-.035,-.77),'thigh.L','leg.L',.042)
add('foot.L',(.125,-.035,-.77),(.14,-.07,-.85),'shin.L','leg.L',.045)
add('talons.L',(.14,-.07,-.85),(.15,-.15,-.91),'foot.L','leg.L',.052)
add('tail_base',(0,.13,.02),(0,.28,-.10),'pelvis','tail',.07)
add('tail_mid',(0,.28,-.10),(0,.46,-.29),'tail_base','tail',.08)
add('tail_tip',(0,.46,-.29),(0,.57,-.50),'tail_mid','tail',.07)
add('chest_strap.R',(-.09,-.23,.025),(-.10,-.20,-.26),'chest','strap',.04)
add('chest_strap.L',(.08,-.23,.025),(.07,-.19,-.35),'chest','strap',.04)
armdata=bpy.data.armatures.new(label+' — Anatomical Skeleton');arm=bpy.data.objects.new(label+' — Rig',armdata);bpy.context.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
for n,h,t,p,area,r in B:
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
x,y,z=v.T
def smooth(a,b,w):
 q=np.clip((w-a)/(b-a),0,1);return q*q*(3-2*q)
wing=smooth(.12,.33,abs(x))*(1-smooth(.68,.79,z))*(.10+.9*(1-smooth(.02,.17,y)))
tail=smooth(.14,.33,y)*(1-smooth(.15,.25,z))*(1-smooth(.23,.33,abs(x)))
head=smooth(.49,.61,z)*(1-smooth(.18,.27,abs(x)))
neck=smooth(.20,.35,z)*(1-smooth(.50,.65,z))*(1-smooth(.12,.23,abs(x)))
beak=(1-smooth(-.36,-.28,y))*smooth(.24,.32,z)*(1-smooth(.12,.18,abs(x)))
# Exposed sculpted lower mandible; tiny local rotation only. Bone spans
# remain source-matched and the original beak geometry is never severed.
jaw=beak*(1-smooth(-.016,.05,z-(.61+1.05*(y+.31))))
crest=smooth(.67,.83,z)*(1-smooth(.18,.30,abs(x)))*(1-beak)
leg=1-smooth(-.47,-.20,z)
leg*=1-smooth(.24,.30,abs(x))
strap=(1-smooth(-.15,-.06,y))*(1-smooth(.15,.25,abs(x)))*(1-smooth(.04,.15,z))*smooth(-.53,-.32,z)
rside=1-smooth(-.07,.03,x);lside=smooth(-.025,.07,x)
gates={'root':np.full(N,.000001),'body':(.015+.985*(1-wing))*(1-.95*tail)*(1-.86*leg)*(1-.85*head)*(1-.55*neck),
'neck':(.004+.996*neck)*(1-.93*wing)*(1-.95*beak),
'head':(.005+.995*head)*(1-.92*crest)*(1-.95*beak),
'beak':.00001+beak*(1-.90*jaw),'jaw':.00001+jaw,'crest':.0001+crest,
'tail':.0001+tail,'strap':.0001+strap}
for side,mask in [('R',rside),('L',lside)]:
 gates['wing.'+side]=(.00001+wing*mask)
 gates['leg.'+side]=(.00001+leg*mask*(1-.95*wing)*(1-.91*tail)*(1-.85*strap))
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
# Local wing sweep and subtle independent feather drift: both wings are
# source-open, so this is a restrained grounded/flying-readiness preview,
# not a complete flight or gait. Slight neck/crest breathing and strap fidget.
idle_pose={'chest':(1.0,0,.45),'neck_base':(.9,0,.5),'neck_mid':(-1.1,0,-.6),'neck_upper':(.4,.4,.8),'head':(.7,-.4,-.6),'crest_base':(.8,0,.7),'crest_tip':(-1.3,0,1.6),'tail_mid':(.5,0,1.5),'tail_tip':(.8,0,2),'chest_strap.R':(1.2,0,-.7),'chest_strap.L':(.9,0,1)}
wing_pose={}
for sg,side in [(1,'L'),(-1,'R')]:
 idle_pose['primary_feather_02.'+side]=(0,sg*.65,sg*1.15)
 idle_pose['primary_feather_03.'+side]=(0,sg*.7,sg*1.5)
 wing_pose['wing_upper.'+side]=(.75,sg*.5,sg*1.0)
 wing_pose['wing_fore.'+side]=(1.2,sg*.5,sg*1.2)
 wing_pose['wing_wrist.'+side]=(.9,sg*.8,sg*1.5)
 wing_pose['primary_feather_01.'+side]=(sg*.5,0,sg*1.6)
 wing_pose['primary_feather_02.'+side]=(sg*.75,sg*.5,sg*1.7)
 wing_pose['primary_feather_03.'+side]=(sg*.6,sg*.5,sg*2.0)
 wing_pose['secondary_feather.'+side]=(.6,0,sg*1.1)
wing_pose.update({'neck_mid':(-.5,0,.6),'head':(.7,0,-.5),'lower_beak':(.55,0,0),'tail_mid':(.55,0,.7)})
idle=clip('Xianhe — Idle Watchful Breath',[(1,{}),(17,idle_pose),(33,{k:tuple(-a*.6 for a in w) for k,w in idle_pose.items()}),(49,{})])
pose=clip('Xianhe — Wing and Feather Preview',[(1,{}),(19,wing_pose),(37,{})])
base=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);good=base>.002
# Local repair keeps the same tested wing amplitudes, smoothing only welded
# neighborhoods around actual overstretching edges, not stiffening the whole crane.
def measure():
 metrics=[];bad=set()
 for act in [idle,pose]:
  arm.animation_data.action=act
  for f in np.linspace(1,int(act.frame_range[1]),9).astype(int):
   scene.frame_set(int(f));bpy.context.view_layer.update();deps=bpy.context.evaluated_depsgraph_get();ev=obj.evaluated_get(deps);mesh=ev.to_mesh();outv=np.empty_like(v);mesh.vertices.foreach_get('co',outv.ravel());ev.to_mesh_clear()
   ratio=np.ones(len(edges),np.float32);ratio[good]=np.linalg.norm(outv[edges[:,0]]-outv[edges[:,1]],axis=1)[good]/base[good]
   bad.update(inv[edges[(ratio>1.48)&good]].ravel().tolist())
   q=ratio[good]
   metrics.append({'clip':act.name,'frame':int(f),'max_scale':float(q.max()),'p99':float(np.quantile(q,.99)),'over_1_6':int((q>1.6).sum()),'vert_max_motion':float(np.linalg.norm(outv-v,axis=1).max())})
 return metrics,bad
metrics,bad=measure()
for repair in range(4):
 if not any(m['over_1_6'] for m in metrics):break
 region=np.zeros(V,dtype=bool);region[list(bad)]=True
 for hop in range(3):
  near=region[we[:,0]]|region[we[:,1]];region[we[near].ravel()]=True
 print('LOCAL_XIANHE_REPAIR',repair,int(region.sum()),sum(m['over_1_6'] for m in metrics),flush=True)
 for step in range(12):
  updated=np.empty_like(ww)
  for j in range(ww.shape[1]):
   sums=np.bincount(dstid,weights=ew*ww[srcid,j],minlength=V)
   updated[:,j]=np.where(den>0,sums/np.maximum(den,1e-8),ww[:,j])
  ww[region]=.15*ww[region]+.85*updated[region];ww/=ww.sum(1,keepdims=True)
 rows=np.flatnonzero(region[inv]);sub=ww[inv[rows]];newids=np.argpartition(sub,-8,axis=1)[:,-8:];newvals=np.take_along_axis(sub,newids,1);newvals/=newvals.sum(1,keepdims=True)
 for g in groups:g.remove(rows.tolist())
 for row,vi in enumerate(rows):
  for j,value in zip(newids[row],newvals[row]):
   if value>1e-7:groups[j].add([int(vi)],float(value),'REPLACE')
 metrics,bad=measure()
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
