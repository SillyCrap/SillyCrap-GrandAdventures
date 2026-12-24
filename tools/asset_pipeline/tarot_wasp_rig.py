import bpy, numpy as np, math, os, json
from mathutils import Vector, Quaternion
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('wasp_lod0.blend'))
label='tarot_03_swarm_blight_queen'
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
obj.name=label+'_Mesh';obj.data.name=label+'_Surface'
obj.data.validate(verbose=False,clean_customdata=False);obj.data.update()
B=[]
def add(n,h,t,p=None,group='body',r=.08):B.append((n,tuple(h),tuple(t),p,group,r))
def xyz(x,y,z,s=1):return (x*s,y,z)
add('Root',(0,0,.02),(0,0,.17),None,'root',.18)
add('Pelvis',(0,-.06,.94),(0,-.055,1.05),'Root','body',.16)
add('Waist',(0,-.055,1.05),(0,-.085,1.16),'Pelvis','body',.13)
add('Thorax',(0,-.085,1.16),(0,-.075,1.36),'Waist','body',.15)
add('Collar',(0,-.075,1.36),(0,-.12,1.47),'Thorax','body',.14)
add('Neck',(0,-.12,1.47),(0,-.16,1.51),'Collar','body',.095)
add('Head',(0,-.16,1.51),(0,-.16,1.75),'Neck','head',.14)
# Crown integral to the head; no fake hinge. Abdominal armor telescopes using
# pivots inside the actual rear assembly, ending at the real sculpted stinger.
add('AbdomenBase',(0,.025,.94),(0,.065,.78),'Pelvis','abdomen',.14)
add('Abdomen2',(0,.065,.78),(0,.058,.64),'AbdomenBase','abdomen',.15)
add('Abdomen3',(0,.058,.64),(0,.035,.50),'Abdomen2','abdomen',.14)
add('Abdomen4',(0,.035,.50),(0,-.020,.40),'Abdomen3','abdomen',.10)
add('Stinger',(0,-.02,.40),(0,-.045,.23),'Abdomen4','stinger',.045)
add('StingerHoneyDrop',(0,-.045,.23),(0,-.045,.17),'Stinger','stinger',.018)
for side,s in [('L',1),('R',-1)]:
 def sidebone(n,h,t,p,group,r):add(n+'.'+side,xyz(*h,s),xyz(*t,s),p,group+side,r)
 sidebone('Mandible',(.049,-.286,1.47),(.077,-.335,1.39),'Head','jaw',.040)
 sidebone('AntennaBase',(.043,-.263,1.68),(.151,-.260,1.73),'Head','ant',.035)
 sidebone('AntennaMid',(.151,-.260,1.73),(.236,-.268,1.682),'AntennaBase.'+side,'ant',.030)
 sidebone('AntennaTip',(.236,-.268,1.682),(.303,-.277,1.593),'AntennaMid.'+side,'ant',.027)
 for k,(r,m,t) in enumerate([
  ((.125,.025,1.43),(.445,.144,1.66),(.77,.31,1.87)),
  ((.125,.042,1.355),(.42,.145,1.45),(.65,.25,1.53)),
  ((.12,.016,1.29),(.415,.095,1.102),(.625,.168,.96))],1):
  group='wing'+str(k)
  sidebone('Wing%dRoot'%k,r,m,'Thorax',group,.17)
  sidebone('Wing%dTip'%k,m,t,'Wing%dRoot.'%k+side,group,.15)
 for name,points in [
  ('Upper',[(.155,-.075,1.36),(.245,-.078,1.325),(.410,-.084,1.323),(.620,-.123,1.321),(.713,-.127,1.306),(.782,-.14,1.258)]),
  ('Lower',[(.13,-.043,1.24),(.18,-.052,1.20),(.246,-.054,1.079),(.354,-.108,.913),(.371,-.121,.847),(.388,-.12,.754)])]:
  group='arm'+name
  p='Thorax'
  for k,n in enumerate(['Shoulder','Arm','Forearm','Hand','Claws']):
   token=name+n
   sidebone(token,points[k],points[k+1],p,group,.073 if k<3 else (.048 if k==3 else .036))
   p=token+'.'+side
  # Distinct anatomically present hooked opposing digit (not extra invented digits).
  if name=='Upper':
   sidebone(name+'Thumb',(.697,-.127,1.30),(.735,-.165,1.248),name+'Hand.'+side,group,.024)
  else:
   sidebone(name+'Thumb',(.35,-.122,.838),(.333,-.151,.786),name+'Hand.'+side,group,.023)
 p='Pelvis'
 points=[(.125,-.065,.98),(.197,-.087,.898),(.24,-.157,.612),(.239,-.025,.302),(.282,-.102,.105),(.325,-.257,.036)]
 for k,n in enumerate(['Hip','Thigh','Shin','Ankle','Foot']):
  sidebone(n,points[k],points[k+1],p,'leg',.11 if k<2 else .075)
  p=n+'.'+side
 sidebone('Toes',(.325,-.257,.036),(.365,-.32,.016),'Foot.'+side,'leg',.041)
