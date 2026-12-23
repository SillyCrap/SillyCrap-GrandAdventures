import sys,struct,json,hashlib,math
from pathlib import Path
import numpy as np
s=(Path(__file__).parent/'character_stress_inventory.py').read();exec(s[s.index('ANGLES='):s.index('def model')])
from collections import defaultdict,Counter
def diag(path,cutoff=.008):
 raw,d,acc=load_glb(Path(path));sk=d['skins'][0];names=[d['nodes'][j]['name'] for j in sk['joints']];g=np.linalg.inv(acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(np.float64));parent={ch:i for i,n in enumerate(d['nodes']) for ch in n.get('children',[])};nms=Counter();out=defaultdict(int)
 for mi,mesh in enumerate(d['meshes']):
  for pi,pr in enumerate(mesh['primitives']):
   at=pr['attributes'];P=acc(at['POSITION']).astype(np.float32);J=np.concatenate([acc(at[k]) for k in ('JOINTS_0','JOINTS_1')],1);W=np.concatenate([acc(at[k]) for k in ('WEIGHTS_0','WEIGHTS_1')],1);F=acc(pr['indices']).reshape(-1,3);E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(P[E[:,1]]-P[E[:,0]],axis=1);ok=L>cutoff;E=E[ok];L=L[ok];print('mesh',mi,pi)
   for i,name in enumerate(names):
    desc=[]
    for j,n in enumerate(sk['joints']):
     while n!=None:
      if n==sk['joints'][i]:desc.append(j);break
      n=parent.get(n)
    w=np.sum(W*np.isin(J,desc),axis=1)
    pivot=g[i,:3,3];pa=P[E[:,0]]-pivot;pb=P[E[:,1]]-pivot;wa=w[E[:,0],None];wb=w[E[:,1],None];n=0;peak=1
    for ax in range(3):
     for deg in (25,-25):
      R=rotation(ax,deg);a=pa+(pa@R.T-pa)*wa;b=pb+(pb@R.T-pb)*wb;ratio=np.linalg.norm(a-b,axis=1)/L;bad=ratio>1.6;n+=bad.sum();peak=max(peak,float(ratio.max()))
      if bad.any():
       for e in E[bad]:nms[(name,ax,deg,tuple(sorted(tuple(q) for q in np.round(P[e],6))))]+=1
    if n:print(name,n,round(peak,3));out[name]+=n
 print('total',sum(out.values()))
 return nms
for cut in (.008,.00715947961807251):
 a=diag(sys.argv[1],cut);b=diag(sys.argv[2],cut);print("CUTOFF",cut,"EXACT newly severe positional+joint+pose counts",sum((b-a).values()),"removed",sum((a-b).values()));assert not (b-a) and not (a-b)
