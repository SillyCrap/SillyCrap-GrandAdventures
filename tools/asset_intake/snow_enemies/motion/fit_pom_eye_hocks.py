# Evaluate source-space skinned triangles and scale unsafe gait excursions globally per clip.
import sys,pathlib,numpy as np,json
from scipy.spatial.transform import Rotation
p=pathlib.Path(sys.argv[1]); root=p.parent;d=json.load(open(p))
raw=[bytearray((root/b['uri']).read_bytes()) for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
v=a(0).astype(float);attrs=d['meshes'][0]['primitives'][0]['attributes'];ids=np.column_stack([a(attrs['JOINTS_0']),a(attrs['JOINTS_1'])]);w=np.column_stack([a(attrs['WEIGHTS_0']),a(attrs['WEIGHTS_1'])]).astype(float);w/=w.sum(1,keepdims=True)
bones=d['skins'][0]['joints'];names=[d['nodes'][i]['name'] for i in bones];n=len(bones);I={b:i for i,b in enumerate(bones)};parents=np.full(n,-1);T=[];R=[];S=[]
for i,b in enumerate(bones):
 nd=d['nodes'][b];T.append(nd.get('translation',[0,0,0]));R.append(nd.get('rotation',[0,0,0,1]));S.append(nd.get('scale',[1,1,1]))
 for k in nd.get('children',[]):
  if k in I:parents[I[k]]=i
T=np.array(T);R=Rotation.from_quat(R).as_matrix();S=np.array(S)
IB=a(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
def matrices(Q,tr):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=Q*S[:,None,:];m[:,:3,3]=T;m[0,:3,3]=tr
 for i,k in enumerate(parents):
  if k>=0:m[i]=m[k]@m[i]
 return m@IB
def skin(m,sel=None):
 pp=v if sel is None else v[sel];jj=ids if sel is None else ids[sel];ww=w if sel is None else w[sel]
 return np.sum((np.einsum('vkij,vj->vki',m[jj,:3,:3],pp)+m[jj,:3,3])*ww[:,:,None],axis=1)
feet=[]
for nm in ['foot.L','foot.R']:
 sel=np.flatnonzero(ids[np.arange(len(v)),w.argmax(1)]==names.index(nm)); low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
tri=a(5).reshape(-1,3);edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);edges=edges[L>.002];L=L[L>.002]



# Carl's actual measured distal pivots and skin splitting + Casey's true
# hinged hind hock template, adapted to the owner's asymmetrical round legs.
W=np.linalg.inv(IB);orig_n=n;orig_j=ids.copy();orig_w=w.copy();orig_bones=bones.copy();parents=parents.tolist();T=T.tolist();R=R.tolist();S=S.tolist();IB=IB.tolist()
def smooth(q):q=np.clip(q,0,1);return q*q*(3-2*q)
# Surveyed from actual dominant hip source geometry. The right hind leg is
# naturally more forward than left, source art intentionally asymmetrical.
centers={'L':np.array([.255,.145,.061]),'R':np.array([-.246,.148,.103])}
for side in ['L','R']:
 hip=names.index('hip.'+side);foot=names.index('foot.'+side);center=centers[side];orig_hip=d['nodes'][bones[hip]];orig_foot=d['nodes'][bones[foot]];local=(np.linalg.inv(W[hip])@np.r_[center,1.])[:3];node=len(d['nodes']);idx=len(names)
 # Insert actual hock between hip and foot while preserving old global
 # bind transforms and old local foot rotation channels exactly.
 d['nodes'].append({'name':'hock.'+side,'translation':local.tolist(),'rotation':[0,0,0,1],'scale':[1,1,1],'children':[bones[foot]]});orig_hip['children']=[node if c==bones[foot] else c for c in orig_hip['children']];orig_foot['translation']=(np.array(orig_foot['translation'])-local).tolist();T[foot]=orig_foot['translation'];parents[foot]=idx
 bones.append(node);names.append('hock.'+side);parents.append(hip);T.append(local.tolist());R.append(np.eye(3).tolist());S.append([1.,1.,1.]);global_m=W[hip].copy();global_m[:3,3]=center;IB.append(np.linalg.inv(global_m).tolist())
 f=(w*(ids==hip)).sum(1);alpha=smooth((.215-v[:,1])/.10)*smooth((v[:,2]+.055)/.14)*smooth((.38-v[:,2])/.12)
 amount=f*alpha
 # Weighted shin can bend independently; when neutral exactly inherits
 # original hip skin motion, not foot (preserve old gait and other clips).
 rows=np.flatnonzero(amount>1e-6)
 for i in rows:
  loc=np.flatnonzero((ids[i]==hip)&(w[i]>0))[0];w[i,loc]-=amount[i];ids[i,5]=idx;w[i,5]=amount[i]
 print(side,'survey center',center,'skin rows',len(rows),'strong',int((amount>.35).sum()),flush=True)
parents=np.array(parents);T=np.array(T);R=np.array(R);S=np.array(S);IB=np.array(IB);n=len(names);W=np.linalg.inv(IB)
# Existing recursion evaluated by parent hierarchy, not bone-index sort:
# inserted hocks follow the old foot in glTF joint index ordering.
def worldmat(Q,tr):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=Q*S[:,None,:];m[:,:3,3]=T;m[0,:3,3]=tr;done=set()
 def step(i):
  if i in done:return
  k=parents[i]
  if k>=0:step(k);m[i]=m[k]@m[i]
  done.add(i)
 for i in range(n):step(i)
 return m
def matrices(Q,tr):return worldmat(Q,tr)@IB
origpose=skin(matrices(R,T[0]));print('neutral source max position delta',np.max(np.abs(origpose-v)),flush=True)
for h in [n-2,n-1]:
 ax=W[h,:3,:3].T@np.array([1.,0.,0.]);
 for deg in [-30,-20,-10,10,20,30]:
  q=R.copy();q[h]=R[h]@Rotation.from_rotvec(ax*np.deg2rad(deg)).as_matrix();pp=skin(matrices(q,T[0]));rat=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L;print(names[h],deg,rat.max(),int((rat>1.6).sum()),flush=True)
# Write exact standard small skin buffers; keep old geometry and motion,
# do not substitute a new mesh. All previous source accessor data retained.
for block in range(2):
 buf=len(d['buffers']);bytes_out=bytearray()
 def append_accessor(data,ctype,typ,target=None):
  while len(bytes_out)%4:bytes_out.append(0)
  off=len(bytes_out);data=np.ascontiguousarray(data);bytes_out.extend(data.tobytes());view={'buffer':buf,'byteOffset':off,'byteLength':data.nbytes};
  if target:view['target']=target
  vis=len(d['bufferViews']);d['bufferViews'].append(view);acc=len(d['accessors']);d['accessors'].append({'bufferView':vis,'componentType':ctype,'count':len(data),'type':typ});return acc
 attrs['JOINTS_'+str(block)]=append_accessor(ids[:,block*4:(block+1)*4].astype('u1'),5121,'VEC4',34962);attrs['WEIGHTS_'+str(block)]=append_accessor(w[:,block*4:(block+1)*4].astype('<f4'),5126,'VEC4',34962)
 if block==1:d['skins'][0]['inverseBindMatrices']=append_accessor(IB.astype('<f4').transpose(0,2,1).reshape(-1,16),5126,'MAT4')
 name=f'pom_eye_hock_skin_{block:02}.bin';(root/name).write_bytes(bytes_out);d['buffers'].append({'uri':name,'byteLength':len(bytes_out)})
d['skins'][0]['joints']=bones;d['extras']['hock_anatomy']='actual asymmetrical measured hocks, distal hip influence split preserving neutral source';p.write_text(json.dumps(d,separators=(',',':')))
