import numpy as np,json,pathlib
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
from scipy.spatial.transform import Rotation
D=np.load('general_rig_structural/source_data.npz');v=D['v'];ids=D['ids'];w=D['w'];edges=D['edges'];names=list(D['names']);idx={n:i for i,n in enumerate(names)};n=len(names);T=D['T'];R=D['R'];S=D['S'];IB=D['IB'];parents=D['parents'];rgb=D['rgb']
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;N=len(P);cnt=np.bincount(inv,minlength=N)
H=np.load('general_rig_structural/harmonic_skin.npz');base_ids=H['ids'];base_w=H['w'];Wraw=np.zeros((len(v),n));np.put_along_axis(Wraw,base_ids,base_w,axis=1);Worig=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=N)/cnt for j in range(n)],axis=1)
C=np.stack([np.bincount(inv,weights=rgb[:,j],minlength=N)/cnt for j in range(3)],axis=1)
x,y,z=P.T;r,g,b=C.T
def sm(q,a,b):
 t=np.clip((q-a)/(b-a),0,1);return t*t*(3-2*t)
gold=sm(g-b,.06,.13)*sm(g,.25,.43)*(1-sm(r-g,.22,.36));pink=sm(r-g,.06,.14)*sm(b-g,.02,.08)*sm(r,.18,.34)
# Real materials and anatomy at measured hot source endpoints. No global texture-only painting.
hots=json.load(open('general_rig_structural/harmonic_residual.json'));seed0=np.unique(inv[np.array([q['indices'] for q in hots]).ravel()])
seed_tail=np.zeros(N,bool);seed_arm=np.zeros(N,bool);seed_leg=np.zeros(N,bool);seed_cape=np.zeros(N,bool)
seed_tail[seed0]=True;seed_tail&=(x>.20)&(z<-.15)&(y<.60)&(gold>.35)
seed_tail|=(x>.225)&(x<.52)&(z<-.185)&(y>.12)&(y<.36)&(gold>.56)
seed_arm[seed0]=True;seed_arm&=(x<-.33)&(y>.60)&(y<1.13)&(z>-.20)&(pink>.25)
seed_leg[seed0]=True;seed_leg &= (~seed_tail)&(np.abs(x)>.11)&(np.abs(x)<.50)&(y<.44)&(y>.12)&(pink>.22)
seed_cape[seed0]=True;seed_cape&=(~seed_tail)&(~seed_arm)&(~seed_leg)&(y<1.04)&(z<-.14)&(gold<.4)&(pink<.45)
# Hard actual staff vertices never reweight. Grip descendants continue to carry the entire rigid pole.
staff_lock=(Worig[:,idx['staff']]>.93)&(pink<.25)
for seed in [seed_tail,seed_arm,seed_leg,seed_cape]:seed&=~staff_lock
print('seed counts',[int(s.sum()) for s in [seed_tail,seed_arm,seed_leg,seed_cape]],flush=True)
# Complete source edge graph, welded UV seam, physical path distances instead of vertex-space distance across overlapping surfaces.
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]];lens=np.linalg.norm(P[we[:,0]]-P[we[:,1]],axis=1)
rr=np.r_[we[:,0],we[:,1]];cc=np.r_[we[:,1],we[:,0]]
Dist=csr_matrix((np.tile(lens,2),(rr,cc)),shape=(N,N));aff=np.clip(.008/np.maximum(lens,.001),.2,8);G=csr_matrix((np.tile(aff,2),(rr,cc)),shape=(N,N))
seeds=np.vstack([seed_tail,seed_arm,seed_leg,seed_cape]);dist=np.stack([dijkstra(Dist,directed=False,indices=np.flatnonzero(s),limit=.135,min_only=True) if s.any() else np.full(N,100) for s in seeds])
k=np.argmin(dist,axis=0);md=dist.min(0);region=(md<.13)&(~staff_lock)
# Desired anatomically coherent subgroup, retain original correct relative weights when present.
groups=[['hips','tail_base','tail_mid','tail_curl','tail_tip'],['chest','upper_arm.R','forearm.R','hand.R'],['hips','thigh.L','shin.L','foot.L','thigh.R','shin.R','foot.R'],['chest','cape_upper','cape_middle','cape_hem']]
target=Worig.copy()
for typ,seed in enumerate(seeds):
 for i in np.flatnonzero(seed):
  if typ==0:
   # Gold root curl actually begins left of predecessor's tail_base mask.
   w0=np.zeros(n);a=sm(x[i],.21,.35);t=sm(x[i],.34,.51);w0[idx['hips']]=1-a;w0[idx['tail_base']]=a*(1-t);w0[idx['tail_mid']]=a*t
  elif typ==1:
   w0=np.zeros(n);a=sm(-x[i],.38,.53);t=sm(-x[i],.56,.70);w0[idx['upper_arm.R']]=1-a;w0[idx['forearm.R']]=a*(1-t);w0[idx['hand.R']]=a*t
  elif typ==2:
   side='L' if x[i]>0 else 'R';w0=np.zeros(n);a=sm(y[i],.14,.24);t=sm(y[i],.29,.39);w0[idx['shin.'+side]]=1-a;w0[idx['thigh.'+side]]=a*(1-t);w0[idx['hips']]=a*t
  else:
   w0=np.zeros(n);a=sm(y[i],.35,.58);t=sm(y[i],.71,.92);w0[idx['cape_hem']]=1-a;w0[idx['cape_middle']]=a*(1-t);w0[idx['cape_upper']]=a*t
  target[i]=w0
