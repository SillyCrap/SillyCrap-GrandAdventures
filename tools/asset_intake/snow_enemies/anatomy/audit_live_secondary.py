import numpy as np,json
from scipy.spatial.transform import Rotation
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/heavy_local_polished.npz');v=D['v'];ids=A['ids'];w=A['w'];n=list(D['names']);p=D['parents'];B=D['rest'];BI=np.linalg.inv(B);N=len(n);edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
F=json.load(open('general_tpose_rebind/live_secondary_native/live_native_samples.json'));order=[F['names'].index(x) for x in n];pairs=[np.where((ids==i)&(w>1e-8)) for i in range(N)]
def mats(q,t):
 m=np.tile(np.eye(4),(N,1,1));m[:,:3,:3]=Rotation.from_quat(q).as_matrix();m[:,:3,3]=t
 for i,pa in enumerate(p):
  if pa>=0:m[i]=m[pa]@m[i]
 return m@BI
def skin(M):
 out=np.zeros_like(v,dtype=np.float64)
 for i,(rr,cc) in enumerate(pairs):out[rr]+=(v[rr]@M[i,:3,:3].T+M[i,:3,3])*w[rr,cc,None]
 return out
stats={};hot=[]
for frame in F['frames']:
 q=np.array(frame['q'])[order];t=np.array(frame['tr'])[order];oq=np.array(frame['old_q'])[order];ot=np.array(frame['old_tr'])[order]
 pp=skin(mats(q,t));old=skin(mats(oq,ot));r=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L;oldr=np.linalg.norm(old[edges[:,0]]-old[edges[:,1]],axis=1)/L;h=np.flatnonzero(r>1.6);hot.extend(h.tolist());x={'role':frame['role'],'t':frame['t'],'peak':float(r.max()),'severe':int(np.sum(r>1.6)),'new_severe':int(np.sum((r>1.6)&(oldr<=1.6))),'physical_over_1cm':int(np.sum((r>1.6)&((r-1)*L>.01))),'floor_delta':float(pp[:,1].min()-old[:,1].min()),'cape':frame['cape'],'armor':frame['armor']};stats.setdefault(frame['role'],[]).append(x)
for role,rows in stats.items():print(role,'peak',max(x['peak'] for x in rows),'severe',sum(x['severe'] for x in rows),'new',sum(x['new_severe'] for x in rows),'physical',sum(x['physical_over_1cm'] for x in rows),'floor',max(abs(x['floor_delta']) for x in rows),'cape',max(x['cape'] for x in rows),flush=True)
np.save('general_tpose_rebind/live_secondary_hot_edges.npy',np.unique(hot));json.dump(stats,open('general_tpose_rebind/live_secondary_source_metrics.json','w'),indent=2)
