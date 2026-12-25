import bpy,sys,math,json,numpy as np,hashlib
from pathlib import Path
from mathutils import Vector
inp,profile_path,out=map(Path,sys.argv[sys.argv.index('--')+1:]);P=json.loads(profile_path.read_text())['profile'];S=P['stance_fraction'];amp=P['amplitude']
bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(inp))
a=next(o for o in s.objects if o.type=='ARMATURE');ms=[o for o in s.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];m=max(ms,key=lambda x:len(x.data.vertices));ad=a.animation_data
for t in ad.nla_tracks:t.mute=True
rest=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',rest);rest=rest.reshape(-1,3);e=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',e);e=e.reshape(-1,2);L=np.linalg.norm(rest[e[:,0]]-rest[e[:,1]],axis=1);valid=L>1e-5;e=e[valid];L=L[valid]
grp={g.index:g.name for g in m.vertex_groups};legs={}
for leg in ['front','back']:
 for side in ['l','r']:
  k=leg+'_'+side;f=leg+'_hoof_'+side;ids=np.array([v.index for v in m.data.vertices if any(grp.get(g.group)==f and g.weight>.55 for g in v.groups)]);sole=ids[np.argsort(rest[ids,2])[:max(4,len(ids)//8)]];legs[k]={'u':leg+'_leg_'+side,'k':leg+'_knee_'+side,'f':f,'ids':sole,'offset':0 if (leg=='front' and side=='l') or (leg=='back' and side=='r') else .5}
floor=min(float(rest[v['ids'],2].min()) for v in legs.values());report={'input':str(inp),'sha256':hashlib.file_digest(inp.open('rb'),'sha256').hexdigest(),'frame_samples':{'idle':60,'walk':30},'floor_z':floor,'quality':{},'feet':{},'bones':len(a.data.bones),'zero_weight_vertices':sum(1 for ob in ms for v in ob.data.vertices if not any(g.weight>1e-7 for g in v.groups))}
for kind,end in [('idle',60),('walk',30)]:
 act=next(x for x in bpy.data.actions if x.name.startswith(kind));ad.action=act;major=0;unique=np.zeros(len(e),bool);start=None;endp=None;root_max=0;maxgrowth=0;records={k:[] for k in legs}
 for f in range(1,end+1):
  s.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();p=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',p);p=p.reshape(-1,3);ev.to_mesh_clear()
  dist=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);growth=dist-L;bad=(dist>2*L)&(growth>.01);unique|=bad;major=max(major,int(bad.sum()));maxgrowth=max(maxgrowth,float(growth.max()))
  root_max=max(root_max,a.pose.bones['root'].location.length)
  if start is None:start=p.copy()
  if f==end:endp=p.copy()
  if kind=='walk':
   phase=0 if f==30 else (f-1)/29
   for k,v in legs.items():
    H=a.pose.bones[v['u']].head;K=a.pose.bones[v['k']].head;A=a.pose.bones[v['f']].head;sole=p[v['ids']];pitch=math.degrees(a.pose.bones[v['f']].matrix.to_quaternion().rotation_difference(a.data.bones[v['f']].matrix_local.to_quaternion()).angle)
    records[k].append({'stance':(phase+v['offset'])%1<S,'knee':math.degrees((K-H).angle(A-K)),'reach':(A-H).length,'pitch':pitch,'sole_z':float(sole[:,2].min())-floor,'sole_y':float(sole[:,1].mean())})
 report['quality'][kind]={'severe_edges_per_frame_max':major,'severe_unique_all_frames':int(unique.sum()),'max_edge_growth_m':maxgrowth,'root_translation_max_m':root_max,'seam_max_vertex_error_m':float(np.max(np.linalg.norm(start-endp,axis=1)))}
 if kind=='walk':
  speed=2*amp/S
  for k,vs in records.items():
   st=[x for x in vs if x['stance']];sw=[x for x in vs if not x['stance']];runs=[];cur=[]
   for i,x in enumerate(vs):
    if x['stance']:cur.append(x['sole_y']-speed*i/29)
    elif cur:runs.append(cur);cur=[]
   if cur:runs.append(cur)
   report['feet'][k]={'knee_flex_deg':[min(v['knee'] for v in vs),max(v['knee'] for v in vs)],'hip_to_hoof_m':[min(v['reach'] for v in vs),max(v['reach'] for v in vs)],'hoof_rotation_from_bind_deg':[min(v['pitch'] for v in vs),max(v['pitch'] for v in vs)],'max_sampled_stance_floor_error_m':max(abs(v['sole_z']) for v in st),'max_swing_clearance_m':max(v['sole_z'] for v in sw),'stance_virtual_y_drift_m':max(max(x)-min(x) for x in runs)}
out.write_text(json.dumps(report,indent=2));print('FINAL_NATIVE_CONTACT',json.dumps(report),flush=True)
