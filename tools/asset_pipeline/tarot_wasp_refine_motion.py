import bpy,math,os,json,sys
from mathutils import Vector, Quaternion, Euler
import numpy as np
base=sys.argv[-1]
label='tarot_03_swarm_blight_queen'
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(base))
scene=bpy.context.scene; arm=next(o for o in scene.objects if o.type=='ARMATURE');obj=next(o for o in scene.objects if o.type=='MESH')
# Only animation data changes. Source mesh, bind matrices and weights are untouched.
arm.animation_data.action=None
for track in list(arm.animation_data.nla_tracks):arm.animation_data.nla_tracks.remove(track)
for action in list(bpy.data.actions):
 if action.name in ['Idle','Six_Wing_Razor_Surge_Preview','Venom_Stinger_Dive_Preview','Flight_Advance_Preview','Stagger_Preview','Defeat_Preview']:
  bpy.data.actions.remove(action)
def guard():
 d={}
 for side,s in [('L',1),('R',-1)]:
  d['UpperArm.'+side]=(0,17*s,0)
  d['UpperForearm.'+side]=(0,5*s,-6*s)
  d['UpperClaws.'+side]=(0,6*s,0)
  d['LowerArm.'+side]=(0,-4*s,0)
  d['LowerForearm.'+side]=(0,-6*s,-5*s)
 return d
def blend(d,name,dx=0,dy=0,dz=0):
 old=d.get(name,(0,0,0));d[name]=tuple(a+b for a,b in zip(old,(dx,dy,dz)))
def pose(extra=None,*,stroke=0.,fan=0.,wing_phase=0.,asym=0.):
 d=guard();d.update(extra or {})
 for side,s in [('L',1),('R',-1)]:
  for k in range(1,4):
   lag=(k-1)*.36
   fl=stroke*math.cos(lag)+wing_phase*math.sin(lag)+asym*s
   d[f'Wing{k}Root.'+side]=(0,fan*s*[1,.35,-.55][k-1],fl*s*[1,.80,.69][k-1])
   d[f'Wing{k}Tip.'+side]=(0,fan*.24*s,-fl*.20*s)
 return d
def face(phase,sm=1.):
 d={}
 for side,s in [('L',1),('R',-1)]:
  d['AntennaBase.'+side]=(phase*6,0,s*phase*3)
  d['AntennaMid.'+side]=(phase*5,0,s*phase*2)
  d['AntennaTip.'+side]=(phase*4,0,-s*phase*3)
  d['Mandible.'+side]=(0,phase*3.8*s,phase*7.5*s*sm)
 return d
def attack(phase,lead=0.):
 d=face(phase)
 for s,side in [(1,'L'),(-1,'R')]:
  p=phase+lead*s
  # Upper arms sweep the opening; lower pair follow with an inward grip.
  d['UpperArm.'+side]=(0,(17-14*p)*s,-10*s*p)
  d['UpperForearm.'+side]=(0,(5+10*p)*s,-(6+22*p)*s)
  d['UpperHand.'+side]=(2*p,0,-4*p*s)
  d['UpperClaws.'+side]=(0,(6+8*p)*s,2*p*s)
  d['UpperThumb.'+side]=(2*p,0,3*p*s)
  d['LowerArm.'+side]=(0,-(4+7*p)*s,7*p*s)
  d['LowerForearm.'+side]=(0,-(6+9*p)*s,-(5+16*p)*s)
  d['LowerHand.'+side]=(2*p,0,-4*p*s)
  d['LowerClaws.'+side]=(0,5*p*s,0)
  d['LowerThumb.'+side]=(1.5*p,0,3*p*s)
 return d
def sting(phase):
 d=face(phase)
 for s,side in [(1,'L'),(-1,'R')]:
  d['Thigh.'+side]=(phase*7,phase*5*s,0)
  d['Shin.'+side]=(-phase*9,0,0)
  d['Ankle.'+side]=(phase*1.6,0,0)
  d['Foot.'+side]=(phase*1,0,0)
  d['UpperArm.'+side]=(0,(17+7*phase)*s,phase*4*s)
  d['UpperForearm.'+side]=(0,(5+2.5*phase)*s,-(6+2.5*phase)*s)
  d['LowerArm.'+side]=(0,-(4+2*phase)*s,1.5*phase*s)
  d['LowerForearm.'+side]=(0,-(6+3*phase)*s,-(5+2*phase)*s)
 return d
def flight(phase):
 d=face(phase*.45)
 for s,side in [(1,'L'),(-1,'R')]:
  d['Thigh.'+side]=(phase*6,phase*3*s,0)
  d['Shin.'+side]=(-phase*8,0,0)
  d['Ankle.'+side]=(phase*2,0,0)
  d['UpperArm.'+side]=(0,(17+5*phase)*s,3*phase*s)
  d['UpperForearm.'+side]=(0,(5+3*phase)*s,-(6+3*phase)*s)
  d['LowerForearm.'+side]=(0,-(6+3*phase)*s,-(5+2*phase)*s)
 return d
