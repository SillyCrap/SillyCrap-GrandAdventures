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


# Conservative source-rest preserving retake for the native 19-bone Pom-Eye.
# Source mesh/index/weights/UV and all non-attack clips remain byte-identical.
assert p.name=='pom_eye.gltf'
att=next(x for x in d['animations'] if x['name']=='attack')
ch=att['channels'];trans=a(att['samplers'][ch[-1]['sampler']]['output'])
outrots=[a(att['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
Q0=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3)
Q=Q0.copy();nframe=len(trans)
def ease(u):u=np.clip(u,0.,1.);return u*u*(3-2*u)
def interp(t,keys):
 for i in range(1,len(keys)):
  a,b=keys[i-1],keys[i]
  if t<=b[0]:return b[1] if b[0]==a[0] else a[1]+(b[1]-a[1])*ease((t-a[0])/(b[0]-a[0]))
 return keys[-1][1]
def pulse(t,l,m,r):return interp(t,[(0,0),(l,0),(m,1),(r,0),(1,0)])
def pose(f,gain):
 t=f/(nframe-1);q=Q0[f].copy()
 # Entire round body rocks backward, then snaps forward at the same .48s
 # collision marker. Root rotation is rigid and support is re-fitted below.
 pitch=interp(t,[(0,0),(.105,-19),(.22,-8),(.43,17),(.52,21),(.65,8),(.83,-6),(1,0)])
 roll=interp(t,[(0,0),(.14,3),(.39,-8),(.56,8),(.75,-4),(1,0)])
 q[0]=Rotation.from_euler('xyz',[pitch,0,roll],degrees=True).as_matrix()@q[0]
 left=pulse(t,.15,.40,.56);right=pulse(t,.28,.53,.68)
 crouch=pulse(t,0,.095,.22);flick=pulse(t,.22,.40,.70)
 moves={
 'upper_paw.L':[-21*left+10*crouch,0,12*left],
 'claw.L':[-17*left,0,10*left],
 'upper_paw.R':[-22*right+10*crouch,0,-12*right],
 'claw.R':[-18*right,0,-10*right],
 'head':[-8*flick,5*(left-right),-5*(left-right)],
 'ear.L':[-12*crouch+14*flick,0,9*flick],
 'ear.R':[-12*crouch+11*flick,0,-11*flick],
 'whisker.L':[3*flick,0,7*flick],'whisker.R':[3*flick,0,-7*flick],
 'tail_base':[12*crouch-10*flick,0,3*(left-right)],
 'tail_middle':[8*crouch-12*flick,0,4*(left-right)],
 'tail_curl':[7*crouch-12*flick,0,5*(left-right)],
 'tail_tip':[6*crouch-9*flick,0,6*(left-right)]
 }
 for name,angles in moves.items():
  i=names.index(name);q[i]=q[i]@Rotation.from_euler('xyz',np.array(angles)*gain,degrees=True).as_matrix()
 return q
def check(q,t):
 p=skin(matrices(q,t));rat=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)/L
 return p,rat
gains=[]
for f in range(nframe):
 for gain in [1.,.8,.6,.4,.25,.1,0.]:
  _,r=check(pose(f,gain),trans[f])
  if r.max()<=1.585:break
 gains.append(gain)
# Erode the envelope locally to avoid snapping across frames, keep
# source pose-space limit even between discrete authored frames.
gains=[min(gains[max(0,f-1):min(nframe,f+2)]) for f in range(nframe)]
peak=0;oldpeak=0;severe=0;rows=[]
for f in range(nframe):
 src,oldr=check(Q0[f],trans[f]);oldpeak=max(oldpeak,float(oldr.max()))
 q=pose(f,gains[f]);posed,r=check(q,trans[f]);Q[f]=q
 # Retain exact baseline visible launch/landing arc at each sample.
 delta=float(src[:,1].min()-posed[:,1].min());trans[f,1]+=delta
 corrected=skin(matrices(q,trans[f]))
 floor=float(corrected[:,1].min())
 ratio=float(r.max());peak=max(peak,ratio);severe+=int(np.count_nonzero(r>1.6))
 rows.append(dict(frame=f,time=f/(nframe-1),floor=floor,prior_floor=float(src[:,1].min()),peak_ratio=ratio,gain=gains[f]))
for j,q in enumerate(outrots):q[:]=Rotation.from_matrix(Q[:,j]).as_quat()
assert severe==0 and max(abs(r['floor']-r['prior_floor']) for r in rows)<1e-5
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1])
d['extras']['motion_revision']='spring-claw-attack-v6-physical-pounce'
p.write_text(json.dumps(d,separators=(',',':')))
(root/'pom_eye_dynamic_metrics.json').write_text(json.dumps(dict(peak_ratio=peak,prior_peak=oldpeak,severe=severe,frames=nframe,gain_min=min(gains),gain_max=max(gains),samples=rows),indent=2))
print('POM_EYE_SOURCE_DYNAMIC',peak,oldpeak,severe,min(gains),max(gains),flush=True)
