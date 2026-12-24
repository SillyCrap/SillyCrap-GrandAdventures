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

# Individual axis gains follow measured signed-joint audit, preserving distinct head, free hand, plume, tail and rigid pole.
gains={name:1.0 for name in names}
gains.update({'chest':.16,'cape_upper':.08,'cape_middle':.15,'cape_hem':.68,'thigh.L':.34,'shin.L':.47,'thigh.R':.70,'shin.R':.82,'upper_arm.R':.63,'forearm.R':.85,'staff':0.})
feet=[]
for nm in ['foot.L','foot.R']:
 sel=np.flatnonzero(ids[np.arange(len(v)),w.argmax(1)]==names.index(nm)); low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
staffmask=np.flatnonzero((ids[np.arange(len(v)),w.argmax(1)]==names.index('staff'))&(v[:,1]<.10))
body=np.flatnonzero(np.isin(ids[np.arange(len(v)),w.argmax(1)],[names.index(x) for x in ['chest','hips','head','upper_arm.L','thigh.L','thigh.R']]))
metrics={}
def sm(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def interp(t,points):
 for i in range(len(points)-1):
  a0,y=points[i];b0,z=points[i+1]
  if t<=b0:return y+(z-y)*sm((t-a0)/(b0-a0))
 return points[-1][1]
for an in d['animations']:
 mode=an['name'];ch=an['channels'];tr=a(an['samplers'][ch[-1]['sampler']]['output']);outrots=[a(an['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
 qs=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3); nframes=len(tr)
 rel=np.array([Rotation.from_matrix(np.einsum('bij,bjk->bik',R.transpose(0,2,1),q)).as_rotvec() for q in qs]);rel*=np.array([gains[nm] for nm in names])[None,:,None]
 for f in range(nframes):
  t=f/(nframes-1);qs[f]=R@Rotation.from_rotvec(rel[f]).as_matrix()
  if mode=='attack':
   x=interp(t,[(0,0),(.24,-.4),(.57,-1),(.67,-.9),(.74,1),(.83,.6),(1,0)])
   qs[f,0]=R[0]@Rotation.from_euler('xyz',[-4*x,11*x,0],degrees=True).as_matrix()
   tr[f,2]=T[0,2]+.065*x
  if mode=='hit':
   x=interp(t,[(0,0),(.12,1),(.28,.55),(.60,0),(1,0)])
   qs[f,0]=R[0]@Rotation.from_euler('xyz',[6*x,0,-4*x],degrees=True).as_matrix()
 if mode=='defeated':
  q=qs[-1].copy();q[0]=R[0];src=skin(matrices(q,T[0]))-T[0];best=[]
  for pitch in range(-100,101,10):
   for roll in range(-100,101,10):
    if not 50<=np.hypot(pitch,roll)<=105:continue
    pp=src@Rotation.from_euler('xyz',[pitch,0,roll],degrees=True).as_matrix().T+T[0]
    low=pp[:,1].min();near=pp[body,1]-low
    best.append((float(near.min()),-int(np.sum(near<.025)),pitch,roll))
  best.sort();gap,near,pitch,roll=best[0];print('BODY REST CANDIDATE',best[:4],flush=True)
  for f in range(nframes):
   t=f/(nframes-1);x=sm((t-.10)/.70);qs[f,0]=R[0]@Rotation.from_euler('xyz',[pitch*x,0,roll*x],degrees=True).as_matrix();tr[f]=T[0]+[.02*x,0,-.04*x]
 # Root height: entire actual model floor; no shaft penetration, except source geometry min naturally zero.
 peak=0;severe=0;ground_gap=0;lift=0;rows=[];bodygap=0;bodynear=0;max_footgap=0
 for f in range(nframes):
  p0=skin(matrices(qs[f],tr[f]));tr[f,1]-=p0[:,1].min();pos=skin(matrices(qs[f],tr[f]))
  r=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L;lows=[float(pos[ft,1].min()) for ft in feet]
  floor=float(pos[:,1].min());ground_gap=max(ground_gap,abs(floor));max_footgap=max(max_footgap,min(lows));lift=max(lift,max(lows));peak=max(peak,float(r.max()));severe+=int(np.count_nonzero(r>1.6))
  bodygap=float(pos[body,1].min()-floor);bodynear=int(np.sum(pos[body,1]-floor<.025))
  rows.append([f,float(r.max()),int(np.count_nonzero(r>1.6)),lows,floor,bodygap,bodynear])
 for j,q in enumerate(outrots):q[:]=Rotation.from_matrix(qs[:,j]).as_quat()
 if mode in ('idle','walk','run','emerge'):
  tr[-1]=tr[0];qs[-1]=qs[0]
  for q in outrots:q[-1]=q[0]
 print(mode,'peak',peak,'severe',severe,'floor',ground_gap,'max min-sole height',max_footgap,'lift',lift,'terminal body',bodygap,bodynear,flush=True)
 metrics[mode]={'frames':nframes,'peak_ratio':peak,'severe_instances':severe,'max_model_floor_gap':ground_gap,'max_support_foot_gap':max_footgap,'max_paw_lift':lift,'terminal_body_floor_gap':bodygap,'terminal_body_near_floor':bodynear,'samples':rows}
 if mode=='defeated':
  pos=skin(matrices(qs[-1],tr[-1]));pick=body[pos[body,1]-pos[:,1].min()<.025];terminal_body=v[pick].tolist()
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1]);(root/'general_pom_kai_motion_metrics.json').write_text(json.dumps(metrics,indent=2))
(root/'general_pom_kai_motion_contact.json').write_text(json.dumps({'paw_points':[v[x].tolist() for x in feet],'terminal_body_contact_points':terminal_body,'edge_count':len(edges)}))
d['extras']={'motion_revision':'fitted-commander-v2','source_skin_unchanged':True};p.write_text(json.dumps(d,separators=(',',':')))
