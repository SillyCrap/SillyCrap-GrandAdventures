#!/usr/bin/env python3
"""Remove baked honey triangles from the original 14 Hz Queen GLB."""
from pathlib import Path
import sys, numpy as np, json,struct,hashlib
from PIL import Image
from io import BytesIO
b=Path(sys.argv[1]).read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()=='36ba3bdc5c7ca1ebffd682760e1b85df05da08fc'
ln=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+ln]); raw=bytearray(b[28+ln:])
def arr(i,k,dt):
 a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
 return np.ndarray((a['count'],k),np.dtype(dt),buffer=raw,offset=bv.get('byteOffset',0)+a.get('byteOffset',0))
v=arr(0,3,'<f4').copy(); uv=arr(2,2,'<f4').copy(); t=arr(3,1,'<u2').reshape(-1,3).copy()
bv=j['bufferViews'][j['images'][0]['bufferView']]
im=np.array(Image.open(BytesIO(raw[bv['byteOffset']:bv['byteOffset']+bv['byteLength']])).convert('RGB'))
u=uv[t].mean(axis=1)
r,g,bl=im[(u[:,1]*(im.shape[0]-1)).round().astype(int).clip(0,im.shape[0]-1),(u[:,0]*(im.shape[1]-1)).round().astype(int).clip(0,im.shape[1]-1)].astype(float).T
x,y,z=v[t].mean(axis=1).T
remove=(y<.099)&(z>-.305)&(z<.375)&(r>55)&(g>bl*1.60)&(r>g*1.12)&(r<g*2.01)
# The baked puddle's underface is predominantly almost horizontal.
n=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
level=abs(n[:,1])>np.linalg.norm(n,axis=1)*.62
remove &= (y<.061)|level
# Only use the consolidated patch of cut triangles: leave isolated fur details.
p,iv=np.unique(np.round(v,5),axis=0,return_inverse=True)
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sel=iv[t[remove]]
ans,lab=connected_components(coo_matrix((np.ones(sel.size),(sel.ravel(),np.roll(sel,1,axis=1).ravel())),shape=(len(p),len(p))).tocsr(),directed=False)
counts=np.bincount(lab[sel[:,0]],minlength=ans)
remove[remove] &= counts[lab[sel[:,0]]]>=9
kept=t[~remove].copy()
offset=j['bufferViews'][3].get('byteOffset',0)
raw[offset:offset+kept.nbytes]=kept.tobytes()
j['accessors'][3]['count']=int(kept.size)
j['bufferViews'][3]['byteLength']=kept.nbytes
# Rebuild the exposed underside and lining as closed, matte body surfaces.
# Only newly exposed edges are closed; unrelated pre-existing seams are untouched.
welded=iv[kept]
directed=np.vstack((welded[:,[0,1]],welded[:,[1,2]],welded[:,[2,0]]))
removed_welded=iv[t[remove]]
re=np.sort(np.vstack((removed_welded[:,[0,1]],removed_welded[:,[1,2]],removed_welded[:,[2,0]])),axis=1)
re,counts=np.unique(re,axis=0,return_counts=True)
rim={tuple(e) for e in re[counts==1]}
_,inv,counts=np.unique(np.sort(directed,axis=1),axis=0,return_counts=True,return_inverse=True)
preferred={(int(c),int(a)) for a,c in directed[counts[inv]==1] if tuple(sorted((a,c))) in rim}
loose={tuple(sorted(e)) for e in preferred if e[0]!=e[1]}
def cycle():
 start,end=min(loose)
 path=[start,end]
 while True:
  seen={tuple(sorted(e)) for e in zip(path,path[1:])}
  choices=sorted((b if a==path[-1] else a) for a,b in loose-seen if path[-1] in (a,b))
  if not choices:
   for e in seen: loose.remove(e)
   return path
  new=choices[0]
  if new in path:
   poly=path[path.index(new):]
   edges=list(zip(poly,poly[1:]+poly[:1]))
   for edge in edges: loose.remove(tuple(sorted(edge)))
   if sum(e in preferred for e in edges)<len(edges)*.5: poly.reverse()
   return poly
  path.append(new)
def cross(a,b):
 return a[0]*b[1]-a[1]*b[0]
def triangulate(q):
 ns=np.cross(q,np.roll(q,-1,axis=0)).sum(axis=0)
 uv=np.delete(q,int(abs(ns).argmax()),axis=1)
 sign=np.sign(sum(cross(a,b) for a,b in zip(uv,np.roll(uv,-1,axis=0))))
 ids=list(range(len(q)))
 while len(ids)>3:
  for k,b in enumerate(ids):
   a,c=ids[k-1],ids[(k+1)%len(ids)]
   A,B,C=uv[[a,b,c]]
   if sign*cross(B-A,C-B)<=1e-11: continue
   if any(min(sign*cross(B-A,v-A),sign*cross(C-B,v-B),sign*cross(A-C,v-C))>1e-10 for v in uv[[i for i in ids if i not in (a,b,c)]]): continue
   yield a,b,c
   ids.pop(k)
   break
  else:
   # Nonplanar pinches in the baked scan can overlap in projection.
   # Complete the cap but don't reorder the original boundary.
   for k in range(1,len(ids)-1): yield ids[0],ids[k],ids[k+1]
   return
 yield tuple(ids)
