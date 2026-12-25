#!/usr/bin/env python3
"""Native read-only sample of existing author-approved grounded ready transition.
Preserve actual fitted local pose matrices, not reconstructed blind coordinates."""
import bpy,sys,json,pathlib,math,numpy as np
P=pathlib.Path;a=sys.argv[sys.argv.index('--')+1:];an=json.load(open(a[0]));out=P(a[1]);pr=json.load(open(an['existing_profile']));rename=pr.get('rename',{});bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=an['original_source']);arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');body=max((o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)),key=lambda o:len(o.data.vertices));ad=arm.animation_data
for t in ad.nla_tracks:t.mute=True
act=next(x for x in bpy.data.actions if 'Grounded Ready Transition' in x.name);ad.action=act;s=bpy.context.scene;s.frame_set(int(round(act.frame_range[1])));bpy.context.view_layer.update();rows={}
for b in arm.pose.bones:
 n=rename.get(b.name,b.name.lower().replace('.','_'));loc,rot,scale=b.matrix_basis.decompose();rows[n]={'location':list(loc),'rotation_quaternion':list(rot),'scale':list(scale),'head_world':list(arm.matrix_world@b.head),'tail_world':list(arm.matrix_world@b.tail)}
ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3);ev.to_mesh_clear();feet={}
for c in an['chains']:
 names={old for old,new in rename.items() if new in (c['foot'],c.get('distal'))};groups={g.index for g in body.vertex_groups if g.name in names};idx=np.array([v.index for v in body.data.vertices if sum(g.weight for g in v.groups if g.group in groups)>.35],dtype=int);feet[c['id']]={'min_z':float(np.min(pts[idx,2])),'whole_vertices':len(idx),'foot_world':rows[c['foot']]['head_world']}
ref=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',ref);ref=ref.reshape(-1,3);ee=np.array([tuple(e.vertices) for e in body.data.edges]);l=np.linalg.norm(ref[ee[:,0]]-ref[ee[:,1]],axis=1);z=np.linalg.norm(pts[ee[:,0]]-pts[ee[:,1]],axis=1);mask=l>1e-5;ratio=z[mask]/l[mask];growth=z[mask]-l[mask];ready_qa={'severe':int(np.sum((ratio>2)&(growth>.01))),'max_growth':float(growth.max()),'p99':float(np.percentile(ratio,99))};print('ORIGINAL_READY_MESH_QA',ready_qa,flush=True)
obj={'ready_mesh_qa':ready_qa,'source':an['original_source'],'source_sha256':an['original_sha256'],'action':act.name,'frame':int(round(act.frame_range[1])),'bones':rows,'feet':feet};out.write_text(json.dumps(obj,indent=2)+'\n');print('READY',act.name,obj['frame'],feet,'pelvis',rows.get('pelvis'),'source_root',rows.get('source_root'),flush=True)
