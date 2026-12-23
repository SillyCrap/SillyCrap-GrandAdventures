import numpy as np,struct,json,sys
from pathlib import Path
from scipy.spatial.transform import Rotation
b=Path(sys.argv[1]).read_bytes();n,k=struct.unpack_from('<II',b);off=8
def arr(num,typ,shape):
 global off
 x=np.frombuffer(b,dtype=typ,count=num,offset=off).reshape(shape);off+=x.nbytes;return x
F=arr(k,'<i4',(-1,3));W=arr(n,'<f4',(n,));R=arr(n,'<f4',(n,));P=arr(n*3,'<f4',(n,3));nframes=int(arr(1,'<i4',(1,))[0]);tw=arr(n,'<f4',(n,))
selected=(P[:,0]<-.20)&(P[:,1]<.09)&(W>.1)&(W+R>.995)
tail=(selected[F].sum(1)>=2)&(W[F].mean(1)>.1)
body=(W[F].max(1)<.05)&(P[F][:,:,1].min(1)<.43)
T=F[tail];B=F[body];ti,inv=np.unique(T,return_inverse=True);T=inv.reshape(-1,3)
def hits(x,y):
 a=x[:,0];d=x[:,1]-a;q0=y[:,0];u=y[:,1]-q0;v=y[:,2]-q0
 h=np.cross(d,v);det=np.einsum('ij,ij->i',u,h);ok=np.abs(det)>1.e-10
 f=np.divide(1.,det,out=np.zeros_like(det),where=ok)
 s=a-q0;u1=f*np.einsum('ij,ij->i',s,h);q=np.cross(s,u);v1=f*np.einsum('ij,ij->i',d,q);t=f*np.einsum('ij,ij->i',v,q)
 eps=1e-5
 return ok&(u1>eps)&(v1>eps)&(u1+v1<1-eps)&(t>eps)&(t<1-eps)
def pairs(X,Y):
 xmin=X.min(1);xmax=X.max(1);ymin=Y.min(1);ymax=Y.max(1)
 c=np.where(np.all(xmin[:,None,:]<ymax[None,:,:]+1e-6,axis=2)&np.all(xmax[:,None,:]>ymin[None,:,:]-1e-6,axis=2));x=X[c[0]];y=Y[c[1]];hit=np.zeros(len(x),bool)
 for z in range(3):
  jj=[z,(z+1)%3];hit |= hits(x[:,jj],y)|hits(y[:,jj],x)
 return int(hit.sum())
angles=np.arange(-22,0.001,1.)
# Restrained global yaw rotates around actual tip bone, preserving exact Y/floor.
cost=[];records=[];old_counts=[];base_counts=[]
for i in range(nframes+1):
 a=arr(n*3,'<f4',(n,3));c=arr(n*3,'<f4',(n,3));tp=arr(n*3,'<f4',(n,3));m=arr(11,'<f4',(11,));local=Rotation.from_quat(m[:4]);g=Rotation.from_quat(m[4:8]);pivot=m[8:11]
 src=pairs(a[ti][T],a[B]);Y=c[B];bb0=Y.min(1);bb1=Y.max(1);mn=c[ti].min(0)-.18;mx=c[ti].max(0)+.18;Y=Y[np.all(bb0<mx,axis=1)&np.all(bb1>mn,axis=1)]
 base=pairs(c[ti][T],Y);old_counts.append(src);base_counts.append(base)
 cur=[];rr=tp[ti]-pivot
 for deg in angles:
  rot=Rotation.from_rotvec(np.array([0,np.radians(deg),0]));z=c[ti]+tw[ti,None]*(rot.apply(rr)-rr)
  cnt=pairs(z[T],Y)
  # Exact new local quaternion after global yaw.
  new=local*g.inv()*rot*g
  absolute=np.degrees(new.magnitude())
  # Prefer true zero overlap; penalize new excess and all angular deviations.
  # Hardish max 15 degrees from neutral original tip; allow solution to identify if infeasible.
  v=cnt*10000 + max(0,absolute-15)**2*25 + deg*deg*.06
  cur.append((v,cnt,absolute,new.as_quat()))
 records.append(cur);cost.append([z[0]+300*max(q[1] for q in cur[max(0,j-2):min(len(cur),j+3)]) for j,z in enumerate(cur)])
 if src or base: print('frame',i,'frac',i/nframes,'source',src,'initial',base,'minimum',min(q[1] for q in cur),'zero angles',[angles[j] for j,q in enumerate(cur) if q[1]==0],flush=True)
cost=np.array(cost);N=len(records);nA=len(angles);D=np.full((N,nA),np.inf);back=np.zeros((N,nA),int)
D[0]=cost[0]+angles**2*10
# smooth adjacent yaw; large step forbidden except if needed, prefer zero rest endpoints.
diff=angles[:,None]-angles[None,:];transition=diff**2*1.4+(abs(diff)>2)*1.e8
for i in range(1,N):
 x=D[i-1,:,None]+transition;back[i]=np.argmin(x,axis=0);D[i]=cost[i]+np.min(x,axis=0)
D[-1]+=angles**2*10
j=int(np.argmin(D[-1]));path=[j]
for i in range(N-1,0,-1):j=int(back[i,j]);path.append(j)
path=path[::-1];selected_record=[records[i][j] for i,j in enumerate(path)]
print('COUNT original',sum(old_counts),'initial',sum(base_counts),'selected',sum(x[1] for x in selected_record),'max angle yaw',max(abs(angles[j]) for j in path),'max absolute tip',max(x[2] for x in selected_record),'max step',max(abs(angles[path[i]]-angles[path[i-1]]) for i in range(1,N)))
for i,j in enumerate(path):
 if angles[j] or selected_record[i][1]:print('selected',i,i/nframes,angles[j],selected_record[i][1],selected_record[i][2])
out=json.loads(Path(sys.argv[2]).read_text())
run=out['run'];length=run['times'][-1];run['times']=[i/nframes*length for i in range(N)];run['rotations']=[x[3].tolist() for x in selected_record];run['max_shift_degrees']=8.;run['max_combined_degrees']=float(max(x[2] for x in selected_record));run['max_lateral_degrees']=float(max(abs(angles[j]) for j in path));run['lateral_collision_pairs']=[sum(old_counts),sum(base_counts),sum(x[1] for x in selected_record)];Path(sys.argv[3]).write_text(json.dumps(out))
