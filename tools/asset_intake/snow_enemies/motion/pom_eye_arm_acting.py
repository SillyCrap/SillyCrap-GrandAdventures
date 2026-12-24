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



# Authentic role-specific independent arms, preserving source root and all
# non-arm motion tracks, actual existing claw-out and defeat clips.
dom=ids[np.arange(len(v)),w.argmax(1)]
tip={}
for side in ['L','R']:
 sel=np.flatnonzero(dom==names.index('claw.'+side))
 tip[side]=sel[np.argsort(v[sel,2])[-300:]]
arms=[names.index(x) for x in ['upper_paw.L','claw.L','upper_paw.R','claw.R']]
def ease(u):u=np.clip(u,0.,1.);return u*u*(3-2*u)
def interp(t,points):
 for i in range(1,len(points)):
  a,b=points[i-1],points[i]
  if t<=b[0]:return b[1] if b[0]==a[0] else a[1]+(b[1]-a[1])*ease((t-a[0])/(b[0]-a[0]))
 return points[-1][1]
def pulse(t,l,m,r):return interp(t,[(0,0),(l,0),(m,1),(r,0),(1,0)])
def arm_add(mode,t):
 # Local Z rotates the actual left/right fitted paw toward high-forward
 # reach without unsafe shoulder shear. Opposite-side Z signs are real
 # mirrored anatomy, not generic copied limb rotations.
 if mode=='idle':
  l=pulse(t,.06,.22,.43);r=pulse(t,.49,.70,.93)
  return [[0.,1*l,6*l],[-5*l,2*l,26*l],[0.,-1*r,-6*r],[-5*r,-2*r,-20*r]]
 if mode in ['walk','run']:
  s=np.sin(t*2*np.pi*(2 if mode=='run' else 1));amp=1. if mode=='walk' else 1.45
  left=max(0,s);right=max(0,-s);low=max(0,-s);other=max(0,s)
  return [[0.,0,amp*4*left],[-4*amp*s,0,amp*(14*left-4*low)],[0.,0,-amp*4*right],[4*amp*s,0,amp*(-12*right+5*other)]]
 if mode=='attack':
  lh=pulse(t,.02,.22,.42);ls=pulse(t,.30,.44,.57)
  rh=pulse(t,.25,.43,.61);rs=pulse(t,.49,.59,.76)
  return [[0.,2*lh,7*lh],[-6*lh+7*ls,1*lh,27*lh-8*ls],[0.,-2*rh,-7*rh],[6*rh-7*rs,-1*rh,-24*rh+9*rs]]
 if mode=='hit':
  both=pulse(t,0,.16,.45);lf=pulse(t,.22,.38,.60);rf=pulse(t,.34,.52,.77)
  return [[0.,0,5*both],[-6*lf,0,21*both+7*lf],[0.,0,-5*both],[5*rf,0,-19*both-6*rf]]
 raise ValueError(mode)
def check(q,rt):
 p0=skin(matrices(q,rt));rat=np.linalg.norm(p0[edges[:,0]]-p0[edges[:,1]],axis=1)/L
 return p0,rat
audit={}
for clip in d['animations']:
 mode=clip['name']
 if mode not in ('idle','walk','run','attack','hit'):continue
 track={d['nodes'][c['target']['node']]['name']:c for c in clip['channels'] if c['target']['path']=='rotation'}
 trs=next(c for c in clip['channels'] if c['target']['path']=='translation')
 ts=a(clip['samplers'][trs['sampler']]['input']);root_trans=a(clip['samplers'][trs['sampler']]['output'])
 out=[a(clip['samplers'][track[nm]['sampler']]['output']) for nm in names]
 Q0=np.array([Rotation.from_quat(q).as_matrix() for q in out]).transpose(1,0,2,3);frames=len(Q0);gains=[];baselines=[]
 def pose(f,gain):
  q=Q0[f].copy();delt=arm_add(mode,f/(frames-1))
  for i,add in zip(arms,delt):q[i]=q[i]@Rotation.from_euler('xyz',np.array(add)*gain,degrees=True).as_matrix()
  return q
 for f in range(frames):
  baseline,oldrat=check(Q0[f],root_trans[f]);baselines.append((float(baseline[:,1].min()),{side:baseline[tip[side]].mean(0) for side in tip},float(oldrat.max())))
  for gain in [1.,.85,.7,.55,.4,.25,.1,0.]:
   pp,rat=check(pose(f,gain),root_trans[f])
   if rat.max()<=max(1.587,baselines[-1][2]+1e-6) and abs(pp[:,1].min()-baselines[-1][0])<.0045:break
  gains.append(gain)
 smooth=[min(gains[max(0,f-1):min(frames,f+2)]) for f in range(frames)]
 peak=0.;severe=0;delta={"L":0.,"R":0.};rows=[]
 for f in range(frames):
  q=pose(f,smooth[f]);pp,rat=check(q,root_trans[f])
  if rat.max()>1.6 or abs(pp[:,1].min()-baselines[f][0])>.0045:
   q=Q0[f];pp,rat=check(q,root_trans[f]);smooth[f]=0.
  for i in arms:out[i][f]=Rotation.from_matrix(q[i]).as_quat()
  ds={side:float(np.linalg.norm(pp[tip[side]].mean(0)-baselines[f][1][side])) for side in tip}
  for side in tip:delta[side]=max(delta[side],ds[side])
  peak=max(peak,float(rat.max()));severe+=int(np.count_nonzero(rat>1.6))
  rows.append(dict(frame=f,gain=smooth[f],peak=float(rat.max()),claw_delta=ds))
 assert severe==0
 audit[mode]=dict(frame_count=frames,peak=peak,severe=severe,largest_extra_actual_claw_motion=delta,samples=rows)
 print(mode,'peak',peak,'severe',severe,'actual extra motion',delta,'gains',min(smooth),max(smooth),flush=True)
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1])
d['extras']['arm_acting_revision']='role-distinct-independent-local-paw-rakes'
p.write_text(json.dumps(d,separators=(',',':')))
(root/'pom_eye_arm_acting_metrics.json').write_text(json.dumps(audit,indent=2))
