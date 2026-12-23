"""Local same-shell geodesic smoothing at the actual Casey neck, withers and crown roots.
Retain 75 original bones, bind frames, geometry, original textures, 9 independent
hair lock chains, ear/hat/bottle and all other non-axial weights. Uses glTF 8
influences for the treated surfaces to avoid truncation-induced changes.
Usage: python refine_casey_withers.py current.glb candidate.glb
Requires numpy, scipy.
"""
import struct,json,hashlib,sys
from pathlib import Path
from collections import defaultdict
import numpy as np
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.spatial.transform import Rotation
source,out=map(Path,sys.argv[1:3]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="45787b1fc0afe263e243c8dbffd899d30b694f1c"
ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g['accessors'];B=g['bufferViews']
def read(i):
 a=A[i];b=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*t.itemsize),t.itemsize)).copy()
skin=g['skins'][0];ns=[g['nodes'][n]['name'] for n in skin['joints']];assert len(ns)==75
rest=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
def affected(b):
 i=ns.index(b);aa=[]
 for k,n in enumerate(skin['joints']):
  while n in parent and n!=skin['joints'][i]:n=parent[n]
  if n==skin['joints'][i]:aa.append(k)
 return aa
test_bones=['casey_withers','casey_upper_neck','casey_mane','casey_mane_back','casey_forelock','head','neck']
adj_names=['chest','casey_withers','neck','casey_upper_neck','head','casey_mane','casey_mane_back','casey_forelock']
adjust=np.array([ns.index(q) for q in adj_names])
freeze=np.array([i for i in range(len(ns)) if i not in adjust])
def add_accessor(v,comp):
 t=v.astype('<u2' if comp==5123 else '<f4').tobytes();buf.extend(b'\0'*(-len(buf)%4));o=len(buf);buf.extend(t);view=len(B);B.append({'buffer':0,'byteOffset':o,'byteLength':len(t),'target':34962});i=len(A);A.append({'bufferView':view,'byteOffset':0,'componentType':comp,'count':len(v),'type':'VEC4'});return i
