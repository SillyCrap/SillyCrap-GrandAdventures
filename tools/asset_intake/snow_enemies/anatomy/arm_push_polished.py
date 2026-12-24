import numpy as np,json,pathlib
from scipy.spatial.transform import Rotation
p=pathlib.Path('general_rig_structural/expressive_v5');d=json.load(open(p/'general_pom_kai.gltf'));D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');v=D['v'];A=np.load('general_tpose_rebind/arm_local_polished.npz');ids=A['ids'];w=A['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];BI=np.linalg.inv(B);edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};N=len(names)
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

M=np.load('general_tpose_rebind/jump_repaired.npz');q0=M['Q'];tr0=M['tr'];Nrest=np.load('general_tpose_rebind/weights_neutral_polished.npz')['N'];NI=np.linalg.inv(Nrest);NL=np.stack([Nrest[i] if pa<0 else NI[pa]@Nrest[i] for i,pa in enumerate(parents)]);arms=[idx[k] for k in ['upper_arm.L','forearm.L','hand.L']]
def pose(f,g):
 t=f/(count-1);q=q0[f].copy();tr=tr0[f].copy();f0=itp(t,[(0,0),(.10,.50),(.22,1),(.34,.90),(.47,.32),(.58,.12),(.74,0),(.85,0),(1,0)])
 for j in arms:
  delta=Rotation.from_matrix(q[j].T@NL[j,:3,:3]).as_rotvec();q[j]=q[j]@Rotation.from_rotvec(delta*f0*g).as_matrix()
 return q,tr

hand=np.flatnonzero((v[:,0]>.43)&(v[:,1]>.90)&(v[:,1]<1.16)&(v[:,2]>.34));gain=[];base=[]
for f in range(count):
 old=skin(mats(q0[f],tr0[f]));base.append(old[hand].mean(0));
 for g in [1.,.85,.7,.55,.4,.28,.16,.08,0]:
  q,tr=pose(f,g);pp=skin(mats(q,tr));r=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L
  if r.max()<1.575 or g==0:break
 gain.append(g)
print('gains',gain,flush=True);Q=[];metrics=[]
for f in range(count):
 g=min(gain[max(0,f-1):min(count,f+2)]);q,tr=pose(f,g);pp=skin(mats(q,tr));r=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L;disp=np.linalg.norm(pp[hand].mean(0)-base[f]);metrics.append({'frame':f,'gain':float(g),'peak':float(r.max()),'severe':int(np.sum(r>1.6)),'hand_added_travel':float(disp),'floor':float(pp[:,1].min())});Q.append(q);print(f,round(g,2),round(r.max(),3),round(disp,3),flush=True)
np.savez_compressed('general_tpose_rebind/arm_push_polished.npz',Q=np.array(Q),tr=tr0);json.dump(metrics,open('general_tpose_rebind/arm_push_polished_metrics.json','w'),indent=2)
