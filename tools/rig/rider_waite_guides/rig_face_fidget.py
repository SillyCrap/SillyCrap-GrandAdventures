"""Source-specific mouth and gesture variants for the two dimensional guides.
Actual sculpted Marty mandibles and Professor lower jaw only. Compound-eye surfaces
stay untouched; not a facial reconstruction, lip-sync system, or walking claim.
"""
import bpy,sys,math,numpy as np,json
from pathlib import Path
from mathutils import Euler
root=Path.cwd();stem=sys.argv[sys.argv.index('--')+1];prof=stem.startswith('professor')
bpy.ops.wm.open_mainfile(filepath=str(root/(stem+'_first_pass_rig.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH');arm=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
scene=bpy.context.scene;scene.render.fps=24
coords=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',coords);coords=coords.reshape(-1,3)
x,y,z=coords.T
bpy.context.view_layer.objects.active=arm;arm.select_set(True);o.select_set(False);bpy.ops.object.mode_set(mode='EDIT')
if prof:
 specs={'jaw':((0,-.100,.726),(0,-.166,.692),'head')}
else:
 # Asymmetry follows source face close-up and actual point bounds.
 specs={'mandible.L':((.032,-.110,.806),(.027,-.117,.780),'head'),
        'mandible_tip.L':((.027,-.117,.780),(.012,-.108,.759),'mandible.L'),
        'mandible.R':((-.048,-.108,.804),(-.050,-.114,.777),'head'),
        'mandible_tip.R':((-.050,-.114,.777),(-.037,-.107,.750),'mandible.R')}
for nm,(h,t,parent) in specs.items():
 bone=arm.data.edit_bones.new(nm);bone.head=h;bone.tail=t;bone.parent=arm.data.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
orig=[g.name for g in o.vertex_groups];names=orig+list(specs)
groups={g.name:g for g in o.vertex_groups}
for nm in specs:groups[nm]=o.vertex_groups.new(name=nm)
w=np.zeros((len(coords),len(names)),dtype=np.float32)
for v in o.data.vertices:
 for g in v.groups:w[v.index,g.group]=g.weight
def smooth(a,b,v):
 u=np.clip((v-a)/(b-a),0,1);return u*u*(3-2*u)
new=w.copy()
# Give the front-lower facial structures a consistent head-following base before
# adding jaw/mandible controls; otherwise an idle head turn tears the original
# neck/face overlap where the mouth appendages meet the rigid head shell.
face_support=smooth(.686 if prof else .727,.708 if prof else .766,z)*(1-smooth(.743 if prof else .815,.773 if prof else .844,z))*smooth(.104 if prof else .07,.143 if prof else .103,-y)*(1-smooth(.06,.10,np.abs(x)))
new*=1-face_support[:,None];new[:,names.index('head')]+=face_support
mask_total=np.zeros(len(coords),dtype=np.float32)
if prof:
 # The owner source has actual lower teeth, chin/lip and open oral recess.
 # Keep upper lip, whiskers, goggles and compound eyes fixed.
 jaw=smooth(.115,.151,-y)*(1-smooth(.043,.074,np.abs(x)))*smooth(.662,.686,z)*(1-smooth(.709,.735,z))
 mask_total=jaw.astype('float32')
 new*=1-mask_total[:,None]
 new[:,names.index('jaw')]=mask_total
else:
 for k in ('L','R'):
  root1,mid,_=specs['mandible.'+k];mid2,tip,_=specs['mandible_tip.'+k]
  def proximity(h,t):
   h=np.array(h);t=np.array(t);d=t-h
   along=np.clip(((coords-h)@d)/(d@d),0,1)
   distance=np.linalg.norm(coords-h-along[:,None]*d,axis=1)
   return distance,along
  d1,t1=proximity(root1,mid);d2,t2=proximity(mid2,tip)
  side=(x>0) if k=='L' else (x<0)
  d=np.minimum(d1,d2)
  mask=(1-smooth(.0045,.015,d))*side*smooth(.084,.106,-y)*(1-smooth(.799,.823,z))*smooth(.738,.754,z)
  # Weight mostly where source protrusions diverge from upper facial plate.
  lower=1-smooth(.772,.792,z)
  new*=1-mask[:,None]
  new[:,names.index('mandible.'+k)]+=mask*(1-lower)
  new[:,names.index('mandible_tip.'+k)]+=mask*lower
  mask_total+=mask
# Mild surface adjacency smoothing across precisely affected mouth boundary only.
edges=np.empty(len(o.data.edges)*2,dtype=np.int32);o.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
j=np.concatenate([edges[:,0],edges[:,1]]);k=np.concatenate([edges[:,1],edges[:,0]])
deg=np.bincount(j,minlength=len(coords)).astype('float32')
valid=(mask_total>.001)|(face_support>.001)
# Dilate only the local neighborhood; preserve distant eyes, body and original gear.
for _ in range(4):
 spread=np.zeros(len(coords),dtype=np.int32);np.add.at(spread,j,valid[k])
 valid|=(spread>0)&(z<(.77 if prof else .84))&(y<(-.09 if prof else -.065))&(np.abs(x)<.11)

for _ in range(7):
 q=np.zeros_like(new);np.add.at(q,j,new[k]);q/=np.maximum(deg,1)[:,None]
 new[valid]=.68*new[valid]+.32*q[valid]
# Keep unrelated source vertices, including compound eyes, exactly unmodified.
top=np.argpartition(new,-8,axis=1)[:,-8:];m=np.zeros_like(new,dtype=bool);np.put_along_axis(m,top,True,axis=1);new*=m;new/=np.maximum(new.sum(axis=1),1e-20)[:,None]
changed=np.flatnonzero(np.max(np.abs(new-w),axis=1)>1e-6)
for i in changed:
 vi=int(i);old=[g.group for g in o.data.vertices[vi].groups]
 for j in old:groups[names[j]].remove([vi])
 for j in np.flatnonzero(new[vi]>1e-6):groups[names[j]].add([vi],float(new[vi,j]),'REPLACE')
for nm in specs:
 wi=new[:,names.index(nm)]
 print('MOUTH_CONTROL',nm,'weighted vertices',int(np.sum(wi>.001)),'strong vertices',int(np.sum(wi>.7)),'max',float(wi.max()),flush=True)
 assert np.sum(wi>.05)>15
old=arm.animation_data.action;assert old and old.name=='idle';old.use_fake_user=True
def reset():
 for pb in arm.pose.bones:
  pb.rotation_mode='XYZ';pb.rotation_euler=(0,0,0);pb.location=(0,0,0);pb.scale=(1,1,1)
 bpy.context.view_layer.update()
def pose(nm,ang):
 if nm in arm.pose.bones:arm.pose.bones[nm].rotation_euler=Euler(tuple(math.radians(a) for a in ang),'XYZ')
def key(nm,frame):
 arm.pose.bones[nm].keyframe_insert(data_path='rotation_euler',frame=frame,group=nm)
# Source-specific local facial gesture (not lip sync): genuine jaw/mandible movement.
mouth=bpy.data.actions.new('mouth_gesture');mouth.use_fake_user=True;arm.animation_data.action=mouth
def mouth_pose(a,t):
 if prof:
  pose('jaw',(2.4*a,0,.1*t))
 else:
  pose('mandible.L',(0.7*a,0,2.3*a));pose('mandible.R',(-0.7*a,0,-2.3*a))
  pose('mandible_tip.L',(0.5*a,0,1.25*a));pose('mandible_tip.R',(-.5*a,0,-1.25*a))
for frame,a,t in [(1,0,0),(5,1,.4),(9,.25,.2),(13,.82,1),(17,0,0),(21,.6,-.2),(25,0,0)]:
 scene.frame_set(frame);reset();mouth_pose(a,t)
 for nm in specs:key(nm,frame)
# Specific fidget: antenna/wing motion, head and lower forearm gestures with a small mouth beat.
fidget=bpy.data.actions.new('fidget');fidget.use_fake_user=True;arm.animation_data.action=fidget
fidget_names=set(specs)
if prof:
 fidget_names.update(['head','chest','antenna.L','antenna.R','antenna_tip.L','antenna_tip.R','wing.L','wing.R','lower_forearm.L','lower_forearm.R','upper_forearm.L','upper_forearm.R'])
else:
 fidget_names.update(['head','chest','upper_wing.L','upper_wing.R','lower_wing.L','lower_wing.R','forearm.L','forearm.R'])
for frame,amt,twist in [(1,0,0),(12,1,.4),(24,.55,1),(36,-.35,-.3),(49,0,0)]:
 scene.frame_set(frame);reset();mouth_pose(max(amt,0)*.65,twist)
 if prof:
  pose('head',(1.0*amt,.65*twist,.55*amt));pose('chest',(.45*amt,0,.4*twist))
  for k,s in [('L',1),('R',-1)]:
   pose('antenna.'+k,(.9*amt,0,.65*s*twist));pose('antenna_tip.'+k,(.75*s*twist,0,.55*amt))
   pose('wing.'+k,(0,.4*s*twist,1.5*s*amt))
   pose('lower_forearm.'+k,(1.6*s*amt,.7*twist,0));pose('upper_forearm.'+k,(.35*amt,0,0))
 else:
  pose('head',(1.65*amt,.9*twist,.8*amt));pose('chest',(.5*amt,0,.5*twist))
  for k,s in [('L',1),('R',-1)]:
   pose('upper_wing.'+k,(0,.5*s*twist,3.*s*amt));pose('lower_wing.'+k,(0,.3*s*amt,-2.*s*twist));pose('forearm.'+k,(1.4*s*amt,.45*twist,0))
 for nm in fidget_names:key(nm,frame)
# Native source evaluated at original vertex positions, actual mouth-region movement,
# protected compound-eye region unchanged for isolated mouth gesture.
edge_len=np.linalg.norm(coords[edges[:,0]]-coords[edges[:,1]],axis=1);use=edge_len>1e-5
eye=(z>.78 if prof else z>.825)&(np.abs(x)>(.065 if prof else .05))&(y<(-.115 if prof else -.07))
mouth_zone=mask_total>.1
metrics={}
for act,frames in [(old,[1,13,25,37,49,61,73,85,97]),(mouth,list(range(1,26,2))),(fidget,list(range(1,50,4)))]:
 arm.animation_data.action=act;reset();clip={}
 for fr in frames:
  scene.frame_set(fr);dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);mesh=ev.to_mesh()
  q=np.empty(len(mesh.vertices)*3,dtype=np.float32);mesh.vertices.foreach_get('co',q);q=q.reshape(-1,3)
  stretch=np.linalg.norm(q[edges[:,0]]-q[edges[:,1]],axis=1)[use]/edge_len[use];d=np.linalg.norm(q-coords,axis=1)
  clip[str(fr)]={'max':float(stretch.max()),'min':float(stretch.min()),'severe_over_1p6':int(np.count_nonzero(stretch>1.6)),'severe_under_0p6':int(np.count_nonzero(stretch<.6)),
                'mouth_movement':float(d[mouth_zone].max()),'protected_eye_movement':float(d[eye].max()),'max_movement':float(d.max())}
  ev.to_mesh_clear()
 metrics[act.name]=clip
 print('FACE_MOTION_SUMMARY',act.name,'max',max(m['max'] for m in clip.values()),'min',min(m['min'] for m in clip.values()),'severe',sum(m['severe_over_1p6']+m['severe_under_0p6'] for m in clip.values()),'mouth',max(m['mouth_movement'] for m in clip.values()),'eye',max(m['protected_eye_movement'] for m in clip.values()),flush=True)
(root/(stem+'_face_fidget_qa.json')).write_text(json.dumps({'mouth_bones':list(specs),'frames':metrics},indent=2))
assert all(m['severe_over_1p6']==0 and m['severe_under_0p6']==0 for clip in metrics.values() for m in clip.values()),'face/fidget exceeds mesh strain gate'
assert max(m['protected_eye_movement'] for m in metrics['mouth_gesture'].values())<.00005,'compound eye geometry moved'
assert max(m['mouth_movement'] for m in metrics['mouth_gesture'].values())>.0005,'mouth geometry did not visibly move'
assert max(m['max_movement'] for m in metrics['idle'].values())>.001,'old verified idle lost'
arm.animation_data.action=old;reset();scene.frame_set(1)
o['motion_status']='specific_mouth_gesture_and_fidget';o['no_compound_eye_lids']=True
bpy.ops.object.select_all(action='DESELECT');o.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=str(root/(stem+'_face_fidget_editable.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/(stem+'_face_fidget.glb')),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='ACTIONS',export_influence_nb=8,export_all_influences=True)
print('FACE_EXPORT_DONE',stem,flush=True)
