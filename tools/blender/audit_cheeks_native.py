import bpy,sys,math,json,numpy as np,hashlib
from pathlib import Path
from mathutils import Vector
inp,profile_path,out=map(Path,sys.argv[sys.argv.index('--')+1:]);P=json.loads(profile_path.read_text());S=P['stance_fraction'];amp=P['half_stride_m']
bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(inp));arm=next(o for o in s.objects if o.type=='ARMATURE');ms=[o for o in s.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];m=max(ms,key=lambda x:len(x.data.vertices));ad=arm.animation_data
for t in ad.nla_tracks:t.mute=True
rest=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',rest);rest=rest.reshape(-1,3);e=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',e);e=e.reshape(-1,2);L=np.linalg.norm(rest[e[:,0]]-rest[e[:,1]],axis=1);valid=L>1e-5;e=e[valid];L=L[valid];M=arm.matrix_world.inverted()@m.matrix_world;restarm=np.array([tuple(M@Vector(v)) for v in rest]);grp={g.index:g.name for g in m.vertex_groups};legs={}
for side,key in [('l','left'),('r','right')]:
 b=P['bone_map'][key];groups=P['measured_limbs'][side]['sole_weight_groups'];ids=np.array([v.index for v in m.data.vertices if sum(g.weight for g in v.groups if grp.get(g.group) in groups)>.45]);sole=ids[np.argsort(restarm[ids,2])[:max(6,len(ids)//8)]]
 sh,fo=b['shoulder'],b['elbow'];E=arm.data.bones[fo].head_local;axis=(arm.data.bones[fo].tail_local-E).normalized();wid=np.array([z.index for z in m.data.vertices if any(grp.get(g.group)==fo and g.weight>.30 for g in z.groups)]);proj=(restarm[wid]-np.array(E))@np.array(axis);tip=wid[np.argsort(proj)[-max(6,len(wid)//8):]];legs[side]={'u':b['hip'],'k':b['knee'],'a':b['ankle'],'sh':sh,'el':fo,'tip':tip,'ids':sole,'offset':P['phase_offset'][side]}
floor=min(float(restarm[x['ids'],2].min()) for x in legs.values());report={'input':str(inp),'sha256':hashlib.file_digest(inp.open('rb'),'sha256').hexdigest(),'frame_samples':{'idle':60,'walk':30},'floor_z':floor,'quality':{},'feet_and_arms':{},'bones':len(arm.data.bones),'zero_weight_vertices':sum(1 for ob in ms for v in ob.data.vertices if not any(g.weight>1e-7 for g in v.groups))}
horn=next(ob for ob in ms if 'IndependentAirHorn' in ob.name);hv=np.array([tuple(v.co) for v in horn.data.vertices]);he=np.array([tuple(e.vertices) for e in horn.data.edges]);hl=np.linalg.norm(hv[he[:,0]]-hv[he[:,1]],axis=1);horn_max=0.;horn_first={};horn_last={}
for kind,end in [('idle',60),('walk',30)]:
 act=next(x for x in bpy.data.actions if x.name.startswith(kind));ad.action=act;major=0;unique=np.zeros(len(e),bool);start=None;endp=None;root=0;growthmax=0;rec={k:[] for k in legs}
 for f in range(1,end+1):
  s.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();p=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',p);p=p.reshape(-1,3);ev.to_mesh_clear();d=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);g=d-L;bad=(d>2*L)&(g>.01);unique|=bad;major=max(major,int(bad.sum()));growthmax=max(growthmax,float(g.max()));root=max(root,arm.pose.bones['root'].location.length)
  hev=horn.evaluated_get(bpy.context.evaluated_depsgraph_get());hm=hev.to_mesh();hp=np.array([tuple(v.co) for v in hm.vertices]);hev.to_mesh_clear();horn_max=max(horn_max,float(np.max(abs(np.linalg.norm(hp[he[:,0]]-hp[he[:,1]],axis=1)-hl))));
  if f==1:horn_first[kind]=hp.copy()
  if f==end:horn_last[kind]=hp.copy()
  if start is None:start=p.copy()
  if f==end:endp=p.copy()
  if kind=='walk':
   phase=0 if f==30 else (f-1)/29
   for k,v in legs.items():
    pb=arm.pose.bones;H,K,A=[pb[v[n]].head for n in ('u','k','a')];S0,E=[pb[v[n]].head for n in ('sh','el')];W=Vector(np.array([tuple(M@Vector(x)) for x in p[v['tip']]]).mean(0));q=np.array([tuple(M@Vector(x)) for x in p[v['ids']]])
    rec[k].append({'stance':(phase+v['offset'])%1<S,'knee':math.degrees((K-H).angle(A-K)),'elbow':math.degrees((E-S0).angle(W-E)),'sole_z':float(q[:,2].min())-floor,'sole_y':float(q[:,1].mean()),'sole_x':float(q[:,0].mean())})
 report['quality'][kind]={'severe_edges_per_frame_max':major,'severe_unique_all_frames':int(unique.sum()),'max_edge_growth_m':growthmax,'root_translation_max_m':root,'seam_max_vertex_error_m':float(np.max(np.linalg.norm(start-endp,axis=1)))}
 if kind=='walk':
  speed=2*amp/S
  for k,rows in rec.items():
   st=[x for x in rows if x['stance']];sw=[x for x in rows if not x['stance']];runs=[];cur=[]
   for i,v in enumerate(rows):
    if v['stance']:cur.append(v['sole_y']-speed*i/29)
    elif cur:runs.append(cur);cur=[]
   if cur:runs.append(cur)
   report['feet_and_arms'][k]={'knee_flex_deg':[min(x['knee'] for x in rows),max(x['knee'] for x in rows)],'actual_weighted_wing_hinge_deg':[min(x['elbow'] for x in rows),max(x['elbow'] for x in rows)],'max_sampled_stance_floor_error_m':max(abs(x['sole_z']) for x in st),'max_swing_clearance_m':max(x['sole_z'] for x in sw),'stance_virtual_y_drift_m':max(max(x)-min(x) for x in runs),'stance_lateral_drift_m':max(x['sole_x'] for x in st)-min(x['sole_x'] for x in st)}
report['airhorn_exact_native_rigid_edge_length_max_delta_m']=horn_max;report['airhorn_loop_max_m']={k:float(np.max(np.linalg.norm(horn_first[k]-horn_last[k],axis=1))) for k in horn_first};report['airhorn_rigid_forearm_vertices']=sum(1 for v in horn.data.vertices if len([g for g in v.groups if g.weight>1e-6])==1 and any(horn.vertex_groups[g.group].name=='forearm_r' and g.weight>.999 for g in v.groups));assert horn_max<1e-5
out.write_text(json.dumps(report,indent=2));print('FINAL_NATIVE_BIPED_CONTACT',json.dumps(report),flush=True)