for pi in [0,2]:
 pr=g['meshes'][0]['primitives'][pi];at=pr['attributes'];p,n,j,w=map(read,[at['POSITION'],at['NORMAL'],at['JOINTS_0'],at['WEIGHTS_0']]);tri=read(pr['indices']).reshape(-1,3);N=len(p)
 weights=np.zeros((N,len(ns)))
 for k in range(4):np.add.at(weights,(np.arange(N),j[:,k]),w[:,k])
 orig=weights.copy()
 rawedges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0);edge_len=np.linalg.norm(p[rawedges[:,0]]-p[rawedges[:,1]],axis=1)
 e=rawedges[edge_len>.008];el=edge_len[edge_len>.008]
 u,v=e.T
 deltas=[];af=[];keys=[]
 for bone in test_bones:
  pivot=rest[ns.index(bone),:3,3];aa=affected(bone)
  for axis in [0,1,2]:
   for angle in [25,-25]:
    R=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(angle)).as_matrix()
    deltas.append((p-pivot)@R.T+pivot-p);a=np.zeros(len(ns));a[aa]=1;af.append(a);keys.append((bone,axis,angle))
 deltas=np.array(deltas);af=np.array(af);ds0=weights@af.T
 def metrics(candidate,details=False):
  ds=candidate@af.T
  pos=p[None,:,:]+deltas*ds.T[:,:,None]
  ratios=np.linalg.norm(pos[:,u]-pos[:,v],axis=2)/el[None,:]
  return (ratios.max(1), (ratios>1.6).sum(1), ratios)
 basemax,basecounts,baserat=metrics(weights)
 # Exact manifold corner groups. Same-normal pairs must share a source edge;
 # additionally preserve the already-matched identical-weight UV corners.
 _,ix=np.unique(np.round(p,5),axis=0,return_inverse=True)
 gs=defaultdict(list);nn=defaultdict(set);inc=defaultdict(int)
 for i,k in enumerate(ix):gs[k].append(i)
 for a,b,c in tri:
  for k,aa,bb in [(a,b,c),(b,c,a),(c,a,b)]:nn[k].update((ix[aa],ix[bb]))
  for k,aa in [(a,b),(b,c),(c,a)]:inc[tuple(sorted((ix[k],ix[aa])))] +=1
 union=np.arange(N)
 def leader(a):
  while union[a]!=a:a=union[a]
  return a
 for k,gr in gs.items():
  if len(gr)<2 or len(gr)>12:continue
  for a in gr:
   for b in gr:
    if a>=b or n[a]@n[b]<.89:continue
    if np.abs(weights[a,freeze]-weights[b,freeze]).max()>1e-7:continue
    same=np.max(abs(weights[a]-weights[b]))<1e-7
    physical=n[a]@n[b]>.995 and any(inc[tuple(sorted((k,c)))]==2 for c in nn[a]&nn[b])
    if same or physical:
     if not same and (pi,a,b)!=(0,8198,8199):
      if np.abs(weights[a]-weights[b]).sum()>.08 or not (.63<p[a,1]<.92 and .11<p[a,2]<.60 and abs(p[a,0])<.145):continue
     union[leader(b)]=leader(a)
 grps,gi=np.unique([leader(a) for a in range(N)],return_inverse=True);K=len(grps)
 gw=np.zeros((K,len(ns)));cnt=np.bincount(gi)
 np.add.at(gw,gi,weights);gw/=cnt[:,None]
 same0=gw[gi]
 assert np.max(abs(same0[:,freeze]-orig[:,freeze]))<1e-7
 gp=np.zeros((K,3));np.add.at(gp,gi,p);gp/=cnt[:,None]
 ge=np.unique(np.sort(gi[rawedges],axis=1),axis=0);ge=ge[ge[:,0]!=ge[:,1]]
 gl=np.linalg.norm(gp[ge[:,0]]-gp[ge[:,1]],axis=1);gl=np.maximum(gl,.001)
 r,c=ge.T;G=coo_matrix((np.r_[gl,gl],(np.r_[r,c],np.r_[c,r])),shape=(K,K)).tocsr()
 M=coo_matrix((np.r_[1/gl,1/gl],(np.r_[r,c],np.r_[c,r])),shape=(K,K)).tocsr()
 M=diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1e-8))@M
 # Seed only measured high-strain edge endpoints. Restrained geodesic domain
 # decays around the neck/crown root and never intersects isolated free hair.
 target_idx=[i for i,k in enumerate(keys) if k[1]==0 and k[0] in test_bones[:2]]
 seed=np.unique(gi[e[np.max(baserat[target_idx],axis=0)>1.4]])
 dist=dijkstra(G,indices=seed,min_only=True)
 pool=gw[:,adjust].sum(1);base=gw[:,adjust]/np.maximum(pool[:,None],1e-8)
 freeze_nz=(gw[:,freeze]>0).sum(1)
 x,y,z=gp.T
 valid=(pool>.7)&(y>.63)&(y<.92)&(z>.11)&(z<.60)&(abs(x)<.145)&(freeze_nz==0)
 # Two coincident tips of separate shells share no source edges. Keep their
 # original independent skin authority; never stitch them merely by position.
 if pi==0:valid[gi[[8776,8778]]]=False
 # Previous four-slot source can have non-axial weight; untouched rather than
 # sacrifice any non-axial influence. Those groups anchor the solve.
 best=None
 for radius in [.032,.048,.064,.085,.11]:
  t=np.clip(1-dist/radius,0,1);t=t*t*(3-2*t);t*=valid
  for strength in [.35,.65,.95]:
   q=base.copy()
   for step in range(1,16):
    q=(1-strength*t[:,None])*q+strength*t[:,None]*(M@q)
    q/=np.maximum(q.sum(1)[:,None],1e-8)
    if step not in [2,4,8,15]:continue
    candidate=gw.copy();candidate[:,adjust]=q*pool[:,None];candidate=candidate[gi].copy()
    m,cntt,rat=metrics(candidate)
    # Keep all established X-axis gates. Penalize peak/count growth in
    # other axes (beyond any realistic isolated runtime bend).
    ix_x=[i for i,k in enumerate(keys) if k[1]==0]
    if np.any(cntt[ix_x]>basecounts[ix_x]):continue
    if np.any(m[ix_x]>basemax[ix_x]+.025):continue
    if np.any(cntt>basecounts+3) or np.any(m>basemax+.075):continue
    score=(cntt[target_idx].sum(),max(m[target_idx]),cntt.sum(),m.sum())
    if best is None or score<best[0]:
     best=(score,candidate.copy(),(radius,strength,step),m,cntt)
 if best is None:
  best=(None,same0,(0,0,0),*metrics(same0)[:2])
 score,candidate,param,m,cntt=best
 print("SURFACE",pi,"settings",param,"changed",np.sum(np.max(abs(candidate-orig),axis=1)>1e-7),"X axis")
 for i,k in enumerate(keys):
  if k[1]==0:print(k,basecounts[i],cntt[i],round(basemax[i],3),round(m[i],3))
 # Encode all original untouched rows with identical four slots, plus four
 # zero padded slots. Changed rows use only the actual eight axial controls.
 changed=np.max(abs(candidate-orig),axis=1)>1e-7
 assert np.max(abs(candidate[:,freeze]-orig[:,freeze]))<1e-7
 assert np.max((candidate>1e-8).sum(1))<=8
 jnew=np.zeros((N,8),dtype=np.uint16);wnew=np.zeros((N,8),dtype=np.float32);jnew[:,:4]=j;wnew[:,:4]=w
 top=np.argsort(-candidate[changed],axis=1,kind='stable')[:,:8];val=np.take_along_axis(candidate[changed],top,axis=1);val/=val.sum(1)[:,None]
 jnew[changed]=top;wnew[changed]=val
 assert np.max(abs(wnew.sum(1)-1))<2.e-5
 if not np.any(changed):continue
 at['JOINTS_0']=add_accessor(jnew[:,:4],5123);at['WEIGHTS_0']=add_accessor(wnew[:,:4],5126);at['JOINTS_1']=add_accessor(jnew[:,4:],5123);at['WEIGHTS_1']=add_accessor(wnew[:,4:],5126)
g['buffers'][0]['byteLength']=len(buf)
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
buf.extend(b'\0'*(-len(buf)%4));result=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf
out.write_bytes(result)
