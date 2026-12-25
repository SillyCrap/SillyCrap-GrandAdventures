#!/usr/bin/env python3
"""Fresh native Blender reimport of actual candidate(s). No editing/export.
Measures true child-head joint flex and mesh sole contact, not local Euler magnitude."""
import bpy,sys,math,json,pathlib,hashlib,argparse,numpy as np
from mathutils import Vector
P=pathlib.Path;argv=sys.argv[sys.argv.index('--')+1:];a=argparse.ArgumentParser();a.add_argument('--models',nargs='+',type=P,required=True);a.add_argument('--output',type=P,required=True);args=a.parse_args(argv);ST=.58

def sha(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for c in iter(lambda:f.read(2**20),b''):h.update(c)
 return h.hexdigest()

def angle(a,b,c):return math.degrees((b-a).angle(c-b))
def extent(v):return round(max(v)-min(v),6)
def summary(x):return {'min':round(min(x),6),'max':round(max(x),6),'range':extent(x)}

def audit(path):
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(path));arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');body=max((o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)),key=lambda o:len(o.data.vertices));ad=arm.animation_data;tracks=list(ad.nla_tracks)
 for t in tracks:t.mute=True
 acts={('walk' if x.name.startswith('walk') else 'idle'):x for x in bpy.data.actions if x.name.startswith(('walk','idle'))};assert set(acts)=={'walk','idle'}
 ad.action=None;arm.data.pose_position='REST';bpy.context.view_layer.update();rest_pts=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',rest_pts);rest_pts=rest_pts.reshape(-1,3);ids={};rest_marker={};rest_min_z={}
 for side in ('l','r'):
  vg={g.index for g in body.vertex_groups if g.name in ['foot_'+side,'toe_'+side]};weighted=np.array([v.index for v in body.data.vertices if sum(g.weight for g in v.groups if g.group in vg)>.65],dtype=int);assert len(weighted)>20
  z=rest_pts[weighted,2];floor=np.min(z);lowest=weighted[z<=floor+.016];assert len(lowest)>=3;ids[side]=lowest;rest_marker[side]=np.mean(rest_pts[lowest],axis=0).tolist();rest_min_z[side]=float(np.min(rest_pts[lowest,2]))
 arm.data.pose_position='POSE';sc=bpy.context.scene;sc.render.fps=30;out={};root=arm.pose.bones['root'];p=arm.pose.bones
 for name,ac in acts.items():
  ad.action=ac;f0,f1=map(lambda z:round(float(z)),ac.frame_range);rows=[]
  for f in range(f0,f1+1):
   sc.frame_set(f);bpy.context.view_layer.update();phase=(f-f0)/(f1-f0);row={'frame':f,'phase':phase,'root':list(root.head),'pelvis':list(p['pelvis'].head),'sides':{}}
   ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3)
   for side in ('l','r'):
    hip=p['thigh_'+side].head.copy();knee=p['shin_'+side].head.copy();ankle=p['foot_'+side].head.copy();shoulder=p['upper_arm_'+side].head.copy();elbow=p['forearm_'+side].head.copy();wrist=p['hand_'+side].head.copy();sole=pts[ids[side]];q=(phase+(0 if side=='l' else .5))%1.;row['sides'][side]={'heel_phase':q,'stance':q<=ST,'knee_flex':angle(hip,knee,ankle),'elbow_flex':angle(shoulder,elbow,wrist),'hip_ankle_distance':(ankle-hip).length,'ankle':list(ankle),'wrist':list(wrist),'sole_centroid':np.mean(sole,axis=0).tolist(),'sole_min_z':float(np.min(sole[:,2]))}
   ev.to_mesh_clear();rows.append(row)
  metrics={};
  for side in ('l','r'):
   v=[r['sides'][side] for r in rows];contact=sorted([x for x in v[:-1] if x['stance']],key=lambda x:x['heel_phase']);q=np.array([x['heel_phase'] for x in contact]);y=np.array([x['sole_centroid'][1] for x in contact]);slope,offset=np.polyfit(q,y,1);res=y-(slope*q+offset)
   metrics[side]={'knee_flex_degrees':summary([x['knee_flex'] for x in v]),'elbow_flex_degrees':summary([x['elbow_flex'] for x in v]),'hip_ankle_distance':summary([x['hip_ankle_distance'] for x in v]),'stance_contact_y_line_rmse_m':round(float(np.sqrt(np.mean(res**2))),6),'stance_contact_x_drift_m':extent([x['sole_centroid'][0] for x in contact]),'stance_contact_z_range_m':extent([x['sole_centroid'][2] for x in contact]),'stance_contact_y_travel_m':round(float(slope*ST),6),'stance_ground_min_delta_m':round(min(x['sole_min_z'] for x in contact)-rest_marker[side][2],6),'stance_actual_rest_min_delta_m':round(min(x['sole_min_z'] for x in contact)-rest_min_z[side],6),'swing_max_sole_z_m':round(max(x['sole_centroid'][2] for x in v),6),'sole_count':len(ids[side]),'ankle_loop_error_m':round(float(np.linalg.norm(np.array(v[0]['ankle'])-v[-1]['ankle'])),7),'wrist_loop_error_m':round(float(np.linalg.norm(np.array(v[0]['wrist'])-v[-1]['wrist'])),7)}
  out[name]={'frame_range':[f0,f1],'root_motion_m':max(float(np.linalg.norm(np.array(r['root'])-rows[0]['root'])) for r in rows),'pelvis_z_range_m':extent([r['pelvis'][2] for r in rows]),'pelvis_x_range_m':extent([r['pelvis'][0] for r in rows]),'metrics':metrics,'rows':rows}
 print('ACTUAL_CONTACT',path.name,json.dumps({n:{k:v for k,v in r.items() if k!='rows'} for n,r in out.items()},sort_keys=True),flush=True)
 return {'file':str(path),'sha256':sha(path),'bones':len(arm.data.bones),'body_vertices':len(body.data.vertices),'rest_sole_markers':rest_marker,'rest_sole_min_z':rest_min_z,'actions':out}
res=[audit(p) for p in args.models];args.output.write_text(json.dumps(res,indent=2)+'\n')
