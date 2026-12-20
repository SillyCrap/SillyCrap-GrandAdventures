#!/usr/bin/env python3
"""Split the original Queen cape shell and bind it to a pinned 3x3 cloth grid."""
import sys,numpy as np,struct,json,hashlib
from pathlib import Path
from PIL import Image
from io import BytesIO
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
assert len(sys.argv) in (3,4), "usage: rig_queen_cape.py SOURCE.glb OUTPUT.glb [debug.npz]"
b=Path(sys.argv[1]).read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(b)+b).hexdigest()=="404706d8cc6a36450f95ca5500554c7655020b7e", "Use the original Queen with feet and props from dd5beb9."
l=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+l]); raw=bytearray(b[28+l:])
def acc(i):
 a=j['accessors'][i];q=j['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 dt=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
 return np.ndarray((a['count'],k),buffer=raw,dtype=dt,offset=q.get('byteOffset',0)+a.get('byteOffset',0),strides=(q.get('byteStride',k*dt.itemsize),dt.itemsize))
prim=j['meshes'][0]['primitives'][0]; at=prim['attributes']; v=acc(at['POSITION']); n=acc(at['NORMAL']); uv=acc(at['TEXCOORD_0']); tri=acc(prim['indices']).reshape(-1,3)
p,ix=np.unique(np.round(v,5),axis=0,return_inverse=True); t=ix[tri]; e=np.unique(np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1),axis=0)
bv=j['bufferViews'][j['images'][0]['bufferView']]
im=Image.open(BytesIO(raw[bv['byteOffset']:bv['byteOffset']+bv['byteLength']]))
col=np.array(im.convert('RGB'))[(uv[:,1]*(im.height-1)).round().clip(0,im.height-1).astype('int'),(uv[:,0]*(im.width-1)).round().clip(0,im.width-1).astype('int')]
rgb=np.stack([np.bincount(ix,weights=c)/np.bincount(ix) for c in col.T],1)
r,g,blue=rgb.T;x,y,z=p.T
# A nine-node cloth grid; the three collar nodes remain rigid on QueenBody.
# Middle and hem rows carry the original shell independently of torso weights.
grid=np.array([[-.164,.455,-.080],[0,.454,-.094],[.164,.455,-.080],
 [-.234,.228,-.079],[0,.226,-.116],[.234,.228,-.079],
 [-.323,.044,-.203],[0,.055,-.251],[.323,.044,-.203]],dtype='<f4')
def smooth(a,b,x):
 h=np.clip((x-a)/(b-a),0,1); return h*h*(3-2*h)
ids=acc(at['JOINTS_0']); weights=acc(at['WEIGHTS_0'])
base=next(i for i,k in enumerate(j['skins'][0]['joints']) if j['nodes'][k]['name']=='QueenBody')
safe_orig=(ids[:,0]==base)&(weights[:,0]>.99999)
safe=np.bincount(ix,weights=safe_orig.astype(float))/np.bincount(ix)>.999
# Posterior velvet and white hem; the collar is a deliberate pinned join.
velvet=(r>48)&(r>1.47*g)&(r>1.19*blue)&(z<.104)&(y<.461)&safe
hem=(y<.115)&(z<-.159)&(r>86)&(g>.67*r)&(blue>.61*r)&safe
rear_limit=-.100+.128*smooth(.045,.24,y)
candidate=safe&(y<.478)&((z<rear_limit)|((abs(x)>.198)&(z<.128)&(y<.422)))
len_e=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)
good=e[np.all(candidate[e],axis=1)];glen=np.linalg.norm(p[good[:,0]]-p[good[:,1]],axis=1)
graph=coo_matrix((glen,(good[:,0],good[:,1])),shape=(len(p),len(p))).tocsr()
def distance(seed):
 if not np.any(seed): return np.full(len(p),np.inf)
 return dijkstra(graph,indices=np.flatnonzero(seed),min_only=True,directed=False)
d=distance((velvet|hem)&candidate)
shell=candidate&(d<.096)
is_cloth=np.all(shell[t],axis=1)
# Keep all original triangles and indices, but separate the moving shell's
# surfaces. Boundary vertices in both surfaces are pinned so seams do not open.
cloth_v=np.zeros(len(p),bool);cloth_v[np.unique(t[is_cloth])]=True
body_v=np.zeros(len(p),bool);body_v[np.unique(t[~is_cloth])]=True
seam=cloth_v&body_v
interior=cloth_v&~body_v
distance_to_join=distance(seam)
strength=interior*smooth(.010,.051,distance_to_join)*(1-smooth(.314,.449,y))
assert sum(is_cloth)>1200 and sum(strength>.45)>350
# Compact: the only previous bytes written are rigid-body JOINTS and WEIGHTS
# for the detached moving part. Existing morph/texture/animation bytes stay exact.
skin=j['skins'][0]
old=len(skin['joints'])
body=skin['joints'][base]
bind=acc(skin['inverseBindMatrices']).copy().reshape(-1,4,4)
inverse=[]
for i,point in enumerate(grid):
 node=len(j['nodes'])
 j['nodes'].append(dict(name=f'CapeCloth.{i}',translation=point.tolist()))
 j['nodes'][body]['children'].append(node)
 skin['joints'].append(node)
 matrix=np.eye(4,dtype='<f4');matrix[3,:3]=-point
 inverse.append(matrix)
