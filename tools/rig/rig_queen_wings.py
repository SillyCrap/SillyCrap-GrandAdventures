"""Skin four original Queen Bee wing branches and add their local idle cycle.
Run: python rig_queen_wings.py ORIGINAL.glb RIGGED.glb
Uses NumPy, SciPy, and Pillow.
"""
import argparse, hashlib
from scipy.sparse.csgraph import dijkstra
from scipy.spatial.transform import Rotation
from pathlib import Path
import numpy as np, struct,json
from collections import Counter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from PIL import Image
from io import BytesIO
parser=argparse.ArgumentParser()
parser.add_argument("source",type=Path)
parser.add_argument("out",type=Path)
args=parser.parse_args()
b=args.source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(b)+b).hexdigest()=="740ab2be3f1b93f3d9dac0bb4c0a9fd4a3f7a60c"
ln=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+ln]); raw=bytearray(b[28+ln:])
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
 return np.ndarray((a['count'],k),dtype=dt,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
v=acc(0); normals=acc(1); uv=acc(2); tri=acc(3).reshape(-1,3)
p,ix=np.unique(np.round(v,5),axis=0,return_inverse=True)
t=ix[tri]; e=np.unique(np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1),axis=0)
def groups(mask):
 ee=e[np.all(mask[e],axis=1)];s=coo_matrix((np.ones(len(ee)),(ee[:,0],ee[:,1])),shape=(len(p),len(p))).tocsr();c,l=connected_components(s,directed=False)
 return l
def stat(l, mask, small=2):
 for k,n in sorted(Counter(l[mask]).items(),key=lambda z:-z[1])[:20]:
  if n<small:continue
  q=p[l==k]; print(k,n,tuple(q.min(0).round(3)), tuple(q.max(0).round(3)),tuple(q.mean(0).round(3)))
def tex():
 bv=j['bufferViews'][j['images'][0]['bufferView']]; a=Image.open(BytesIO(raw[bv['byteOffset']:bv['byteOffset']+bv['byteLength']])); return np.array(a.convert('RGB'))[(uv[:,1]*(a.height-1)).round().clip(0,a.height-1).astype('int'),(uv[:,0]*(a.width-1)).round().clip(0,a.width-1).astype('int')]

def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1)
 return t*t*(3-2*t)

cut=(p[:,2]<-.143)&(p[:,1]>.295)&(p[:,1]<.675)
c=groups(cut)
branch=sorted([(k,p[(c==k)&cut,0].mean()) for k in np.unique(c[cut]) if sum((c==k)&cut)>100],key=lambda r:r[1])
assert len(branch)==4
graph=coo_matrix((np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1),(e[:,0],e[:,1])),shape=(len(p),len(p))).tocsr()
distance=np.stack([dijkstra(graph,indices=np.flatnonzero((c==k)&cut),directed=False,min_only=True) for k,_ in branch])
closest = distance.min(0)
finite=np.isfinite(closest)
mask=np.zeros((4,len(p)))
# Only the original branch-connected surfaces get wing weights. The shared
# wing roots taper into the thorax over a short seam-aware blending region.
mask[:,finite]=np.exp(-np.square((distance[:,finite]-closest[finite])/.018))
alpha=(1-smooth(.019,.068,closest))*smooth(.104,.170,-p[:,2])*smooth(.291,.310,p[:,1])*(1-smooth(.655,.680,p[:,1]))
# Preserve the royal red cape at the wing stitches. Vein coloration on
# the distal portions is untouched. Average across welded UV duplicates
# so the wing stays sealed even when its texture has a chart seam.
rgb=tex().astype(float)
r=(smooth(1.16,1.48,rgb[:,0]/np.maximum(1.,rgb[:,1]))*smooth(1.09,1.40,rgb[:,0]/np.maximum(1.,rgb[:,2])))
signal=np.bincount(ix,weights=r)/np.bincount(ix)
alpha*=1-.96*signal*(1-smooth(.133,.183,-p[:,2]))
wings=mask * (alpha/np.maximum(1e-9,mask.sum(0)))
weights=np.vstack([1-alpha,wings]).T[ix]
# Up to four influences, glTF joint indices. Distal vanes are rigid and
# weights are identical on coincident seam vertices.
bindings=np.argsort(-weights,axis=1,kind="stable")[:,:4]
weight4=np.take_along_axis(weights,bindings,axis=1)
weight4/=weight4.sum(1,keepdims=True)
assert np.count_nonzero(alpha>.002)>800
assert np.allclose(weights[v[:,2]>-.104,0],1)
for i,(k,_) in enumerate(branch):
 sub=(c==k)&cut&(p[:,2]<-.193)
 moved=wings[i,sub]
 assert np.count_nonzero(moved>.98)>80
 print("original wing branch",i,"welded seeds",sum((c==k)&cut),"solid distal anchors",sum(moved>.98))

