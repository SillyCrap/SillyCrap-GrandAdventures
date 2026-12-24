"""First scoped idle rig for authentic Marty. The owner OBJ is unrigged.
Distal wings are deformable independently, hands/arm/leg joints are fitted but
only constrained idle microposes are authored/tested; no face/finger or walk claim."""
import bpy,sys,math,numpy as np,json
from pathlib import Path
from mathutils import Vector
root=Path.cwd();stem='marty_mcfly_temporal_drifter'
bpy.ops.wm.open_mainfile(filepath=str(root/(stem+'_editable.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH')
# Coordinates are normalized from the owner's actual mesh, front -Y in Blender.
spec={
 'pelvis':((0,.04,.40),(0,.04,.49),None),
 'spine':((0,.04,.49),(0,.04,.61),'pelvis'),
 'chest':((0,.04,.61),(0,.04,.73),'spine'),
 'neck':((0,.03,.73),(0,.025,.80),'chest'),
 'head':((0,.025,.80),(0,.02,.96),'neck'),
}
for s,k in [(1,'L'),(-1,'R')]:
 def p(x,y,z):return (s*x,y,z)
 spec.update({
  'clavicle.'+k:(p(.025,.035,.71),p(.155,.036,.70),'chest'),
  'upper_arm.'+k:(p(.155,.036,.70),p(.204,.004,.59),'clavicle.'+k),
  'forearm.'+k:(p(.204,.004,.59),p(.253,-.035,.525),'upper_arm.'+k),
  'hand.'+k:(p(.253,-.035,.525),p(.302,-.090,.502),'forearm.'+k),
  'thigh.'+k:(p(.075,.038,.43),p(.099,.029,.245),'pelvis'),
  'shin.'+k:(p(.099,.029,.245),p(.10,.07,.107),'thigh.'+k),
  'foot.'+k:(p(.10,.07,.107),p(.10,-.025,.035),'shin.'+k),
  'upper_wing.'+k:(p(.079,.114,.735),p(.39,.157,.873),'chest'),
  'lower_wing.'+k:(p(.066,.118,.72),p(.355,.117,.604),'chest'),
 })
ad=bpy.data.armatures.new(stem+'_Skeleton');arm=bpy.data.objects.new(stem+'_Rig',ad);bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm;arm.select_set(True);o.select_set(False)
bpy.ops.object.mode_set(mode='EDIT')
for name,(h,t,par) in spec.items():
 b=ad.edit_bones.new(name);b.head=h;b.tail=t
 if par:b.parent=ad.edit_bones[par]
bpy.ops.object.mode_set(mode='OBJECT')
arm['asset_id']=stem; arm['role']='dimension_guide'; arm['rig_status']='owner-source-first-pass-idle'
o.parent=arm;mod=o.modifiers.new('Anatomically fitted guide idle','ARMATURE');mod.object=arm;mod.use_deform_preserve_volume=True
coords=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',coords);coords=coords.reshape(-1,3)
names=list(spec); n=len(coords); w=np.zeros((n,len(names)),dtype=np.float32)
def smooth(a,b,v):
 u=np.clip((v-a)/(b-a),0,1);return u*u*(3-2*u)
x,y,z=coords.T;ax=np.abs(x)
# Body weighting for the vest and neck: adjacent chains with soft overlap.
zone_head=smooth(.755,.825,z)*(1-smooth(.105,.165,ax))
zone_leg=1-smooth(.385,.465,z)
zone_arm=smooth(.12,.205,ax)*smooth(.41,.48,z)*(1-smooth(.755,.805,z))
zone_arm*=(1-zone_head)*(1-smooth(.035,.087,y))
zone_wing=smooth(.075,.103,y)*smooth(.105,.20,ax)*smooth(.52,.58,z)
# Root taper limits strain at wings' sewn-looking attachment on the rear vest.
zone_wing*=1-smooth(.93,1.,z)
for name in names:
 h,t,par=spec[name];h=np.array(h);t=np.array(t);d=t-h
 u=np.clip(((coords-h)@d)/(d@d),0,1);dist=np.linalg.norm(coords-h-u[:,None]*d,axis=1)
 if name.startswith(('upper_wing.','lower_wing.')):
  k=name[-1];match=(x>0) if k=='L' else (x<=0)
  upper=smooth(.695,.771,z)
  w[:,names.index(name)]=match*zone_wing*(upper if name.startswith('upper') else 1-upper)
 elif name.startswith(('clavicle','upper_arm','forearm','hand')):
  match=(x>0) if name[-1]=='L' else (x<=0)
  w[:,names.index(name)]=match*zone_arm*np.exp(-(dist/.06)**2)
 elif name.startswith(('thigh','shin','foot')):
  match=(x>0) if name[-1]=='L' else (x<=0)
  w[:,names.index(name)]=match*zone_leg*np.exp(-(dist/.07)**2)
 elif name in ('head','neck'):
  w[:,names.index(name)]=zone_head*np.exp(-(dist/.07)**2)
 else:
  w[:,names.index(name)]=np.exp(-(dist/.10)**2)
# Normalize group families independently for fully controlled body/limbs/wings.
families=[([i for i,nm in enumerate(names) if nm in ('pelvis','spine','chest')],np.maximum(0.,1-zone_head-zone_leg-zone_arm)),
 ([i for i,nm in enumerate(names) if nm in ('head','neck')],zone_head),
 ([i for i,nm in enumerate(names) if nm.startswith(('clavicle','upper_arm','forearm','hand'))],zone_arm),
 ([i for i,nm in enumerate(names) if nm.startswith(('thigh','shin','foot'))],zone_leg)]
for ids,zone in families:
 v=w[:,ids]; denom=v.sum(axis=1); w[:,ids]=v*(zone/np.maximum(denom,1e-10))[:,None]*(1-zone_wing)[:,None]
# Largest eight weights to preserve adjacent joint overlap; normalized, no untouched verts.
top=np.argpartition(w,-8,axis=1)[:,-8:]; mask=np.zeros_like(w,dtype=bool);np.put_along_axis(mask,top,True,axis=1);w*=mask
ws=w.sum(axis=1);bad=ws<=1e-10;w[bad,names.index('pelvis')]=1;w/=w.sum(axis=1)[:,None]
for i,name in enumerate(names):
 g=o.vertex_groups.new(name=name)
 for j in np.flatnonzero(w[:,i]>1e-6):g.add([int(j)],float(w[j,i]),'REPLACE')
o['rig_status']='first_pass_idle_weighted';o['owner_source_preserved']=True
# One physically modest idle; no linear root sliding, no fabricated lip-sync.
arm.animation_data_create();action=bpy.data.actions.new('idle');arm.animation_data.action=action
anim={'chest':(math.radians(.6),0,math.radians(.15)),'head':(math.radians(1.7),math.radians(.8),math.radians(.9)),
      'upper_wing.L':(0,0,math.radians(2.4)),'upper_wing.R':(0,0,math.radians(-2.4)),
      'lower_wing.L':(0,0,math.radians(-1.6)),'lower_wing.R':(0,0,math.radians(1.6)),
      'forearm.L':(math.radians(1.),0,0),'forearm.R':(math.radians(1.),0,0)}
for frame,amount in [(1,0),(25,1),(49,0),(73,-1),(97,0)]:
 for name,angles in anim.items():
  b=arm.pose.bones[name];b.rotation_mode='XYZ';b.rotation_euler=tuple(s*amount for s in angles);b.keyframe_insert(data_path='rotation_euler',frame=frame,group=name)
scene=bpy.context.scene;scene.render.fps=24;scene.frame_start=1;scene.frame_end=97
edges=np.empty(len(o.data.edges)*2,dtype=np.int32);o.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
base=np.linalg.norm(coords[edges[:,0]]-coords[edges[:,1]],axis=1);use=base>1e-5
metrics={}
for fr in [1,13,25,37,49,61,73,85,97]:
 scene.frame_set(fr);dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);mesh=ev.to_mesh()
 q=np.empty(len(mesh.vertices)*3,dtype=np.float32);mesh.vertices.foreach_get('co',q);q=q.reshape(-1,3)
 stretch=np.linalg.norm(q[edges[:,0]]-q[edges[:,1]],axis=1)[use]/base[use]
 if fr in [25,73]:
  chosen=edges[use]
  for key,ids in [('compressed',np.argsort(stretch)[:6]),('stretched',np.argsort(stretch)[-6:])]:
   for k in ids:
    a,b=chosen[k]
    print('EDGE_DIAG',fr,key,float(stretch[k]),float(base[use][k]),coords[a].tolist(),coords[b].tolist(),
      [(names[i],round(float(w[a,i]),3),round(float(w[b,i]),3)) for i in range(len(names)) if w[a,i]>.001 or w[b,i]>.001],flush=True)
 metrics[str(fr)]={'max' :float(stretch.max()),'min':float(stretch.min()),'severe_over_1p6':int(np.count_nonzero(stretch>1.6)), 'severe_under_0p6':int(np.count_nonzero(stretch<.6))}
 ev.to_mesh_clear()
print('IDLE_DEFORM',json.dumps(metrics),flush=True)
# Reject severe edge strain in authored animation; preserve prior unrigged file instead.
assert all(v['severe_over_1p6']==0 and v['severe_under_0p6']==0 for v in metrics.values()),'Idle poses contain severe stretch; not promoting'
scene.frame_set(1);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=str(root/(stem+'_first_pass_rig.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/(stem+'_rigged.glb')),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_influence_nb=8,export_all_influences=True)
print('RIG_DONE',len(names),{name:int(np.count_nonzero(w[:,i])) for i,name in enumerate(names)},flush=True)
(root/(stem+'_idle_qa.json')).write_text(json.dumps({'bones':names,'clip':'idle','frames':metrics},indent=2))
