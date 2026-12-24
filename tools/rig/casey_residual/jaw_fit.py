"""Fit playable Casey's actual original NPC lower-jaw anatomy by exact source
vertex position/normal match. Keep 77 prior binds and all assets/clips intact,
append one genuine head-child jaw. Every changed skin row transfers only its
existing head authority into the fitted jaw. No rebuilt/invented mouth."""
import sys,struct,json,hashlib,copy
from pathlib import Path
from collections import defaultdict
import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial.transform import Rotation
def load(path):
 raw=Path(path).read_bytes();ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=raw[28+ln:];A=g['accessors'];B=g['bufferViews']
 def read(i):
  a=A[i];v=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize)).copy()
 sk=g['skins'][0];names=[g['nodes'][n]['name'] for n in sk['joints']];ib=read(sk['inverseBindMatrices']);R=np.linalg.inv(ib.reshape(-1,4,4).transpose(0,2,1))
 pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];p=read(at['POSITION']);n=read(at['NORMAL']);f=read(pr['indices']).reshape(-1,3);w=np.zeros((len(p),len(names)))
 for slot in [0,1]:
  if f'JOINTS_{slot}' not in at:continue
  j=read(at[f'JOINTS_{slot}']);v=read(at[f'WEIGHTS_{slot}'])
  for k in range(4):np.add.at(w,(np.arange(len(p)),j[:,k]),v[:,k])
 return g,buf,read,names,ib,R,p,n,f,w
for path,expected in [(sys.argv[1],"fc4a2ec8bb92ff78deec2b17346d996369ad2d26"),(sys.argv[2],"1473d9a6021c2642ec53651644c08d45f64986fb")]:
 raw=Path(path).read_bytes();assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()==expected
stock,_,sr,sn,sib,sR,q,qn,sf,sw=load(sys.argv[1])
g,buf,read,ns,ib,R,p,n,f,w=load(sys.argv[2]);assert len(ns)==77
assert np.array_equal(sR[sn.index('head')],R[ns.index('head')])
sk=g['skins'][0];sks=stock['skins'][0];sj=sn.index('casey_npc_jaw');sh=sn.index('head');h=ns.index('head')
ratio=sw[:,sj]/np.maximum(sw[:,sj]+sw[:,sh],1e-8)
d,i=cKDTree(q).query(p,k=8);dots=np.einsum('ijk,ik->ij',qn[i],n);score=d+.0001*np.maximum(0,1-dots);best=score.argmin(1);ii=i[np.arange(len(p)),best];dd=d[np.arange(len(p)),best];matched=(dd<.00010)&(dots[np.arange(len(p)),best]>.95)
r=np.where(matched,ratio[ii],0.)
# All actual matched lower jaw geometric positions: use same ratio for
# coincident same-normal rows even across UV seams, keeping unrelated
# source mouth/head weights on independent shells untouched.
_,idx=np.unique(np.round(p,5),axis=0,return_inverse=True);gr=defaultdict(list)
for a,k in enumerate(idx):gr[k].append(a)
for ids in gr.values():
 if not np.any(r[ids]>.001):continue
 # Only local source actual jaw shape support; all hair/tack/facial
 # surfaces outside fitted stock vertex neighborhood remain fixed.
 if np.any(~matched[ids]):r[ids]=0.;continue
 # conservative same source geometric point; if stock weight mismatch,
 # choose median of actual source rows, avoid artificial seam opening.
 r[ids]=np.median(r[ids])
