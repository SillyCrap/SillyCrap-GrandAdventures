import bpy,sys,json,numpy as np,pathlib,math
from mathutils import Quaternion
root=pathlib.Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/'niu_hu_crushing_chasm_locomotion_editable.blend'))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH');arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
fit=json.load(open('niu_walk_fit_final.json'));D=np.load('niu_locomotion_fit.npz');v=D['v']
assert len(obj.data.vertices)==len(v)
scene=bpy.context.scene;scene.render.fps=24
for modifier in obj.modifiers:
 if modifier.type=='ARMATURE':modifier.use_deform_preserve_volume=False
for track in arm.animation_data.nla_tracks:track.mute=True
old=[a for a in bpy.data.actions if a.name.startswith('Niu Hu')]
def clip(name,poses):
 act=bpy.data.actions.new(name);arm.animation_data.action=act
 for frame,p in poses:
  for bone in arm.pose.bones:
   bone.rotation_mode='XYZ';q=p['quat_xyzw'].get(bone.name,[0,0,0,1]);bone.rotation_euler=Quaternion((q[3],q[0],q[1],q[2])).to_euler('XYZ')
   bone.keyframe_insert(data_path='rotation_euler',frame=frame,group=bone.name)
   bone.location=p['root_location'] if bone.name=='root' else (0,0,0)
   if bone.name=='root':bone.keyframe_insert(data_path='location',frame=frame,group=bone.name)
 for fc in act.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 track=arm.animation_data.nla_tracks.new();track.name=name;strip=track.strips.new(name,1,act);track.mute=True;strip.name=name;arm.animation_data.action=None
 return act
neutral={'root_location':[0,0,0],'quat_xyzw':{}}
ready=clip('Niu Hu — Grounded Ready Transition',[(1,neutral),(25,fit['ready']['pose']),(49,fit['ready']['pose'])])
walk=clip('Niu Hu — Contact Walk Preview',[(f['frame'],f['pose']) for f in fit['walk']])
edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);good=L>.002
sets=[np.asarray(a,dtype=int) for a in fit['contact_vertex_indices']];ground=fit['ground_z'];base_target=np.array(fit['ready']['targets']);stride=fit['stride'];lift=fit['lift'];order=[2,0,3,1]
def target(t):
 z=base_target.copy();support=[True]*4
 for oi,foot in enumerate(order):
  p=(t-oi*.25)/.25;f=np.clip(p,0,1);z[foot,1]-=stride*(f*f*(3-2*f))
  if 0<p<1:z[foot,2]+=lift*4*f*(1-f);support[foot]=False
 return z,support
def motion_points(act,frame):
 arm.animation_data.action=act;scene.frame_set(frame);bpy.context.view_layer.update()
 deps=bpy.context.evaluated_depsgraph_get();ev=obj.evaluated_get(deps);mesh=ev.to_mesh();out=np.empty_like(v);mesh.vertices.foreach_get('co',out.ravel());ev.to_mesh_clear()
 return out
measurements=[]
for act in [*old,ready,walk]:
 for f in range(1,int(act.frame_range[1])+1):
  p=motion_points(act,f)
  ratio=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)[good]/L[good]
  m={'clip':act.name,'frame':f,'peak_edge_ratio':float(ratio.max()),'severe_edges':int((ratio>1.6).sum()),'p99':float(np.quantile(ratio,.99)),'max_motion':float(np.linalg.norm(p-v,axis=1).max())}
  if act==walk or (act==ready and f>=25):
   tar,sup=target((f-1)/48) if act==walk else (base_target,[True]*4)
   center=np.stack([p[g].mean(0) for g in sets]);lows=np.array([p[g,2].min() for g in sets])
   m['contact_targets']=tar.tolist();m['support']=sup;m['contact_centers']=center.tolist();m['contact_min_z']=lows.tolist();m['marker_error']=np.linalg.norm(center-tar,axis=1).tolist()
  measurements.append(m)
arm.animation_data.action=None
for bone in arm.pose.bones:bone.rotation_euler=(0,0,0);bone.location=(0,0,0)
scene.frame_set(1);bpy.context.view_layer.update()
for track in arm.animation_data.nla_tracks:track.mute=False
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=str(root/'niu_hu_crushing_chasm_locomotion_final.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'niu_hu_crushing_chasm_locomotion.glb'),export_format='GLB',use_selection=True,export_yup=True,export_extras=True,export_animation_mode='ACTIONS',export_animations=True,export_all_influences=True,export_materials='EXPORT',export_image_format='AUTO')
# Store compact source-position contact fixtures for the actual native skin
# evaluator, coordinates converted to glTF Y-up.
fixture={'ground_y':ground,'stride':stride,'lift':lift,'footnames':fit['footnames'],
 'contacts':[np.column_stack([v[g,0],v[g,2],-v[g,1]]).tolist() for g in sets],
 'ready_targets':np.column_stack([base_target[:,0],base_target[:,2],-base_target[:,1]]).tolist(),
 'walk_order':order}
(root/'niu_contact_fixture.json').write_text(json.dumps(fixture,separators=(',',':')))
(root/'niu_locomotion_metrics.json').write_text(json.dumps(measurements,indent=2))
for act in [*old,ready,walk]:
 m=[a for a in measurements if a['clip']==act.name]
 contact=[a for a in m if 'marker_error' in a]
 support_error=max((max(a['marker_error'][i] for i in range(4) if a['support'][i]) for a in contact),default=0)
 support_gap=max((max(abs(a['contact_min_z'][i]-ground) for i in range(4) if a['support'][i]) for a in contact),default=0)
 print('METRICS',act.name,'frames',len(m),'worst edge',max(a['peak_edge_ratio'] for a in m),'severe sum',sum(a['severe_edges'] for a in m),'worst severe',max(a['severe_edges'] for a in m),'support marker error',support_error,'support floor gap',support_gap,flush=True)
