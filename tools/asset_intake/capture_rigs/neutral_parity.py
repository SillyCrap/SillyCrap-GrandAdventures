import sys,struct,json,pathlib,numpy as np
from scipy.spatial import cKDTree
def load(p):
 a=pathlib.Path(p).read_bytes();n,_=struct.unpack_from('<II',a,12);doc=json.loads(a[20:20+n]);blob=a[28+n:]
 def ar(i):
  acc=doc['accessors'][i];view=doc['bufferViews'][acc['bufferView']];size={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[acc['type']]
  dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[acc['componentType']]
  return np.frombuffer(blob,dtype=dt,count=acc['count']*size,offset=view.get('byteOffset',0)+acc.get('byteOffset',0)).reshape(-1,size)
 def mat(node):
  if 'matrix' in node:return np.array(node['matrix']).reshape(4,4).T
  q=np.array(node.get('rotation',[0,0,0,1]));x,y,z,w=q
  R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
  M=np.eye(4);M[:3,:3]=R@np.diag(node.get('scale',[1,1,1]));M[:3,3]=node.get('translation',[0,0,0]);return M
 nodes=doc['nodes'];parents={child:i for i,node in enumerate(nodes) for child in node.get('children',[])}
 ni=next(i for i,node in enumerate(nodes) if 'mesh' in node)
 M=mat(nodes[ni]);par=parents.get(ni)
 while par is not None:M=mat(nodes[par])@M;par=parents.get(par)
 prim=doc['meshes'][nodes[ni]['mesh']]['primitives'][0];v=ar(prim['attributes']['POSITION']);uv=ar(prim['attributes']['TEXCOORD_0']);inds=ar(prim['indices']).reshape(-1,3)
 v=v@M[:3,:3].T+M[:3,3]
 return np.column_stack([v,uv]),inds,doc
a,ia,da=load(sys.argv[1]);b,ib,db=load(sys.argv[2])
d0,i0=cKDTree(a).query(b);d1,i1=cKDTree(b).query(a)
assert len(ia)==len(ib)
print('NEUTRAL_POINT_UV_HAUSDORFF',d0.max(),d1.max(),'TRIANGLES',len(ia),len(ib),'ROWS',len(a),len(b))
assert max(d0.max(),d1.max())<2e-5
# compare connectivity in canonical static point+UV identity space, immune to
# vertex row reordering or duplicate skin/normal entries.
_,canon=np.unique(np.round(a*1e5).astype(np.int64),axis=0,return_inverse=True)
ta=np.sort(canon[ia],axis=1);tb=np.sort(canon[i0[ib]],axis=1)
def order(t):return t[np.lexsort((t[:,2],t[:,1],t[:,0]))]
mismatch=int(np.sum(np.any(order(ta)!=order(tb),axis=1)))
print('NEUTRAL_TRIANGLE_CONNECTIVITY_MISMATCH',mismatch)
assert mismatch==0
print('NEUTRAL_PARITY PASS')