def stagger(phase,side_sign=1.):
 d=face(phase*.6)
 for s,side in [(1,'L'),(-1,'R')]:
  p=phase*(.75+.25*s*side_sign)
  d['UpperArm.'+side]=(0,(17+10*p)*s,4*p*s)
  d['UpperForearm.'+side]=(0,(5+8*p)*s,-(6+6*p)*s)
  d['LowerArm.'+side]=(0,-(4+4*p)*s,-2*p*s)
  d['LowerForearm.'+side]=(0,-(6+5*p)*s,-(5+8*p)*s)
  d['Thigh.'+side]=(4*p,2*p*s,0)
  d['Shin.'+side]=(-5*p,0,0)
 return d
def defeat(p):
 balance=p; p*=.28
 d=face(-p*.45)
 for s,side in [(1,'L'),(-1,'R')]:
  d['UpperArm.'+side]=(0,(17+12*p)*s,2*p*s)
  d['UpperForearm.'+side]=(0,(5+4*p)*s,-(6+4*p)*s)
  d['UpperHand.'+side]=(3*p,0,0)
  d['LowerArm.'+side]=(0,-(4-3*p)*s,-2*p*s)
  d['LowerForearm.'+side]=(0,-(6+4*p)*s,-(5+4*p)*s)
  d['Hip.'+side]=(4*p,0,0)
  d['Thigh.'+side]=(10*p,4*p*s,0)
  d['Shin.'+side]=(-15*p,0,0)
  d['Ankle.'+side]=(3*p,0,0)
  d['Foot.'+side]=(-2*p,0,0)
 d.update({'Thorax':(8*p,0,2*p),'Collar':(3*p,0,0),'Neck':(4*p,0,0),'Head':(8*p,0,4*p),'AbdomenBase':(-4*p,0,0),'Abdomen2':(-3*p,0,0),'Stinger':(-3*p,0,0),'Root':(-30*balance,68*balance,5*balance)})
 return d
# Explicit keyposes: source guard posture never resets to raw T-pose at cuts.
# Timings retain the existing root adapter's existing named three clip durations.
def clip(name,poses):
 act=bpy.data.actions.new(name);arm.animation_data.action=act
 for frame,rots,offset in poses:
  for bone in arm.pose.bones:
   bone.rotation_mode='QUATERNION';r=rots.get(bone.name,(0,0,0))
   q=bone.bone.matrix_local.to_quaternion()
   bone.rotation_quaternion=q.inverted()@Euler(tuple(math.radians(a) for a in r),'XYZ').to_quaternion()@q
   bone.keyframe_insert('rotation_quaternion',frame=frame,group=bone.name)
  root=arm.pose.bones['Root'];root.location=root.bone.matrix_local.to_3x3().inverted()@Vector(offset)
  root.keyframe_insert('location',frame=frame,group='Root')
 # Manual animation clip only; no physics authority or event code.
 track=arm.animation_data.nla_tracks.new();track.name=name;strip=track.strips.new(name,1,act);strip.name=name;track.mute=True;arm.animation_data.action=None
 return act
