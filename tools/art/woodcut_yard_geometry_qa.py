"""Check true geometric log closure and unmodified source scan triangle count (decorative prop)."""
import json,struct,sys,collections,numpy as np
b=open(sys.argv[1],'rb').read();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);buf=b[28+n:]
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];k={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(dt).itemsize),np.dtype(dt).itemsize)).copy()
counts=[]
for m in g['meshes']:
 pos=[];faces=[];n0=0
 for p in m['primitives']:
  a=acc(p['attributes']['POSITION']);f=acc(p['indices']).reshape(-1,3)
  pos.append(a);faces.append(f+n0);n0+=len(a)
 p=np.concatenate(pos);f=np.concatenate(faces)
 _,w=np.unique(np.round(p,6),axis=0,return_inverse=True)
 edges=collections.Counter(tuple(sorted((w[x],w[y]))) for row in f for x,y in zip(row,np.roll(row,-1)))
 boundary=sum(v==1 for v in edges.values());nonmanifold=sum(v>2 for v in edges.values());degenerate=sum(len(set(w[row]))<3 for row in f)
 print(m['name'],'triangles',len(f),'welded boundary',boundary,'nonmanifold',nonmanifold,'degenerate',degenerate)
 if m['name']=='Closed cut timber':
  assert boundary==nonmanifold==degenerate==0
  assert len(f)==20480
 else:assert len(f)==3886 # CC0 scan input, not remeshed
 counts.append(len(f))
assert len(counts)==2 and sum(counts)==24366
print('PASS: solid cut log, exact original axe scan triangle count; no invented collision geometry')
