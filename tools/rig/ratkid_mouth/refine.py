"""Exact Pip/ratkid source jaw fitting. Isolate actual lower/upper oral shells by
geometry connectivity (not broad Y/Z paint). Preserve nearby separate raised
paw shell, all original source geometry, textures and 27 bones."""
import sys,hashlib,struct,json,io
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix,diags,eye
from scipy.sparse.csgraph import connected_components,dijkstra
from scipy.sparse.linalg import spsolve
from scipy.spatial.transform import Rotation
import source_io as a
assert hashlib.sha1(b"blob %d\0"%len(a.raw)+a.raw).hexdigest()=="bdda72d1dea890317f433277fd79aa92ee738f55"
p,n,f,w,_,_=a.get_surface(0,0);q,iv=np.unique(np.round(p,6),axis=0,return_inverse=True);W=np.zeros((len(q),len(a.ns)));np.add.at(W,iv,w);W/=np.bincount(iv)[:,None];assert np.max(abs(W[iv]-w))<1e-7
N=a.ns;head=N.index('head');jaw=N.index('jaw');arms=np.array([N.index(k) for k in ['upperarm.L','forearm.L','upperarm.R','forearm.R','wrist.L','wrist.R','paw_digits.L','paw_digits.R']])
E=np.unique(np.sort(iv[f[:,[0,1,1,2,2,0]]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(q[E[:,0]]-q[E[:,1]],axis=1);u,v=E.T
x,y,z=q.T;mask=(abs(x)<.15)&(y>.50)&(y<.665)&(z>.08)
ee=E[mask[E].all(1)];_,lab=connected_components(coo_matrix((np.ones(len(ee)),(ee[:,0],ee[:,1])),shape=(len(q),len(q))).tocsr(),directed=False);cnt=np.bincount(lab[mask]);k=np.argsort(-cnt)[:3]
low=lab==k[0];up=lab==k[1];paw=lab==k[2]
assert (low.sum(),up.sum(),paw.sum())==(131,52,12)
assert q[paw,2].min()>.27 and q[paw,1].max()<.522
# Actual connected front face shell, separate from both lifted paws. Allows
# the oral skin correction to taper naturally into the cheeks and chin.
outer=(abs(x)<.24)&(y>.48)&(y<.72)&(z>.02)
ee=E[outer[E].all(1)];_,lab2=connected_components(coo_matrix((np.ones(len(ee)),(ee[:,0],ee[:,1])),shape=(len(q),len(q))).tocsr(),directed=False);ct=np.bincount(lab2[outer]);region=lab2==np.argmax(ct);assert region.sum()==536 and np.all(region[low|up]) and not np.any(region&paw)
mi=np.flatnonzero(region)

# UV- and position-verified actual lower teeth / inner lip. Source lower jaw
# and upper muzzle are separate graph components within the mouth support band.
uv=a.read(a.g['meshes'][0]['primitives'][0]['attributes']['TEXCOORD_0']);im=a.g["images"][0];imageview=a.B[im["bufferView"]]
img=np.asarray(Image.open(io.BytesIO(a.buf[imageview["byteOffset"]:imageview["byteOffset"]+imageview["byteLength"]])).convert('RGB'))
rgb=img[np.clip(np.rint(uv[:,1]*(img.shape[0]-1)).astype(int),0,img.shape[0]-1),np.clip(np.rint(uv[:,0]*(img.shape[1]-1)).astype(int),0,img.shape[1]-1)][np.unique(iv,return_index=True)[1]]
enamel=(rgb[:,0]>190)&(rgb[:,1]>165)&(rgb[:,2]>145)
lower_tooth=low&(abs(x)<.08)&(y>.545)&(y<.59)&(z>.205)&enamel
upper_tooth=up&(abs(x)<.075)&(y>.59)&(y<.66)&(z>.22)&enamel
assert lower_tooth.sum()==6 and upper_tooth.sum()>=12
seed=low&(abs(x)<.085)&(y>.535)&(y<.6)&(z>.20)
gg=E[low[E].all(1)];aa,bb=gg.T;dd=np.linalg.norm(q[aa]-q[bb],axis=1);geo=coo_matrix((np.r_[dd,dd],(np.r_[aa,bb],np.r_[bb,aa])),shape=(len(q),len(q))).tocsr();distance=dijkstra(geo,indices=np.flatnonzero(seed),min_only=True)
ee=E[region[E].all(1)];aa,bb=ee.T;dd=np.linalg.norm(q[aa]-q[bb],axis=1)
geo2=coo_matrix((np.r_[dd,dd],(np.r_[aa,bb],np.r_[bb,aa])),shape=(len(q),len(q))).tocsr()
mouthdist=dijkstra(geo2,indices=np.flatnonzero(low|up),min_only=True)
lowerdist=dijkstra(geo2,indices=np.flatnonzero(seed),min_only=True)
upperdist=dijkstra(geo2,indices=np.flatnonzero(up),min_only=True)

print("source anatomical components lower",low.sum(),"upper",up.sum(),"separate paw",paw.sum(),"lower/upper actual tooth rows",lower_tooth.sum(),upper_tooth.sum(),flush=True)
# Actual source geometry adjacency for fixed-boundary smoothing. Preserve
# all source weights outside actual oral shells (including neighboring paws).
d=np.maximum(L,1e-6);G=coo_matrix((np.r_[1/d,1/d],(np.r_[u,v],np.r_[v,u])),shape=(len(q),len(q))).tocsr();G=diags(1/np.maximum(np.asarray(G.sum(1)).ravel(),1e-6))@G
GG=G[mi][:,mi];out=(G@W)[mi]-GG@W[mi];I=eye(len(mi),format='csr')
# Evaluate actual 145 native source matrices plus every physical +/-25
# source local and global bone direction; unrelated source rows untouched.
E=E[L>.002];L=L[L>.002];active=region[E].any(1);ae=E[active];ll=L[active];ids=np.unique(ae.ravel());remap=np.full(len(q),-1,int);remap[ids]=np.arange(len(ids));ue,ve=remap[ae].T
hp=np.c_[q[ids],np.ones(len(ids),np.float32)]
data=json.load(open(sys.argv[3]));keys=list(data);T=np.array([[p[n] for n in N]for p in data.values()],np.float32)
M=np.einsum('pkij,nj->pnki',T,hp).astype(np.float32)
iso_keys=[];D=[];A=[]
for bi,b in enumerate(N):
 aff=np.zeros(len(N));aff[a.affected(b)]=1
 for ax,axis in enumerate(np.vstack([np.eye(3),a.R[bi,:3,:3].T])):
  for ang in [-25,25]:
   R=Rotation.from_rotvec(axis/np.linalg.norm(axis)*np.deg2rad(ang)).as_matrix();pivot=a.R[bi,:3,3]
   D.append((q[ids]-pivot)@R.T+pivot-q[ids]);A.append(aff);iso_keys.append((b,ax,ang))
D=np.asarray(D,np.float32);A=np.asarray(A,np.float32)
def metric(pos):
 l=np.linalg.norm(pos[:,ue]-pos[:,ve],axis=2);R=l/ll[None]
 return ((R>1.6).sum(1),((R>1.6)&(l-ll[None]>.006)).sum(1),R.max(1))
def ev(ws):
 w=ws[ids].astype(np.float32);native=metric(np.einsum('pnki,nk->pni',M,w));iso=metric(q[ids][None]+D*(w@A.T).T[:,:,None]);return native,iso
old=ev(W)
print('baseline native/isolated',[(sum(v[0]),sum(v[1]),max(v[2])) for v in old],'lower teeth jaw',W[lower_tooth,jaw].mean(),'upper teeth head',W[upper_tooth,head].mean(),'lower/upper arm',W[lower_tooth][:,arms].sum(1).mean(),W[upper_tooth][:,arms].sum(1).mean(),flush=True)
best=None
pool=W[:,np.r_[arms,head,jaw]].sum(1)
# This limited anatomical correction changes head vs jaw authority only,
# preserving all old arm influences. Expand upper-head pinning taper over
# physically connected upper muzzle so actual upper teeth no longer follow
# the lower mandible; lower tooth core gets existing head/jaw mass.
upper_tooth_dist=dijkstra(geo2,indices=np.flatnonzero(upper_tooth),min_only=True)
for lower_decay in [.025]:
 for upper_decay in [.035,.05,.065,.08]:
  for upper_strength in [1.]:
   for lower_strength in [0.]:
    C=W.copy();pool2=W[:,head]+W[:,jaw];basefrac=W[:,jaw]/np.maximum(pool2,1e-8)
    low_factor=np.exp(-lowerdist/lower_decay);low_factor[~low]=0;low_factor[lower_tooth]=1.
    up_factor=np.exp(-upper_tooth_dist/upper_decay)
    # Keep outer cheek and lower oral wall at original skin; fade locally
    # before the actual source folds that showed new contact in prior audit.
    smooth=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
    up_factor*=smooth((.12-abs(x))/.035)*smooth((.685-y)/.025)*smooth((y-.582)/.024)
    up_factor[low]=0;up_factor[~region]=0;up_factor[upper_tooth]=1.
    target=np.maximum(basefrac,low_factor)
    mix=basefrac+(target-basefrac)*lower_strength
    mix*=1-upper_strength*up_factor
    C[:,jaw]=pool2*mix;C[:,head]=pool2*(1-mix)
    more=(C>1e-8).sum(1)>4
    for i in np.flatnonzero(more):
     if low[i] and mix[i]>=.70:C[i,jaw]=pool2[i];C[i,head]=0.
     elif not low[i] and mix[i]<=.30:C[i,head]=pool2[i];C[i,jaw]=0.
     else:C[i]=W[i]
    C[~region]=W[~region]
    m=ev(C);newjaw=C[lower_tooth,jaw].mean();newhead=C[upper_tooth,head].mean()
    if C[upper_tooth,jaw].mean()>.001:continue
    if any(np.any(m[i][1]>old[i][1]) or np.any(m[i][0]>old[i][0]+1) or np.any(m[i][2]>np.maximum(old[i][2]+.03,1.6)) for i in [0,1]):continue
    score=(sum(m[0][1]),sum(m[0][0]),sum(m[1][1]),sum(m[1][0]),-newjaw-newhead,np.sum(np.max(abs(C-W),axis=1)>1e-7))
    if best is None or score<best[0]:best=(score,C.copy(),(lower_decay,upper_decay,upper_strength,lower_strength),m);print('best',score,best[2],newjaw,newhead,flush=True)
if best is None:raise SystemExit("No safe source jaw repair under strict pose/physical gate")
score,C,settings,m=best;changed=np.max(abs(C-W),axis=1)>1e-7
assert not (changed&~region).any() and not (changed&paw).any()
print('final',settings,'changed',changed.sum(),changed[iv].sum(),'native/isolated',[(sum(v[0]),sum(v[1]),max(v[2])) for v in m],'lower teeth jaw',C[lower_tooth,jaw].mean(),'upper teeth head',C[upper_tooth,head].mean(),'lower/upper arm',C[lower_tooth][:,arms].sum(1).mean(),C[upper_tooth][:,arms].sum(1).mean(),flush=True)
raw=bytearray(a.raw);pr=a.g['meshes'][0]['primitives'][0];at=pr['attributes'];offset=28+struct.unpack_from('<I',raw,12)[0]
def writable(i):
 u=a.A[i];v=a.B[u['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5121:'u1'}[u['componentType']]);return np.ndarray((u['count'],4),dtype=dt,buffer=raw,offset=offset+v.get('byteOffset',0)+u.get('byteOffset',0),strides=(v.get('byteStride',4*dt.itemsize),dt.itemsize))
j=writable(at['JOINTS_0']);weights=writable(at['WEIGHTS_0']);rr=changed[iv];top=np.argsort(-C[iv][rr],axis=1,kind='stable')[:,:4];vals=np.take_along_axis(C[iv][rr],top,axis=1);j[rr]=top;weights[rr]=vals/vals.sum(1)[:,None]
Path(sys.argv[2]).write_bytes(raw)
np.savez_compressed('jaw_audit.npz',lower=low,upper=up,paw=paw,lower_tooth=lower_tooth,upper_tooth=upper_tooth,changed=changed,old_native=np.array(old[0]),new_native=np.array(m[0]),old_iso=np.array(old[1]),new_iso=np.array(m[1]))
