"""Refine authentic Carl belly and wrong lower-leg authority, preserving existing 17-joint
source and eight measured runtime pivots. Exact preimage only.
Usage: python refine_carl_flip_flank.py SOURCE.glb OUTPUT.glb
Uses source-equivalent composed existing CarlJump poses to locate severe stretched
edges; verifies no new >1.6x edge counts at sampled source +/-25 degree axis probes.
Do not infer extreme jaw repair or whole-game regression from diagnostic poses.
"""
import numpy as np,struct,json,sys,hashlib
from scipy.spatial.transform import Rotation
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
p=sys.argv[1];raw=open(p,'rb').read();assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='a6f312b338d14cb5fa495ea75eabe8b2c7d9db3a','Unexpected original source';n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);buf=raw[28+n:];A=g['accessors'];B=g['bufferViews'];s=g['skins'][0];ns=[g['nodes'][i]['name']for i in s['joints']]
def read(i):
 a=A[i];b=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*t.itemsize),t.itemsize))
rest=np.linalg.inv(read(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];p,j,w=map(read,[at['POSITION'],at['JOINTS_0'],at['WEIGHTS_0']]);N=len(p);tri=read(pr['indices']).reshape(-1,3)
W=np.zeros((N,len(ns)));np.add.at(W,(np.arange(N)[:,None],j),w)
edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0); el=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1); e=edges[el>.008];l=el[el>.008]
parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
def affected(b):
 i=ns.index(b);aa=[]
 for k,n in enumerate(s['joints']):
  while n in parent and n!=s['joints'][i]:n=parent[n]
  if n==s['joints'][i]:aa.append(k)
 return aa
from scipy.sparse.csgraph import dijkstra
from scipy.sparse import diags
from scipy.spatial.transform import Rotation
vp,m=np.unique(np.round(p,5),axis=0,return_inverse=True); ee=np.unique(np.sort(m[edges],axis=1),axis=0); ee=ee[ee[:,0]!=ee[:,1]];gl=np.maximum(np.linalg.norm(vp[ee[:,0]]-vp[ee[:,1]],axis=1),.001);r,c=ee.T
G=coo_matrix((np.r_[gl,gl],(np.r_[r,c],np.r_[c,r])),shape=(len(vp),len(vp))).tocsr()
low=ee[(vp[ee,1]<.19).all(1)];r,c=low.T;_,lab=connected_components(coo_matrix((np.ones(len(r)),(r,c)),shape=(len(vp),len(vp))).tocsr(),directed=False)
ns_legs=['frontlower.L','frontlower.R','backlower.L','backlower.R']; cs=[[-.056,.146],[.149,.093],[-.195,-.325],[.044,-.408]]
groups=[L for L in np.unique(lab[vp[:,1]<.19]) if sum(lab==L)>20]
gg=[min(groups,key=lambda L:np.linalg.norm(vp[lab==L].mean(0)[[0,2]]-c)) for c in cs]; print('groups',gg,len(groups))
dist=np.column_stack([dijkstra(G,indices=np.flatnonzero(lab==L),min_only=True) for L in gg]);rank=np.argmin(dist,axis=1)[m]; dd=np.min(dist,axis=1)[m]
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def anatomical(upperend=.36,fullend=.19,bend_a=.185,bend_b=.285,mix=1):
 out=W.copy(); yy=p[:,1];amt=1-smooth(fullend,upperend,yy);amt*= (dd<.3)
 # protect entirely disconnected components and tail
 amt*=1-smooth(.02,.18,W[:,[ns.index('tail'),ns.index('carl_tail_mid'),ns.index('carl_tail_tip')]].sum(1))*(rank>=0) if False else 1
 # actual back R foot falsely tail: protect real tail by geodesic distance / z
 amt*=smooth(-.57,-.51,p[:,2]); amt*=mix
 val=np.zeros_like(W)
 for i,n in enumerate(ns_legs):
  mask=rank==i; f=1-smooth(bend_a,bend_b,yy[mask]);val[mask,ns.index(n)]=f;val[mask,ns.index(n.replace('lower','upper'))]=1-f
 out=out*(1-amt[:,None])+val*amt[:,None]
 return out