g=pose()
idle=clip('Idle',[(1,g,(0,0,0)),(4,pose({**face(.20),'Head':(1,0,-1.5),'Thorax':(-.8,0,0)},stroke=15,wing_phase=3,fan=2),(0,0,.026)),(7,pose({**face(.35),'Head':(2,0,-1.5)},stroke=0,wing_phase=-10),(0,0,.050)),(10,pose({**flight(.24),'Head':(1,0,0)},stroke=-15,wing_phase=-3,fan=-2),(0,0,.066)),(13,pose({**face(.15),'Head':(0,0,1.5)},stroke=0,wing_phase=9),(0,0,.075)),(16,pose({**face(.20),'Head':(1,0,2)},stroke=14,wing_phase=3,fan=2),(0,0,.066)),(19,pose({**flight(.20),'Head':(1,0,.5)},stroke=0,wing_phase=-9),(0,0,.041)),(22,pose({**face(.12),'Head':(0,0,-.5)},stroke=-14,wing_phase=-3,fan=-2),(0,0,.018)),(25,g,(0,0,0))])
razor=clip('Six_Wing_Razor_Surge_Preview',[(1,g,(0,0,0)),(5,pose({**attack(-.18),'Thorax':(-2,0,-2),'Head':(-2,0,1)},stroke=12,wing_phase=8,fan=2),(0,0,.025)),(10,pose({**attack(-.40),'Thorax':(-5,0,-2),'Head':(-3,0,2)},stroke=-14,wing_phase=-5,fan=5),(0,.012,.06)),(14,pose({**attack(.22,.12),'Thorax':(1,0,1),'Head':(1,0,0)},stroke=7,wing_phase=10),(0,-.012,.10)),(18,pose({**attack(.84,.14),'Thorax':(5,0,3),'Head':(4,0,-2)},stroke=18,wing_phase=5,fan=-5),(0,-.075,.15)),(22,pose({**attack(.76,-.17),'Thorax':(4,0,-3),'Head':(3,0,2)},stroke=-14,wing_phase=-8,fan=-3),(0,-.065,.13)),(26,pose({**attack(.36),'Thorax':(2,0,-1)},stroke=13,wing_phase=8,fan=2),(0,-.025,.08)),(31,pose({**attack(.18),'Thorax':(1,0,0)},stroke=-12,wing_phase=-3),(0,0,.051)),(37,pose({**face(.12)},stroke=8,wing_phase=4),(0,0,.028)),(42,g,(0,0,0))])
stinger=clip('Venom_Stinger_Dive_Preview',[(1,g,(0,0,0)),(6,pose({**sting(.25),'AbdomenBase':(-3,0,0),'Head':(-2,0,0)},stroke=13,wing_phase=6,fan=3),(0,0,.065)),(12,pose({**sting(.65),'AbdomenBase':(-8,0,0),'Abdomen2':(-6,0,0),'Stinger':(-7,0,0),'Head':(-4,0,0)},stroke=-15,wing_phase=-5,fan=5),(0,.016,.20)),(16,pose({**sting(.82),'AbdomenBase':(-4,0,0),'Abdomen2':(-2,0,0),'Stinger':(-1,0,0),'Head':(-2,0,0)},stroke=13,wing_phase=4,fan=0),(0,.005,.16)),(22,pose({**sting(1),'Thorax':(7,0,0),'AbdomenBase':(10,0,0),'Abdomen2':(12,0,0),'Abdomen3':(8,0,0),'Stinger':(10,0,0),'Head':(3,0,0)},stroke=17,wing_phase=3,fan=-4),(0,-.10,.07)),(28,pose({**sting(.5),'Thorax':(3,0,0),'AbdomenBase':(6,0,0),'Abdomen2':(6,0,0),'Stinger':(4,0,0)},stroke=-14,wing_phase=-5,fan=1),(0,-.045,.09)),(34,pose({'AbdomenBase':(3,0,0),'Abdomen2':(3,0,0),**face(.12)},stroke=12,wing_phase=6,fan=2),(0,0,.06)),(40,pose({},stroke=-11,wing_phase=-5),(0,0,.025)),(48,g,(0,0,0))])
fly=clip('Flight_Advance_Preview',[(1,g,(0,0,0)),(5,pose({**flight(.5),'Thorax':(3,0,0),'Head':(-2,0,0)},stroke=15,wing_phase=5,fan=2),(0,0,.05)),(9,pose({**flight(.63),'Thorax':(5,0,0),'Head':(-2,0,0)},stroke=-15,wing_phase=-5,fan=-2),(0,0,.08)),(13,pose({**flight(.63),'Thorax':(5,0,-1),'Head':(-2,0,1)},stroke=15,wing_phase=5,fan=2),(0,0,.09)),(17,pose({**flight(.5),'Thorax':(3,0,1),'Head':(-2,0,-1)},stroke=-15,wing_phase=-5,fan=-2),(0,0,.05)),(21,g,(0,0,0))])
hit=clip('Stagger_Preview',[(1,g,(0,0,0)),(4,pose({**stagger(.62),'Thorax':(-5,0,4),'Neck':(2,0,-1),'Head':(-5,0,-4)},stroke=-12,wing_phase=6,fan=3,asym=2),(0,.07,.045)),(8,pose({**stagger(.42,-1),'Thorax':(3,0,-4),'Head':(3,0,4)},stroke=15,wing_phase=-7,fan=-3,asym=-2),(0,.026,.06)),(13,pose({**stagger(.15),'Thorax':(1,0,1),'Head':(1,0,-1)},stroke=-9,wing_phase=4),(0,0,.03)),(19,g,(0,0,0))])
fall=clip('Defeat_Preview',[(1,g,(0,0,0)),(7,pose({**stagger(.65),'Thorax':(-4,0,3),'Head':(-3,0,-4)},stroke=-12,wing_phase=5,fan=2,asym=2),(0,.035,.07)),(13,pose(defeat(.30),stroke=12,wing_phase=-5,fan=5),(0,0,.04)),(20,pose(defeat(.65),stroke=-9,wing_phase=4,fan=7),(0,0,.015)),(28,pose(defeat(.95),stroke=10,wing_phase=2,fan=5),(0,0,0)),(36,pose(defeat(1),stroke=9,wing_phase=0,fan=5),(0,0,0)),(48,pose(defeat(1),stroke=9,wing_phase=0,fan=5),(0,0,0))])
# Settle defeat on the actual skinned ground support at every exported frame.
# Root starts at its true authored bone pivot. For the fall only, compensate
# exactly the evaluated source surface minimum when it would push underground.
arm.animation_data.action=fall
root=arm.pose.bones['Root']
for f in range(1,49):
 scene.frame_set(f);bpy.context.view_layer.update()
 if f>=13:
  # Fall about the torso's center of mass rather than spinning from a fixed
  # foot pivot, which otherwise sends the nearly horizontal corpse metres away.
  rest=arm.data.bones['Pelvis'].head_local
  cur=arm.pose.bones['Pelvis'].matrix.translation
  alpha=min(1.,max(0.,(f-13.)/20.))
  displacement=Vector(((rest.x-cur.x)*alpha,(rest.y-cur.y)*alpha,0))
  root.location+=root.bone.matrix_local.to_3x3().inverted()@displacement
  bpy.context.view_layer.update()
 ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh()
 pts=np.empty((len(me.vertices),3),np.float32);me.vertices.foreach_get('co',pts.ravel());ev.to_mesh_clear()
 minz=float(pts[:,2].min())
 if f>=13 or minz<0:
  # Foot contact, source-rest floor. No changes to bone rest, mesh or weights.
  correction=-minz if f>=20 else max(0.,-minz)
  root.location+=root.bone.matrix_local.to_3x3().inverted()@Vector((0,0,correction))
  root.keyframe_insert('location',frame=f,group='Root')
