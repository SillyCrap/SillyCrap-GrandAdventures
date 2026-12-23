"""Stitch source-proven coincident UV corners at the Casey neck/mane roots.
Then tune only adjacent neck/upper-neck authority within the same four slots.
Do not move vertices, weld geometry, alter bind frames, hair tips or free locks.
"""
import json,struct,sys,hashlib
from collections import defaultdict
from pathlib import Path
import numpy as np
source,out=map(Path,sys.argv[1:3]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="4b24f94cb882d29da110864ba6c6b60d2e5696f8"
ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g['accessors'];B=g['bufferViews']
def read(i):
 a=A[i];b=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*t.itemsize),t.itemsize))
skin=g['skins'][0];ns=[g['nodes'][n]['name'] for n in skin['joints']];rest=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];p,n,j,w=map(read,[at['POSITION'],at['NORMAL'],at['JOINTS_0'],at['WEIGHTS_0']]);tri=read(pr['indices']).reshape(-1,3)
v,ix=np.unique(np.round(p,5),axis=0,return_inverse=True);gs=defaultdict(list);nn=defaultdict(set);inc=defaultdict(int)
for i,k in enumerate(ix):gs[k].append(i)
for a,b,c in tri:
 for k,u,vv in [(a,b,c),(b,c,a),(c,a,b)]:nn[k].update((ix[u],ix[vv]))
 for k,u in [(a,b),(b,c),(c,a)]:inc[tuple(sorted((ix[k],ix[u])))] +=1
weights=np.zeros((len(p),len(ns)))
for k in range(j.shape[1]):np.add.at(weights,(np.arange(len(p)),j[:,k]),w[:,k])
orig=weights.copy()
allowed=[ns.index(q) for q in ['hips','casey_lumbar','chest','casey_withers','neck','casey_upper_neck','head','casey_mane','casey_mane_back','casey_forelock','forescapula.L','forescapula.R']]
good=weights[:,allowed].sum(1)>.98
changed=[];stitched=[];seam_sets=[]
for k,members in gs.items():
 x,y,z=v[k]
 if len(members)<2 or len(members)>12 or abs(x)>.135 or not(.56<y<.89 and .065<z<.45):continue
 members=[m for m in members if good[m]]
 if len(members)<2:continue
 link={a:set() for a in members}
 for i,a in enumerate(members):
  for b in members[i+1:]:
   if n[a]@n[b]<.995:continue
   if not any(inc[tuple(sorted((k,c)))]==2 for c in nn[a]&nn[b]) and np.abs(orig[a]-orig[b]).sum()>=.025:continue
   link[a].add(b);link[b].add(a)
 seen=set(members)
 while seen:
  group={seen.pop()};stack=list(group)
  while stack:
   more=link[stack.pop()]&seen;seen-=more;group|=more;stack+=list(more)
  if len(group)<2:continue
  group=np.array(sorted(group));spread=np.max(np.abs(orig[group,None,:]-orig[None,group,:]).sum(2))
  seam_sets.append(group.tolist())
  if spread<.025:continue
  # These corners represent the same manifold mesh edge and rest normal.
  # Average existing physical authority, never spread grooming to disconnected
  # strands, free-lock/tip bones, hat or external surfaces.
  mix=orig[group].mean(0);top=np.argsort(-mix,kind='stable')[:4];mix=mix[top]/mix[top].sum()
  j[group]=top;w[group]=mix;changed.extend(group.tolist());stitched.append(group.tolist())
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# Restrict a continuity solve to the two adjacent axial control weights.
# Never smear independent mane/forelock/free-lock bone values across hair.
current=np.zeros((len(p),len(ns)))
for k in range(j.shape[1]):np.add.at(current,(np.arange(len(p)),j[:,k]),w[:,k])
parent={c:i for i,q in enumerate(g["nodes"]) for c in q.get("children",[])}
upper=ns.index("casey_upper_neck");neck=ns.index("neck")
affected=[]
for k,bone in enumerate(skin["joints"]):
 while bone in parent and bone!=skin["joints"][upper]:bone=parent[bone]
 if bone==skin["joints"][upper]:affected.append(k)
des=current[:,affected].sum(1);frozen=des-current[:,upper];pool=current[:,upper]+current[:,neck]
neighbor=defaultdict(set)
for a,b,c in tri:
 for k,u,vv in [(a,b,c),(b,c,a),(c,a,b)]:neighbor[int(k)].update((int(u),int(vv)))
region=smooth(.65,.72,p[:,1])*(1-smooth(.815,.875,p[:,1]))*smooth(.16,.225,p[:,2])*(1-smooth(.32,.39,p[:,2]))*(1-smooth(.12,.15,abs(p[:,0])))
for k in range(4):
 nxt=des.copy()
 for i in np.flatnonzero((region>.001)&(current[:,upper]>.001)&(current[:,neck]>.001)):
  adj=np.array(sorted(neighbor[i]))
  if len(adj)<2:continue
  dist=np.linalg.norm(p[adj]-p[i],axis=1)
  weight=1./np.maximum(dist,.008)
  target=(des[adj]*weight).sum()/weight.sum()
  target=des[i]+(target-des[i])*.48*region[i]
  nxt[i]=np.clip(target,frozen[i],frozen[i]+pool[i])
 # Preserve the already-matched UV corner samples.
 for group in seam_sets:
  ii=np.array(group)
  if np.all((current[ii,upper]>.001)&(current[ii,neck]>.001)):nxt[ii]=np.mean(nxt[ii])
  else:nxt[ii]=des[ii]
 des=nxt
