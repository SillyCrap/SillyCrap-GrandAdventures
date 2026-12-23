"""Preserve exact source mesh/UVs/textures/rig; remove unintended chest/spine/flipper weights
from genuine forehead helmet, goggles, closed lid and eyeball geometry.
No claim of independent eye/goggle articulation. Mouth unchanged.
"""
import sys, json, struct, hashlib
from pathlib import Path
import numpy as np
src,out=map(Path,sys.argv[1:]);raw=src.read_bytes()
sha=lambda raw:hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()
assert sha(raw) in ['d3be006865d8023e72d144a4b00f09d2d9d34559','7746660a892e1e86f5c39560183cff8d8f0d21d2']
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];data=bytearray(orig)
pr=d['meshes'][0]['primitives'][0];att=pr['attributes']
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.frombuffer(orig,dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*typ).reshape(-1,typ)
P=read(att['POSITION']);J=read(att['JOINTS_0']);W=read(att['WEIGHTS_0']);N=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
p,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);x,y,z=p.T
# Genuine head envelope: upper eyes/forehead through cap. Keep transition down
# toward neck and cheeks conservative, specifically exclude mouth (max tongue
# influence Y=.73951) and any scarf or flipper bones.
smooth=lambda x:np.clip(x,0,1)**2*(3-2*np.clip(x,0,1))
a=smooth((y-.83)/.035)
A=a[iv]
head=N.index('head');allowed=[N.index(n) for n in ['spine','chest','upperarm.L','upperarm.R']]
# transfer only those unintended skin weights, preserve other joint channels.
newJ=J.copy();newW=W.copy();affected=0
for i in np.flatnonzero(A>1e-7):
 w=np.zeros(len(N),np.float64);np.add.at(w,J[i],W[i])
 leak=w[allowed].sum()
 if leak<1e-7:continue
 # never modify any source vertex with mouth, scarf, or unrelated influence
 if any(w[j]>1e-7 for j in range(len(N)) if j not in allowed+[head]):continue
 moved=A[i]*leak;w[allowed]*=1-A[i];w[head]+=moved
 js=np.argsort(-w)[:4];ww=w[js];ww/=ww.sum();newJ[i]=js;newW[i]=ww;affected+=1
print('rows affected',affected)
mask=np.any(J!=newJ,axis=1)|np.any(abs(W-newW)>1e-8,axis=1)
print('exact changed',mask.sum(),'mouth changed',np.count_nonzero(mask & ((W[:,0]<0)|(P[:,1]<=.7396)&(P[:,2]>.18))))
print('head pure target',np.count_nonzero((A==1)&((W*(J==head)).sum(1)<.999999)))
# Modify only exact original weight and joint accessor byte ranges, no extras.
for name,val in [('JOINTS_0',newJ),('WEIGHTS_0',newW)]:
 ac=d['accessors'][att[name]];v=d['bufferViews'][ac['bufferView']];off=v.get('byteOffset',0)+ac.get('byteOffset',0);data[off:off+val.nbytes]=val.tobytes()
final=raw[:28+n]+data;assert len(final)==len(raw);out.write_bytes(final);print('FINAL',sha(final))