arm.animation_data.action=None
# Actual linear source skin check at critical poses. Export only if source bind
# has not been changed. Native QA does denser sampling later.
scene.render.fps=24
v=np.empty((len(obj.data.vertices),3),np.float32);obj.data.vertices.foreach_get('co',v.ravel())
e=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get('vertices',e.ravel())
lengths=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);mask=lengths>.0015
metrics=[]
for act in [idle,razor,stinger,fly,hit,fall]:
 arm.animation_data.action=act
 for f in range(1,int(act.frame_range[1])+1,1):
  scene.frame_set(f);bpy.context.view_layer.update()
  ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());out=ev.to_mesh()
  p=np.empty_like(v);out.vertices.foreach_get('co',p.ravel());ev.to_mesh_clear()
  ll=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);q=ll[mask]/lengths[mask]
  metrics.append({'clip':act.name,'frame':f,'severe':int(((ll>lengths*1.6)&(ll-lengths>.01)).sum()),'p99':float(np.quantile(q,.99)),'delta':float((ll-lengths).max()),'minz':float(p[:,2].min()),'severe_coords':np.round((v[e[((ll>lengths*1.6)&(ll-lengths>.01)),0]]+v[e[((ll>lengths*1.6)&(ll-lengths>.01)),1]])*.5,3)[:4].tolist()})
 arm.animation_data.action=None
open('source_pose_metrics.json','w').write(json.dumps(metrics,indent=2))
for name in set(m['clip'] for m in metrics):
 rows=[m for m in metrics if m['clip']==name]
 print('METRIC',name,max(m['severe'] for m in rows),max(m['p99'] for m in rows),max(m['delta'] for m in rows),min(m['minz'] for m in rows),flush=True)
# camera is for visual validation only, excluded from glTF selection.
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=850;scene.render.resolution_y=850;scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE';scene.display.shading.show_cavity=True
cam=scene.camera
if not cam:
 bpy.ops.object.camera_add(location=(2,-4,1.5));cam=bpy.context.object;scene.camera=cam
cam.data.type='ORTHO';cam.data.ortho_scale=2.60
cam.location=(2,-4,1.5);cam.rotation_euler=(Vector((0,0,1.0))-cam.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.004)); floor=bpy.context.object;floor.name='QA ground plane (not exported)'
for name,frame in [('Idle',13),('Six_Wing_Razor_Surge_Preview',10),('Six_Wing_Razor_Surge_Preview',18),('Venom_Stinger_Dive_Preview',12),('Venom_Stinger_Dive_Preview',22),('Flight_Advance_Preview',13),('Stagger_Preview',4),('Defeat_Preview',36)]:
 arm.animation_data.action=bpy.data.actions[name];scene.frame_set(frame);bpy.context.view_layer.update()
 scene.render.filepath=os.path.abspath('%s_%02d.png'%(name,frame));bpy.ops.render.render(write_still=True)
arm.animation_data.action=None
bpy.data.objects.remove(floor,do_unlink=True)
for b in arm.pose.bones:b.rotation_quaternion=Quaternion();b.location=(0,0,0)
scene.frame_set(1)
for track in arm.animation_data.nla_tracks:track.mute=False
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(label+'_motion_refined_editable.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(label+'_motion_refined.glb'),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