candidate=current.copy();candidate[:,upper]=np.clip(des-frozen,0,pool);candidate[:,neck]=pool-candidate[:,upper]
for i in np.flatnonzero(np.max(abs(candidate-current),axis=1)>1e-7):
 top=np.argsort(-candidate[i],kind="stable")[:4];j[i]=top;w[i]=candidate[i,top]/candidate[i,top].sum()
# A few neck roots occupy all four existing slots and have just one
# axial channel. Only if rotating that entire existing axial fraction
# into its adjacent parent/child demonstrably reduces both-sign local
# strain, switch the branch, without adding a slot or changing groom.
current=np.zeros((len(p),len(ns)))
for k in range(j.shape[1]):np.add.at(current,(np.arange(len(p)),j[:,k]),w[:,k])
pool=current[:,upper]+current[:,neck];des=current[:,affected].sum(1);frozen=des-current[:,upper]
rawedges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0)
edge_len=np.linalg.norm(p[rawedges[:,0]]-p[rawedges[:,1]],axis=1)
rawedges=rawedges[edge_len>.008];edge_len=edge_len[edge_len>.008]
adj_edges=defaultdict(list)
for k,(a,b) in enumerate(rawedges):adj_edges[int(a)].append(k);adj_edges[int(b)].append(k)
pivot=rest[upper,:3,3];deltas=[]
for theta in [25.,-25.,15.,-15.]:
 rad=np.deg2rad(theta);R=np.array([[1,0,0],[0,np.cos(rad),-np.sin(rad)],[0,np.sin(rad),np.cos(rad)]])
 deltas.append((p-pivot)@R.T+pivot-p)
def strain(idx):
 ee=rawedges[idx];maxv=0.;cost=0.
 for delta in deltas:
  a=p[ee[:,0]]+delta[ee[:,0]]*des[ee[:,0],None]
  b=p[ee[:,1]]+delta[ee[:,1]]*des[ee[:,1],None]
  ratio=np.linalg.norm(a-b,axis=1)/edge_len[idx]
  cost+=float(np.square(np.maximum(ratio-1.45,0)).sum()+.2*np.square(np.maximum(.65-ratio,0)).sum())
  maxv=max(maxv,float(ratio.max()))
 return cost,maxv
covered=set(i for group in seam_sets for i in group)
groups=[np.array(gr) for gr in seam_sets]+[np.array([i]) for i in range(len(p)) if i not in covered and len(gs[ix[i]])==1]
eligible=[]
for group in groups:
 if not np.all(region[group]>.10) or not np.all(pool[group]>.04):continue
 if np.all(current[group,upper]<1e-7):tow=1.
 elif np.all(current[group,neck]<1e-7):tow=0.
 else:continue
 edgeids=np.array(sorted({k for i in group for k in adj_edges[int(i)]}))
 if not len(edgeids):continue
 old,maxv=strain(edgeids)
 if maxv<1.55:continue
 eligible.append((old,group,tow,edgeids))
switches=[]
for _,group,tow,edgeids in sorted(eligible,key=lambda x:-x[0]):
 before,maxprev=strain(edgeids);old=des[group].copy();des[group]=frozen[group]+pool[group]*tow
 after,maxnew=strain(edgeids)
 # Penalize every newly stretched/compressed edge through the total cost;
 # don't accept a larger local maximum or changes to already good roots.
 if before-after>.008 and maxnew<=maxprev+.01:
  for i in group:
   a=current[i].copy();a[upper]=pool[i]*tow;a[neck]=pool[i]*(1-tow)
   top=np.argsort(-a,kind="stable")[:4];j[i]=top;w[i]=a[top]/a[top].sum()
  switches.extend(group.tolist())
 else:des[group]=old
print("Discrete same-slot axial continuity corrections",len(switches))
print("stitched",len(stitched),"groups and",len(set(changed)),"vertices")
assert len(changed)>0
final=np.zeros((len(p),len(ns)))
for k in range(j.shape[1]):np.add.at(final,(np.arange(len(p)),j[:,k]),w[:,k])
assert np.max(abs(w.sum(1)-1.))<2.e-5
protected=[i for i,n in enumerate(ns) if any(n.startswith(q) for q in ["casey_lock","casey_hat","casey_crown","casey_ear","casey_saddle_bottle","foreelbow","forefetlock","forepastern","forecoffin","frontlower","backlower","hindhock","hindfetlock","hindpastern","hindcoffin"])]
assert np.max(abs(final[:,protected]-orig[:,protected]))<2.e-6,"Protected independent controls changed"
changed_rows=np.max(abs(final-orig),axis=1)>1.e-7
print("Total source skin rows",int(changed_rows.sum()),"old pose/bind/geometry unchanged")
out.write_bytes(raw[:28+ln]+buf)
