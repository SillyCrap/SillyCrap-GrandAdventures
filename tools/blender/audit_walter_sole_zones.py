import bpy,sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
src,out=map(Path,sys.argv[sys.argv.index('--')+1:]);bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(src));a=next(o for o in s.objects if o.type=='ARMATURE');m=max((o for o in s.objects if o.type=='MESH' and any(z.type=='ARMATURE' for z in o.modifiers)),key=lambda o:len(o.data.vertices));M=a.matrix_world.inverted()@m.matrix_world;v=np.array([tuple(M@x.co) for x in m.data.vertices]);g={x.index:x.name for x in m.vertex_groups};ad=a.animation_data
for t in ad.nla_tracks:t.mute=True
ad.action=None;a.data.pose_position='REST';bpy.context.view_layer.update();res={};all_rows={}
for side in ['l','r']:
 foot='foot_'+side;toe='walter_web_toes_'+side;A=np.array(a.data.bones[foot].head_local);T=np.array(a.data.bones[toe].head_local);d=T-A;d[2]=0;d/=np.linalg.norm(d);lat=np.array([-d[1],d[0],0]);ids=np.array([z.index for z in m.data.vertices if sum(w.weight for w in z.groups if g.get(w.group) in (foot,toe))>.35]);coords=v[ids];local=np.stack(((coords-A)@d,(coords-A)@lat,coords[:,2]),axis=1);q=np.quantile(local[:,0],np.linspace(0,1,7));w=np.quantile(local[:,1],np.linspace(0,1,5));low=[]
 for i in range(6):
  for j in range(4):
   mask=(local[:,0]>=q[i]-1e-8)&(local[:,0]<=q[i+1]+1e-8)&(local[:,1]>=w[j]-1e-8)&(local[:,1]<=w[j+1]+1e-8);candidate=np.where(mask)[0]
   if len(candidate):low.append(int(candidate[np.argmin(local[candidate,2])]))
 sel=np.array(sorted(set(low)));p=local[sel];coef=np.linalg.lstsq(np.column_stack((p[:,:2],np.ones(len(p)))),p[:,2],rcond=None)[0];res[side]={'foot_head':A.tolist(),'toe_head':T.tolist(),'direction':d.tolist(),'lateral':lat.tolist(),'full_weight_vertices':len(ids),'span_xyz':[coords.min(0).tolist(),coords.max(0).tolist()],'lower_envelope_fitted_slope':coef.tolist(),'full_sole_lower_envelope':p.tolist(),'z_span_sole':[float(p[:,2].min()),float(p[:,2].max())],'lower_envelope_world_points':coords[sel].tolist(),'lower_envelope_ids':ids[sel].tolist()};cut=np.quantile(local[:,0],[.28,.64]);lc=np.median(local[:,1]);zones=[np.where(local[:,0]<=cut[0])[0],np.where((local[:,0]>cut[0])&(local[:,0]<=cut[1]))[0],np.where(local[:,0]>cut[1])[0],np.where(local[:,1]<=lc)[0],np.where(local[:,1]>lc)[0]];all_rows[side]=[ids,sel,local,zones]
print('FULL_NATIVE_SOLE',json.dumps(res),flush=True);(out/'rest_full_sole.json').write_text(json.dumps(res,indent=2))
a.data.pose_position='POSE';ad.action=next(x for x in bpy.data.actions if x.name.startswith('walk'));frames=[]
for f in range(1,31):
 s.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ev.to_mesh();pv=np.array([tuple(M@x.co) for x in mesh.vertices]);ev.to_mesh_clear();row={'frame':f}
 for side,(ids,sel,local,zones) in all_rows.items():
  p=pv[ids[sel]];full=pv[ids];zz=full[:,2];mins=np.array([zz[z].min() for z in zones]);contact=full[zz<zz.min()+.010];q=((f-1)/29+(0 if side=='l' else .5))%1;row[side]={'phase':q,'flat_stance':q<.53,'five_zone_floor_min_m':mins.tolist(),'five_zone_delta_m':(mins-mins.min()).tolist(),'five_zone_span_m':float(mins.max()-mins.min()),'contact_full_vertices_within_10mm':len(contact),'contact_full_xy_span_m':np.ptp(contact[:,:2],axis=0).tolist(),'full_floor_z':float(zz.min()),'low_z':p[:,2].tolist(),'z_minmax':[float(p[:,2].min()),float(p[:,2].max())],'within_5mm':int((p[:,2]-p[:,2].min()<.005).sum()),'within_10mm':int((p[:,2]-p[:,2].min()<.010).sum())}
 frames.append(row)
(out/'walk_sole_zones.json').write_text(json.dumps(frames,indent=2));print('FULL_SOLE_30',[(x['frame'],x['l']['z_minmax'],x['r']['z_minmax']) for x in frames[::5]],flush=True)

for side in ("l","r"):
 flat=[x[side] for x in frames if x[side]["flat_stance"]];print("FLAT_STANCE_ZONE_SUMMARY",side,len(flat),"max zones",max(x["five_zone_span_m"] for x in flat),"median zones",float(np.median([x["five_zone_span_m"] for x in flat])),"contact vert range",[min(x["contact_full_vertices_within_10mm"] for x in flat),max(x["contact_full_vertices_within_10mm"] for x in flat)],"minimum contact span xy",np.min([x["contact_full_xy_span_m"] for x in flat],axis=0).tolist(),flush=True)
