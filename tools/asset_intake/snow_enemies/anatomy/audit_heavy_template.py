import numpy as np,json,pathlib,sys
from scipy.spatial.transform import Rotation
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load(sys.argv[1] if len(sys.argv)>1 else 'general_tpose_rebind/arm_local_polished.npz');v=D['v'];ids=A['ids'];w=A['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];BI=np.linalg.inv(B);edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};N=len(names)
F=json.load(open(sys.argv[2] if len(sys.argv)>2 else 'general_tpose_rebind/heavy_native/heavy_bake.json'));reorder=[F['names'].index(n) for n in names];rows=F['frames'];q=np.array([x['q'] for x in rows])[:,reorder];tr=np.array([x['tr'] for x in rows])[:,reorder];oldq=np.array([x['old_q'] for x in rows])[:,reorder];oldt=np.array([x['old_tr'] for x in rows])[:,reorder]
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
H=[];metrics=[]
for i in range(len(rows)):
 pos=skin(mats(q[i],tr[i]));base=skin(mats(oldq[i],oldt[i]));r=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L;hot=np.flatnonzero(r>1.55);H.extend(hot.tolist());low=float(pos[:,1].min());oldfloor=float(base[:,1].min());support=min(float(pos[f,1].min()) for f in feet)
 metrics.append({'frame':i,'t':rows[i]['time'],'knee':rows[i]['knee'],'hip_dip':rows[i]['pelvis_dip'],'source_peak':float(r.max()),'severe':int(np.sum(r>1.6)),'physical_over_1cm':int(np.sum((r>1.6)&((r-1)*L>.01))),'floor':low,'support':support,'oldfloor':oldfloor,'grip_error':rows[i]['grip_error']})
 if i%6==0:print(i,metrics[-1],flush=True)
np.save('general_tpose_rebind/heavy_hot_edges.npy',np.unique(H));json.dump(metrics,open('general_tpose_rebind/heavy_template_metrics.json','w'),indent=2)