# Honey drop integrated under mandibles; source long thin hanging streak, stays with jaw/head.
# It is fused into chest and cannot be animated independently without a reconstruction.
armdata=bpy.data.armatures.new(label+'_Skeleton');arm=bpy.data.objects.new(label+'_Rig',armdata);bpy.context.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
for n,h,t,p,g,r in B:
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
N=len(obj.data.vertices);v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get('co',v.ravel())
x,y,z=v.T;ax=abs(x)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
dist=[]
for n,h,t,p,g,r in B:
 h=np.array(h);t=np.array(t);d=t-h;q=np.clip(((v-h)@d)/(d@d),0,1)
 dist.append(np.sum((v-(h+q[:,None]*d))**2,axis=1))
dist=np.array(dist,dtype=np.float32).T
# Source-specific regional gates: membranes behind body, front antennae distinct
# from top membrane, lower arms in front, legs not confused with rear abdomen.
# Distance-based competition inside each body region keeps left/right separate.
wingreg=smooth(.105,.19,ax)*smooth(-.025,.025,y)*smooth(.89,1.02,z)
antreg=smooth(.04,.11,ax)*smooth(1.53,1.62,z)*(1-smooth(-.15,-.09,y))
jawreg=smooth(.015,.047,ax)*(1-smooth(-.27,-.18,y))*smooth(1.32,1.39,z)*(1-smooth(1.48,1.53,z))
headreg=smooth(1.42,1.53,z)*(1-.98*wingreg)*(1-.95*antreg)*(1-.75*jawreg)
abdreg=(1-smooth(.90,1.02,z))*(1-smooth(.16,.23,ax))*smooth(-.26,-.12,y)*smooth(.19,.30,z)
stingreg=(1-smooth(.38,.44,z))*(1-smooth(.045,.092,ax))
legreg=(1-smooth(.94,1.02,z))*smooth(.105,.20,ax)*(1-.7*wingreg)*(1-.999*smooth(.27,.32,ax)*smooth(.66,.70,z))
upperreg=smooth(.182,.29,ax)*smooth(1.19,1.24,z)*(1-smooth(1.36,1.43,z))*(1-smooth(-.012,.038,y))
lowerreg=smooth(.13,.24,ax)*smooth(.64,.69,z)*(1-smooth(1.21,1.29,z))*(1-smooth(.0,.05,y))
# Lower claw tip reaches z=.72, x=.38. The source hand is physically separated
# from thigh armor. Clean leakage at distal claws before graph smoothing.
lower_hand=smooth(.265,.305,ax)*(1-smooth(.90,.98,z))*smooth(.64,.69,z)*(1-smooth(-.02,.05,y))
upper_hand=smooth(.59,.65,ax)*smooth(1.20,1.24,z)*(1-smooth(1.34,1.40,z))*(1-smooth(-.03,.03,y))
wing_exclusive=smooth(.17,.25,ax)*smooth(.025,.07,y)*smooth(.9,.96,z)
gates={}
for side,s in [('L',1),('R',-1)]:
 lr=smooth(-.05,.045,s*x)
 for k in range(1,4):gates['wing'+str(k)+side]=wingreg*lr
 gates['ant'+side]=antreg*lr;gates['jaw'+side]=jawreg*lr
 gates['armUpper'+side]=upperreg*lr;gates['armLower'+side]=lowerreg*lr
 gates['leg'+side]=legreg*lr
gates.update({'root':np.zeros(N),'abdomen':abdreg,'stinger':stingreg,'head':headreg,'body':(1-.97*wingreg)*(1-.93*headreg)*(1-.95*abdreg)*(1-.90*legreg)*(1-.92*upperreg)*(1-.92*lowerreg)*(1-.96*stingreg)})
# Compute per-region probability from minimum anatomical segment distance, then
# intra-region normalized weight. This suppresses neighboring rear membrane leakage
# while permitting a smooth short joint transition where armor physically connects.
G=list(gates);gw=[]
for g in G:
 inds=[i for i,b in enumerate(B) if b[4]==g]
 d=np.min(dist[:,inds],axis=1)
 r=np.median([B[i][5] for i in inds])
 gw.append((d+(r*.3)**2)**-2.1*(.00003+.99997*gates[g])**2.7)
