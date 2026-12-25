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
 assert len(ms)>=1
 m=max(ms,key=lambda o:len(o.data.vertices))
 acts={k:next(x for x in bpy.data.actions if x.name.startswith(k)) for k in ['idle','walk']}
 return a,m,acts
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
  for f in range(1,end+1):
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
def local_refine(body,touched,edges,v,rings=1,factor=.65,iters=6):
 # Exact native skinning transforms over all source animation frames.
 # Optimize only measured offending neighborhoods, never pose channels.
 n=len(v);grp={g.index:g.name for g in body.vertex_groups};names=sorted(g.name for g in body.vertex_groups);idx={x:i for i,x in enumerate(names)}
 seed=np.unique(touched);mask=np.zeros(n,bool);mask[seed]=True
 for _ in range(2):
  f=mask.copy();f[edges[mask[edges[:,0]],1]]=True;f[edges[mask[edges[:,1]],0]]=True;mask=f
 scale=max(float(np.ptp(v,axis=0).max())*1e-6,1e-8);_,inv=np.unique(np.round(v/scale).astype(np.int64),axis=0,return_inverse=True)
 c=np.zeros(int(inv.max())+1,bool);c[inv[mask]]=True;mask|=c[inv]
 # Preserve exact low physical hoof markers and every original bone.
 protected=np.zeros(n,bool)
 # Each real hoof is protected relative to its own original sole height.
 names_hoof=[x for x in names if x.startswith(('rear_hoof_','toe_pad_','walter_web_toes_','foot_'))] or [x for x in names if x.startswith('foot_')]
 for nm in names_hoof:
  ixg=body.vertex_groups[nm].index;vi=[vv.index for vv in body.data.vertices if any(g.group==ixg and g.weight>.45 for g in vv.groups)]
  if vi:
   vv=np.array(vi);z0=float(v[vv,2].min());protected[vv[v[vv,2]<z0+.014]]=True
 mask&=~protected
 ext=mask.copy();ext[edges[mask[edges[:,0]],1]]=True;ext[edges[mask[edges[:,1]],0]]=True
 ids=np.flatnonzero(ext);ix=np.full(n,-1,np.int32);ix[ids]=np.arange(len(ids))
 check_edges=edges[ext[edges[:,0]]&ext[edges[:,1]]];ee=ix[check_edges];L=np.linalg.norm(v[check_edges[:,0]]-v[check_edges[:,1]],axis=1);valid=L>1e-5;ee=ee[valid];L=L[valid]
 threshold=np.maximum(2*L,L+.01);N=len(ids);B=len(names)
 w=np.zeros((N,B),np.float32)
 for j,i in enumerate(ids):
  for g in body.data.vertices[int(i)].groups:
   if grp[g.group] in idx:w[j,idx[grp[g.group]]]=g.weight
 original=w.copy()
 # All actual baked Action poses. Evaluate exact LBS transform in mesh-local coordinates.
 ad=arm.animation_data
 for tr in ad.nla_tracks:tr.mute=True
 M=arm.matrix_world.inverted()@body.matrix_world;Mi=M.inverted()
 bind=[arm.data.bones[x].matrix_local.inverted() for x in names]
 Ts=[]
 for kind,end in [('idle',60),('walk',30)]:
  ad.action=acts[kind]
  for f in range(1,end+1):
   bpy.context.scene.frame_set(f);bpy.context.view_layer.update()
   Ts.append([np.array(Mi@arm.pose.bones[x].matrix@bd@M,dtype=np.float32) for x,bd in zip(names,bind)])
 ad.action=None
 for tr in ad.nla_tracks:tr.mute=False
 T=np.array(Ts,dtype=np.float32)[:,:,:3,:];h=np.concatenate((v[ids],np.ones((N,1),np.float32)),axis=1)
 P=np.einsum('fbkj,nj->fnbk',T,h,optimize=True);cur=np.einsum('fnbk,nb->fnk',P,w,optimize=True)
 adj=[[] for _ in ids]
 for j,(i,k) in enumerate(ee):adj[int(i)].append((j,int(k)));adj[int(k)].append((j,int(i)))
 clusters={}
 for j,i in enumerate(ids):
  if mask[i]:clusters.setdefault(int(inv[i]),[]).append(j)
 cluster_for={i:c for c,ls in clusters.items() for i in ls}
 def trim(q):
  keep=np.argsort(-q,kind='stable')[:4];z=np.zeros_like(q);z[keep]=q[keep];return z/max(float(z.sum()),1e-8)
 def score(E,trial=None):
  if trial is not None:
   # trial already swapped into cur below
   pass
  p=cur[:,ee[E,0],:]-cur[:,ee[E,1],:];ds=np.linalg.norm(p,axis=2);ex=np.maximum(ds-threshold[E],0)
  return int((ex>0).sum()),float((ex*ex).sum())
 changed=set()
 def all_bad():
  dist=np.linalg.norm(cur[:,ee[:,0],:]-cur[:,ee[:,1],:],axis=2);return np.flatnonzero(np.any(dist>threshold,axis=0))
 print('EDGE_OPT_START',len(seed),'candidate',int(mask.sum()),'local_edges',len(ee),'protected_sole',int(protected.sum()),'severe_samples',score(np.arange(len(ee))),flush=True)
 for it in range(8):
  bad=all_bad();badclusters=list(dict.fromkeys(cluster_for[int(j)] for ei in bad for j in ee[ei] if int(j) in cluster_for));improved=0
  for c0 in badclusters:
   nodes=clusters[c0];nodes_set=set(nodes)
   E=np.array(sorted({j for i in nodes for j,_ in adj[i]}),dtype=np.int32)
   if not len(E):continue
   neighbors=sorted({k for i in nodes for _,k in adj[i] if k not in nodes_set})
   if not neighbors:continue
   current=w[nodes].copy();oldp=cur[:,nodes,:].copy();old_score=score(E)
   if old_score[0]==0:continue
   aims=[w[i] for i in neighbors]+[np.mean(w[neighbors],axis=0)]
   # Prefer a shared skin distribution for truly coincident split vertices;
   # exact incident edge metric rejects changes creating fresh edge tearing.
   best=None;best_score=old_score
   base=current.mean(0)
   for aim in aims:
    for alpha in (.2,.4,.6,.8,1.0):
     q=trim((1-alpha)*base+alpha*aim);xp=np.einsum('fnbk,b->fnk',P[:,nodes,:,:],q,optimize=True)
     cur[:,nodes,:]=xp;sc=score(E)
     if (sc[0]<best_score[0]) or (sc[0]==best_score[0] and sc[1]<best_score[1]-1e-9):
      best=q.copy();best_score=sc
   cur[:,nodes,:]=oldp
   if best is not None:
    w[nodes]=best;cur[:,nodes,:]=np.einsum('fnbk,b->fnk',P[:,nodes,:,:],best,optimize=True);changed.update(nodes);improved+=1
  print('EDGE_OPT_PASS',it,'updates',improved,'remaining',score(np.arange(len(ee))),flush=True)
  if not improved or score(np.arange(len(ee)))[0]==0:break
 # Simultaneous endpoint solve of remaining exact bad edges. The
 # individual greedy solve can get stuck when both sides must move together.
 for it in range(3):
  pairs=all_bad();count=0
  for ei in pairs:
   a0,b0=(int(x) for x in ee[ei]);ca=cluster_for.get(a0);cb=cluster_for.get(b0)
   if ca is None or cb is None or ca==cb:continue
   na,nb=clusters[ca],clusters[cb];both=set(na+nb)
   E=np.array(sorted({j for i in both for j,_ in adj[i]}),dtype=np.int32)
   if not len(E):continue
   before=score(E);best_score=before;best=None
   wa=w[na].mean(0);wb=w[nb].mean(0);pa=cur[:,na,:].copy();pb0=cur[:,nb,:].copy()
   nn=sorted({k for i in both for _,k in adj[i] if k not in both})
   targets=[(wa+wb)*.5,wa,wb]+[w[k] for k in nn]
   # Vary the two clusters towards a common compatible weight vector
   # at independent amplitudes, including simultaneous full assignment.
   for target in targets:
    for aa in (0,.15,.3,.5,.75,1):
     qa=trim((1-aa)*wa+aa*target);xa=np.einsum('fnbk,b->fnk',P[:,na,:,:],qa,optimize=True);cur[:,na,:]=xa
     for bb in (0,.15,.3,.5,.75,1):
      qb=trim((1-bb)*wb+bb*target);xb=np.einsum('fnbk,b->fnk',P[:,nb,:,:],qb,optimize=True);cur[:,nb,:]=xb;sc=score(E)
      if sc[0]<best_score[0] or (sc[0]==best_score[0] and sc[1]<best_score[1]-1e-9):best=(qa.copy(),qb.copy());best_score=sc
   cur[:,na,:]=pa;cur[:,nb,:]=pb0
   if best is not None:
    qa,qb=best;w[na]=qa;w[nb]=qb;cur[:,na,:]=np.einsum('fnbk,b->fnk',P[:,na,:,:],qa,optimize=True);cur[:,nb,:]=np.einsum('fnbk,b->fnk',P[:,nb,:,:],qb,optimize=True);changed.update(na+nb);count+=1
  print('EDGE_PAIR_PASS',it,'paired_changes',count,'remaining',score(np.arange(len(ee))),flush=True)
  if not count or score(np.arange(len(ee)))[0]==0:break
 vg=[body.vertex_groups[x] for x in names]
 for j in changed:
  i=int(ids[j])
  for k in np.flatnonzero(original[j]>0):vg[int(k)].remove([i])
  for k in np.flatnonzero(w[j]>1e-7):vg[int(k)].add([i],float(w[j,k]),'REPLACE')
 print('EDGE_OPT_END',len(changed),'protected',int(protected.sum()),flush=True)
 return len(changed)

