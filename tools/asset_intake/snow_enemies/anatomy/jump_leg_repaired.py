import numpy as np,json,pathlib,sys
from scipy.spatial.transform import Rotation
p=pathlib.Path('general_rig_structural/expressive_v5');d=json.load(open(p/'general_pom_kai.gltf'));D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');v=D['v'];A=np.load(sys.argv[1]);ids=A['ids'];w=A['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];BI=np.linalg.inv(B);edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};N=len(names)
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
base=[];basefloor=[];gains=[];peak=[];out=[];trs=[]
for f in range(count):
 old=skin(mats(q0[f],tr0[f]));base.append(old);basefloor.append(float(old[:,1].min()))
 for g in [1.,.85,.7,.55,.4,.28,.16,.08,0]:
  q,tr=pose(f,g);pos=skin(mats(q,tr));ratio=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L;gap=min(float(pos[ft,1].min()) for ft in feet)-float(pos[:,1].min())
  if ratio.max()<1.575 and (basefloor[-1]>.015 or gap<.014):break
 gains.append(g)
print('gains',gains,flush=True)
metrics=[]
for f in range(count):
 g=min(gains[max(0,f-1):min(count,f+2)]);q,tr=pose(f,g);m=mats(q,tr);pos=skin(m);ratio=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L
 tr[1]+=basefloor[f]-float(pos[:,1].min());m=mats(q,tr);pp=skin(m);oldm=mats(q0[f],tr0[f]);k=[]
 for side in ['L','R']:
  h,j,a=[idx[z+'.'+side] for z in ['thigh','shin','foot']];vec0=m[j,:3,3]-m[h,:3,3];vec1=m[a,:3,3]-m[j,:3,3];bend=np.rad2deg(np.arccos(np.clip(vec0@vec1/(np.linalg.norm(vec0)*np.linalg.norm(vec1)),-1,1)))
  k.append({'bend':float(bend),'ankle_shift':float(np.linalg.norm(m[a,:3,3]-oldm[a,:3,3])),'hip_minus_ankle':float(m[h,1,3]-m[a,1,3])})
 metrics.append({'frame':f,'t':float(ts[f]),'gain':float(g),'peak':float(ratio.max()),'severe':int(np.sum(ratio>1.6)),'floor':float(pp[:,1].min()),'foot_gap':min(float(pp[ft,1].min()) for ft in feet)-float(pp[:,1].min()),'knees':k,'source_floor_delta':float(pp[:,1].min()-basefloor[f])});out.append(q);trs.append(tr)
 print(f,round(float(g),2),round(float(ratio.max()),3),[(round(z['bend'],1),round(z['hip_minus_ankle'],3)) for z in k],'floor',round(float(pp[:,1].min()),3),flush=True)
np.savez_compressed('general_tpose_rebind/jump_repaired.npz',Q=np.array(out),tr=np.array(trs));json.dump(metrics,open('general_tpose_rebind/jump_repaired_metrics.json','w'),indent=2)
