import numpy as np,json
from scipy.sparse import coo_matrix
P='narrator_daughter_rig/';D=np.load(P+'source_data.npz');A=np.load(P+'fitted_weights_polished.npz');v=D['V'];x,y,z=v.T;e=D['edges'];B=json.load(open(P+'bones.json'));n=[b['name']for b in B];I=n.index('staff');N=len(n);W=np.zeros((len(v),N),np.float32);np.put_along_axis(W,A['ids'],A['w'],axis=1)
def sm(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# Independently measured straight lower shaft real source axis. Staff is visibly outside the thigh, negative Z. Preserve absolute rigidity of the exposed shaft; only attachment zone near hip blends.
cx=.43-.64*(y-.57);cz=-.077
dist=np.sqrt((x-cx)**2+(z-cz)**2)
mask=(1-sm(.038,.059,dist))*sm(.52,.552,y)*(1-sm(.87,.925,y))*sm(.185,.225,x)*(1-sm(-.025,.008,z))
mask=np.clip(mask,0,1)
W*=1-mask[:,None];W[:,I]+=mask
# Actual head crystal/horn staff above shoulder. Exclude separate hanging bell/tassel from staff override.
upper=(1-sm(-.248,-.208,x))*sm(1.635,1.69,y)*(1-sm(-.045,-.012,z))
W*=1-upper[:,None];W[:,I]+=upper
# Exact staff rigid regions only. Local soft blend at attachment; preserve prior polished source weights elsewhere.
print('staff lower strong',int(np.sum(mask>.97)),'upper strong',int(np.sum(upper>.97)),flush=True)
j=np.argpartition(W,-8,axis=1)[:,-8:];ww=np.take_along_axis(W,j,axis=1);ww/=ww.sum(1,keepdims=True);np.savez_compressed(P+'fitted_weights_staff.npz',ids=j.astype(np.uint16),w=ww.astype(np.float32),orig=A['orig'])