gw=np.array(gw,dtype=np.float32).T;gw/=gw.sum(1,keepdims=True)
for target,mask in [('armLower',lower_hand),('armUpper',upper_hand),('wing',wing_exclusive)]:
 group_ids=[j for j,group in enumerate(G) if group.startswith(target)]
 part=gw[:,group_ids].copy()
 part/=np.maximum(part.sum(1,keepdims=True),1e-16)
 gw*=1-mask[:,None]
 gw[:,group_ids]+=part*mask[:,None]
gw/=gw.sum(1,keepdims=True)
w=np.zeros((N,len(B)),np.float32)
for k,g in enumerate(G):
 inds=[i for i,b in enumerate(B) if b[4]==g]
 raw=np.stack([(dist[:,i]+(B[i][5]*.48)**2)**-2.7 for i in inds],axis=1)
 raw/=raw.sum(1,keepdims=True);w[:,inds]=raw*gw[:,k,None]
# Smooth only existing mesh adjacency, then normalize 8 native skin slots.
ee=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get('vertices',ee.ravel())
r=np.linalg.norm(v[ee[:,0]]-v[ee[:,1]],axis=1);src=np.concatenate([ee[:,0],ee[:,1]]);dst=np.concatenate([ee[:,1],ee[:,0]])
ew=np.tile(1/np.maximum(.0025,r),2);den=np.bincount(dst,weights=ew,minlength=N).astype(np.float32)
initial=w.copy()
for _ in range(4):
 new=np.empty_like(w)
 for j in range(w.shape[1]):
  sums=np.bincount(dst,weights=ew*w[src,j],minlength=N).astype(np.float32)
  new[:,j]=np.where(den>0,sums/np.maximum(den,1e-8),w[:,j])
 w=.20*initial+.65*new+.15*w;w/=w.sum(1,keepdims=True)
i=np.argpartition(w,-8,axis=1)[:,-8:];a=np.take_along_axis(w,i,axis=1);a/=a.sum(1,keepdims=True)
vgs=[obj.vertex_groups.new(name=b[0]) for b in B]
for vi in range(N):
 for j,s in zip(i[vi],a[vi]):
  if s>.00001:vgs[j].add([vi],float(s),'REPLACE')
obj.parent=arm;mod=obj.modifiers.new('Anatomy fitted skin','ARMATURE');mod.object=arm;mod.use_deform_preserve_volume=False
obj['asset_id']=label;obj['role']='tarot_dimension_superboss';arm.show_in_front=True
print('WEIGHTS',len(B),len(v),len(ee),len(obj.data.polygons),flush=True)
# Angles expressed in rest-global Blender axes, converted to each fitted bone's
# proper local space. All clips begin/end at the authored neutral, except idle
# continuity holds the lowered arms and hovering posture.
def clip(name,poses):
 act=bpy.data.actions.new(name);arm.animation_data_create();arm.animation_data.action=act
 for frame,rots,offset in poses:
  for bone in arm.pose.bones:
   bone.rotation_mode='QUATERNION'
   r=rots.get(bone.name,(0,0,0))
   # set specified global rest-axis Euler quaternion in bone local orientation
   from mathutils import Euler
   base=bone.bone.matrix_local.to_quaternion()
   bone.rotation_quaternion=base.inverted()@Euler(tuple(math.radians(a) for a in r),'XYZ').to_quaternion()@base
   bone.keyframe_insert('rotation_quaternion',frame=frame,group=bone.name)
  root=arm.pose.bones['Root']
  root.location=root.bone.matrix_local.to_3x3().inverted()@Vector(offset)
  root.keyframe_insert('location',frame=frame,group='Root')
 track=arm.animation_data.nla_tracks.new();track.name=name;strip=track.strips.new(name,1,act);strip.name=name;track.mute=True;arm.animation_data.action=None
 return act
# Neutral guard stance, arms leave T pose, two lower pairs curl inward.
def guard():
 d={}
 for side,s in [('L',1),('R',-1)]:
  d['UpperArm.'+side]=(0,17*s,0)
  d['UpperForearm.'+side]=(0,5*s,-6*s)
  d['UpperClaws.'+side]=(0,6*s,0)
  d['LowerArm.'+side]=(0,-4*s,0)
  d['LowerForearm.'+side]=(0,-6*s,-5*s)
 return d
def pose(extra,flap=0.,fan=0.):
 d=guard();d.update(extra)
 for sgn,side in [(1,'L'),(-1,'R')]:
  for k in range(1,4):
   delay={1:1,2:.79,3:.67}[k]
   d[f'Wing{k}Root.'+side]=(0,fan*sgn*[1,.4,-.65][k-1],flap*sgn*delay)
   d[f'Wing{k}Tip.'+side]=(0,fan*.35*sgn,-flap*.18*sgn)
 return d