doc=j
# All original position, normal, texture and topology bytes stay unchanged.
def put(arr,k,comp, target=None, lohi=False):
 global raw
 arr=np.ascontiguousarray(arr)
 raw+=b" "*((-len(raw))%4)
 at=len(raw); raw.extend(arr.tobytes()); n=len(doc["bufferViews"])
 view={"buffer":0,"byteOffset":at,"byteLength":arr.nbytes}
 if target is not None:view["target"]=target
 doc["bufferViews"].append(view)
 a={"bufferView":n,"componentType":comp,"count":len(arr),"type":k}
 if lohi: a.update(min=[float(arr.min())],max=[float(arr.max())])
 doc["accessors"].append(a)
 return len(doc["accessors"])-1
attrs=doc["meshes"][0]["primitives"][0]["attributes"]
attrs["JOINTS_0"]=put(bindings.astype(np.uint8),"VEC4",5121,34962)
attrs["WEIGHTS_0"]=put(weight4.astype("<f4"),"VEC4",5126,34962)
hubs=[[0,0,0],[-.086,.415,-.110],[-.065,.452,-.111],[.053,.451,-.112],[.091,.429,-.110]]
names=["QueenBody","WingOuter.L","WingInner.L","WingInner.R","WingOuter.R"]
doc["nodes"][0]["skin"]=0
for i,name in enumerate(names):
 node={"name":name}
 if i==0: node["children"]=[2,3,4,5]
 else: node["translation"]=hubs[i]
 doc["nodes"].append(node)
doc["scenes"][0]["nodes"].append(1)
inverse=np.tile(np.eye(4,dtype="<f4"),(5,1,1))
inverse[:,:3,3]=-np.asarray(hubs)
doc["skins"]=[{"name":"QueenWingRig","skeleton":1,"joints":[1,2,3,4,5],
 "inverseBindMatrices":put(inverse.transpose(0,2,1),"MAT4",5126)}]

# Synchronized same-side pairs with a small delayed hinge, stylized to 6
# beats per second for game readability (not simulation of bee frequency).
# One whole cycle begins/ends at exactly the authored resting silhouette.
k=np.linspace(0.0,1.0,21)
ts=put((k/6).astype("<f4"),"SCALAR",5126,lohi=True)
channels=[];samplers=[]
for i in range(4):
 outer=i in (0,3)
 side=-1 if i<2 else 1
 pitch=.11 if outer else .095
 sweep=.25 if outer else .115
 fan=.26 if outer else .051
 motion=np.stack((pitch*np.sin(k*np.pi*2),
                  side*sweep*np.sin(k*np.pi*2),
                  -side*fan*np.sin(k*np.pi*2)),axis=1)
 if not outer:
  motion[:,2]+=-side*.021*np.sin(k*np.pi*4)
 q=Rotation.from_rotvec(motion).as_quat().astype("<f4")
 track=put(q,"VEC4",5126)
 channels.append({"sampler":i,"target":{"node":2+i,"path":"rotation"}})
 samplers.append({"input":ts,"output":track,"interpolation":"LINEAR"})
doc["animations"]=[{"name":"idle","channels":channels,"samplers":samplers}]
doc["buffers"][0]["byteLength"]=len(raw)
ds=json.dumps(doc,separators=(",",":")).encode();ds+=b" "*((-len(ds))%4)
payload=struct.pack("<I4s",len(ds),b"JSON")+ds+struct.pack("<I4s",len(raw),b"BIN\0")+raw
args.out.write_bytes(struct.pack("<4sII",b"glTF",2,12+len(payload))+payload)
print("Weighted wing seam/branches",sum(alpha>.002),"of",len(p),"welded vertices, body fixed; 4 hinge tracks, 1 shared mesh.")
