import numpy as np,json,sys,pathlib
from scipy.spatial.transform import Rotation,Slerp
P=pathlib.Path('narrator_daughter_rig');D=np.load(P/'source_data.npz');M=np.load(P/'motion_frames_acting.npz');A=np.load(P/sys.argv[1]);v=D['V'].astype(float);e=D['edges'];L=np.maximum(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1),1e-8);ids=A['ids'];w=A['w'];B=json.load(open(P/'bones.json'));names=[b['name']for b in B];n=len(names);p=M['parents'];IB=np.linalg.inv(M['G0']);pairs=[np.where((ids==i)&(w>1e-8))for i in range(n)]
def transform(q,t):
 G=np.tile(np.eye(4),(n,1,1));G[:,:3,:3]=Rotation.from_quat(q).as_matrix();G[:,:3,3]=t
 for i,pa in enumerate(p):
  if pa>=0:G[i]=G[pa]@G[i]
 return G@IB
def skin(G):
 out=np.zeros_like(v)
 for i,(r,c) in enumerate(pairs):out[r]+=(v[r]@G[i,:3,:3].T+G[i,:3,3])*w[r,c,None]
 return out
# Actual source lowest boot samples (unmodified source Y<=.025) and rigid staff visible endpoints.
x,y,z=v.T;boot=[np.flatnonzero((s*x>.10)&(y<.026))for s in [1,-1]]
slo=(x>.33)&(y<.69)&(y>.56)&(z<-.03);shi=(x<-.28)&(y>1.70)&(z<-.035)
lo=v[slo].mean(0);hi=v[shi].mean(0);length=np.linalg.norm(lo-hi);h=[]
metrics={}
full='--full'in sys.argv
for role in ['idle','walk','salute','shadow_react']:
 q=M[role+'_q'];tr=M[role+'_tr'];length_clip=M[role+'_t'][-1];rows=[]
 if full:
  times=np.linspace(0,length_clip,(len(q)-1)*2+1);seq=[]
  for k in range(len(q)-1):
   seq.append((q[k],tr[k]))
   qa=q[k];qb=q[k+1];qb=np.where((qa*qb).sum(1,keepdims=True)<0,-qb,qb);mid=qa+qb;mid/=np.linalg.norm(mid,axis=1,keepdims=True);seq.append((mid,.5*(tr[k]+tr[k+1])))
  seq.append((q[-1],tr[-1]))
 else:
  inds=np.unique(np.r_[np.arange(0,len(q),4),len(q)-1]);times=M[role+'_t'][inds];seq=[(q[i],tr[i])for i in inds]
 for t,(Q,T) in zip(times,seq):
  G=transform(Q,T);out=skin(G);r=np.linalg.norm(out[e[:,0]]-out[e[:,1]],axis=1)/L;h.extend(np.flatnonzero(r>1.6).tolist())
  lows=[float(out[ix,1].min()) for ix in boot]
  staff_l=np.linalg.norm(out[slo].mean(0)-out[shi].mean(0))
  rows.append(dict(t=float(t),max=float(r.max()),severe=int(np.sum(r>1.6)),physical=int(np.sum((r>1.6)&((r-1)*L>.01))),max_expansion=float(np.max((r-1)*L)),boot_y=lows,floor=float(out[:,1].min()),staff_length_delta=float(staff_l-length)))
 metrics[role]=rows
 print(role,'peak',max(r['max']for r in rows),'severe',sum(r['severe']for r in rows),'physical',sum(r['physical']for r in rows),'floor',min(r['floor']for r in rows),'boot_min',max(min(r['boot_y'])for r in rows),'staff drift',max(abs(r['staff_length_delta'])for r in rows),flush=True)
np.save(P/'acting_variant_hot_edges.npy',np.unique(h));json.dump(metrics,open(P/('acting_audit_'+sys.argv[1].replace('.npz','')+('_full' if full else '')+'.json'),'w'),indent=2)
