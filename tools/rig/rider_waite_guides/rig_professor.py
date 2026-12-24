"""Professor Chan first-pass multi-limbed insect idle rig, fitted from actual owner sculpture.
No canonical animation, face or finger rig is claimed. Handheld scanner/scroll
remain original mesh, distinct weighted child controls preserve hand grip in the idle."""
import bpy,sys,math,numpy as np,json
from pathlib import Path
root=Path.cwd();stem='professor_chan_temporal_molter'
bpy.ops.wm.open_mainfile(filepath=str(root/(stem+'_editable.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH')
spec={
 'pelvis':((0,.045,.34),(0,.045,.43),None),
 'abdomen':((0,.025,.39),(0,.015,.24),'pelvis'),
 'spine':((0,.05,.43),(0,.065,.56),'pelvis'),
 'chest':((0,.065,.56),(0,.045,.68),'spine'),
 'neck':((0,.035,.68),(0,-.015,.755),'chest'),
 'head':((0,-.015,.755),(0,-.025,.91),'neck')
}
for s,k in [(1,'L'),(-1,'R')]:
 def p(x,y,z):return (s*x,y,z)
 # Two upper and two lower arm chains, fitted separately to the raised tool/scroll
 # poses and the lower natural claw pose. Scanner is model-right (front view left).
 elbow=p(.217,.015,.56 if s==1 else .60)
 wrist=p(.277,-.133,.63 if s==1 else .72)
 hand=p(.295,-.15,.665 if s==1 else .775)
 spec.update({
  'upper_clavicle.'+k:(p(.025,.05,.66),p(.132,.043,.66),'chest'),
  'upper_arm.'+k:(p(.132,.043,.66),elbow,'upper_clavicle.'+k),
  'upper_forearm.'+k:(elbow,wrist,'upper_arm.'+k),
  'upper_hand.'+k:(wrist,hand,'upper_forearm.'+k),
  'lower_clavicle.'+k:(p(.04,.065,.54),p(.133,.025,.515),'chest'),
  'lower_arm.'+k:(p(.133,.025,.515),p(.217,-.035,.444),'lower_clavicle.'+k),
  'lower_forearm.'+k:(p(.217,-.035,.444),p(.267,-.071,.363),'lower_arm.'+k),
  'lower_hand.'+k:(p(.267,-.071,.363),p(.287,-.09,.319),'lower_forearm.'+k),
  'thigh.'+k:(p(.08,.023,.355),p(.167,.016,.225),'pelvis'),
  'shin.'+k:(p(.167,.016,.225),p(.13,.053,.105),'thigh.'+k),
  'foot.'+k:(p(.13,.053,.105),p(.192,-.04,.026),'shin.'+k),
  'wing.'+k:(p(.084,.136,.57),p(.341,.06,.20),'chest'),
  'coat_tail.'+k:(p(.095,.16,.437),p(.15,.17,.14),'pelvis'),
  'antenna.'+k:(p(.079,-.058,.862),p(.15,-.055,.961),'head'),
  'antenna_tip.'+k:(p(.15,-.055,.961),p(.235,-.035,.974),'antenna.'+k)
 })
spec['scanner.R']=((-.286,-.15,.775),(-.300,-.08,.947),'upper_hand.R')
spec['scroll.L']=((.285,-.14,.66),(.342,-.18,.59),'upper_hand.L')
ad=bpy.data.armatures.new(stem+'_MultiLimbedSkeleton');arm=bpy.data.objects.new(stem+'_Rig',ad);bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm;arm.select_set(True);o.select_set(False)
bpy.ops.object.mode_set(mode='EDIT')
for name,(h,t,par) in spec.items():
 b=ad.edit_bones.new(name);b.head=h;b.tail=t
 if par:b.parent=ad.edit_bones[par]
bpy.ops.object.mode_set(mode='OBJECT')
arm['asset_id']=stem;arm['role']='dimension_guide';arm['rig_status']='owner-source-multiarm-first-pass-idle'
o.parent=arm;mod=o.modifiers.new('Original four-arm insect guide idle','ARMATURE');mod.object=arm;mod.use_deform_preserve_volume=True
coords=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',coords);coords=coords.reshape(-1,3)
names=list(spec); n=len(coords);w=np.zeros((n,len(names)),dtype=np.float32)
def smooth(a,b,v):
 u=np.clip((v-a)/(b-a),0,1);return u*u*(3-2*u)
x,y,z=coords.T;ax=np.abs(x)
zone_head=smooth(.710,.795,z)*(1-smooth(.165,.236,ax))
zone_wing=np.maximum(smooth(.015,.082,y)*smooth(.112,.225,ax),smooth(.286,.345,ax))*smooth(.09,.16,z)*(1-smooth(.54,.65,z))
zone_wing=np.maximum(zone_wing,smooth(.23,.285,ax)*(1-smooth(.245,.325,z))*smooth(.085,.15,z))
zone_upper=smooth(.095,.18,ax)*smooth(.43,.575,z)*(1-zone_head)*(1-zone_wing)*(1-smooth(.07,.145,y))
zone_lower=smooth(.115,.22,ax)*smooth(.24,.34,z)*(1-smooth(.49,.59,z))*(1-smooth(.035,.09,y))*(1-zone_wing)
zone_leg=(1-smooth(.18,.32,z))*(1-smooth(.065,.145,y))*(1-zone_wing)*(1-smooth(.19,.25,ax)*smooth(.09,.16,z))
zone_coat=smooth(.055,.13,y)*(1-smooth(.34,.45,z))*(1-zone_wing)
zone_antenna=smooth(.9,.961,z)*smooth(.09,.18,ax)*(1-smooth(.018,.06,y))*(1-smooth(.235,.285,ax))
zone_scan=(x<0)*smooth(.217,.282,ax)*smooth(.715,.815,z)*(1-smooth(.025,.075,y))
zone_scroll=(x>0)*smooth(.223,.286,ax)*smooth(.48,.565,z)*(1-smooth(-.085,-.02,y))
zone_prop=np.maximum(zone_scan,zone_scroll)
# Body/limbs remain continuous; scanner/scroll get original prop child bones.
families=[]
families.append((['pelvis','abdomen','spine','chest'],np.maximum(0.,1-zone_head-zone_wing-zone_upper-zone_lower-zone_leg-zone_coat-zone_antenna-zone_prop),.11))
families.append((['head','neck'],zone_head*(1-zone_antenna),.075))
for s,k in [(1,'L'),(-1,'R')]:
 side=(x>=0) if s==1 else (x<0)
 prop=zone_scroll if s==1 else zone_scan
 fam=['upper_clavicle.'+k,'upper_arm.'+k,'upper_forearm.'+k,'upper_hand.'+k]
 families.append((fam,zone_upper*side*(1-prop),.065))
 families.append((['lower_clavicle.'+k,'lower_arm.'+k,'lower_forearm.'+k,'lower_hand.'+k],zone_lower*side*(1-prop),.064))
 families.append((['thigh.'+k,'shin.'+k,'foot.'+k],zone_leg*side,.064))
 families.append((['wing.'+k],zone_wing*side,.1))
 families.append((['coat_tail.'+k],zone_coat*side,.085))
 families.append((['antenna.'+k,'antenna_tip.'+k],zone_antenna*side,.055))
 families.append((['scroll.L' if s==1 else 'scanner.R'],prop,.07))
for fam,zone,sigma in families:
 ids=[names.index(name) for name in fam]
 q=np.zeros((n,len(ids)),dtype=np.float32)
 for k,id_ in enumerate(ids):
  h,t,_=spec[names[id_]];h=np.array(h);t=np.array(t);d=t-h
  u=np.clip(((coords-h)@d)/(d@d),0,1);dist=np.linalg.norm(coords-h-u[:,None]*d,axis=1)
  q[:,k]=np.exp(-(dist/sigma)**2)
 q*=np.asarray(zone/np.maximum(q.sum(axis=1),1e-25))[:,None]
 w[:,ids]=q
# Eight adjacent weights; no vertex left unbound.
top=np.argpartition(w,-8,axis=1)[:,-8:];mask=np.zeros_like(w,dtype=bool);np.put_along_axis(mask,top,True,axis=1);w*=mask
ws=w.sum(axis=1);bad=ws<=1e-10;w[bad,names.index('pelvis')]=1;w/=w.sum(axis=1)[:,None]
for i,name in enumerate(names):
 g=o.vertex_groups.new(name=name)
 for j in np.flatnonzero(w[:,i]>1e-6):g.add([int(j)],float(w[j,i]),'REPLACE')
o['rig_status']='first_pass_multiarm_idle_weighted';o['owner_source_preserved']=True
# Gentle independent breathing/head/antenna/wing/lower-arm motion. No invented locomotion or lip-sync.
arm.animation_data_create();action=bpy.data.actions.new('idle');arm.animation_data.action=action
def rad(v):return tuple(math.radians(s) for s in v)
anim={'chest':rad((.35,0,.15)),'head':rad((.85,.5,.55)),
      'antenna.L':rad((.45,0,.3)),'antenna.R':rad((-.35,0,-.45)),
      'antenna_tip.L':rad((.5,0,.2)),'antenna_tip.R':rad((-.4,0,-.25)),
      'wing.L':rad((0,0,1.1)),'wing.R':rad((0,0,-1.0)),
      'lower_forearm.L':rad((.6,.15,0)),'lower_forearm.R':rad((-.5,-.15,0)),
      'upper_forearm.L':rad((.25,0,0)),'upper_forearm.R':rad((.3,0,0))}
for fr,amount in [(1,0),(25,1),(49,0),(73,-1),(97,0)]:
 for name,angles in anim.items():
  b=arm.pose.bones[name];b.rotation_mode='XYZ';b.rotation_euler=tuple(s*amount for s in angles);b.keyframe_insert(data_path='rotation_euler',frame=fr,group=name)
scene=bpy.context.scene;scene.render.fps=24;scene.frame_start=1;scene.frame_end=97
edges=np.empty(len(o.data.edges)*2,dtype=np.int32);o.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
base=np.linalg.norm(coords[edges[:,0]]-coords[edges[:,1]],axis=1);use=base>1e-5;metrics={}
for fr in [1,13,25,37,49,61,73,85,97]:
 scene.frame_set(fr);dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);mesh=ev.to_mesh()
 q=np.empty(len(mesh.vertices)*3,dtype=np.float32);mesh.vertices.foreach_get('co',q);q=q.reshape(-1,3)
 stretch=np.linalg.norm(q[edges[:,0]]-q[edges[:,1]],axis=1)[use]/base[use]
 metrics[str(fr)]={'max':float(stretch.max()),'min':float(stretch.min()),'severe_over_1p6':int(np.count_nonzero(stretch>1.6)),'severe_under_0p6':int(np.count_nonzero(stretch<.6))}
 if fr in (25,73):
  chosen=edges[use]
  for i in [np.argmin(stretch),np.argmax(stretch)]:
   a,b=chosen[i];print('EDGE_DIAG',fr,float(stretch[i]),coords[a].tolist(),coords[b].tolist(),[(names[k],float(w[a,k]),float(w[b,k])) for k in range(len(names)) if w[a,k]>.001 or w[b,k]>.001],flush=True)
 ev.to_mesh_clear()
print('IDLE_DEFORM',json.dumps(metrics),flush=True)
assert all(v['severe_over_1p6']==0 and v['severe_under_0p6']==0 for v in metrics.values()),'Idle contains severe strain; not promoting'
scene.frame_set(1);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=str(root/(stem+'_first_pass_rig.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/(stem+'_rigged.glb')),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_influence_nb=8,export_all_influences=True)
print('RIG_DONE',len(names),{name:int(np.count_nonzero(w[:,i])) for i,name in enumerate(names)},flush=True)
(root/(stem+'_idle_qa.json')).write_text(json.dumps({'bones':names,'clip':'idle','frames':metrics},indent=2))
