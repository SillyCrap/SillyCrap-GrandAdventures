import numpy as np,json
from scipy.spatial import cKDTree
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/arm_local_polished.npz');v=D['v'];n=list(D['names']);ids=A['ids'];w=A['w'];B=D['rest'];idx={x:i for i,x in enumerate(n)};scale=.60;offset=np.array([0,.10,0.]);ch=B[idx['chest']];p=((v-ch[:3,3])@ch[:3,:3])*scale+offset
cape=['cape_upper_panel.R','cape_upper','cape_upper_panel.L','cape_middle_panel.R','cape_middle','cape_middle_panel.L','cape_hem_panel.R','cape_hem','cape_hem_panel.L'];ci=[idx[k] for k in cape]
def ws(group):return np.sum(np.where(np.isin(ids,group),w,0),axis=1)
cw=ws(ci);exclude=ws([idx[k] for k in n if k.startswith(('tail','staff','upper_arm','forearm','hand','finger_','claw_','grip_','plume','ear_'))])
body=(cw<.025)&(exclude<.03)&(v[:,1]>.16)&(v[:,1]<1.24)&(abs(v[:,0])<.5)
pts=p[body];tree=cKDTree(pts[:,:2]);X=np.linspace(-.292,.292,22);Y=np.linspace(-.145,.438,23);grid=[]
for y in Y:
 for x in X:
  sel=tree.query_ball_point([x,y],.027);grid.append(float(np.quantile(pts[sel,2],.12)) if len(sel)>4 else 9.)
# Actual cape surface sample; pick spatially distributed points rather than duplicate UV rows.
mask=(cw>.70)&(v[:,2]<-.13)&(v[:,1]<1.1)
xx=np.flatnonzero(mask);keys=np.round(p[xx]/.02).astype(int);_,first=np.unique(keys,axis=0,return_index=True);xx=xx[first]
lower=ci[3:];samples=[]
for i in xx:
 ww=[float(np.sum(w[i][ids[i]==k])) for k in lower]
 if sum(ww)<.15:continue
 samples.extend([*p[i].tolist(),*ww])
json.dump({'scale':scale,'offset':offset.tolist(),'cape_bones':cape,'body_grid':grid*3,'cloth_samples':samples,'source_body_points':int(body.sum()),'source_cloth_samples':len(samples)//9},open('general_tpose_rebind/heavy_native/general_cape_fit.json','w'))
print('actual dorsal cells',sum(x<8 for x in grid),'source body points',body.sum(),'cloth samples',len(samples)//9)
