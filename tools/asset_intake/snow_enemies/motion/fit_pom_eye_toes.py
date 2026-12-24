# Evaluate source-space skinned triangles and scale unsafe gait excursions globally per clip.
import sys,pathlib,numpy as np,json
from scipy.spatial.transform import Rotation
p=pathlib.Path(sys.argv[1]); root=p.parent;d=json.load(open(p))
raw=[bytearray((root/b['uri']).read_bytes()) for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
v=a(0).astype(float);ids=a(3);w=a(4).astype(float);w/=w.sum(1,keepdims=True)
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



# Individually fitted toe hinge: owner source foot surface has real long
# sculpted toes and enough spare skin slots. Existing hip/foot rest poses,
# all geometry/texture and source associated limb poses remain unchanged.
W=np.linalg.inv(IB);old_n=n;oldids=ids.copy();oldw=w.copy();ids=np.pad(ids,((0,0),(0,4)));w=np.pad(w,((0,0),(0,4)))
def smooth(x):x=np.clip(x,0.,1.);return x*x*(3-2*x)
parents=parents.tolist();T=T.tolist();R=R.tolist();S=S.tolist();IB=IB.tolist();oldbones=bones.copy()
newnodes=[];changed=[]
for side,sgn in [('L',1),('R',-1)]:
 parent=names.index('foot.'+side);old_node=bones[parent]
 # Use actual longitudinal toe hinge at approx y .06 and z .38, above
 # the native front sole, medial to the source foot outer claw tips.
 center=np.array([.258*sgn,.066,.365]);offset=np.linalg.inv(W[parent])@np.r_[center,1.];local=offset[:3]
 node=len(d['nodes']);newnodes.append(node);d['nodes'].append({'name':'toe.'+side,'translation':local.tolist(),'rotation':[0,0,0,1],'scale':[1,1,1]});d['nodes'][old_node].setdefault('children',[]).append(node);bones.append(node);names.append('toe.'+side);idx=len(names)-1
 parents.append(parent);T.append(local.tolist());R.append(np.eye(3).tolist());S.append([1.,1.,1.]);global_m=W[parent].copy();global_m[:3,3]=center;IB.append(np.linalg.inv(global_m).tolist())
 f=(w*(ids==parent)).sum(1)
 # Toe core under the forward source paw only. Influence ramps across
 # 10 cm longitudinal front and 10cm height, excludes upper/front claws.
 alpha=smooth((v[:,2]-.31)/.105)*smooth((.19-v[:,1])/.115)*smooth((sgn*v[:,0]-.10)/.075)
 amount=f*alpha
 rows=np.flatnonzero(amount>.000001)
 for i in rows:
  a=float(amount[i]);loc=np.flatnonzero(ids[i,:4]==parent)[0];w[i,loc]-=a;ids[i,4]=idx;w[i,4]=a;changed.append(i)
parents=np.array(parents);T=np.array(T);R=np.array(R);S=np.array(S);IB=np.array(IB);n=len(names);W=np.linalg.inv(IB)
# Original rest matrices and geometry exact. Pure toe source articulation
# tests preserve all original skin and compare weighted real toe surface.
print('controls',n,'changed weight rows',len(changed),flush=True)
q0=R.copy();origpose=skin(matrices(q0,T[0]));
for i in range(old_n,n):
 side=names[i][-1];sel=np.flatnonzero((w*(ids==i)).sum(1)>.45);tip=sel[np.argsort(v[sel,2])[-250:]];print(names[i],'fitted vertices',len(sel),'bounds',v[sel].min(0),v[sel].max(0),flush=True)
 axis=W[i,:3,:3].T@np.array([1.,0.,0.]);
 for sign in [-1,1]:
  for deg in [10,15,22,30,40]:
   q=R.copy();q[i]=R[i]@Rotation.from_rotvec(axis*np.deg2rad(sign*deg)).as_matrix();pp=skin(matrices(q,T[0]));rat=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L;print(sign*deg,'peak',rat.max(),'severe',int((rat>1.6).sum()),'tip delta',(pp[tip].mean(0)-origpose[tip].mean(0)).round(4),flush=True)
# Keep exact original buffers; new skin + inverse bind in standard external
# buffer, no generic reconstruct-at-runtime or source artwork change.
bytes_out=bytearray();buf=len(d['buffers']);
def append_accessor(data,ctype,typ,target=None):
 while len(bytes_out)%4:bytes_out.append(0)
 off=len(bytes_out);data=np.ascontiguousarray(data);bytes_out.extend(data.tobytes());view={'buffer':buf,'byteOffset':off,'byteLength':data.nbytes};
 if target:view['target']=target
 vis=len(d['bufferViews']);d['bufferViews'].append(view);acc=len(d['accessors']);d['accessors'].append({'bufferView':vis,'componentType':ctype,'count':len(data),'type':typ});return acc
j=append_accessor(ids[:,:4].astype('u1'),5121,'VEC4',34962);wacc=append_accessor(w[:,:4].astype('<f4'),5126,'VEC4',34962);j2=append_accessor(ids[:,4:].astype('u1'),5121,'VEC4',34962);w2=append_accessor(w[:,4:].astype('<f4'),5126,'VEC4',34962);ib=append_accessor(IB.astype('<f4').transpose(0,2,1).reshape(-1,16),5126,'MAT4')
d['meshes'][0]['primitives'][0]['attributes']['JOINTS_0']=j;d['meshes'][0]['primitives'][0]['attributes']['WEIGHTS_0']=wacc;d['meshes'][0]['primitives'][0]['attributes']['JOINTS_1']=j2;d['meshes'][0]['primitives'][0]['attributes']['WEIGHTS_1']=w2;d['skins'][0]['inverseBindMatrices']=ib;d['skins'][0]['joints']=bones
# Source motion tool will append actual toe action tracks and preserve the
# original idle/walk/run/hit/defeated roles when toe poses remain at rest.
(root/'pom_eye_toe_skin.bin').write_bytes(bytes_out);d['buffers'].append({'uri':'pom_eye_toe_skin.bin','byteLength':len(bytes_out)});d['extras']['toe_hinge_fitted']='bilateral-source-paw-toe-controls';p.write_text(json.dumps(d,separators=(',',':')))
