#!/usr/bin/env python3
"""Fresh native Blender all-frame capture creature motion + mesh deformation audit.
True joint heads, measured weighted sole contact, exact source paw floor, all 90 frames.
"""
import bpy,sys,math,json,pathlib,argparse,hashlib,numpy as np
from mathutils import Vector
P=pathlib.Path;ap=argparse.ArgumentParser();ap.add_argument('--anatomy',type=P,required=True);ap.add_argument('--models',type=P,nargs='+',required=True);ap.add_argument('--output',type=P,required=True);ap.add_argument('--ground-z',type=float,default=None,help='Explicit authentic source ground plane, if available');args=ap.parse_args(sys.argv[sys.argv.index('--')+1:]);AN=json.load(open(args.anatomy));ST=AN['contact_stance_fraction']
def sha(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for c in iter(lambda:f.read(2**20),b''):h.update(c)
 return h.hexdigest()
def angle(a,b,c):return math.degrees((b-a).angle(c-b))
def stats(a):return {'min':round(min(a),7),'max':round(max(a),7),'range':round(max(a)-min(a),7)}
def extent(a):return max(a)-min(a)
def qangle(a,b):return math.degrees(2*math.acos(min(1,abs(a.dot(b)))))

def audit(path):
 bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(path));arm=next(o for o in sc.objects if o.type=='ARMATURE');body=max((o for o in sc.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)),key=lambda o:len(o.data.vertices));p=arm.pose.bones;ad=arm.animation_data
 for t in ad.nla_tracks:t.mute=True
 ad.action=None;arm.data.pose_position='REST';bpy.context.view_layer.update();ref=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',ref);ref=ref.reshape(-1,3);edges=np.empty(len(body.data.edges)*2,np.int32);body.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2);lens=np.linalg.norm(ref[edges[:,0]]-ref[edges[:,1]],axis=1);usable=lens>1e-5;edges=edges[usable];lens=lens[usable];ids={};floors={};whole={};bins={};rest_envelope={};v=arm.data.bones[AN['secondary']['head'][-1]].head_local-arm.data.bones['pelvis'].head_local;v.z=0;forward=np.array(v.normalized());lateral=np.cross(forward,[0,0,1]);
 for c in AN['chains']:
  g={x.index for x in body.vertex_groups if x.name in [c['foot'],c.get('distal','__none__')]};idx=np.array([vv.index for vv in body.data.vertices if sum(x.weight for x in vv.groups if x.group in g)>.6],dtype=int);assert len(idx)>15;z=ref[idx,2];f=float(np.min(z));floors[c['id']]=f;ids[c['id']]=idx[z<=f+.012*max(1,float(np.ptp(ref,axis=0).max()))]
  # Entire actual weighted paw/talon lower envelope, not only a sole marker.
  wi=np.array([vv.index for vv in body.data.vertices if sum(x.weight for x in vv.groups if x.group in g)>.35],dtype=int);whole[c['id']]=wi;proj=ref[wi]@forward;cuts=np.quantile(proj,[0,.33,.67,1]);bb=[wi[(proj>=cuts[j]-1e-8)&(proj<=cuts[j+1]+1e-8)] for j in range(3)];bins[c['id']]=bb;rest_envelope[c['id']]={'heel_mid_toe_min_z':[float(ref[x,2].min()) for x in bb],'heel_mid_toe_p05_z':[float(np.quantile(ref[x,2],.05)) for x in bb],'whole_foot_vertices':len(wi),'sagittal_bin_counts':[len(x) for x in bb],'sagittal_span_m':float(proj.max()-proj.min())}
 common_floor=args.ground_z if args.ground_z is not None else min(floors.values());arm.data.pose_position='POSE';sec=[]
 for k,value in AN['secondary'].items():
  if isinstance(value,dict):sec.extend(x for xs in value.values() for x in xs)
  else:sec.extend(value)
 out={}
 for act in sorted([x for x in bpy.data.actions if x.name.startswith(('idle','walk'))],key=lambda x:x.name):
  name='walk' if act.name.startswith('walk') else 'idle';ad.action=act;f0,f1=map(lambda x:round(float(x)),act.frame_range);rows=[];secondary={n:[] for n in sec};worst=0;max_growth=0;max_ratio=0;p99=0;start=None;endpose=None;peakmove=0
  for f in range(f0,f1+1):
   sc.frame_set(f);bpy.context.view_layer.update();q=(f-f0)/(f1-f0);ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3);ev.to_mesh_clear();assert pts.shape==ref.shape and np.isfinite(pts).all();actual=np.linalg.norm(pts[edges[:,0]]-pts[edges[:,1]],axis=1);ratio=actual/lens;growth=actual-lens;severe=int(np.sum((ratio>2)&(growth>.01)));worst=max(worst,severe);max_growth=max(max_growth,float(growth.max()));max_ratio=max(max_ratio,float(ratio.max()));p99=max(p99,float(np.percentile(ratio,99)))
   if start is None:start=pts.copy()
   peakmove=max(peakmove,float(np.linalg.norm(pts-start,axis=1).max()));endpose=pts.copy();row={'frame':f,'phase':q,'root':list(p['root'].head),'pelvis':list(p['pelvis'].head),'severe_edges':severe,'limbs':{}}
   for n in sec:secondary[n].append(p[n].matrix_basis.to_quaternion())
   for c in AN['chains']:
    i=c['id'];sol=pts[ids[i]];ctr=np.mean(sol,axis=0);k=p[c['lower']].head.copy();h=p[c['upper']].head.copy();fo=p[c['foot']].head.copy();end=p[c.get('pastern',c['foot'])].head.copy();ph=(q+c['phase'])%1.;row['limbs'][i]={'phase':ph,'stance':ph<=ST,'knee_flex':angle(h,k,end),'end_extension':(end-h).length,'hoof_head':list(fo),'sole_forward':float(ctr@forward),'sole_lateral':float(ctr@lateral),'sole_z':float(ctr[2]),'sole_min_z':float(np.min(sol[:,2])),'whole_foot_min_z':float(pts[whole[i],2].min()),'whole_foot_heel_mid_toe_min_z':[float(pts[x,2].min()) for x in bins[i]],'whole_foot_heel_mid_toe_p05_z':[float(np.quantile(pts[x,2],.05)) for x in bins[i]],'pastern_flex':angle(k,end,fo) if c.get('pastern') else None,'distal_flex':angle(k,fo,p[c['distal']].head) if c.get('distal') else None}
   rows.append(row)
  metrics={'root_range_m':max(float(np.linalg.norm(np.array(r['root'])-rows[0]['root'])) for r in rows),'pelvis_z_range_m':extent([r['pelvis'][2] for r in rows]),'all_frame_severe_max':worst,'all_frame_max_edge_growth_m':max_growth,'all_frame_max_edge_ratio':max_ratio,'all_frame_p99_edge_ratio':p99,'vertex_loop_error_m':float(np.linalg.norm(endpose-start,axis=1).max()),'vertex_peak_movement_m':peakmove,'secondary_local_excursions_deg':{n:round(max(qangle(a,b) for a in qs for b in qs),5) for n,qs in secondary.items()},'limbs':{}}
  for c in AN['chains']:
   i=c['id'];v=[r['limbs'][i] for r in rows];st=sorted((r for r in v[:-1] if r['stance']),key=lambda x:x['phase']);q=np.array([x['phase'] for x in st]);y=np.array([x['sole_forward'] for x in st]);slope,intercept=np.polyfit(q,y,1);metric={'knee_flex_deg':stats([x['knee_flex'] for x in v]),'end_extension_m':stats([x['end_extension'] for x in v]),'stance_contact_forward_line_rmse_m':round(float(np.sqrt(np.mean((y-(slope*q+intercept))**2))),7),'stance_contact_forward_travel_m':round(float(slope*ST),7),'stance_contact_lateral_drift_m':round(extent([x['sole_lateral'] for x in st]),7),'stance_contact_vertical_drift_m':round(extent([x['sole_z'] for x in st]),7),'actual_stance_floor_delta_min_m':round(min(x['sole_min_z'] for x in st)-common_floor,7),'actual_stance_floor_delta_max_m':round(max(x['sole_min_z'] for x in st)-common_floor,7),'swing_max_clearance_m':round(max(x['sole_min_z'] for x in v)-common_floor,7),'hoof_loop_error_m':round(float(np.linalg.norm(np.array(v[0]['hoof_head'])-v[-1]['hoof_head'])),7),'weighted_sole_vertices':len(ids[i]),'whole_foot_vertices':len(whole[i]),'whole_foot_floor_delta_min_m':round(min(x['whole_foot_min_z'] for x in st)-common_floor,7),'whole_foot_floor_delta_max_m':round(max(x['whole_foot_min_z'] for x in st)-common_floor,7),'heel_mid_toe_max_lower_envelope_range_m':[round(extent([x['whole_foot_heel_mid_toe_min_z'][j] for x in st]),7) for j in range(3)],'heel_mid_toe_mean_ground_clearance_m':[round(float(np.mean([x['whole_foot_heel_mid_toe_min_z'][j] for x in st]))-common_floor,7) for j in range(3)],'heel_to_toe_height_range_m':round(max(abs(x['whole_foot_heel_mid_toe_min_z'][2]-x['whole_foot_heel_mid_toe_min_z'][0]) for x in st),7)};
   if c.get('pastern'):metric['pastern_flex_deg']=stats([x['pastern_flex'] for x in v])
   if c.get('distal'):metric['distal_flex_deg']=stats([x['distal_flex'] for x in v])
   metrics['limbs'][i]=metric
  out[name]={'frames':[f0,f1],'metrics':metrics,'rows':rows}
 print('CAPTURE_ALL_FRAME_AUDIT',path.name,json.dumps({k:v['metrics'] for k,v in out.items()},sort_keys=True),flush=True);return {'path':str(path),'sha256':sha(path),'bones':len(arm.data.bones),'body_vertices':len(body.data.vertices),'actual_forward':forward.tolist(),'rest_sole_min_by_limb':floors,'common_floor':common_floor,'rest_whole_foot_envelope':rest_envelope,'actions':out}
res=[audit(p) for p in args.models];args.output.write_text(json.dumps(res,indent=2)+'\n')
