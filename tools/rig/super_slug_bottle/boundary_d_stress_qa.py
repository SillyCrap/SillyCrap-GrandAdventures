import numpy as np,json,sys
from pathlib import Path
raw_code=Path('check_slug_bottle_overlap.py').read_text()
exec(raw_code.split('P,J,W,F,N=')[0])
P,J,W,F,N=raw('source.glb');Q,K,V,G,M=raw('candidate-boundary-d.glb')
assert np.array_equal(P,Q) and np.array_equal(F,G) and N==M
e=np.unique(np.sort(F[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(P[e[:,0]]-P[e[:,1]],axis=1);e=e[L>.008];L=L[L>.008]
changed=np.any(J!=K,axis=1)|np.any(W!=V,axis=1)
arm=np.sum(W*np.isin(J,[21,22,23,24,25,26,27]),axis=1)>.35
masks={'changed':changed[e].any(1),'left_arm':arm[e].any(1),'global':np.ones(len(e),bool)}
hp=np.c_[P,np.ones(len(P),np.float32)].astype(np.float32)
def posed(t,j,w):
 return np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',t[j].astype(np.float32),hp),w)
s=json.load(open(sys.argv[1]));c=json.load(open(sys.argv[2]));assert set(s)==set(c)
groups={}
for label,sp in s.items():
 tp=np.array([sp[n] for n in N]);tq=np.array([c[label][n] for n in N]);p=posed(tp,J,W);q=posed(tq,K,V);lp=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);lq=np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=1)
 mode=label.rsplit('-',2)[0];g=groups.setdefault(mode,{n:[] for n in masks})
 for n,m in masks.items():
  pp=lp[m]/L[m];qq=lq[m]/L[m];g[n].append([label,int(np.sum(pp>1.6)),int(np.sum(qq>1.6)),float(pp.max()),float(qq.max()),int(np.sum((pp>1.6)&(lp[m]-L[m]>.02))),int(np.sum((qq>1.6)&(lq[m]-L[m]>.02)))])
for mode,b in groups.items():
 for n,rows in b.items():
  a=np.array([r[1:] for r in rows])
  print(mode,n,'sumSevere',a[:,0].sum(),a[:,1].sum(),'peak',a[:,2].max(),a[:,3].max(),'real >2cm',a[:,4].sum(),a[:,5].sum(),'frame reg',np.sum(a[:,1]>a[:,0]),flush=True)
  print('regressions',sorted([r for r in rows if r[2]>r[1]],key=lambda r:-(r[2]-r[1]))[:4],flush=True)
Path(sys.argv[3]).write_text(json.dumps(groups,indent=2))
