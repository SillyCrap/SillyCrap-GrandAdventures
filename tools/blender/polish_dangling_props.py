import bpy,numpy as np,sys,hashlib,json,time,runpy
from pathlib import Path
from collections import Counter
A=sys.argv[sys.argv.index('--')+1:];inp,out,common=map(Path,A[:3])
assert inp.resolve()!=out.resolve()
R=runpy.run_path(str(common));out.parent.mkdir(parents=True,exist_ok=True)
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
def load(p):
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(p))
 a=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 ms=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
 assert len(ms)==1
 m=ms[0]
 acts={k:next(x for x in bpy.data.actions if x.name.startswith(k)) for k in ['idle','walk']}
 return a,m,acts
def rigid_mask(body):
 ids={g.index:g.name for g in body.vertex_groups if g.name in {'guitar_prop','staff_prop','pedestal'}}
 assert ids, 'Measured prop control missing'
 locked=np.zeros(len(body.data.vertices),bool)
 for v in body.data.vertices:
  if any(g.group in ids and g.weight>1e-7 for g in v.groups):
   assert len([g for g in v.groups if g.weight>1e-7])==1 and any(g.group in ids and abs(g.weight-1)<1e-6 for g in v.groups), 'Non-rigid accessory weighting'
   locked[v.index]=True
 assert locked.any()
 return locked

def getcoords(m):
 v=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',v);return v.reshape(-1,3)
def hasharr(x):return hashlib.sha256(np.ascontiguousarray(x).view(np.uint8)).hexdigest()
def mesh_sig(m):
 v=getcoords(m);m.data.calc_loop_triangles()
 t=np.empty(len(m.data.loop_triangles)*3,np.int32);m.data.loop_triangles.foreach_get('vertices',t)
 uv=[]
 for u in m.data.uv_layers:
  p=np.empty(len(u.data)*2,np.float32);u.data.foreach_get('uv',p);uv.append(hasharr(p))
 imgs=[]
 for mat in m.data.materials:
  if mat and mat.node_tree:
   for node in mat.node_tree.nodes:
    if node.type=='TEX_IMAGE' and node.image:
     im=node.image; px=np.empty(len(im.pixels),np.float32);im.pixels.foreach_get(px);imgs.append([list(im.size),hasharr(px)])
 return {'vertices':len(v),'triangles':len(t)//3,'bounds':[v.min(0).tolist(),v.max(0).tolist()],'points_sha':hasharr(v),'triangle_sha':hasharr(t),'uv_sha':uv,'image_pixels':imgs}
def track(arm,acts,body):
 ad=arm.animation_data
 for tr in ad.nla_tracks:tr.mute=True
 v=getcoords(body);edges=np.empty(len(body.data.edges)*2,np.int32);body.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);valid=L>1e-5
 e=edges[valid];L=L[valid];severe_edges=np.zeros(len(e),bool);result={}
 for k,end in [('idle',60),('walk',30)]:
  ad.action=acts[k];peak=0;severe=0;growthmax=0;movement=0;start=None;last=None;worst=0;ratio_max=0
  for f in sorted(set([1,end]+list(range(1,end+1,max(1,end//12))))):
   bpy.context.scene.frame_set(f);bpy.context.view_layer.update();ob=body.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ob.to_mesh()
   p=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',p);p=p.reshape(-1,3);ob.to_mesh_clear();assert np.isfinite(p).all()
   actual=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);rat=actual/L;g=actual-L;bad=(rat>2)&(g>.01)
   severe_edges|=bad;severe=max(severe,int(bad.sum()));peak=max(peak,float(np.percentile(rat,99)));growthmax=max(growthmax,float(np.max(g)));ratio_max=max(ratio_max,float(np.max(rat)));worst=max(worst,float(np.mean(rat>2)))
   if start is None:start=p.copy()
   movement=max(movement,float(np.max(np.linalg.norm(p-start,axis=1))))
   if f==end:last=p.copy()
  result[k]=dict(severe_edges_ratio_gt2_growth_gt_1cm=severe,edge_ratio_p99=peak,max_edge_growth_m=growthmax,edge_ratio_max=ratio_max,edge_fraction_above_2x=worst,loop_position_error=float(np.max(np.linalg.norm(last-start,axis=1))),peak_vertex_movement=movement)
 ad.action=None
 for tr in ad.nla_tracks:tr.mute=False
 return result,e[severe_edges],edges,v
def local_refine(body,touched,edges,v,rings=7,factor=.65,iters=6):
 # Real mesh neighborhoods plus coincident UV-split vertices. No geometry,
 # material or animation edits. Normalize strongest four influences.
 n=len(v);locked=rigid_mask(body);seed=np.zeros(n,bool);seed[np.unique(touched)]=True;assert not np.any(locked&seed), "Protected accessory itself deformed";mask=seed.copy()
 for _ in range(rings):
  mask2=mask.copy();mask2[edges[mask[edges[:,0]],1]]=True;mask2[edges[mask[edges[:,1]],0]]=True;mask=mask2
 scale=max(float(np.ptp(v,axis=0).max())*1e-6,1e-8);_,inv=np.unique(np.round(v/scale).astype(np.int64),axis=0,return_inverse=True);co=np.zeros(int(inv.max())+1,bool);co[inv[mask]]=True;mask|=co[inv];mask &= ~locked
 localids=np.flatnonzero(mask)
 # one extra fixed-neighbor ring for boundary input
 ext=mask.copy();ext[edges[mask[edges[:,0]],1]]=True;ext[edges[mask[edges[:,1]],0]]=True
 ext &= ~locked;ids=np.flatnonzero(ext);index=np.full(n,-1,np.int32);index[ids]=np.arange(len(ids));localidx=index[localids]
 names=sorted(g.name for g in body.vertex_groups);groups={g.index:names.index(g.name) for g in body.vertex_groups};w=np.zeros((len(ids),len(names)),np.float32)
 for j,i in enumerate(ids):
  for g in body.data.vertices[int(i)].groups:w[j,groups[g.group]]=g.weight
 orig=w.copy();chosen=edges[ext[edges[:,0]] & ext[edges[:,1]]];s=index[np.concatenate((chosen[:,0],chosen[:,1]))];d=index[np.concatenate((chosen[:,1],chosen[:,0]))];count=np.bincount(s,minlength=len(ids))
 # equalize coincident split seam rows only if their complete set is selected.
 _,iv,counts=np.unique(inv[ids],return_inverse=True,return_counts=True)
 active=np.zeros(len(ids),bool);active[localidx]=True
 for _ in range(iters):
  agg=np.zeros_like(w);np.add.at(agg,s,w[d]);valid=active&(count>0);w[valid]=(1-factor)*w[valid]+factor*agg[valid]/count[valid,None]
  seam=np.zeros((len(counts),len(names)),np.float32);np.add.at(seam,iv,w);dup=active&(counts[iv]>1);w[dup]=seam[iv[dup]]/counts[iv[dup],None]
 top=np.argsort(-w[localidx],axis=1,kind='stable')[:,:4];val=np.take_along_axis(w[localidx],top,axis=1);val/=val.sum(1,keepdims=True)
 vg=[body.vertex_groups[n] for n in names]
 for j,i in enumerate(localids):
  for q in np.flatnonzero(orig[localidx[j]]>0):vg[int(q)].remove([int(i)])
  for q,z in zip(top[j],val[j]):
   if z>1e-7:vg[int(q)].add([int(i)],float(z),'REPLACE')
 print('LOCAL_WEIGHT_REFINEMENT',len(localids),'seed',int(seed.sum()),'rings',rings,'iters',iters,flush=True)
 return len(localids)
arm,m,acts=load(inp);sig=mesh_sig(m);src_sha=sha(inp);rigid_before=rigid_mask(m);print("RIGID_ACCESSORY_LOCKED",int(rigid_before.sum()),flush=True);base,failed,edges,v=track(arm,acts,m);print('BASE',json.dumps(base),flush=True)
grp={g.index:g.name for g in m.vertex_groups}
def major(i):
 gs=m.data.vertices[int(i)].groups;return grp[max(gs,key=lambda g:g.weight).group] if len(gs) else '?'
print('FAIL_NEIGHBORHOODS',Counter(tuple(sorted((major(a),major(b)))) for a,b in failed).most_common(20),flush=True)
changed=local_refine(m,failed,edges,v,rings=10,factor=.72,iters=10);post,remain,_,_=track(arm,acts,m);print('AFTER',json.dumps(post),flush=True)
# One more exact neighborhood pass if severe persists; never change motion channels.
if len(remain)>0 and sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in post.values()) < sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in base.values()):
 changed+=local_refine(m,remain,edges,v,rings=14,factor=.78,iters=14);post,remain,_,_=track(arm,acts,m);print('AFTER2',json.dumps(post),flush=True)
assert mesh_sig(m)==sig and sha(inp)==src_sha and np.array_equal(rigid_before,rigid_mask(m))
assert all(post[k]['loop_position_error']<1e-5 and post[k]['peak_vertex_movement']>=base[k]['peak_vertex_movement']*.95 for k in post)
assert sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in post.values())<sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in base.values())
assert sum(1 for v0 in m.data.vertices if not any(g.weight>1e-7 for g in v0.groups))==0
ad=arm.animation_data
for t in list(ad.nla_tracks):ad.nla_tracks.remove(t)
for k in ['idle','walk']:
 act=acts[k];act.name=k;tr=ad.nla_tracks.new();tr.name=k;tr.strips.new(k,1,act);tr.mute=False