arm,m,acts=load(inp);sig=mesh_sig(m);src_sha=sha(inp);base,failed,edges,v=track(arm,acts,m);print('BASE',json.dumps(base),flush=True)
grp={g.index:g.name for g in m.vertex_groups}
def major(i):
 gs=m.data.vertices[int(i)].groups;return grp[max(gs,key=lambda g:g.weight).group] if len(gs) else '?'
print('FAIL_NEIGHBORHOODS',Counter(tuple(sorted((major(a),major(b)))) for a,b in failed).most_common(20),flush=True)
changed=local_refine(m,failed,edges,v);post,remain,_,_=track(arm,acts,m);print('AFTER',json.dumps(post),flush=True)
# One more exact neighborhood pass if severe persists; never change motion channels.
if len(remain)>0 and sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in post.values()) < sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in base.values()):
 changed+=local_refine(m,remain,edges,v,rings=7,factor=.75,iters=6);post,remain,_,_=track(arm,acts,m);print('AFTER2',json.dumps(post),flush=True)
assert mesh_sig(m)==sig and sha(inp)==src_sha
assert all(post[k]['loop_position_error']<1e-5 and post[k]['peak_vertex_movement']>=base[k]['peak_vertex_movement']*.95 for k in post)
assert sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in post.values())<sum(x['severe_edges_ratio_gt2_growth_gt_1cm'] for x in base.values())
assert sum(1 for v0 in m.data.vertices if not any(g.weight>1e-7 for g in v0.groups))==0
ad=arm.animation_data
for t in list(ad.nla_tracks):ad.nla_tracks.remove(t)
for k in ['idle','walk']:
 act=acts[k];act.name=k;tr=ad.nla_tracks.new();tr.name=k;tr.strips.new(k,1,act);tr.mute=False
ad.action=None;bpy.context.scene.frame_set(1)
R['export_glb'](out,arm,[o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)]);ranges=R['roundtrip'](out)
# Verify exact native reimport actual triangle count and texture pixels; no silent geometry loss.
a2=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');m2=max((o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)),key=lambda o:len(o.data.vertices));sig2=mesh_sig(m2)
assert sig2['triangles']==sig['triangles'] and sig2['image_pixels']==sig['image_pixels']
report={'source_candidate':str(inp),'source_candidate_sha256':src_sha,'output_sha256':sha(out),'source_triangles':sig['triangles'],'roundtrip_triangles':sig2['triangles'],'original_texture_pixels_preserved':True,'native_body_geometry_uv_unchanged_pre_export':True,'bones':len(a2.data.bones),'zero_weight_vertices':0,'nla_track_names':['idle','walk'],'roundtrip_action_ranges':ranges,'before_native':base,'after_native':post,'changed_vertex_iterations_total':changed,'method':'exact incident edge objective across 90 native baked pose transforms, ≤4 weights, protected actual hoof sole; unchanged existing Action channels'}
out.with_suffix('.polish.json').write_text(json.dumps(report,indent=2));print('SUCCESS',str(out),json.dumps(report),flush=True)
