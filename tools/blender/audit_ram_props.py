import bpy,sys,json,numpy as np,hashlib
from pathlib import Path
from mathutils import Vector
files=sys.argv[sys.argv.index('--')+1:];out=Path(files[0]);result={}
for path in files[1:]:
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=path);s=bpy.context.scene;a=next(o for o in s.objects if o.type=='ARMATURE');ad=a.animation_data
 for t in ad.nla_tracks:t.mute=True
 props={'GrannyRam_CompleteCane':'cane_prop','GrannyRam_HangingWindChime':'chime_hang','GrannyRam_Spectacles':'spectacles_prop'}
 rows={}
 for mesh,bone in props.items():
  m=next(o for o in s.objects if o.type=='MESH' and mesh in o.name);assert bone in a.data.bones;b=a.data.bones[bone];assert b.parent is not None
  M=a.matrix_world.inverted()@m.matrix_world;coords=np.array([tuple(M@v.co) for v in m.data.vertices]);gb={g.index:g.name for g in m.vertex_groups};weights=[[(gb[g.group],g.weight) for g in v.groups if g.weight>1e-7] for v in m.data.vertices]
  m.data.calc_loop_triangles();es=np.array([tuple(e.vertices) for e in m.data.edges],dtype=int);rest_len=np.linalg.norm(coords[es[:,0]]-coords[es[:,1]],axis=1);valid=rest_len>1e-5
  rest_local=np.array([tuple(b.matrix_local.inverted()@Vector(x)) for x in coords])
  row={'bone':bone,'parent':b.parent.name,'triangles':len(m.data.loop_triangles),'vertices':len(coords),'fully_rigid_expected_bone':sum(1 for w in weights if len(w)==1 and w[0][0]==bone and abs(w[0][1]-1)<1e-6),'weight_groups':sorted({n for w in weights for n,_ in w}),'actions':{}}
  for typ,end in [('idle',60),('walk',30)]:
   ad.action=next(x for x in bpy.data.actions if x.name.startswith(typ));data=[];first=None
   for f in range(1,end+1):
    s.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.array([tuple(M@v.co) for v in me.vertices]);ev.to_mesh_clear();pb=a.pose.bones[bone];local=np.array([tuple(pb.matrix.inverted()@Vector(x)) for x in pts]);delta=np.linalg.norm(local-rest_local,axis=1);d=np.linalg.norm(pts[es[:,0]]-pts[es[:,1]],axis=1);bad=((d>2*rest_len)&(d-rest_len>.01)&valid)
    if first is None:first=pts.copy()
    data.append((float(delta.max()),int(bad.sum()),float(pts[:,2].min()),float(np.max(np.linalg.norm(pts-first,axis=1))),float(np.max(np.abs(d-rest_len)))))
   row['actions'][typ]={'frames':end,'max_bone_local_geometry_error_m':max(x[0] for x in data),'max_severe_edges':max(x[1] for x in data),'minimum_z_m':min(x[2] for x in data),'max_pose_motion_m':max(x[3] for x in data),'max_edge_length_change_m':max(x[4] for x in data),'loop_error_m':data[-1][3]}
   ad.action=None
  rows[mesh]=row
 result[path]=rows
out.write_text(json.dumps(result,indent=2));print('RAM_PROP_NATIVE',json.dumps(result),flush=True)