ad.action=None;bpy.context.scene.frame_set(1)
R['export_glb'](out,arm,[m]);ranges=R['roundtrip'](out)
# Verify exact native reimport actual triangle count and texture pixels; no silent geometry loss.
a2=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');m2=next(o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers));sig2=mesh_sig(m2)
assert sig2['triangles']==sig['triangles'] and sig2['image_pixels']==sig['image_pixels'];rigid_after=rigid_mask(m2);print('ROUNDTRIP_RIGID_ACCESSORY',int(rigid_after.sum()),flush=True);assert int(rigid_after.sum())>0 # independent native triangle/UV surface audit mandatory after exporter split differences
report={'source_candidate':str(inp),'source_candidate_sha256':src_sha,'output_sha256':sha(out),'source_triangles':sig['triangles'],'roundtrip_triangles':sig2['triangles'],'original_texture_pixels_preserved':True,'native_body_geometry_uv_unchanged_pre_export':True,'bones':len(a2.data.bones),'zero_weight_vertices':0,'nla_track_names':['idle','walk'],'roundtrip_action_ranges':ranges,'before_native':base,'after_native':post,'changed_vertex_iterations_total':changed,'protected_rigid_accessory_vertices_before':int(rigid_before.sum()),'protected_rigid_accessory_vertices_roundtrip':int(rigid_after.sum()),'method':'exact severe endpoint neighborhoods, 10/14-ring actual adjacency + coincident split seam, ≤4 weights; unchanged existing Action channels'}
out.with_suffix('.polish.json').write_text(json.dumps(report,indent=2));print('SUCCESS',str(out),json.dumps(report),flush=True)