g=guard()
def act_pose(kind,phase):
 d={}
 for s,side in [(1,'L'),(-1,'R')]:
  d['AntennaBase.'+side]=(phase*6,0,s*phase*4)
  d['AntennaMid.'+side]=(phase*5,0,s*phase*2)
  d['AntennaTip.'+side]=(phase*4,0,-s*phase*3)
  d['Mandible.'+side]=(0,phase*4*s,phase*8*s)
  if kind=='slash':
   d['UpperArm.'+side]=(0,(17-16*phase)*s,-9*s*phase)
   d['UpperForearm.'+side]=(0,(5+12*phase)*s,-(6+24*phase)*s)
   d['UpperClaws.'+side]=(0,(6+12*phase)*s,0)
   d['LowerArm.'+side]=(0,-(4+8*phase)*s,8*phase*s)
   d['LowerForearm.'+side]=(0,-(6+10*phase)*s,-(5+18*phase)*s)
  if kind=='sting':
   d['Thigh.'+side]=(phase*7,phase*6*s,0)
   d['Shin.'+side]=(-phase*9,0,0)
   d['UpperArm.'+side]=(0,(17+8*phase)*s,phase*4*s)
 return d
idle=clip('Idle',[(1,pose({},0,0),(0,0,0)),(7,pose({'Thorax':(-1,0,0),'Head':(2,0,0)},14,3),(0,0,.045)),(13,pose(act_pose('idle',.4),-14,-3),(0,0,.075)),(19,pose({},14,3),(0,0,.035)),(25,pose({},0,0),(0,0,0))])
slash=clip('Six_Wing_Razor_Surge_Preview',[(1,pose({},0,0),(0,0,0)),(10,pose({**act_pose('slash',-.35),'Thorax':(-5,0,-2),'Head':(-3,0,2)},-14,5),(0,0,.06)),(18,pose({**act_pose('slash',1),'Thorax':(6,0,3),'Head':(4,0,-2)},19,-6),(0,-.07,.15)),(30,pose({**act_pose('slash',.3),'Thorax':(1,0,0)},-12,2),(0,0,.065)),(42,pose({},0,0),(0,0,0))])
sting=clip('Venom_Stinger_Dive_Preview',[(1,pose({},0,0),(0,0,0)),(12,pose({**act_pose('sting',.6),'AbdomenBase':(-8,0,0),'Abdomen2':(-6,0,0),'Stinger':(-7,0,0),'Head':(-4,0,0)},-15,5),(0,0,.2)),(22,pose({**act_pose('sting',1),'Thorax':(7,0,0),'AbdomenBase':(10,0,0),'Abdomen2':(12,0,0),'Abdomen3':(8,0,0),'Stinger':(10,0,0),'Head':(3,0,0)},18,-5),(0,-.10,.07)),(32,pose({'AbdomenBase':(3,0,0),'Abdomen2':(3,0,0)},-12,2),(0,0,.08)),(48,pose({},0,0),(0,0,0))])
# Evaluate exact linear skin (same as glTF), not DQ Blender-only smoothing.
e=ee;base=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);mask=base>.0015
metrics=[];scene=bpy.context.scene;scene.render.fps=24
for anim in [idle,slash,sting]:
 arm.animation_data.action=anim
 for f in range(1,int(anim.frame_range[1])+1,3):
  scene.frame_set(f);bpy.context.view_layer.update();ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());out=ev.to_mesh();p=np.empty_like(v);out.vertices.foreach_get('co',p.ravel());ev.to_mesh_clear()
  leng=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);q=leng[mask]/base[mask]
  metrics.append({'clip':anim.name,'frame':f,'p99':float(np.quantile(q,.99)),'severe':int(((leng>base*1.6)&(leng-base>.010)).sum()),'max':float(np.max(q)),'max_delta':float(np.max(leng-base))})
 arm.animation_data.action=None
print('POSE METRICS',json.dumps(metrics),flush=True)
# Export distinct original animation tracks and editable native master.
for b in arm.pose.bones:b.rotation_quaternion=Quaternion();b.location=(0,0,0)
scene.frame_set(1)
for track in arm.animation_data.nla_tracks:track.mute=False
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(label+'_v2_editable.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(label+'_v2.glb'),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
open(label+'_v2_metrics.json','w').write(json.dumps({'bone_count':len(B),'triangles':len(obj.data.polygons),'joints':[b[0] for b in B],'poses':metrics},indent=2))
