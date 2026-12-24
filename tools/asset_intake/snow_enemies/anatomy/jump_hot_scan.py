import numpy as np,json,pathlib,sys
from scipy.spatial.transform import Rotation
p=pathlib.Path('general_rig_structural/expressive_v5');d=json.load(open(p/'general_pom_kai.gltf'));D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];BI=np.linalg.inv(B);edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};N=len(names)
local=np.stack([B[i] if par<0 else BI[par]@B[i] for i,par in enumerate(parents)]);T=local[:,:3,3];R=local[:,:3,:3]
raw=[(p/b['uri']).read_bytes() for b in d['buffers']]
def a(i):
 ac=d['accessors'][i];b=d['bufferViews'][ac['bufferView']];return np.frombuffer(raw[b['buffer']],dtype='<f4',count=ac['count']*{'SCALAR':1,'VEC3':3,'VEC4':4}[ac['type']],offset=b.get('byteOffset',0)+ac.get('byteOffset',0)).reshape(ac['count'],-1)
an=next(x for x in d['animations'] if x['name']=='attack');ts=a(an['samplers'][0]['input']).ravel();count=len(ts);q0=np.tile(R,(count,1,1,1));tr0=np.tile(T[0],(count,1));nmap={b:i for i,b in enumerate(d['skins'][0]['joints'])}
for ch in an['channels']:
 if ch['target']['node'] not in nmap:continue
 s=an['samplers'][ch['sampler']];val=a(s['output']);j=nmap[ch['target']['node']]
 if ch['target']['path']=='rotation':q0[:,j]=Rotation.from_quat(val).as_matrix()
 if ch['target']['path']=='translation':tr0=val
# Sparse weighted skin, exact same source transforms.
pairs=[np.where((ids==i)&(w>1e-8)) for i in range(N)]
def mats(q,tr):
 m=np.tile(np.eye(4),(N,1,1));m[:,:3,:3]=q;m[:,:3,3]=T;m[0,:3,3]=tr
 for i,par in enumerate(parents):
  if par>=0:m[i]=m[par]@m[i]
 return m
def skin(m):
 m=m@BI;out=np.zeros_like(v,dtype=np.float64)
 for i,(rr,cc) in enumerate(pairs):
  out[rr]+=(v[rr]@m[i,:3,:3].T+m[i,:3,3])*w[rr,cc,None]
 return out
def sm(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def itp(t,pts):
 for i in range(len(pts)-1):
  a,b=pts[i];c,e=pts[i+1]
  if t<=c:return b+(e-b)*sm((t-a)/(c-a))
 return pts[-1][1]
# Source anatomical sagittal axis in each local joint, not guessed Euler component.
axis={i:B[i,:3,:3].T@np.array([1.,0,0]) for i in range(N)}
dom=ids[np.arange(len(v)),w.argmax(1)];feet=[]
for side in ['L','R']:
 m=(dom==idx['foot.'+side])|np.isin(dom,[idx['toe_%d.%s'%(k,side)] for k in range(1,5)])
 sel=np.flatnonzero(m);low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
# Direct source physical crouch → push extension → one leg trailing in air → landing knee bend. Preserve existing root hop envelope and hit instant.
def pose(f,g):
 t=f/(count-1);q=q0[f].copy();tr=tr0[f].copy()
 crouch=itp(t,[(0,0),(.15,0),(.30,1),(.36,.95),(.43,0),(.66,0),(.74,.18),(.81,.84),(.95,0),(1,0)])
 launch=itp(t,[(0,0),(.31,0),(.37,.65),(.45,1),(.56,.6),(.67,.25),(.73,0),(1,0)])
 trail=itp(t,[(0,0),(.36,0),(.48,.65),(.57,1),(.68,0),(1,0)])
 for side in ['L','R']:
  # Compression bends actual thigh and shin in opposite directions; airborne extension straightens and trails.
  a=-36*crouch-4*launch + (17 if side=='L' else -19)*trail
  b=68*crouch+8*launch+(4 if side=='L' else 22)*trail
  c=-32*crouch+16*launch+(-8 if side=='L' else -16)*trail
  for nm,ang in [('thigh.',a),('shin.',b),('foot.',c)]:
   j=idx[nm+side];q[j]=q[j]@Rotation.from_rotvec(axis[j]*np.deg2rad(ang*g)).as_matrix()
  for k in range(1,5):
   j=idx['toe_%d.%s'%(k,side)];q[j]=q[j]@Rotation.from_rotvec(axis[j]*np.deg2rad((-10*launch+4*crouch)*g)).as_matrix()
 return q,tr

H=[]
for f in [7,8,9,10,11,14,16,18,23,24,25]:
 q,tr=pose(f,.75);pos=skin(mats(q,tr));r=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L;h=np.flatnonzero(r>1.56);H.extend(h.tolist());print(f,'severe',np.sum(r>1.6),'peak',r.max(),'hot',len(h),flush=True)
np.save('general_tpose_rebind/jump_hot_edges.npy',np.unique(H))
