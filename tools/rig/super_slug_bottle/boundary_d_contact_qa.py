import numpy as np,struct,json,sys
from pathlib import Path
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,dijkstra
raw_code=Path('check_slug_bottle_overlap.py').read_text()
exec(raw_code.split('P,J,W,F,N=')[0])
exec('def hits(x,y):'+raw_code.split('def hits(x,y):')[1].split('def intersect(X,Y):')[0])
P,J,W,F,N=raw('source.glb');Q,K,V,G,M=raw('candidate-boundary-d.glb');assert np.array_equal(P,Q) and np.array_equal(F,G) and N==M
b=Path('source.glb').read_bytes();n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n]);binary=b[n+28:];a=d['accessors'][d['skins'][0]['inverseBindMatrices']];v=d['bufferViews'][a['bufferView']]
ib=np.ndarray((a['count'],16),dtype='<f4',buffer=binary,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,4,4).transpose(0,2,1).astype(float);B=np.linalg.inv(ib)
XYZ,inv=np.unique(P.round(6),axis=0,return_inverse=True);wf=inv[F];E=np.unique(np.sort(np.concatenate([wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]]),axis=1),axis=0);D=np.linalg.norm(XYZ[E[:,0]]-XYZ[E[:,1]],axis=1)
wt=np.sum(W*(J==27),axis=1);ww=np.zeros(len(XYZ));np.add.at(ww,inv,wt);ww/=np.bincount(inv);strong=ww>.8;es=E[strong[E[:,0]]&strong[E[:,1]]]
_,labs=connected_components(coo_matrix((np.ones(len(es)),(es[:,0],es[:,1])),shape=(len(XYZ),len(XYZ))).tocsr(),directed=False);lb,ct=np.unique(labs[strong],return_counts=True);real=np.flatnonzero(labs==lb[np.argmax(ct)]);true_core=np.isin(inv,real)
changed=np.any(J!=K,axis=1)|np.any(W!=V,axis=1)
A=F[true_core[F].sum(1)==3];C=F[changed[F].sum(1)>0]
# Broader actual body below mouth, excluding attached distal hand and genuine
# skin-connected bottle core neighbors. Every selected triangle is source material.
dist=dijkstra(coo_matrix((D,(E[:,0],E[:,1])),shape=(len(XYZ),len(XYZ))).tocsr(),directed=False,indices=real,min_only=True)
authority=np.sum(W*np.isin(J,[1,2,3,4,8,9,21,22,23,28,29,30]),axis=1)
cent=P[F].mean(1);separate=(dist[inv[F]]>.025).all(1)&(~true_core[F]).all(1)
R=F[separate&((authority[F].mean(1)>.40)|(changed[F].any(1)))&(cent[:,0]<.12)&(cent[:,1]>.35)&(cent[:,1]<.735)]
tip=np.flatnonzero(true_core&(P[:,1]>.965));base=np.flatnonzero(true_core&(P[:,1]<.635)&(P[:,0]<-.35));tip_loc=np.r_[P[tip].mean(0),1.];base_loc=np.r_[P[base].mean(0),1.];lip=np.array([-.0674,.766,.216,1.])
ids=np.unique(np.r_[A.ravel(),C.ravel(),R.ravel()]);ix=np.full(len(P),-1,np.int32);ix[ids]=np.arange(len(ids));AA=ix[A];CC=ix[C];RR=ix[R];hp=np.c_[P[ids],np.ones(len(ids),np.float32)].astype(np.float32)
def intersect(X,Y):
 xc=X.mean(1);yc=Y.mean(1);xr=np.linalg.norm(X-xc[:,None,:],axis=2).max(1);yr=np.linalg.norm(Y-yc[:,None,:],axis=2).max(1)
 near=cKDTree(yc).query_ball_point(xc,xr+yr.max()+1e-6)
 sizes=np.array([len(i) for i in near]);indices=np.flatnonzero(sizes)
 if not len(indices):return 0
 ai=np.repeat(indices,sizes[indices]);bi=np.concatenate([near[i] for i in indices])
 xmin=X.min(1);xmax=X.max(1);ymin=Y.min(1);ymax=Y.max(1)
 keep=np.all(xmin[ai]<ymax[bi]+1e-7,axis=1)&np.all(xmax[ai]>ymin[bi]-1e-7,axis=1)
 x=X[ai[keep]];y=Y[bi[keep]];hit=np.zeros(len(x),bool)
 for z in range(3):
  jj=[z,(z+1)%3];hit|=hits(x[:,jj],y)|hits(y[:,jj],x)
 return int(hit.sum())
def posed(t,j,w):
 return np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',t[j[ids]].astype(np.float32),hp),w[ids])
source=json.load(open(sys.argv[1]));candidate=json.load(open(sys.argv[2]));assert set(source)==set(candidate)
print('exact core triangles',len(A),'affected shoulder',len(C),'broader torso',len(R),flush=True)
out=[];groups={}
for label,st in source.items():
 t=np.array([st[n] for n in N]);u=np.array([candidate[label][n] for n in N]);p=posed(t,J,W);q=posed(u,K,V)
 old=intersect(p[AA],p[CC]);new=intersect(q[AA],q[CC]);oldR=intersect(p[AA],p[RR]);newR=intersect(q[AA],q[RR])
 mouth_s=np.linalg.norm(t[27]@tip_loc-t[5]@lip);mouth_n=np.linalg.norm(u[27]@tip_loc-u[5]@lip)
 t4=np.concatenate([t,np.tile([0,0,0,1.],(len(t),1,1))],axis=1);u4=np.concatenate([u,np.tile([0,0,0,1.],(len(u),1,1))],axis=1)
 gs=t4@B;gn=u4@B
 relerr=np.max(np.abs(np.linalg.inv(gs[24])@gs[27]-np.linalg.inv(gn[24])@gn[27]))
 mode=label.rsplit('-',2)[0];s=float(label.rsplit('-',1)[1]);full=min(s,2.35-s)>=.43
 row=[label,old,new,oldR,newR,float(mouth_s),float(mouth_n),float(relerr)]
 out.append(row);groups.setdefault(mode,[]).append(row+[full])
 if (new>old or newR>oldR) and len(source)<40: print('regression',row,flush=True)
for mode,rows in groups.items():
 a=np.array([r[1:8] for r in rows]);full=np.array([r[-1] for r in rows],bool)
 print(mode,'frames',len(rows),'shoulder total',a[:,0].sum(),a[:,1].sum(),'max',a[:,0].max(),a[:,1].max(),'regressions',np.sum(a[:,1]>a[:,0]),'broader total',a[:,2].sum(),a[:,3].sum(),'max',a[:,2].max(),a[:,3].max(),'regressions',np.sum(a[:,3]>a[:,2]),'full mouth old/new (max)',a[full,4].max() if full.any() else 0,a[full,5].max() if full.any() else 0,'grip relative error',a[:,6].max(),flush=True)
 print('worst regressed rows',sorted([r for r in rows if r[2]>r[1] or r[4]>r[3]],key=lambda r:-(r[2]-r[1]+r[4]-r[3]))[:6],flush=True)
Path(sys.argv[3]).write_text(json.dumps(out,indent=2))