def append(data,typ,comp,target=None):
 data=np.ascontiguousarray(data)
 raw.extend(bytes((-len(raw))%4))
 view=dict(buffer=0,byteOffset=len(raw),byteLength=data.nbytes)
 if target is not None:view['target']=target
 j['bufferViews'].append(view); raw.extend(data.tobytes())
 j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=comp,count=len(data),type=typ))
 return len(j['accessors'])-1
# Reserve all decoding array views until after the in-place edits.
raw_joints=ids.copy();raw_weights=weights.copy()
cape_rows=np.interp(y,[.04,.226,.455],[2,1,0])
width=np.interp(y,[.04,.226,.455],[.323,.234,.164])
cape_cols=np.clip(x/width+1.0,0,2)
for q in np.flatnonzero(strength[ix]>.001):
 point=ix[q]; yy=cape_rows[point]; xx=cape_cols[point]
 row=min(int(yy),1);col=min(int(xx),1);a=yy-row;c=xx-col
 nearby=[(row*3+col,(1-a)*(1-c)),(row*3+col+1,(1-a)*c),((row+1)*3+col,a*(1-c)),((row+1)*3+col+1,a*c)]
 near=sorted(nearby,key=lambda pair:-pair[1])[:3]
 norm=sum(w for _,w in near)
 s=strength[point]
 raw_joints[q,:]=[base,*[old+k for k,_ in near]]
 raw_weights[q,:]=[1-s,*[w*s/norm for _,w in near]]
# The original sculpt was welded. Its belly morph contained the underside
# of the velvet lining; pulling those vertices made the cloth stretch like
# flesh. Remove that overlap, with a short fade on the body side of the seam.
fabric=1-smooth(.006,.028,distance(cloth_v))
for target in prim['targets'][:2]:
 a=j['accessors'][target['POSITION']]
 sparse=a['sparse']; ii=sparse['indices']; vv=sparse['values']; count=sparse['count']
 ib=j['bufferViews'][ii['bufferView']]; vb=j['bufferViews'][vv['bufferView']]
 dtype=np.dtype({5121:'u1',5123:'<u2',5125:'<u4'}[ii['componentType']])
 indices=np.ndarray(count,dtype=dtype,buffer=raw,offset=ib.get('byteOffset',0)+ii.get('byteOffset',0))
 values=np.ndarray((count,3),dtype='<f4',buffer=raw,offset=vb.get('byteOffset',0)+vv.get('byteOffset',0))
 retain=(1-fabric[ix[indices]])[:,None]
 values*=retain
 a['min']=np.minimum(values.min(axis=0),0).tolist()
 a['max']=np.maximum(values.max(axis=0),0).tolist()
 print('belly morph isolated from cloth:', int(np.sum(retain<.99)), 'vertices')
 del values,indices
ids[:]=raw_joints;weights[:]=raw_weights
old_tri=tri.copy()
original_count=len(tri)
del v,n,uv,ids,weights,tri
raw=bytearray(raw)
cp=dict(prim)
body_acc=j['accessors'][prim['indices']]
body_view=j['bufferViews'][body_acc['bufferView']]
kept=old_tri[~is_cloth].ravel().astype('<u2')
offset=body_view.get('byteOffset',0)+body_acc.get('byteOffset',0)
raw[offset:offset+kept.nbytes]=kept.tobytes()
body_acc['count']=len(kept)
body_view['byteLength']=kept.nbytes
cp['indices']=append(old_tri[is_cloth].ravel(), 'SCALAR',5123,34963)
j['meshes'][0]['primitives'].append(cp)
skin['inverseBindMatrices']=append(np.concatenate((bind,np.asarray(inverse))).reshape(-1,16),'MAT4',5126)
j['buffers'][0]['byteLength']=len(raw)
meta=json.dumps(j,separators=(',',':')).encode();meta+=b' '*((-len(meta))%4)
dest=Path(sys.argv[2]);dest.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(meta)+len(raw))+struct.pack('<I4s',len(meta),b'JSON')+meta+struct.pack('<I4s',len(raw),b'BIN\0')+raw)
print('CAPE',sum(is_cloth),'triangles split from',original_count,'; duplicates welded through',sum(seam),'pinned rim points; driven points',sum(strength>.001),'strong',sum(strength>.45))
for low,high in [(0,.12),(.12,.27),(.27,.42),(.42,.48)]:
 m=(strength>.2)&(y>=low)&(y<high)
 if m.any():print(low,high,sum(m),p[m].min(0),p[m].max(0))
if len(sys.argv)>3:
 np.savez(sys.argv[3],p=p,active=strength,shell=cloth_v,red=velvet)