# Pin exact actual native upper incisor and muzzle boundary in the
# original fused source. The older stock NPC jaw had soft upper-tooth
# leakage, so do not blindly reproduce it. Use same-source physical graph
# distance to blend lower jaw support away from this pinned boundary.
# Exact source triangle IDs selected in the native front camera/depth
# review (teeth_fit.py); stable for this specific authorized source.
upper_tri=[2996,3445,3494,1991,3296,2281,2678,3772,1982,3803,3909,3812,4037,3724,3417,3940,3698,1608,3397,1976,1646]
pin=np.isin(idx,idx[np.unique(f[upper_tri])])
# Preserve visible upper muzzle and snout geometry; only actual lower
# jaw and nearby cheek hinge retain source articulation authority.
pin=pin|((p[:,1]>=.625)&(p[:,2]>.53))
pin=np.isin(idx,idx[pin])
gg,gi=np.unique(idx,return_inverse=True);gp=np.zeros((len(gg),3));np.add.at(gp,gi,p);gp/=np.bincount(gi)[:,None]
eg=np.unique(np.sort(gi[np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]])],1),axis=0);eg=eg[eg[:,0]!=eg[:,1]];gl=np.maximum(np.linalg.norm(gp[eg[:,0]]-gp[eg[:,1]],axis=1),.0001);u,v=eg.T
G=coo_matrix((np.r_[gl,gl],(np.r_[u,v],np.r_[v,u])),shape=(len(gg),len(gg))).tocsr()
distance=dijkstra(G,indices=np.unique(gi[pin]),min_only=True)[gi]
t=np.clip(distance/.025,0,1);r*=t*t*(3-2*t);r[pin]=0
r[r<.001]=0
print('exact upper tooth and upper muzzle pinned source rows',pin.sum(), 'remaining fitted',np.sum(r>.001))
# Only transfer within known source actual jaw mask; no arbitrary scale.
out=np.zeros((len(w),len(ns)+1));out[:,:len(ns)]=w
move=w[:,h]*r;out[:,h]-=move;out[:,-1]=move
changed=move>1e-7
assert np.array_equal(out[:,[i for i in range(len(ns)) if i!=h]],w[:,[i for i in range(len(ns)) if i!=h]])
assert max(abs(out.sum(1)-1))<.00002
print('stock lower source match',changed.sum(),'max match metres',dd[changed].max(),'changed/rest',p[changed].min(0),p[changed].max(0),'max jaw weight',move.max())
# Probe true jaw articulation around source local lateral pivot; current
# expressed base open mouth remains the rest pose.
edges=np.unique(np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1),axis=0);l=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1);edges=edges[(l>.001)&changed[edges].any(1)];l=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)
pivot=sR[sj,:3,3];u,v=edges.T
pairs=np.array([(a,b) for ids in gr.values() for a in ids for b in ids if a<b and n[a]@n[b]>.95 and (changed[a] or changed[b])]);pu,pv=pairs.T
for angle in [-16,-12,-8,-5,5,8,12,16]:
 rot=Rotation.from_rotvec(np.array([np.deg2rad(angle),0,0])).as_matrix();delta=(p-pivot)@rot.T+pivot-p;pose=p+delta*move[:,None];ra=np.linalg.norm(pose[u]-pose[v],axis=1)/l
 sep=np.linalg.norm(pose[pu]-pose[pv],axis=1)
 print(angle,'actual jaw max move',np.linalg.norm(pose-p,axis=1).max(),'max ratio',ra.max(),'high',sum(ra>1.6),'physical',sum((ra>1.6)&((ra-1)*l>.01)),'pair peak',sep.max(),'opened',sum(sep>.001))
# Add new native bone and exactly existing reference inverse bind, preserving
# original skin node list and arrays as original prefix.
node=copy.deepcopy(stock['nodes'][sks['joints'][sj]]);node['name']='casey_playable_jaw';node['extras']={'source':'Exact actual Casey NPC lower-jaw bind and matched original geometry','character':'Casey','role':'independent jaw, source default open grin'};ni=len(g['nodes']);g['nodes'].append(node);g['nodes'][sk['joints'][h]].setdefault('children',[]).append(ni);sk['joints'].append(ni)
B=g['bufferViews'];A=g['accessors'];bb=bytearray(buf)
def add(v,comp,typ,target=None):
 v=np.ascontiguousarray(v.astype('<u2' if comp==5123 else '<f4'));bb.extend(b'\0'*(-len(bb)%4));o=len(bb);bb.extend(v.tobytes());vi=len(B);B.append(dict(buffer=0,byteOffset=o,byteLength=v.nbytes))
 if target:B[-1]['target']=target
 i=len(A);A.append(dict(bufferView=vi,byteOffset=0,componentType=comp,count=len(v),type=typ));return i
sk['inverseBindMatrices']=add(np.concatenate([ib,sib[sj:sj+1]],0),5126,'MAT4')
pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];j0=np.concatenate([read(at['JOINTS_0']),read(at['JOINTS_1'])],axis=1);w0=np.concatenate([read(at['WEIGHTS_0']),read(at['WEIGHTS_1'])],axis=1)
assert max((out[changed]>1e-8).sum(1))<=8,'too many weights: do not truncate'
top=np.argsort(-out[changed],axis=1,kind='stable')[:,:8];val=np.take_along_axis(out[changed],top,axis=1);j0[changed]=top;w0[changed]=val/val.sum(1)[:,None]
for k in range(2):
 at[f'JOINTS_{k}']=add(j0[:,k*4:k*4+4],5123,'VEC4',34962);at[f'WEIGHTS_{k}']=add(w0[:,k*4:k*4+4],5126,'VEC4',34962)
# Probe preview only; actual runtime acting is supplied separately once native
# range is visually verified. Do not alter the existing nine authored clips.
g['buffers'][0]['byteLength']=len(bb);js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4);bb.extend(b'\0'*(-len(bb)%4));result=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(bb))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bb),b'BIN\0')+bb
Path(sys.argv[3]).write_bytes(result)
np.savez_compressed('jaw_source_fit.npz',match=dd,ratio=r,active=changed,vertex=p,weights=move)