# native runtime algorithm (matches GDScript initial weights, no LOD)
fets=np.array([[-.056,.145,.153], [.147,.145,.068],[-.2,.145,-.36],[.037,.145,-.415]])
fdst=np.array([[-.065,.059,.114],[.143,.059,.065],[-.187,.059,-.348],[.032,.059,-.429]])
origN=len(ns);rt=np.concatenate((rest,np.tile(np.eye(4)[None],(8,1,1))),axis=0);parents=[-1]+[ns.index(g['nodes'][parent[n]]['name'])for n in s['joints'][1:]];nn=ns.copy()
for i,n in enumerate(ns_legs):
 old=ns.index(n);rt[origN+i*2,:3,3]=fets[i];rt[origN+i*2+1,:3,3]=fdst[i];rt[origN+i*2,:3,:3]=rest[old,:3,:3];rt[origN+i*2+1,:3,:3]=rest[old,:3,:3];parents.extend([old,origN+i*2]);nn+=[n.replace('lower','carpus' if i<2 else 'hock'),n.replace('lower','fetlock')]
local=rt.copy()
for i,jj in enumerate(parents):
 if jj>=0:local[i]=np.linalg.inv(rt[jj])@rt[i]
def trunc(w):
 top=np.argsort(-w,axis=1,kind='stable')[:,:4];out=np.zeros_like(w);tw=np.take_along_axis(w,top,axis=1);tw/=tw.sum(1)[:,None];np.put_along_axis(out,top,tw,axis=1);return out
def runtime(w):
 a=np.pad(w,((0,0),(0,8)));yy=p[:,1];lo=1-smooth(.126,.164,yy);ho=1-smooth(.040,.078,yy)
 for i,n in enumerate(ns_legs):
  b=ns.index(n);v=w[:,b];a[:,b]=v*(1-lo);a[:,origN+i*2]=v*lo*(1-ho);a[:,origN+i*2+1]=v*lo*ho
 gap=np.linalg.norm(p[:,None,[0,2]]-np.array(cs)[None],axis=2);which=gap.argmin(1);amount=(1-smooth(.060,.108,gap.min(1)))*(1-smooth(.024,.097,yy));a*=1-amount[:,None];a[np.arange(N),origN+which*2+1]+=amount
 return trunc(a)
def matrix(angles):
 world=local.copy()
 for i,b in enumerate(nn):
  rr=Rotation.from_rotvec((rt[i,:3,:3].T@np.array([1.,0,0]))*angles.get(b,0)).as_matrix(); world[i,:3,:3]=world[i,:3,:3]@rr
  if parents[i]>=0:world[i]=world[parents[i]]@world[i]
 return world@np.linalg.inv(rt)
pose=[]
for f in np.linspace(0,1,13):
 for kind in ['kick','flip','land']:
  angles={}
  for i,n in enumerate(ns_legs):
   if kind=='kick':arr=np.array([.91,-.39,.45,-.27])*(1 if i==2 else .82) if i>=2 else np.array([.24,-.28,.36,-.10]);arr*=f
   elif kind=='flip':
    arr=np.array([.53,-.63,.85,-.28])*np.sin(np.pi*f) if i>=2 else np.array([-.35,.68,-1.03,.36])*np.sin(np.pi*f)
    if i<2:arr+=np.array([-.26,.52,-.67,.23])*smooth(.74,1,f)
   else:arr=np.zeros(4) if i>=2 else np.array([-.26,.52,-.67,.23])*f
   angles.update(zip([n.replace('lower','upper'),n,nn[origN+i*2],nn[origN+i*2+1]],arr))
  pose.append(matrix(angles))
mat=np.array(pose);ph=np.column_stack([p,np.ones(N)]);v=np.einsum('pbxy,ny->pbnx',mat,ph)[:,:,:,:3].astype(np.float32)
def metric(w):
 rp=np.einsum('pbnx,nb->pnx',v,runtime(w));rat=np.linalg.norm(rp[:,e[:,0]]-rp[:,e[:,1]],axis=2)/l[None,:];return np.max(rat,axis=1),(rat>1.6).sum(1),rat
