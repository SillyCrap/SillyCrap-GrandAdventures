import numpy as np,json,pathlib
from PIL import Image
p=pathlib.Path('general_rig_structural/claws_first_candidate');d=json.load(open(p/'general_pom_kai.gltf'));raw=[(p/b['uri']).read_bytes() for b in d['buffers']]
def a(i):
 ac=d['accessors'][i];b=d['bufferViews'][ac['bufferView']];return np.frombuffer(raw[b['buffer']],dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[ac['componentType']],count=ac['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[ac['type']],offset=b.get('byteOffset',0)+ac.get('byteOffset',0)).reshape(ac['count'],-1)
v=a(0);uv=a(2);tri=a(d['meshes'][0]['primitives'][0]['indices']).reshape(-1,3);tex=np.array(Image.open(p/d['images'][0]['uri']).convert('RGB'))
X=np.linspace(-.22,.18,401);Y=np.linspace(1.17,1.47,301);z=np.full((len(Y),len(X)),-9.);U=np.zeros(z.shape+(2,))
for t in tri:
 p0=v[t];mi=p0.min(0);ma=p0.max(0)
 if mi[0]>X[-1] or ma[0]<X[0] or mi[1]>Y[-1] or ma[1]<Y[0] or ma[2]<.19:continue
 ix=np.flatnonzero((X>=mi[0])&(X<=ma[0]));iy=np.flatnonzero((Y>=mi[1])&(Y<=ma[1]))
 if not len(ix) or not len(iy):continue
 A=np.stack([p0[1,:2]-p0[0,:2],p0[2,:2]-p0[0,:2]],1)
 if abs(np.linalg.det(A))<1e-10:continue
 xx,yy=np.meshgrid(X[ix],Y[iy]);P=np.stack([xx-p0[0,0],yy-p0[0,1]],-1)@np.linalg.inv(A).T
 w=np.stack([1-P.sum(-1),P[...,0],P[...,1]],-1);zz=w@p0[:,2];ss=w@uv[t];o=z[np.ix_(iy,ix)];m=(w.min(-1)>=-.00001)&(zz>o)
 o[m]=zz[m];z[np.ix_(iy,ix)]=o;uu=U[np.ix_(iy,ix)];uu[m]=ss[m];U[np.ix_(iy,ix)]=uu
rgb=tex[(U[...,1]*2047).clip(0,2047).astype(int),(U[...,0]*2047).clip(0,2047).astype(int)];Image.fromarray(rgb[::-1]).save('general_rig_structural/eye_projection.png');np.savez('general_rig_structural/eye_projection.npz',x=X,y=Y,z=z,uv=U,rgb=rgb)
