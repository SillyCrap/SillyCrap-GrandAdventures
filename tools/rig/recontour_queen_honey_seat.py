#!/usr/bin/env python3
"""Round Queen Bee's original gold honey seat; preserve original UVs and skin.
Usage: python recontour_queen_honey_seat.py ORIGINAL.glb OUTPUT.glb
"""
import hashlib
import sys
if len(sys.argv)!=3:
    raise SystemExit(__doc__)
from pathlib import Path
import numpy as np, struct,json
from collections import Counter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra
from PIL import Image
from io import BytesIO
b=Path(sys.argv[1]).read_bytes()
if hashlib.sha1(b"blob %d\0" % len(b)+b).hexdigest()!="36ba3bdc5c7ca1ebffd682760e1b85df05da08fc":
    raise SystemExit("Use the original 14 Hz Queen mesh from 83adcde.")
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
col=tex().astype(float)
cnt=np.bincount(ix)
rgb=np.stack([np.bincount(ix,weights=col[:,i])/cnt for i in range(3)],1)
x,y,z=p.T
seed=(y<.037)&(z>-.178)&(z<.345)&(rgb[:,0]>117)&(rgb[:,1]>1.52*rgb[:,2])&(rgb[:,0]>1.11*rgb[:,1])
edge_len=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)
graph=coo_matrix((edge_len,(e[:,0],e[:,1])),shape=(len(p),len(p))).tocsr()
d=dijkstra(graph,indices=np.flatnonzero(seed),directed=False,min_only=True)
# UV duplicates share the same sculpt mask. Constrain the effect to the bottom
# four centimeters: higher band fronts, individual feet, and velvet hem are fixed.
a=(1-smooth(.007,.050,d))*(1-smooth(.031,.070,y))*smooth(-.211,-.154,z)*(1-smooth(.326,.402,z))
# Attenuate weights on recognizably red or white cape fibres without hard masks.
a*=1-.93*smooth(.95,1.25,rgb[:,0]/np.maximum(rgb[:,1],1.))*smooth(.76,.98,rgb[:,2]/np.maximum(rgb[:,1],1.))
a*=1-.95*smooth(1.18,.82,rgb[:,1]/np.maximum(rgb[:,2],1.))*smooth(103,160,rgb[:,1])
# Soften the edge where the protruding scan joins the intact abdomen.
g=graph+graph.T; g.data=1.0/np.maximum(.006,g.data)
deg=np.asarray(g.sum(1)).ravel()
for i in range(30): a=.54*a + .46*np.divide(g@a,deg,out=a.copy(),where=deg>0)
a*= (1-smooth(.047,.079,y))*smooth(-.228,-.167,z)*(1-smooth(.374,.412,z))
x0=-.012; z0=.128
r=np.sqrt(((x-x0)/.299)**2+((z-z0)/.280)**2)
f=smooth(.35,.97,r)
m=np.zeros_like(p)
m[:,0]=-(x-x0)*(.085+.25*f)
m[:,1]=.008+.043*f
m[:,2]=-(z-z0)*(.08+.22*f)

# Enforce locally orientable triangles after the sculpt. This source scan has
# very thin folded sections at the material join; limit only the offending
# neighborhood, not the whole abdomen.
base_cross=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
base_area=(base_cross**2).sum(1)
initial=a.copy()
for _ in range(100):
 pp=p+m*a[:,None]
 cross_try=np.cross(pp[t[:,1]]-pp[t[:,0]],pp[t[:,2]]-pp[t[:,0]])
 fold=((cross_try*base_cross).sum(1)<.095*base_area)&(base_area>1.e-16)
 if not fold.any(): break
 ids=np.unique(t[fold])
 fac=np.zeros(len(a)); fac[ids]=1.0
 fac=.65*fac+.35*np.minimum(1.0,np.divide(g@fac,deg,out=fac.copy(),where=deg>0))
 a*=1.0-fac*.20
print("orientation guard iterations",_,"candidate folds",fold.sum(),"damped vertices",sum(initial-a>.001))
off=(m*a[:,None])[ix]
# Rotate authored normals with face-scale differential using accumulated smooth
# deformed face data, rather than deleting scanned fur direction/normal detail.
orig=v.copy(); v[:]+=off
def field(coords):
 face=np.cross(coords[tri[:,1]]-coords[tri[:,0]],coords[tri[:,2]]-coords[tri[:,0]])
 lut=np.zeros((len(p),3),float)
 for c in range(3): np.add.at(lut,ix[tri[:,c]],face)
 return lut / np.maximum(np.linalg.norm(lut,axis=1,keepdims=True),1e-9)
o=field(orig); n=field(v); cross=np.cross(o,n)[ix]; cos=(o*n).sum(1)[ix]
rot=normals+np.cross(cross,normals)+np.cross(cross,np.cross(cross,normals))/np.maximum(1+cos[:,None],.06)
updated=(a[ix]>.00001)|(np.linalg.norm(cross,axis=1)>.0001)
normals[updated]=rot[updated]/np.maximum(np.linalg.norm(rot[updated],axis=1,keepdims=True),1e-9)
j['accessors'][0]['min']=v.min(0).tolist(); j['accessors'][0]['max']=v.max(0).tolist()
ds=json.dumps(j,separators=(',',':')).encode(); ds+=b' '*((-len(ds))%4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(ds)+len(raw),len(ds),b'JSON')+ds+struct.pack('<I4s',len(raw),b'BIN\0')+raw)
print('shaped',sum(a>.001),'welded vertices; max sculpt displacement',np.linalg.norm(off,axis=1).max(),'m; AABB unchanged above local underside')
