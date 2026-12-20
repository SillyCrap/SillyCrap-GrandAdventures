"""Append Queen Bee's independently scoped loose legs. Python + NumPy, SciPy, Pillow."""
from pathlib import Path
import sys, numpy as np, struct,json
from scipy.sparse import coo_matrix

from PIL import Image
from io import BytesIO
b=Path(sys.argv[1]).read_bytes(); l=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+l]); raw=bytearray(b[28+l:])
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=dt,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
v=acc(0); n=acc(1); uv=acc(2); tri=acc(3).reshape(-1,3)
p,ix=np.unique(np.round(v,5),axis=0,return_inverse=True)
t=ix[tri]; e=np.unique(np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1),axis=0)
from scipy.sparse.csgraph import dijkstra

def ramp(a,b,x):
 h=np.clip((x-a)/(b-a),0,1)
 return h*h*(3-2*h)

mesh=j['meshes'][0]; prim=mesh['primitives'][0]
assert {'SoftSag','SeatedSpread'}.issubset(mesh['extras']['targetNames'])
assert len(mesh['primitives'])>=2 and len(v)==len(acc(prim['attributes']['POSITION']))
skin=j['skins'][0]
old_joints=list(skin['joints'])
base_id=next(i for i,idx in enumerate(old_joints) if j['nodes'][idx]['name']=='QueenBody')
parent=old_joints[base_id]; assert all(j['nodes'][ii]['name'] not in ('LooseLeg.L','LooseLeg.R') for ii in old_joints)
x,y,z=p.T
bv=j['bufferViews'][j['images'][0]['bufferView']]
im=Image.open(BytesIO(raw[bv['byteOffset']:bv['byteOffset']+bv['byteLength']]))
col=np.array(im.convert('RGB'))[(uv[:,1]*(im.height-1)).round().clip(0,im.height-1).astype('int'),(uv[:,0]*(im.width-1)).round().clip(0,im.width-1).astype('int')].astype(float)
rgb=np.stack([np.bincount(ix,weights=c)/np.bincount(ix) for c in col.T],1)
red,green,blue=rgb.T
gold=ramp(1.20,1.60,red/np.maximum(1,green))*ramp(50,125,red)*ramp(1.15,1.65,green/np.maximum(1,blue))
gold=np.maximum(gold,ramp(108,163,red)*ramp(1.43,2.4,green/np.maximum(1,blue)))
edge_d=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)
graph=coo_matrix((edge_d,(e[:,0],e[:,1])),shape=(len(p),len(p))).tocsr()
anns=[]
for side, toe_z, hips, cut in [
 (1,.31,[.204,.066,.156],.123),
 (-1,.365,[-.187,.071,.195],.157)]:
 sign=side*x
 toe=(sign>(.132 if side>0 else .045))&(z>toe_z)&(y<.166)
 assert toe.sum()>30
 ds=dijkstra(graph,indices=np.flatnonzero(toe),min_only=True,directed=False)
 distal=ramp(toe_z-.09,toe_z+.005,z)
 lateral=(ramp(.096-.018*distal,.198-.026*distal,sign) if side>0 else ramp(.068-.055*distal,.150-.100*distal,sign))
 roof=1-ramp(.125+.045*distal,.218+.015*distal,y)
 foot=lateral*ramp(cut-.026,cut+.13,z)*roof*(1-ramp(.085,.31,ds))
 foot*=1-.90*gold*(1-ramp(toe_z-.105,toe_z-.045,z))
 distal_toe=distal*lateral*roof*(1-ramp(.025,.105,ds))
 # Smooth the chain through the fused scanned skin and restore a soft, wide
 # toe plateau, not a discontinuous binary cut on the inside edge.
 limit=ramp(cut-.04,cut+.065,z)*(ramp(.069,.121,sign) if side>0 else ramp(.010,.047,sign))*(1-ramp(.183,.238,y))
 G=graph+graph.T;G.data=1/np.maximum(G.data,.005); deg=np.asarray(G.sum(1)).ravel()
 for _ in range(14):
  avg=np.divide(G@foot,deg,out=foot.copy(),where=deg>0)
  foot=(.53*foot+.47*avg)*(1-.12*(1-limit))
  foot=np.maximum(foot,distal_toe)
 foot*=limit
 foot[foot<.001]=0.
 anns.append((foot,hips,toe))
assert np.max(anns[0][0]*anns[1][0])==0
old_inverses=acc(skin['inverseBindMatrices']).copy().reshape((-1,4,4))
new_inverses=[]
for i,(_,hips,_) in enumerate(anns):
 name=['LooseLeg.L','LooseLeg.R'][i]; idx=len(j['nodes'])
 j['nodes'].append({'name':name,'translation':hips})
 j['nodes'][parent]['children'].append(idx);skin['joints'].append(idx)
 inverse=np.eye(4,dtype='<f4');inverse[3,0:3]=-np.asarray(hips);new_inverses.append(inverse)
def put(a,typ,comp,target=None):
 global raw
 a=np.ascontiguousarray(a);raw+=bytes((-len(raw))%4);at=len(raw);raw+=a.tobytes()
 i=len(j['bufferViews']);view={'buffer':0,'byteOffset':at,'byteLength':a.nbytes}
 if target is not None:view['target']=target
 j['bufferViews'].append(view)
 a={'bufferView':i,'componentType':comp,'count':len(a),'type':typ}
 j['accessors'].append(a);return len(j['accessors'])-1
attr=prim['attributes']; ids=acc(attr['JOINTS_0']).copy(); weights=acc(attr['WEIGHTS_0']).copy()
for i,(f,_,toe) in enumerate(anns):
 touched=np.flatnonzero(f[ix]>0)
 # The original shoes are body-only. Never touch wing or added merged prop weights.
 touched=touched[(ids[touched,0]==base_id)&(weights[touched,0]>.99999)]
 assert len(touched)>240
 ids[touched,1]=len(old_joints)+i
 weights[touched,1]=f[ix[touched]]
 weights[touched,0]=1.-weights[touched,1]
 print(['LooseLeg.L','LooseLeg.R'][i],len(touched),'affected,',sum(weights[touched,1]>.98),'rigid toes',np.min(v[touched],0),np.max(v[touched],0))
for slot, values in [('JOINTS_0',ids),('WEIGHTS_0',weights)]:
 idx=attr[slot]
 # Do not stomp an attribute accessor shared with a different primitive.
 assert sum(p_['attributes'].get(slot,-1)==idx for m in j['meshes'] for p_ in m['primitives'])==1
 acc(idx)[:]=values
skin['inverseBindMatrices']=put(np.concatenate([old_inverses,np.asarray(new_inverses)]),'MAT4',5126)
j['buffers'][0]['byteLength']=len(raw)
data=json.dumps(j,separators=(',',':')).encode();data+=b' '*((-len(data))%4)
payload=struct.pack('<I4s',len(data),b'JSON')+data+struct.pack('<I4s',len(raw),b'BIN\0')+raw
Path(sys.argv[2]).write_bytes(struct.pack('<4sII',b'glTF',2,len(payload)+12)+payload)
