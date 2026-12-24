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
metrics=json.load(open(root/'pom_eye_motion_metrics.json'))
for an in d['animations']:
 mode=an['name']
 if mode!='emerge':continue
 ch=an['channels'];tr=a(an['samplers'][ch[-1]['sampler']]['output']);outrots=[a(an['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
 qs=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3); nframes=len(tr)
 rel=np.array([Rotation.from_matrix(np.einsum('bij,bjk->bik',R.transpose(0,2,1),q)).as_rotvec() for q in qs])
 gain=.7
 if mode=='emerge':
  rel*=gain
  for f in range(nframes):
   qs[f]=R@Rotation.from_rotvec(rel[f]).as_matrix()
   lo=min(float(skin(matrices(qs[f],tr[f]),ft)[:,1].min()) for ft in feet);tr[f,1]-=lo
  for j,q in enumerate(outrots):q[:]=Rotation.from_matrix(qs[:,j]).as_quat()
  # exact seamless gait across stride
  tr[-1]=tr[0];qs[-1]=qs[0]
  for q in outrots:q[-1]=q[0]
 peak=0;severe=0;ground_gap=0;lift=0;rows=[]
 for f in range(nframes):
  pos=skin(matrices(qs[f],tr[f]));r=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L
  lows=[float(pos[ft,1].min()) for ft in feet]
  peak=max(peak,float(r.max()));severe+=int(np.count_nonzero(r>1.6));ground_gap=max(ground_gap,abs(min(lows)));lift=max(lift,max(lows));rows.append([f,float(r.max()),int(np.count_nonzero(r>1.6)),lows])
 print(mode,gain,'peak',peak,'severe',severe,'ground',ground_gap,'lift',lift,flush=True)
 metrics[mode]={'frames':nframes,'gain':gain,'peak_ratio':peak,'severe_instances':severe,'max_support_floor_gap':ground_gap,'max_other_foot_lift':lift,'samples':rows}
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1]);(root/'pom_eye_motion_metrics.json').write_text(json.dumps(metrics,indent=2))
