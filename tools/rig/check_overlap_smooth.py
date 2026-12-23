import numpy as np, struct, sys
from pathlib import Path
b=Path(sys.argv[1]).read_bytes();n,k=struct.unpack_from('<II',b);off=8
def arr(num,typ,shape):
 global off
 x=np.frombuffer(b,dtype=typ,count=num,offset=off).reshape(shape);off+=x.nbytes;return x
F=arr(k,'<i4',(-1,3));W=arr(n,'<f4',(n,));R=arr(n,'<f4',(n,));P=arr(n*3,'<f4',(n,3));assert len(b)==off+291*2*n*3*4
# Pure distal anatomical tail component only. Anatomical body triangles below
# waist and without tail attachment; avoid source welded tail/body junction.
selected=(P[:,0]<-.20)&(P[:,1]<.09)&(W>.1)&(W+R>.995)
tail=(selected[F].sum(1)>=2)&(W[F].mean(1)>.1)
body=(W[F].max(1)<.05)&(P[F][:,:,1].min(1)<.43)
T=F[tail];B=F[body]
print('source vertices',n,'tail triangles',len(T),'body triangles',len(B),'distal vertices',selected.sum())
# Strict triangle-triangle intersection using both directions, interior segment
# intersection and barycentric coordinates. AABB cull, remove coplanar contacts.
def hits(x,y):
 a=x[:,0];d=x[:,1]-a;q0=y[:,0];u=y[:,1]-q0;v=y[:,2]-q0
 h=np.cross(d,v);det=np.einsum('ij,ij->i',u,h);ok=np.abs(det)>1.e-10
 f=np.divide(1.,det,out=np.zeros_like(det),where=ok)
 s=a-q0;u1=f*np.einsum('ij,ij->i',s,h);q=np.cross(s,u);v1=f*np.einsum('ij,ij->i',d,q);t=f*np.einsum('ij,ij->i',v,q)
 eps=1e-5
 return ok&(u1>eps)&(v1>eps)&(u1+v1<1-eps)&(t>eps)&(t<1-eps)
def intersections(V):
 X=V[T];Y=V[B];xmin=X.min(1);xmax=X.max(1);ymin=Y.min(1);ymax=Y.max(1)
 c=np.where(np.all(xmin[:,None,:]<ymax[None,:,:]+1e-6,axis=2)&np.all(xmax[:,None,:]>ymin[None,:,:]-1e-6,axis=2));x=X[c[0]];y=Y[c[1]];hit=np.zeros(len(x),bool)
 for z in range(3):
  jj=[z,(z+1)%3]
  hit |= hits(x[:,jj],y)|hits(y[:,jj],x)
 return set(zip(c[0][hit],c[1][hit])),len(np.unique(c[0][hit])),len(np.unique(c[1][hit]))
all_candidate=0
for clip in ['idle','crouch','run']:
 total=[0,0];mx=[0,0];new=0
 for frame in range(97):
  p=arr(n*3,'<f4',(n,3));q=arr(n*3,'<f4',(n,3))
  a,at,ab=intersections(p);c,ct,cb=intersections(q)
  total[0]+=len(a);total[1]+=len(c);mx[0]=max(mx[0],len(a));mx[1]=max(mx[1],len(c))
  if len(a) or len(c):print(clip,frame/96,'pair',len(a),len(c),'tail tris',at,ct,'body tris',ab,cb,'new pairs',len(c-a))
  new+=len(c-a)
 print('TOTAL',clip,total,'max',mx,'new distinct sampled pairs',new)
 all_candidate+=total[1]

# Full evidence summarized in actual log. Native triangle pairs should be zero for the candidate across all 291 poses.

assert all_candidate==0,"new distal tail/body intersections in native grounded poses"
print("ADULT_RAT_GROUNDED_OVERLAP_NATIVE PASS 291 sampled poses")
