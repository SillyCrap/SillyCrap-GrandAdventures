import numpy as np, json,struct,hashlib,sys
from pathlib import Path
r=Path('check_slug_bottle_overlap.py').read_text();exec(r.split('P,J,W,F,N=')[0])
P,J,W,F,N=raw('source.glb');_,K,V,_,_=raw('candidate-boundary-d.glb')
ids=np.flatnonzero(np.all(P.round(6)==P[50675].round(6),axis=1));assert ids.tolist()==[50674,50675]
edges=np.unique(np.sort(F[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(P[edges[:,0]]-P[edges[:,1]],axis=1);mask=(L>.008)&np.isin(edges,ids).any(1);E=edges[mask];L=L[mask];ix=np.unique(E);ixmap=np.full(len(P),-1,np.int32);ixmap[ix]=np.arange(len(ix));EE=ixmap[E];hp=np.c_[P[ix],np.ones(len(ix),np.float32)].astype(np.float32)
s=json.load(open('dense_source.json'));c=json.load(open('dense_boundary_d.json'));defpose=lambda t,j,w: np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',t[j[ix]].astype(np.float32),hp),w[ix])
poses=[];older=[]
for lab,st in s.items():
 t=np.array([st[n] for n in N]);u=np.array([c[lab][n] for n in N]);p=defpose(t,J,W);q=defpose(u,K,V);r0=np.linalg.norm(p[EE[:,0]]-p[EE[:,1]],axis=1)/L;r1=np.linalg.norm(q[EE[:,0]]-q[EE[:,1]],axis=1)/L
 poses.append((lab,u,r0,r1))
src=Path('candidate-boundary-d.glb').read_bytes();n=struct.unpack_from('<I',src,12)[0];d=json.loads(src[20:20+n]);a=d['meshes'][0]['primitives'][0]['attributes']
def build(delta):
 JJ=K.copy();VV=V.copy()
 for i in ids:
  row=np.zeros(len(N));np.add.at(row,K[i],V[i]);move=min(row[27],delta);row[27]-=move;row[23]+=move;ii=np.argsort(-row,kind='stable')[:8];val=row[ii];val/=val.sum();JJ[i]=ii;VV[i]=val
 return JJ,VV
global_old_d={}
for md,r in json.load(open('dense_boundary_d_stress.json')).items():
 for row in r['global']:global_old_d[row[0]]=(row[1],row[2])
good=[]
for delta in [.03,.04,.05,.06,.075,.09,.11,.13]:
 JJ,VV=build(delta);severe=0;new_vs_d=0;new_vs_old=0;worst=0;phys=0;global_reg=0
 for lab,u,r0,r1 in poses:
  q=defpose(u,JJ,VV);rr=np.linalg.norm(q[EE[:,0]]-q[EE[:,1]],axis=1)/L
  severe+=int((rr>1.6).sum());new_vs_d+=int(((r1<=1.6)&(rr>1.6)).sum());new_vs_old+=max(0,int((rr>1.6).sum())-int((r0>1.6).sum()));global_reg+=max(0,global_old_d[lab][1]-int((r1>1.6).sum())+int((rr>1.6).sum())-global_old_d[lab][0]);worst=max(worst,rr.max());phys+=int(((rr>1.6)&((rr-1)*L>.02)).sum())
 print(delta,'local severe',severe,'new vs D',new_vs_d,'additional count old',new_vs_old,'worst',worst,'real >2cm',phys,'global regressions',global_reg,flush=True)
 if new_vs_d==0 and global_reg==0:good.append((delta,JJ,VV))
if not good:sys.exit(2)
delta,JJ,VV=good[0];buf=bytearray(src[n+28:])
for name,arr in [('JOINTS_0',JJ[:,:4]),('WEIGHTS_0',VV[:,:4]),('JOINTS_1',JJ[:,4:]),('WEIGHTS_1',VV[:,4:])]:
 ac=d['accessors'][a[name]];v=d['bufferViews'][ac['bufferView']];off=v.get('byteOffset',0)+ac.get('byteOffset',0);buf[off:off+arr.nbytes]=arr.copy().tobytes()
result=src[:n+28]+buf;Path('candidate-boundary-e.glb').write_bytes(result);print('selected',delta,'only raw rows',ids.tolist(),'glb sha',hashlib.sha1(b'blob %d\0'%len(result)+result).hexdigest())