basemax,bc,br=metric(W);print('baseline composed',basemax.max(),bc.sum(),bc.max(), 'p99',np.quantile(br,.99))
# Weld same-weight vertices. Diffuse existing weights in connected front belly patch,
# then preserve original off-region weights and four influence limit.
from scipy.sparse import diags
wp,gi=np.unique(np.column_stack([np.round(p,6),np.round(W,6)]),axis=0,return_inverse=True); gw=wp[:,3:];gp=wp[:,:3];ge=np.unique(np.sort(gi[edges],axis=1),axis=0);ge=ge[ge[:,0]!=ge[:,1]];gl=np.maximum(np.linalg.norm(gp[ge[:,0]]-gp[ge[:,1]],axis=1),.001);r,c=ge.T;G2=coo_matrix((np.r_[gl,gl],(np.r_[r,c],np.r_[c,r])),shape=(len(wp),len(wp))).tocsr();M=coo_matrix((np.r_[1/gl,1/gl],(np.r_[r,c],np.r_[c,r])),shape=(len(wp),len(wp))).tocsr();M=diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1e-8))@M
x,y,z=gp.T; domain=(y>.245)&(y<.43)&(z>-.22)&(z<.14)
seed=np.unique(gi[e[br.max(0)>1.6]]);seed=seed[domain[seed]];dist=dijkstra(G2,indices=seed,min_only=True)
# Weld same-weight vertices. Diffuse existing weights in connected front belly patch,
# then preserve original off-region weights and four influence limit.
from scipy.sparse import diags
wp,gi=np.unique(np.column_stack([np.round(p,6),np.round(W,6)]),axis=0,return_inverse=True); gw=wp[:,3:];gp=wp[:,:3];ge=np.unique(np.sort(gi[edges],axis=1),axis=0);ge=ge[ge[:,0]!=ge[:,1]];gl=np.maximum(np.linalg.norm(gp[ge[:,0]]-gp[ge[:,1]],axis=1),.001);r,c=ge.T;G2=coo_matrix((np.r_[gl,gl],(np.r_[r,c],np.r_[c,r])),shape=(len(wp),len(wp))).tocsr();M=coo_matrix((np.r_[1/gl,1/gl],(np.r_[r,c],np.r_[c,r])),shape=(len(wp),len(wp))).tocsr();M=diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1e-8))@M
x,y,z=gp.T; domain=(y>.245)&(y<.43)&(z>-.22)&(z<.14)
seed=np.unique(gi[e[br.max(0)>1.6]]);seed=seed[domain[seed]];dist=dijkstra(G2,indices=seed,min_only=True)
mo=domain*np.clip(1-dist/.045,0,1)*.7;nw=gw.copy()
for _ in range(3):nw=nw*(1-mo[:,None])+mo[:,None]*(M@nw)
flank=trunc(nw[gi]);flank[mo[gi]==0]=W[mo[gi]==0]
mx,ct,rr=metric(flank);print('flank baseline',ct.sum(),mx.max(),ct.max())
def foot(w,top,full,amount=1,move_upper=False):
 o=w.copy();yy=p[:,1];a=(1-smooth(full,top,yy))*(dd<.25)*smooth(-.57,-.51,p[:,2])*amount
 for i,b in enumerate(ns_legs):
  rows=rank==i
  keep=[ns.index(b),ns.index(b.replace('lower','upper'))]
  lost=np.sum(o[rows][:,[k for k in range(origN) if k not in keep]],axis=1)
  for k in range(origN):
   if k not in keep:o[rows,k]*=(1-a[rows])
  o[rows,keep[0]]+=lost*a[rows]
 return trunc(o)
out=foot(flank,.27,.10,.35)
mx,ct,rr=metric(out)
print('composed',bc.sum(),ct.sum(),basemax.max(),mx.max(),bc.max(),ct.max())
for i,b in enumerate(ns[1:],1):
 for axis in range(3):
  for deg in [25,-25]:
   r=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(deg)).as_matrix();pv=rest[i,:3,3];delta=(p-pv)@r.T+pv-p
   def metric2(ww):
    pp=p+delta*ww[:,affected(b)].sum(1)[:,None];ratio=np.linalg.norm(pp[e[:,0]]-pp[e[:,1]],axis=1)/l
    return ratio.max(),sum(ratio>1.6)
   aa,bb=metric2(W),metric2(out)
   assert bb[1]<=aa[1], (b,axis,deg,aa,bb)
   if aa[1]!=bb[1] or abs(aa[0]-bb[0])>.03:print('source',b,axis,deg,aa,bb)
for i,n in enumerate(ns_legs):
 mask=(rank==i)&(p[:,1]<.14);own=[ns.index(n),ns.index(n.replace('lower','upper'))];print('foot ownership',n,mask.sum(),W[mask][:,own].sum(1).mean(),out[mask][:,own].sum(1).mean())
raw=bytearray(raw);buf=memoryview(raw)[28+struct.unpack_from("<I",raw,12)[0]:];a=A[at['JOINTS_0']];b=B[a['bufferView']];jj=np.ndarray((N,4),dtype=j.dtype,buffer=buf,offset=b.get("byteOffset",0)+a.get("byteOffset",0));a=A[at['WEIGHTS_0']];b=B[a['bufferView']];ww=np.ndarray((N,4),dtype=w.dtype,buffer=buf,offset=b.get("byteOffset",0)+a.get("byteOffset",0))
changed=np.max(abs(W-out),axis=1)>1e-6;top=np.argsort(-out[changed],axis=1,kind='stable')[:,:4];jj[changed]=top;ww[changed]=np.take_along_axis(out[changed],top,axis=1)
print('changed rows',sum(changed))
assert len(sys.argv)==3
open(sys.argv[2],'wb').write(raw)
# actual exact source transforms for repeatable source render sample
