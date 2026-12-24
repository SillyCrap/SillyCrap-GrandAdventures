import numpy as np,json,pathlib,sys
from scipy.spatial.transform import Rotation
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/heavy_local_polished.npz');v=D['v'];ids=A['ids'];w=A['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];BI=np.linalg.inv(B);edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};N=len(names)
F=json.load(open('general_tpose_rebind/heavy_native/heavy_bake_cloth_supported.json'));reorder=[F['names'].index(n) for n in names];rows=F['frames'];q=np.array([x['q'] for x in rows])[:,reorder];tr=np.array([x['tr'] for x in rows])[:,reorder];oldq=np.array([x['old_q'] for x in rows])[:,reorder];oldt=np.array([x['old_tr'] for x in rows])[:,reorder]
pairs=[np.where((ids==i)&(w>1e-8)) for i in range(N)]
def mats(q,t):
 m=np.tile(np.eye(4),(N,1,1));m[:,:3,:3]=Rotation.from_quat(q).as_matrix();m[:,:3,3]=t
 for i,pa in enumerate(parents):
  if pa>=0:m[i]=m[pa]@m[i]
 return m@BI
def skin(m):
 out=np.zeros_like(v,dtype=np.float64)
 for i,(rr,cc) in enumerate(pairs):out[rr]+=(v[rr]@m[i,:3,:3].T+m[i,:3,3])*w[rr,cc,None]
 return out
dom=ids[np.arange(len(v)),w.argmax(1)];feet=[]
for side in ['L','R']:
 m=(dom==idx['foot.'+side])|np.isin(dom,[idx['toe_%d.%s'%(k,side)] for k in range(1,5)])
 sel=np.flatnonzero(m);feet.append(sel[np.argsort(v[sel,1])[:400]])

from scipy.spatial.transform import Slerp
source=json.load(open('general_tpose_rebind/heavy_template_metrics.json'))
for i,m in enumerate(source):tr[i,idx['root'],1]+=max(0.,m['oldfloor'])-m['floor']
peak=0.;severe=0;floor=0.;supportgap=0.;metrics=[]
for i in range(len(q)-1):
 qq=np.stack([Slerp([0,1],Rotation.from_quat(q[i:i+2,j]))(.5).as_quat() for j in range(N)]);tt=(tr[i]+tr[i+1])*.5;pp=skin(mats(qq,tt));r=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L;low=float(pp[:,1].min());sup=min(float(pp[f,1].min()) for f in feet);peak=max(peak,float(r.max()));severe+=int(np.sum(r>1.6));floor=min(floor,low);supportgap=max(supportgap,sup-low if low<.015 else 0.);metrics.append({'mid_frame':i+.5,'peak':float(r.max()),'severe':int(np.sum(r>1.6)),'floor':low,'support_gap':sup-low})
print('continuous source 60 midframes peak',peak,'severe',severe,'minfloor',floor,'ground support gap',supportgap,flush=True);json.dump(metrics,open('general_tpose_rebind/heavy_midpoint_metrics.json','w'),indent=2)
