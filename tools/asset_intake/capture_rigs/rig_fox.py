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
label='Phantom Blizzard Fox'
obj.name=label+' — Rigged Surface';obj.data.name=label+' — Rigged Surface Mesh'
N=len(obj.data.vertices);v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get('co',v.ravel())
print('COORDS',N,len(obj.data.polygons),v.min(0).tolist(),v.max(0).tolist(),flush=True)
B=[]
def add(n,h,t,p,area,r):B.append((n,np.array(h),np.array(t),p,area,r))
# Bones follow the diagonally posed native fox, not a mirrored creature template.
add('root',(.04,.02,-.12),(.04,.02,.08),None,'root',.2)
add('pelvis',(-.18,.13,-.10),(-.07,.02,-.03),'root','body',.17)
add('spine',(-.07,.02,-.03),(.10,-.08,.04),'pelvis','body',.17)
add('chest',(.10,-.08,.04),(.23,-.18,.10),'spine','body',.18)
add('neck',(.23,-.18,.10),(.30,-.30,.30),'chest','head',.13)
add('head',(.30,-.30,.30),(.33,-.49,.38),'neck','head',.14)
add('jaw',(.34,-.44,.30),(.31,-.59,.25),'head','jaw',.055)
add('ear.L',(.38,-.29,.52),(.43,-.26,.72),'head','ear',.05)
add('ear.R',(.18,-.29,.51),(.13,-.22,.72),'head','ear',.05)
# The four legs are oriented along the angled body and have separate digits.
for name,x0,y0,x1,y1,x2,y2,x3,y3,area in [
 ('fore.L',.35,-.23,.35,-.30,.38,-.40,.39,-.47,'fore'),
 ('fore.R',.18,-.22,.15,-.30,.13,-.38,.16,-.47,'fore'),
 ('hind.L',-.04,.13,.05,.16,.07,.26,.15,.21,'hind'),
 ('hind.R',-.23,.11,-.21,.07,-.14,.13,-.10,.03,'hind')]:
 parent='chest' if area=='fore' else 'pelvis'
 add(name+'_upper',(x0,y0,-.10),(x1,y1,-.31),parent,area,.09)
 add(name+'_lower',(x1,y1,-.31),(x2,y2,-.48),name+'_upper',area,.075)
 add(name+'_paw',(x2,y2,-.48),(x3,y3,-.56),name+'_lower',area,.07)
 add(name+'_claws',(x3,y3,-.56),(x3+.02,y3-.055,-.59),name+'_paw',area,.035)
# Tail paths individually follow the five clearly distinguishable sculpted
# plume ends: upper far left, upper center, right raised, right lowered,
# and the heavy lower sweeping plume. Separate multi-joint controls.
tails=[
 ('tail_outer_high',[(-.23,.18,-.07),(-.48,.33,.10),(-.56,.43,.36),(-.59,.51,.65),(-.77,.55,.85)],.11),
 ('tail_inner_high',[(-.18,.16,-.06),(-.32,.21,.12),(-.24,.21,.39),(-.25,.18,.66),(-.23,.20,.92)],.10),
 ('tail_right_high',[(-.20,.18,-.07),(-.05,.49,.03),(.25,.53,-.01),(.56,.51,.02),(.75,.45,.31)],.11),
 ('tail_right_low',[(-.19,.15,-.13),(-.03,.24,-.25),(.25,.07,-.30),(.59,.00,-.34),(.72,.03,-.49)],.11),
 ('tail_sweeping_low',[(-.22,.07,-.17),(-.45,-.10,-.33),(-.58,-.31,-.55),(-.50,-.45,-.73),(.02,-.63,-.82)],.12)]
for tn,points,r in tails:
 parent='pelvis'
 for j in range(len(points)-1):
  name=f'{tn}_{j+1:02d}';add(name,points[j],points[j+1],parent,'tail',r*(1-.12*j));parent=name
