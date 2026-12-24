import numpy as np
from scipy.sparse import coo_matrix
P='narrator_daughter_rig/';D=np.load(P+'source_data.npz');v=D['V'].astype(float);e=D['edges'];f=D['faces'];x,y,z=v.T;n=len(v)
def sm(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def g(cx,cy,cz,sx,sy,sz):
 return np.exp(-.5*(((x-cx)/sx)**2+((y-cy)/sy)**2+((z-cz)/sz)**2))
# Authentic closed source lips and painted eyebrows. Source face image raster shows lips x +/-0.030, y1.55-1.56; brows above y1.653.
face_gate=(1-sm(.085,.105,abs(x)))*sm(1.507,1.53,y)*(1-sm(1.672,1.685,y))*sm(.07,.115,z)
Deltas={}
smile=np.zeros((n,3));alert=np.zeros((n,3));quip=np.zeros((n,3))
for s in [-1,1]:
 corner=g(s*.027,1.560,.142,.012,.008,.034)*face_gate
 cheek=g(s*.043,1.576,.128,.018,.016,.035)*face_gate
 brow=g(s*.049,1.660,.129,.028,.009,.042)*face_gate
 # actual source smile already present; add restrained warm smile at corners and cheek without opening fused mouth
 smile[:,1]+=.0021*corner+.0008*cheek;smile[:,0]+=s*.00065*corner
 # mild alarm: brow lift and outer corners settle, lower lip/cheek follow naturally; do not invent mouth cavity
 alert[:,1]+=.0031*brow-.0014*corner;alert[:,0]-=s*.00040*corner
 # Intentional fourth-wall one-brow smirk, not lip-sync or open mouth.
 quip[:,1]+=(.0050*brow+.0034*corner+.0018*cheek) if s==-1 else (-.0010*brow-.0005*corner+.00035*cheek)
 quip[:,0]+=s*.00065*corner
lower=g(0.,1.548,.151,.022,.009,.025)*face_gate
alert[:,1]-=.0017*lower
# Keep actual eyelid anchors stationary. This morph will not fight separately fitted blink surfaces.
eye_anchor=(abs(x)>.019)&(abs(x)<.092)&(y>1.610)&(y<1.646)
smile[eye_anchor]=0;alert[eye_anchor]=0;quip[eye_anchor]=0
# Smooth local source displacement over welded actual mesh edges, preserving exact neutral.
length=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);rr=np.r_[e[:,0],e[:,1]];cc=np.r_[e[:,1],e[:,0]];ew=np.tile(1/np.maximum(length,.003),2)
M=coo_matrix((ew,(rr,cc)),shape=(n,n)).tocsr();den=np.asarray(M.sum(1)).ravel();M=M.multiply(1/np.maximum(den,1e-12)[:,None]).tocsr()
for nm,delta in [('smile',smile),('alert',alert),('quip',quip)]:
 orig=delta.copy()
 for k in range(4):delta=.65*orig+.35*(M@delta)
 delta*=face_gate[:,None];delta[eye_anchor]=0;delta[np.linalg.norm(delta,axis=1)<.000035]=0
 posed=v+delta;L=np.maximum(length,1.e-8);r=np.linalg.norm(posed[e[:,0]]-posed[e[:,1]],axis=1)/L
 print(nm,'changed source vertices',int(np.sum(np.linalg.norm(delta,axis=1)>0)),'max move',np.linalg.norm(delta,axis=1).max(),'edge peak',r.max(),'severe',int((r>1.6).sum()),flush=True)
 Deltas[nm]=delta.astype(np.float32)
np.savez_compressed(P+'face_expression.npz',**Deltas)
