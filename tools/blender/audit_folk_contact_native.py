import bpy,sys,math,json,numpy as np,hashlib
from pathlib import Path
from mathutils import Vector
inp,profile_path,out=map(Path,sys.argv[sys.argv.index('--')+1:]);P=json.loads(profile_path.read_text());S=P['stance_fraction'];amp=P['stride_half_amplitude_m']
bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(inp))
a=next(o for o in s.objects if o.type=='ARMATURE');ms=[o for o in s.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];m=max(ms,key=lambda x:len(x.data.vertices));ad=a.animation_data
for t in ad.nla_tracks:t.mute=True
rest=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',rest);rest=rest.reshape(-1,3);e=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',e);e=e.reshape(-1,2);L=np.linalg.norm(rest[e[:,0]]-rest[e[:,1]],axis=1);valid=L>1e-5;e=e[valid];L=L[valid];M=a.matrix_world.inverted()@m.matrix_world;restarm=np.array([tuple(M@Vector(v)) for v in rest])
grp={g.index:g.name for g in m.vertex_groups};legs={}
for k,x in P['existing_legs'].items():
 group=x['distal_weight_group'];ids=np.array([v.index for v in m.data.vertices if any(grp.get(g.group)==group and g.weight>.45 for g in v.groups)]);sole=ids[np.argsort(restarm[ids,2])[:max(6,len(ids)//8)]];legs[k]={'u':x['upper'],'k':x['lower'],'ft':x['fetlock'],'ho':x['hoof'],'ids':sole,'offset':P['phase_offset'][k]}
floor=min(float(restarm[v['ids'],2].min()) for v in legs.values());report={'input':str(inp),'sha256':hashlib.file_digest(inp.open('rb'),'sha256').hexdigest(),'frame_samples':{'idle':60,'walk':30},'floor_z':floor,'quality':{},'feet':{},'bones':len(a.data.bones),'zero_weight_vertices':sum(1 for ob in ms for v in ob.data.vertices if not any(g.weight>1e-7 for g in v.groups))}
for kind,end in [('idle',60),('walk',30)]:
 act=next(x for x in bpy.data.actions if x.name.startswith(kind));ad.action=act;major=0;unique=np.zeros(len(e),bool);start=None;endp=None;root=0;maxgrowth=0;records={k:[] for k in legs}
 for f in range(1,end+1):
  s.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();p=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',p);p=p.reshape(-1,3);ev.to_mesh_clear();dist=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);growth=dist-L;bad=(dist>2*L)&(growth>.01);unique|=bad;major=max(major,int(bad.sum()));maxgrowth=max(maxgrowth,float(growth.max()));root=max(root,a.pose.bones['root'].location.length)
  if start is None:start=p.copy()
  if f==end:endp=p.copy()
  if kind=='walk':
   phase=0 if f==30 else (f-1)/29
   for k,v in legs.items():
    H=a.pose.bones[v['u']].head;K=a.pose.bones[v['k']].head;q=np.array([tuple(M@Vector(x)) for x in p[v['ids']]]);F=a.pose.bones[v['ft']].head if v['ft'] else Vector(q.mean(0));A=a.pose.bones[v['ho']].head if v['ho'] else F
    records[k].append({'stance':(phase+v['offset'])%1<S,'knee':math.degrees((K-H).angle(F-K)),'reach':(F-H).length,'fetlock':math.degrees((F-K).angle(A-F)) if v['ho'] else None,'sole_z':float(q[:,2].min())-floor,'sole_y':float(q[:,1].mean())})
 report['quality'][kind]={'severe_edges_per_frame_max':major,'severe_unique_all_frames':int(unique.sum()),'max_edge_growth_m':maxgrowth,'root_translation_max_m':root,'seam_max_vertex_error_m':float(np.max(np.linalg.norm(start-endp,axis=1)))}
 if kind=='walk':
  speed=2*amp/S
  for k,vs in records.items():
   st=[x for x in vs if x['stance']];sw=[x for x in vs if not x['stance']];runs=[];cur=[]
   for i,x in enumerate(vs):
    if x['stance']:cur.append(x['sole_y']-speed*i/29)
    elif cur:runs.append(cur);cur=[]
   if cur:runs.append(cur)
   report['feet'][k]={'knee_flex_deg':[min(v['knee'] for v in vs),max(v['knee'] for v in vs)],'hip_to_distal_m':[min(v['reach'] for v in vs),max(v['reach'] for v in vs)],'fetlock_flex_deg':[min(v['fetlock'] for v in vs),max(v['fetlock'] for v in vs)] if vs[0]['fetlock'] is not None else None,'max_sampled_stance_floor_error_m':max(abs(v['sole_z']) for v in st),'max_swing_clearance_m':max(v['sole_z'] for v in sw),'stance_virtual_y_drift_m':max(max(x)-min(x) for x in runs)}
out.write_text(json.dumps(report,indent=2));print('FINAL_NATIVE_FOLK_CONTACT',json.dumps(report),flush=True)