armdata=bpy.data.armatures.new(label+' — Anatomical Skeleton');arm=bpy.data.objects.new(label+' — Rig',armdata);bpy.context.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
for n,h,t,p,area,r in B:
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
x,y,z=v.T
def smooth(a,b,w):
 q=np.clip((w-a)/(b-a),0,1);return q*q*(3-2*q)
tail=np.maximum.reduce([smooth(.12,.32,y),smooth(.18,.38,-x),smooth(.46,.62,x)])*(1-(1-smooth(-.46,-.22,y))*smooth(.0,.25,z)*smooth(.0,.16,x))
head=(1-smooth(-.22,-.05,y))*smooth(.10,.27,z)*smooth(.03,.17,x)
ear=smooth(.48,.62,z)*head
jaw=(1-smooth(-.45,-.30,y))*(1-smooth(.31,.39,z))*smooth(.19,.27,z)*smooth(.04,.20,x)
leg=(1-smooth(-.30,-.03,z))*(1-.94*tail)
front=1-smooth(-.12,.02,y);back=smooth(-.17,.06,y)
gates={'root':np.full(N,.00001),'body':(.03+.97*(1-tail))*(1-.77*leg)*(1-.75*head),
 'head':(.02+.98*head)*(1-.86*jaw)*(1-.8*ear)*(1-.93*tail),'jaw':.001+.999*jaw,
 'ear':.001+.999*ear,'tail':.002+.998*tail,
 'fore':(.005+.995*leg)*(.15+.85*front)*(1-.9*head),
 'hind':(.005+.995*leg)*(.15+.85*back)}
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
# Fox's own gentle living motion. Independent plume tips alternate rather
# than all swaying together; no attack or capture behaviors implied.
breathe={'chest':(1.1,0,.7),'neck':(-1,0,-.5),'head':(.7,0,.4),'ear.L':(1.5,0,-1),'ear.R':(-1.4,0,1)}
fan={}
for idx,(tn,points,r) in enumerate(tails):
 sign=1 if idx%2==0 else -1
 breathe[tn+'_03']=(0,1.3*sign,1.6*sign);breathe[tn+'_04']=(.6,0,2.3*sign)
 fan[tn+'_02']=(.9,0,1.2*sign);fan[tn+'_03']=(0,1.5*sign,2.1*sign);fan[tn+'_04']=(1.1,0,3*sign)
idle=clip('Phantom Blizzard Fox — Idle Plume Drift',[(1,{}),(17,breathe),(33,{k:tuple(-v*.6 for v in r) for k,r in breathe.items()}),(49,{})])
pose=clip('Phantom Blizzard Fox — Tail Fan Preview',[(1,{}),(19,fan),(37,{})])
base=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);good=base>.002
# Local repair keeps the same tested plume amplitudes, smoothing only welded
# neighborhoods around actual overstretching edges, not stiffening the whole fox.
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
 print('LOCAL_FOX_REPAIR',repair,int(region.sum()),sum(m['over_1_6'] for m in metrics),flush=True)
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
original=next((root/'external').glob(asset+'_original_albedo.png'))
image=bpy.data.images.load(str(original),check_existing=False);image.name=label+' — Original 2K Color';print('IMAGE_SIZE',tuple(image.size),len(image.pixels),flush=True);image.pack()
assert tuple(image.size)==(2048,2048)
for mat in obj.data.materials:
 for node in mat.node_tree.nodes:
  if node.type=='TEX_IMAGE':node.image=image
bpy.ops.wm.save_as_mainfile(filepath=str(out/(asset+'_editable.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/(asset+'_rig.glb')),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
result={'id':asset,'bones':len(B),'triangles':len(obj.data.polygons),'welded_positions':V,'bone_names':[b[0] for b in B],'metrics':metrics}
(out/(asset+'_rig_metrics.json')).write_text(json.dumps(result,indent=2));print('RIG_METRICS',json.dumps(result),flush=True)
