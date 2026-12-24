import struct,json,io,hashlib,sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import connected_components
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree
source=Path(sys.argv[1]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="f1f735bdb57f9a5e72928bba7cdc05f765a247ce"
ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);off=ln+28;buf=raw[off:]
pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];N=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
def acc(i,buffer=buf):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=dt,buffer=buffer,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
P=acc(at['POSITION']);J=np.c_[acc(at['JOINTS_0']),acc(at['JOINTS_1'])];W=np.c_[acc(at['WEIGHTS_0']),acc(at['WEIGHTS_1'])];F=acc(pr['indices']).reshape(-1,3)
q,iv=np.unique(P.round(6),axis=0,return_inverse=True);ix=np.unique(iv,return_index=True)[1];WW=np.zeros((len(q),42),np.float32);np.add.at(WW,(np.arange(len(q))[:,None],J[ix]),W[ix]);E=np.unique(np.sort(iv[F[:,[0,1,1,2,2,0]]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(q[E[:,0]]-q[E[:,1]],axis=1)
UV=acc(at['TEXCOORD_0']);i=g['images'][0];v=g['bufferViews'][i['bufferView']];im=np.asarray(Image.open(io.BytesIO(buf[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'))
rgb=im[np.clip(np.rint(UV[:,1]*(im.shape[0]-1)).astype(int),0,im.shape[0]-1),np.clip(np.rint(UV[:,0]*(im.shape[1]-1)).astype(int),0,im.shape[1]-1)].astype(np.float32)
R=rgb[:,0];G=rgb[:,1];B=rgb[:,2];red=(R-G>35)&(R-B>35)&(R>1.5*G)&(R>1.5*B)
r=np.zeros(len(q));np.add.at(r,iv,red);r/=np.bincount(iv)
x,y,z=q.T;cape=WW[:,8:12].sum(1)
u,v=E.T;d=np.maximum(L,1e-6);G=coo_matrix((np.r_[1/d,1/d],(np.r_[u,v],np.r_[v,u])),shape=(len(q),len(q))).tocsr();norm=np.asarray(G.sum(1)).ravel();G=diags(1/np.maximum(norm,1e-6))@G
# Red textile seeds; require actual rear original cape location and graph.
# Minor dark/gold texels can join only when surrounded by confirmed cloth.
cloth=(r>=.75)&(z<.025)&(y>.23)&(y<.43)&(x<.04)
red_coverage=G@cloth.astype(float);cloth|=(red_coverage>.68)&(z<.025)&(y>.23)&(y<.43)&(x<.04)
ee=E[cloth[E].all(1)];_,lab=connected_components(coo_matrix((np.ones(len(ee)),(ee[:,0],ee[:,1])),shape=(len(q),len(q))).tocsr(),directed=False);count=np.bincount(lab[cloth]);print('cloth groups',[(int(k),int(count[k]))for k in np.argsort(-count)[:8]],flush=True)
# Evaluate only supported component(s) with broad texel-verified rear cloth.
cloth&=np.isin(lab,np.flatnonzero(count>=30))
# protect any position with deliberately split source seam/weight ownership
full=np.zeros((len(P),42),np.float32);np.add.at(full,(np.arange(len(P))[:,None],J),W);amb=np.max(abs(full-WW[iv]),axis=1)>1e-6;ambq=np.zeros(len(q),bool);np.logical_or.at(ambq,iv,amb);cloth&=~ambq
# around wrong cloth belt leakage; no skin, belt or outside source rows modified
region=cloth&(x<-.015)&(x>-.34)&(y>.267)&(y<.4)&(np.linalg.norm(q-[-.336,.355,-.089],axis=1)>.025)
# broad local audit, all selected adjacent actual source edges at >8mm
mask=(L>.008);E=E[mask];L=L[mask]
active=region[E].any(1);ae=E[active];ll=L[active];ids=np.unique(ae.ravel());remap=np.full(len(q),-1,int);remap[ids]=np.arange(len(ids));ue,ve=remap[ae].T
hp=np.c_[q[ids],np.ones(len(ids),np.float32)];poses=json.load(open(sys.argv[3]));keys=list(poses)
T=np.array([[p[n] for n in N]for p in poses.values()],np.float32)
# Precompute actual sampled 42 bone transforms to local source points only.
M=np.einsum('pkij,nj->pnki',T,hp).astype(np.float32)
def evaluation(ws):
 p=np.einsum('pnki,nk->pni',M,ws[ids].astype(np.float32));ll2=np.linalg.norm(p[:,ue]-p[:,ve],axis=2);rat=ll2/ll[None]
 return (rat>1.6).sum(1),((rat>1.6)&(ll2-ll[None]>.008)).sum(1),rat.max(1)
base=evaluation(WW);print('source region',region.sum(),'edge count',len(ae),'base',sum(base[0]),sum(base[1]),max(base[2]),flush=True)
best=None
def smooth(t):t=np.clip(t,0,1);return t*t*(3-2*t)
mi=np.flatnonzero(region)
seed=cloth&(cape>.8)&~region
seedid=np.flatnonzero(seed)
kd=cKDTree(q[seedid]);dd,ii=kd.query(q[mi],k=12)
f=1/np.maximum(dd,1e-4)**2;v=(WW[seedid[ii],8:12]*f[:,:,None]).sum(1);v/=v.sum(1)[:,None]
# Soft anatomical goal: red textile pelvis/spine transfer; original graph
# boundary fixes any nearby golden hem/attachment pixels without changing them.
D=WW[mi].copy();pool=D[:,[1,2]].sum(1);D[:,[1,2]]=0;D[:,8:12]+=v*pool[:,None]
GG=G[mi][:,mi];out=(G@WW)[mi]-GG@WW[mi]
from scipy.sparse import eye
I=eye(len(mi),format="csr")
for smoothness in [24]:
 for strength in [.20]:
    # smoothness = graph diffusion, fixed observed original boundary;
    # strength = pull toward true localized target vs original actual weights.
    target=(1-strength)*WW[mi]+strength*D
    sol=spsolve((I+smoothness*(I-GG)).tocsc(),target+smoothness*out)
    sol=np.maximum(sol,0);sol/=sol.sum(1)[:,None]
    C=WW.copy();top=np.argsort(-sol,axis=1)[:,:8];vals=np.take_along_axis(sol,top,axis=1);vals/=vals.sum(1)[:,None];C[mi]=0;C[mi[:,None],top]=vals
    ca=evaluation(C)
    print('trial',smoothness,strength,sum(ca[1]),sum(ca[0]),max(ca[2]),'reg',max(ca[1]-base[1]),max(ca[0]-base[0]),max(ca[2]-base[2]),flush=True)
    if np.any(ca[1]>base[1]) or np.any(ca[0]>base[0]+2) or np.any(ca[2]>base[2]+.03):continue
    score=(sum(ca[1]),sum(ca[0]),max(ca[2]))
    if best is None or score<best[0]:best=(score,C.copy(),(smoothness,strength),ca);print('best',score,best[2],flush=True)
if best is None:raise SystemExit('No safe source cape candidate')
score,C,settings,ca=best;changed=np.max(abs(C-WW),axis=1)>1.e-6
assert not (changed&~region).any()
print('final',settings,'source',sum(base[0]),sum(base[1]),max(base[2]),'candidate',score,'welded',changed.sum(),'raw',changed[iv].sum(),flush=True)
for group in set(k.rsplit('-',2)[0] for k in keys):
 a=np.array([k.rsplit('-',2)[0]==group for k in keys]);print(group,'real',sum(base[1][a]),sum(ca[1][a]),'severe',sum(base[0][a]),sum(ca[0][a]),'peak',max(base[2][a]),max(ca[2][a]),flush=True)
output=bytearray(raw);bb=memoryview(output)[off:];rr=changed[iv];top=np.argsort(-C[iv[rr]],axis=1,kind='stable')[:,:8];vals=np.take_along_axis(C[iv[rr]],top,axis=1);vals/=vals.sum(1)[:,None]
for n,arr in [('JOINTS_0',top[:,:4]),('JOINTS_1',top[:,4:]),('WEIGHTS_0',vals[:,:4]),('WEIGHTS_1',vals[:,4:])]:acc(at[n],bb)[rr]=arr
Path(sys.argv[2]).write_bytes(output)