def append(array,typ,ctype,target):
 data=array.tobytes()
 raw.extend(bytes((-len(raw))%4))
 view=len(j['bufferViews'])
 j['bufferViews'].append(dict(buffer=0,byteOffset=len(raw),byteLength=len(data),target=target))
 raw.extend(data)
 acc=len(j['accessors'])
 meta=dict(bufferView=view,componentType=ctype,count=len(array),type=typ)
 if typ=='VEC3' and target==34962:
  meta.update(min=array.min(0).tolist(),max=array.max(0).tolist())
 j['accessors'].append(meta)
 return acc
cap_pos=[];cap_norm=[]
while loose:
 poly=cycle()
 if len(poly)<3: continue
 q=p[poly].astype(float)
 for ids in triangulate(q):
  a,b,c=q[list(ids)]
  normal=np.cross(b-a,c-a)
  length=np.linalg.norm(normal)
  if length<1e-12: continue
  cap_pos.extend((a,b,c))
  cap_norm.extend([normal/length]*3)
assert len(cap_pos)>0
pos=append(np.asarray(cap_pos,dtype='<f4'),'VEC3',5126,34962)
nrm=append(np.asarray(cap_norm,dtype='<f4'),'VEC3',5126,34962)
joints=append(np.zeros((len(cap_pos),4),'u1'),'VEC4',5121,34962)
weights=append(np.tile(np.array([1,0,0,0],'<f4'),(len(cap_pos),1)),'VEC4',5126,34962)
idx=append(np.arange(len(cap_pos),dtype='<u2'),'SCALAR',5123,34963)
j['materials'].append({'name':'Rebuilt Queen underside','doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[.035,.019,.010,1],'metallicFactor':0,'roughnessFactor':.91}})
j['meshes'][0]['primitives'].append(dict(attributes=dict(POSITION=pos,NORMAL=nrm,JOINTS_0=joints,WEIGHTS_0=weights),indices=idx,material=len(j['materials'])-1))
def smooth(low, high, values):
 t=np.clip((values-low)/(high-low),0,1)
 return t*t*(3-2*t)
def target(v, sit):
 x,y,z=v.T
 # Weighted into the lower belly; fade smoothly to fixed upper chest and
 # forefeet. Crown, Face, Wing weights and material coordinates stay fixed.
 envelope=(1-smooth(.122,.285,y))*smooth(-.25,-.135,z)*(1-smooth(.205,.346,z))*(1-smooth(.178,.31,abs(x)))
 d=np.zeros(v.shape,'<f4')
 if sit:
  d[:,0]=x*.215*envelope
  d[:,1]=-.026*envelope*smooth(.011,.095,y)
  d[:,2]=(z-.090)*.17*envelope
 else:
  # Give the hanging mass a broader silhouette while protecting the
  # wrists, crown, wings and feet. The shoulder of the shape stays fixed.
  envelope=(1-smooth(.123,.330,y))*smooth(-.26,-.13,z)*(1-smooth(.222,.36,z))*(1-smooth(.172,.312,abs(x)))
  d[:,0]=x*.18*envelope
  d[:,1]=-.202*envelope
  d[:,2]=-.057*envelope
 return d
def write_sparse(d):
 ids=np.flatnonzero(np.linalg.norm(d,axis=1)>1e-6)
 def view(data):
  raw.extend(bytes((-len(raw))%4))
  i=len(j['bufferViews'])
  j['bufferViews'].append(dict(buffer=0,byteOffset=len(raw),byteLength=len(data)))
  raw.extend(data)
  return i
 ii=view(ids.astype('<u2').tobytes())
 dd=view(d[ids].tobytes())
 i=len(j['accessors'])
 j['accessors'].append(dict(componentType=5126,count=len(d),type='VEC3',
  min=d.min(0).tolist(),max=d.max(0).tolist(),
  sparse=dict(count=len(ids),indices=dict(bufferView=ii,componentType=5123),values=dict(bufferView=dd))))
 return i
body=j['meshes'][0]
body['extras']={'targetNames':['SoftSag','SeatedSpread']}
body['weights']=[0.0,0.0]
for coords,primitive in zip([v,np.asarray(cap_pos,dtype='<f4')],body['primitives']):
 primitive['targets']=[{'POSITION':write_sparse(target(coords,sit))} for sit in (False,True)]

j['buffers'][0]['byteLength']=len(raw)

ds=json.dumps(j,separators=(',',':')).encode(); ds+=b' '*((-len(ds))%4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(ds)+len(raw),len(ds),b'JSON')+ds+struct.pack('<I4s',len(raw),b'BIN\0')+raw)
print('removed pad triangles',sum(remove),'retained',len(kept))
