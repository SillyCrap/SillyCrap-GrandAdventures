"""Return the gold/black abdomen strips erroneously included in the Queen cape.

Usage: python restore_queen_low_join.py 6555f08-queen.glb 404706d8-pre-cape-queen.glb OUTPUT.glb
Both sources are replayable Git blobs in SillyCrap-GrandAdventures. No topology
is invented. Precisely restore source winding/UV/normals/rig, and replace the
side's attenuated two belly shape deltas with archived values at the fur.
"""
from pathlib import Path
import sys,struct,hashlib,json
import numpy as np
from PIL import Image
from io import BytesIO
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,dijkstra
from scipy.spatial import cKDTree
DT={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}
NUM={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Doc:
 def __init__(self,path,sha):
  self.content=Path(path).read_bytes()
  assert hashlib.sha1(b'blob %d\0'%len(self.content)+self.content).hexdigest()==sha
  n=struct.unpack_from('<I',self.content,12)[0]
  self.root=json.loads(self.content[20:20+n]);self.bin=self.content[28+n:]
  self.mesh=self.root['meshes'][0]['primitives']
 def data(self,i):
  a=self.root['accessors'][i];v=self.root['bufferViews'][a['bufferView']]
  t=np.dtype(DT[a['componentType']]);k=NUM[a['type']]
  return np.ndarray((a['count'],k),t,self.bin,v.get('byteOffset',0)+a.get('byteOffset',0),(v.get('byteStride',t.itemsize*k),t.itemsize))
 def tri(self,i):return self.data(self.mesh[i]['indices']).reshape(-1,3)
 def atlas(self):
  v=self.root['bufferViews'][self.root['images'][0]['bufferView']]
  return np.asarray(Image.open(BytesIO(self.bin[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'))
 def densify(self,idx):
  a=self.root['accessors'][idx]
  if 'sparse' not in a:return self.data(idx).copy()
  s=a['sparse']; out=np.zeros((a['count'],NUM[a['type']]),DT[a['componentType']])
  ib=self.root['bufferViews'][s['indices']['bufferView']]
  vi=np.ndarray(s['count'],DT[s['indices']['componentType']],self.bin,ib.get('byteOffset',0)+s['indices'].get('byteOffset',0))
  vb=self.root['bufferViews'][s['values']['bufferView']]
  out[vi]=np.ndarray((s['count'],out.shape[1]),out.dtype,self.bin,vb.get('byteOffset',0)+s['values'].get('byteOffset',0))
  return out

def components(faces,vertices):
 matrix=coo_matrix((np.ones(faces.size),(faces.ravel(),np.roll(faces,1,axis=1).ravel())),shape=(vertices,vertices)).tocsr()
 return connected_components(matrix,directed=False)[1]
def edge_counts(faces):
 e=np.sort(np.concatenate([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1)
 u,c=np.unique(e,axis=0,return_counts=True)
 return {tuple(q):n for q,n in zip(u,c)}
def fade(a,b,x):
 t=np.clip((x-a)/(b-a),0.,1.);return t*t*(3-2*t)

assert len(sys.argv)==4,__doc__
assert Path(sys.argv[3]).resolve() not in (Path(sys.argv[1]).resolve(),Path(sys.argv[2]).resolve())
main=Doc(sys.argv[1],'6555f08b8b58e2b91ec94beaef62ca3fc8ed8812')
stock=Doc(sys.argv[2],'404706d8cc6a36450f95ca5500554c7655020b7e')
source=stock.tri(0); body=main.tri(0); cape=main.tri(2)
v=stock.data(0); nrm=stock.data(1); uv=stock.data(2)
assert np.array_equal(v,main.data(0)) and np.array_equal(uv,main.data(2))
points,weld=np.unique(np.round(v,5),axis=0,return_inverse=True)
wf=weld[source]
lab=components(wf,len(points)); counts=np.bincount(lab[wf[:,0]])
curl=[k for k in np.flatnonzero(counts==630) if np.allclose(points[lab==k].min(0),[.14787,.58147,.28358],atol=2e-5)]
assert len(curl)==1
live=set(map(tuple,body))
orig_cape=source[np.array([tuple(t) not in live for t in source])&(lab[wf[:,0]]!=curl[0])]
assert len(orig_cape)==len(cape)
assert np.array_equal(np.unique(orig_cape)[cape],orig_cape)
wc=weld[orig_cape]
x,y,z=v[orig_cape].mean(1).T
_,_,nz=nrm[orig_cape].mean(1).T
im=stock.atlas(); h,w=im.shape[:2]; cord=np.round(uv[orig_cape].mean(1)*[w-1,h-1]).astype(int)
r,g,b=im[cord[:,1],cord[:,0]].astype(float).T
gold=(r>g*1.04)&(g>b*1.48)&(r>57)
dark=(r<91)&(g<78)&(b<62)&(r<1.48*g+7)
# Restrict to gold and black abdomen bands on the anterior side of the
# cape trim; require a connected gold-bearing segment instead of selecting
# isolated black velvet shading, pins, or off-white cape fur.
window=(abs(x)>.188)&(y>.046)&(y<.299)&(z>-.014)&(nz>-.84)&(dark|gold)
lc=components(wc[window],len(points)); local_labels=lc[wc[window,0]]
seed_count=np.bincount(local_labels,weights=gold[window].astype(float),minlength=len(points))
take=np.zeros(len(cape),bool);take[window]=seed_count[local_labels]>20.
assert 235<take.sum()<290 and np.all(y[take]<.30)
restored=orig_cape[take]
restored_ids=np.unique(restored); by_weld=np.unique(weld[restored_ids])
assert np.all(main.data(4)[restored_ids,0]==0) and np.all(main.data(5)[restored_ids,0]>.99999)
newbody=np.concatenate([body,restored],axis=0)
newcape=cape[~take]
# Character-side seams only: faded correction on nearby *body* vertices,
# without changing cape, leg, prop or wing channels.
use_weld=np.unique(weld[newbody])
edges=np.unique(np.sort(np.concatenate([weld[newbody[:,[0,1]]],weld[newbody[:,[1,2]]],weld[newbody[:,[2,0]]]]),axis=1),axis=0)
dist=np.linalg.norm(points[edges[:,0]]-points[edges[:,1]],axis=1)
graph=coo_matrix((dist,(edges[:,0],edges[:,1])),shape=(len(points),len(points))).tocsr()
geodesic=dijkstra(graph,indices=by_weld,min_only=True,directed=False)
safe=(main.data(4)[:,0]==0)&(main.data(5)[:,0]>.99999)
q=1.-fade(.004,.024,geodesic[weld]); q[~safe]=0.
# Store new index and morph chunks; no existing source bytes are overwritten.
out=bytearray(main.bin); root=main.root
def append(a,typ,ct,target=None):
 a=np.asarray(a,dtype=DT[ct])
 def view():
  out.extend(bytes((-len(out))%4)); ref=len(root['bufferViews'])
  data=a.tobytes(); entry=dict(buffer=0,byteOffset=len(out),byteLength=len(data))
  if target:entry['target']=target
  root['bufferViews'].append(entry);out.extend(data)
  return ref
 entry=dict(bufferView=view(),componentType=ct,count=len(a),type=typ)
 if typ in ('SCALAR','VEC3'):
  entry.update(min=a.min(axis=0).reshape(-1).tolist(),max=a.max(axis=0).reshape(-1).tolist())
 ref=len(root['accessors']);root['accessors'].append(entry);return ref
def sparse(values):
 active=np.flatnonzero(np.linalg.norm(values,axis=1)>1.0e-7)
 idx=buff(active,'<u2')
 vals=buff(values[active],'<f4')
 ref=len(root['accessors'])
 entry=dict(componentType=5126,count=len(values),type='VEC3',min=values.min(0).tolist(),max=values.max(0).tolist())
 entry['sparse']=dict(count=len(active),indices=dict(bufferView=idx,componentType=5123),values=dict(bufferView=vals))
 root['accessors'].append(entry);return ref
def buff(array,dtype):
 data=np.asarray(array,dtype=dtype).tobytes()
 out.extend(bytes((-len(out))%4));ref=len(root['bufferViews'])
 root['bufferViews'].append(dict(buffer=0,byteOffset=len(out),byteLength=len(data)))
 out.extend(data);return ref

main.mesh[0]['indices']=append(newbody.ravel(),'SCALAR',5123,34963)
main.mesh[2]['indices']=append(newcape.ravel(),'SCALAR',5123,34963)
def low_join_delta(points):
 xx,yy,zz=points.T
 # Exclude front face/props and the wing root completely. Focus on the longstanding
 # lower lateral join around the sample edges and the matte matching underside.
 return (1.-fade(.124,.212,yy))*fade(-.169,-.090,zz)*(1.-fade(.112,.177,zz))*(1.-fade(.219,.267,abs(xx)))
for i in range(2):
 was=main.densify(main.mesh[0]['targets'][i]['POSITION'])
 original=stock.densify(stock.mesh[0]['targets'][i]['POSITION'])
 restore_weight=q.copy()
 if i==0: restore_weight=np.maximum(restore_weight,low_join_delta(v)*safe)
 result=(was+(original-was)*restore_weight[:,None]).astype('<f4')
 assert np.allclose(result[restored_ids],original[restored_ids],atol=1e-7)
 print('Restored belly pose',i,'delta changed',int(np.sum(np.linalg.norm(result-was,axis=1)>1e-7)),'vertices')
 main.mesh[0]['targets'][i]['POSITION']=sparse(result)
cap=main.mesh[1]
pre=main.densify(cap['targets'][0]['POSITION'])
archive=stock.densify(stock.mesh[1]['targets'][0]['POSITION'])
cap_v=main.data(cap['attributes']['POSITION'])
cap_weight=low_join_delta(cap_v)
cap_now=(pre+(archive-pre)*cap_weight[:,None]).astype('<f4')
cap['targets'][0]['POSITION']=sparse(cap_now)
print('Retuned lower body/underside sharp blend boundary; underside restore vertices',int(np.sum(np.linalg.norm(cap_now-pre,axis=1)>1e-7)))
root['buffers'][0]['byteLength']=len(out)
data=json.dumps(root,separators=(',',':')).encode();data+=b' '*((-len(data))%4);out.extend(bytes((-len(out))%4))
Path(sys.argv[3]).write_bytes(struct.pack('<4sII',b'glTF',2,28+len(data)+len(out))+struct.pack('<I4s',len(data),b'JSON')+data+struct.pack('<I4s',len(out),b'BIN\0')+out)
body_edge=edge_counts(weld[body]); cape_edge=edge_counts(wc[~take]); patch_edge=edge_counts(weld[restored])
print('Restored original fur tris',int(take.sum()),'positive X',int((take&(x>0)).sum()),'negative X',int((take&(x<0)).sum()),'exact source points',len(by_weld),'expanded body band',int((q>0.).sum()))
print('Patch boundary shares body',sum(n==1 and e in body_edge for e,n in patch_edge.items()),'remaining cape',sum(n==1 and e in cape_edge for e,n in patch_edge.items()),'source open',sum(n==1 and e not in body_edge and e not in cape_edge for e,n in patch_edge.items()))
