import numpy as np,json,pathlib
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');S=np.load('general_rig_structural/source_data.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};n=len(names)
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;N=len(P);cnt=np.bincount(inv,minlength=N)
Wraw=np.zeros((len(v),n),np.float32);np.put_along_axis(Wraw,ids,w,axis=1);W=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=N)/cnt for j in range(n)],axis=1)
C=np.stack([np.bincount(inv,weights=S['rgb'][:,j],minlength=N)/cnt for j in range(3)],axis=1)
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]];lens=np.linalg.norm(P[we[:,0]]-P[we[:,1]],axis=1);rr=np.r_[we[:,0],we[:,1]];cc=np.r_[we[:,1],we[:,0]];dd=np.tile(lens,2)
G=csr_matrix((np.clip(.006/dd,.2,8),(rr,cc)),shape=(N,N));Dist=csr_matrix((dd,(rr,cc)),shape=(N,N));deg=np.asarray(G.sum(1)).ravel()
def descendants(k):
 s={k}
 for i,p in enumerate(parents):
  if p in s:s.add(i)
 return sorted(s)
groups=[];labels=[]
for side in ['L','R']:
 for a in ['upper_arm.','forearm.','hand.','pauldron.']:
  k=idx[a+side];groups.append(descendants(k) if a=='hand.' else [k]);labels.append(a+side)
active=np.concatenate(groups);stationary=np.array([i for i in range(n) if i not in active]);groups.append(stationary.tolist());labels.append('stationary')
base=np.stack([W[:,g].sum(1) for g in groups],axis=1)
x,y,z=P.T;r,g,b=C.T
def sm(x,a,b):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
pink=sm(r-g,.04,.12)*sm(b-g,.01,.06)*sm(r,.16,.34)
# Keep real rigid weapon and grip separate; no weight smoothing across staff mesh.
staff=W[:,idx['staff']]>.995
# Surface arms are mostly reachable from actual source elbow/palm and forward of cape. Reassign remote lower/cape arm leakage to stationary original.
target=base.copy();region=np.zeros(N,bool)
for s,side in [(1,'L'),(-1,'R')]:
 k=0 if side=='L' else 4;ax=s*x
 arm=base[:,k:k+4].sum(1);remote=(y<.78)|(z<-.12)|(ax<.08)
 target[remote,k:k+4]=0;target[remote,-1]+=arm[remote]
 # Reachable real arm surface: source spatial arm envelope and actual art layer; exclude rear cape.
 a0=B[idx['upper_arm.'+side],:3,3];a1=B[idx['forearm.'+side],:3,3];a2=B[idx['hand.'+side],:3,3]
 def seg(a,b):
  u=np.clip((P-a)@(b-a)/np.dot(b-a,b-a),0,1);return np.linalg.norm(P-(a+(b-a)*u[:,None]),axis=1),u
 d0,t0=seg(a0,a1);d1,t1=seg(a1,a2)
 near=(np.minimum(d0,d1)<.19)&(ax>.18)&(y>.80)&(y<1.19)&(z>-.12)
 near|=(ax>.38)&(y>.79)&(y<1.20)&(z>.12)&(arm>.25)
 # source hand and fingers use their original existing sub-joint distributions; only aggregate leakage removed.
 distal=(ax>(.45 if side=='L' else .56))&(y>.78)&(y<1.22)&(z>.08)&near
 htarget=sm(ax,.40 if side=='L' else .53,.53 if side=='L' else .65)
 htarget=np.maximum(htarget,sm(t1,.52,.97)*sm(.19-d1,0,.09))
 upper=1-sm(t0,.48,.95);fore=1-upper
 aweight=sm(ax,.19,.34)*sm(z,-.13,.02);aweight=np.maximum(aweight,arm)
 nearweight=np.minimum(1,aweight)*near
 for a in range(3):
  vals=[upper*(1-htarget),fore*(1-htarget),htarget][a]*nearweight
  target[near,k+a]=(.35*base[near,k+a]+.65*vals[near])
 # Armor retains its own physical group and feeds only shoulder, never distal arm.
 target[near,k+3]=base[near,k+3]
 target[distal,k+2]=np.maximum(target[distal,k+2],.85*sm(ax,.43 if side=='L' else .55,.56 if side=='L' else .67)[distal])
 # Normalize arm family and stationary. Other side far away should always remain zero.
 target[:,-1]=np.maximum(0,1-target[:,:-1].sum(1));target/=np.maximum(target.sum(1,keepdims=True),1e-10)
 seed=(arm>.005)|near;dd0=dijkstra(Dist,directed=False,indices=np.flatnonzero(seed),limit=.15,min_only=True)
 region|=dd0<.13
# All actual staff surfaces should follow the same distal grip, including gold decorative blade/shaft with partial source leakage.
stfw=W[:,idx['staff']]
prop=(stfw>.4)&(pink<.36)&(x<-.47)
target[prop,:]=0;target[prop,6]=1
# Source rigid shaft can stay exactly rigid; mixed adjacent shoulder/shaft weights must smooth into this boundary.
seed=prop|(stfw>.005)
sd=dijkstra(Dist,directed=False,indices=np.flatnonzero(seed),limit=.14,min_only=True)
region|=sd<.12
region&=~staff
# Group solve anchored by source topology. Reduce divergence across tiny welded edges without spreading onto disconnected surfaces.
ix=np.flatnonzero(region);outside=~region;G0=G[ix][:,ix];out=G[ix][:,outside]@base[outside]
trial=np.load('general_tpose_rebind/neutral_trial.npz');Nrest=trial['N'];X=B@np.linalg.inv(Nrest)
# Group controls have same transform within a family (except actual right staff child already preserved). Source existing exact weights within group restored.
def expand(A):
 W2=W.copy()
 for k,g in enumerate(groups):
  prev=base[:,k];good=prev>1e-8
  W2[:,g]=np.where(good[:,None],W[:,g]*A[:,k,None]/np.maximum(prev[:,None],1e-8),0)
  # New contribution where previous group zero goes to its proximal joint, stationary choose chest.
  fallback=idx['chest'] if k==len(groups)-1 else g[0]
  W2[~good,fallback]+=A[~good,k]
 W2[staff]=W[staff]
 j=np.argpartition(W2,-8,axis=1)[:,-8:];ww=np.take_along_axis(W2,j,axis=1);ww/=ww.sum(1,keepdims=True)
 return j[inv],ww[inv]
for alpha in [64,128,256,512]:
 A=diags(np.ones(len(ix))+alpha*deg[ix])-alpha*G0
 c=base.copy();c[ix]=spsolve(A.tocsc(),target[ix]+alpha*out);c=np.maximum(c,0);c/=c.sum(1,keepdims=True)
 jj,ww=expand(c)
 M=np.sum(X[jj]*ww[:,:,None,None],axis=1);PN=np.linalg.solve(M[:,:3,:3],(v-M[:,:3,3])[...,None])[...,0]
 rat=np.linalg.norm(PN[edges[:,0]]-PN[edges[:,1]],axis=1)/L
 print(alpha,'severe',np.sum(rat>1.6),'peak',rat.max(),'over1cm',np.sum((rat>1.6)&((rat-1)*L>.01)),'compression',np.sum(rat<.5),'weight delta',np.mean(np.abs(c-base)),flush=True)
 np.savez_compressed('general_tpose_rebind/weights_v2_%s.npz'%alpha,ids=jj,w=ww,P=PN,N=Nrest,ratio=rat)
