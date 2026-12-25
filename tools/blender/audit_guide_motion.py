#!/usr/bin/env python3
"""Native read-only motion audit of Doc or Marty using their authentic chain names."""
import bpy,sys,math,json,pathlib,argparse,hashlib,numpy as np
P=pathlib.Path;ap=argparse.ArgumentParser();ap.add_argument('--character',choices=['doc','marty'],required=True);ap.add_argument('--models',type=P,nargs='+',required=True);ap.add_argument('--output',type=P,required=True);ap.add_argument('--mode',choices=['ground','hover'],default='ground');args=ap.parse_args(sys.argv[sys.argv.index('--')+1:]);ST=.58

def sha(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for c in iter(lambda:f.read(2**20),b''):h.update(c)
 return h.hexdigest()
def angle(a,b,c):return math.degrees((b-a).angle(c-b))
def extent(x):return round(max(x)-min(x),7)
def stat(x):return {'min':round(min(x),7),'max':round(max(x),7),'range':extent(x)}
def diff(a,b):return math.degrees(a.rotation_difference(b).angle if a.dot(b)>=0 else a.rotation_difference(-b).angle)

def audit(path):
 bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(path));arm=next(o for o in sc.objects if o.type=='ARMATURE');body=max((o for o in sc.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)),key=lambda o:len(o.data.vertices));p=arm.pose.bones;ad=arm.animation_data
 for t in ad.nla_tracks:t.mute=True
 ad.action=None;arm.data.pose_position='REST';bpy.context.view_layer.update();rest=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',rest);rest=rest.reshape(-1,3);ids={};rest_min={};
 for side in ['l','r']:
  vg={g.index for g in body.vertex_groups if g.name=='foot_'+side};v=np.array([x.index for x in body.data.vertices if sum(g.weight for g in x.groups if g.group in vg)>.6],dtype=int);assert len(v)>10;z=rest[v,2];floor=np.min(z);ids[side]=v[z<=floor+.012];rest_min[side]=float(np.min(rest[ids[side],2]))
 arm.data.pose_position='POSE';chains={('leg_'+s):('thigh_'+s,'shin_'+s,'foot_'+s) for s in ('l','r')}
 for s in ('l','r'):
  for pre in (['upper_','lower_'] if args.character=='doc' else ['']):chains[pre+'arm_'+s]=(pre+'arm_'+s if pre else 'upper_arm_'+s,pre+'forearm_'+s,pre+'hand_'+s)
 wings=[n for n in (['wing_l','wing_r'] if args.character=='doc' else ['upper_wing_l','lower_wing_l','upper_wing_r','lower_wing_r'])];props=['scroll_l','scanner_r'] if args.character=='doc' else [];out={}
 for act in sorted([x for x in bpy.data.actions if x.name.startswith(('idle','walk'))],key=lambda x:x.name):
  name='walk' if act.name.startswith('walk') else 'idle';ad.action=act;f0,f1=map(lambda x:round(float(x)),act.frame_range);rows=[];wq={n:[] for n in wings};pq={n:[] for n in props};
  for f in range(f0,f1+1):
   sc.frame_set(f);bpy.context.view_layer.update();phase=(f-f0)/(f1-f0);r={'frame':f,'phase':phase,'root':list(p['root'].head),'pelvis':list(p['pelvis'].head),'flex':{n:angle(p[u].head,p[v].head,p[w].head) for n,(u,v,w) in chains.items()},'wing_tip':{n:list(p[n].tail) for n in wings},'foot':{}}
   for n in wings:wq[n].append(p[n].matrix_basis.to_quaternion())
   for n in props:pq[n].append(p[n].matrix_basis.to_quaternion())
   ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3)
   for s in ('l','r'):
    q=(phase+(0 if s=='l' else .5))%1.;sole=pts[ids[s]];r['foot'][s]={'stance_phase':q,'stance':q<=ST,'centroid':np.mean(sole,axis=0).tolist(),'min_z':float(np.min(sole[:,2])),'hip_ankle':(p['thigh_'+s].head-p['foot_'+s].head).length}
   ev.to_mesh_clear();rows.append(r)
  metrics={'flex_degrees':{n:stat([r['flex'][n] for r in rows]) for n in chains},'wing_hinge_excursion_degrees':{n:round(max(diff(x,y) for x in qs for y in qs),5) for n,qs in wq.items()},'wing_tip_path_m':{n:round(max(float(np.linalg.norm(np.array(r['wing_tip'][n])-rows[0]['wing_tip'][n])) for r in rows),6) for n in wings},'prop_local_orientation_excursion_degrees':{n:round(max(diff(x,y) for x in qs for y in qs),5) for n,qs in pq.items()},'root_position_range_m':max(float(np.linalg.norm(np.array(r['root'])-rows[0]['root'])) for r in rows),'pelvis_z_range_m':extent([r['pelvis'][2] for r in rows]),'foot':{}}
  for s in ('l','r'):
   v=[r['foot'][s] for r in rows];ct=sorted([x for x in v[:-1] if x['stance']],key=lambda x:x['stance_phase']);t=np.array([x['stance_phase'] for x in ct]);y=np.array([x['centroid'][1] for x in ct]);slope,intercept=np.polyfit(t,y,1);metrics['foot'][s]={'stance_x_range_m':extent([x['centroid'][0] for x in ct]),'stance_z_range_m':extent([x['centroid'][2] for x in ct]),'stance_y_line_rmse_m':round(float(np.sqrt(np.mean((y-(slope*t+intercept))**2))),7),'stance_y_travel_m':round(slope*ST,7),'stance_actual_rest_min_delta_m':round(min(x['min_z'] for x in ct)-rest_min[s],7),'actual_min_hover_clearance_m':round(min(x['min_z'] for x in v)-rest_min[s],7),'actual_max_hover_clearance_m':round(max(x['min_z'] for x in v)-rest_min[s],7),'hip_ankle_range_m':extent([x['hip_ankle'] for x in v]),'sole_loop_error_m':round(float(np.linalg.norm(np.array(v[0]['centroid'])-v[-1]['centroid'])),7)}
  out[name]={'frame_range':[f0,f1],'metrics':metrics,'rows':rows}
 print('GUIDE_MOTION',path.name,json.dumps({k:v['metrics'] for k,v in out.items()},sort_keys=True),flush=True);return {'path':str(path),'sha256':sha(path),'bone_count':len(arm.data.bones),'body_vertices':len(body.data.vertices),'rest_sole_min_z':rest_min,'actions':out}
res=[audit(path) for path in args.models];args.output.write_text(json.dumps(res,indent=2)+'\n')