# Solve regional harmonic weight field with exact outside boundary. Physical scale .10m, smooth trajectory with 8 influences.
ix=np.flatnonzero(region);outside=~region;A0=G[ix][:,ix];degree=np.asarray(G[ix].sum(1)).ravel();boundary=G[ix][:,outside]@Worig[outside]
# Data force strongest on known material seed, smooth throughout interior, original fixed at outside geodesic limit.
seedany=seeds.any(0);lam=.055+8*sm(md[ix],.08,.13);lam[seedany[ix]]=4.0
alpha=4.2
A=diags(lam+alpha*degree)-alpha*A0
rhs=lam[:,None]*target[ix]+alpha*boundary
W=Worig.copy();W[ix]=spsolve(A.tocsc(),rhs)
W=np.clip(W,0,1);W/=np.maximum(W.sum(1,keepdims=True),1e-8)
# Use true 8-weight skin to avoid new discontinuities from dropping small neighboring joint weights.
def compact(W,kk):
 j=np.argpartition(W,-kk,axis=1)[:,-kk:];q=np.take_along_axis(W,j,axis=1);q/=np.maximum(q.sum(1,keepdims=True),1e-8);return j,q
j,q=compact(W,8);mask=region[inv];newj=base_ids.copy();neww=base_w.copy()
newj[mask]=j[inv[mask]];neww[mask]=q[inv[mask]];print('HARMONIC source vertices changed',mask.sum(),'welded',region.sum(),'max weight delta',np.max(np.abs(W-Worig)),flush=True)
L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
def matrices(q):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=q*S[:,None,:];m[:,:3,3]=T
 for i,k in enumerate(parents):
  if k>=0:m[i]=m[k]@m[i]
 return m@IB
def skin(m,ii,ww):
 return np.sum((np.einsum('vkij,vj->vki',m[ii,:3,:3],v)+m[ii,:3,3])*ww[:,:,None],axis=1)
results={};hrs=[]
for name in ['chest','cape_upper','cape_middle','cape_hem','thigh.L','shin.L','tail_base','upper_arm.R','forearm.R','hand.R']:
 for amp in [5,12]:
  worst=np.zeros(len(edges));orig=np.zeros(len(edges));dmax=np.zeros(len(edges));index=idx[name]
  for axis in range(3):
   for sign in [-1,1]:
    q0=R.copy();a=np.zeros(3);a[axis]=sign*amp;q0[index]=R[index]@Rotation.from_euler('xyz',a,degrees=True).as_matrix();m=matrices(q0)
    for jj,ww,arr in [(newj,neww,worst),(ids,w,orig)]:
     pp=skin(m,jj,ww);length=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1);arr[:]=np.maximum(arr,length/L)
     if arr is worst:dmax=np.maximum(dmax,length-L)
  print(name,amp,'old',int(np.sum(orig>1.6)),orig.max(),'new',int(np.sum(worst>1.6)),worst.max(),'physical>1cm',int(np.sum((worst>1.6)&(dmax>.01))),flush=True)
  results[name+'_'+str(amp)]={'old_severe':int(np.sum(orig>1.6)),'old_peak':float(orig.max()),'new_severe':int(np.sum(worst>1.6)),'new_peak':float(worst.max()),'new_physical_over_1cm':int(np.sum((worst>1.6)&(dmax>.01)))}
  if amp==5:
   for ei in np.where(worst>1.6)[0]:
    aa,bb=edges[ei];hrs.append({'joint':name,'ratio':float(worst[ei]),'delta':float(dmax[ei]),'points':[v[aa].tolist(),v[bb].tolist()],'indices':[int(aa),int(bb)],'colors':[rgb[aa].tolist(),rgb[bb].tolist()],'weights':[[(names[i],float(u)) for i,u in zip(newj[aa],neww[aa]) if u>.01],[(names[i],float(u)) for i,u in zip(newj[bb],neww[bb]) if u>.01]]})
np.savez_compressed('general_rig_structural/harmonic_skin_v2.npz',ids=newj,w=neww,changed=(mask|H['changed']),region=region,seed=seeds,dist=dist)
json.dump(results,open('general_rig_structural/harmonic_audit_v2.json','w'),indent=2);json.dump(hrs,open('general_rig_structural/harmonic_residual_v2.json','w'))
