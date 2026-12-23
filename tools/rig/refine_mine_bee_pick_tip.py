"""Fix three authentic pickaxe tip positions misweighted to miner's Head.
Every incident face at the distal tip belongs to the original blade; surrounding
four welded positions are rigid PickHand. No cut, new geometry, or prop replacement.
Usage: python refine_mine_bee_pick_tip.py exact-source.glb candidate.glb
"""
import hashlib,json,struct,sys
from pathlib import Path
import numpy as np
src,dest=map(Path,sys.argv[1:]); raw=src.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='0479a5103a16adf656a5e5ee0ffb1ee93626e299'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=bytearray(raw[28+n:])
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],typ),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',typ*dt.itemsize),dt.itemsize))
pr=d['meshes'][0]['primitives'][0];a=pr['attributes'];P=read(a['POSITION']);J=read(a['JOINTS_0']);W=read(a['WEIGHTS_0']);T=read(pr['indices']).reshape(-1,3); names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
head,pick=names.index('Head'),names.index('PickHand')
p,iv=np.unique(np.round(P,5),axis=0,return_inverse=True);top=iv[T]
targets=np.array([[-.27675,.82033,.09724],[-.25902,.82139,.10851],[-.22056,.80726,.03906]],np.float32)
sel=np.array([np.argmin(np.linalg.norm(p-t,axis=1)) for t in targets]);assert np.all(np.linalg.norm(p[sel]-targets,axis=1)<1e-6)
near=np.unique(top[np.isin(top,sel).any(1)]);blade_neighbors=np.setdiff1d(near,sel);assert len(blade_neighbors)==4
# The tip has no incident head/hat-only triangles: the four surroundings
# are each 100% anchored to PickHand. All target source weights are strictly
# Head/PickHand, with no unrelated soft-tissue or accessory authorities.
for k in blade_neighbors:
 mask=iv==k;assert np.all(np.sum(np.where(J[mask]==pick,W[mask],0),axis=1)>.9999)
mask=np.isin(iv,sel);assert np.all(np.sum(np.where((J[mask]==head)|(J[mask]==pick),W[mask],0),axis=1)>.9999)
print('targets',p[sel],'neighbor blade positions',p[blade_neighbors],sep='\n')
print('source rows',mask.sum(),'incident triangles',int(np.isin(top,sel).any(1).sum()))
J[mask]=[pick,0,0,0];W[mask]=[1,0,0,0]
final=raw[:28+n]+bytes(buf);dest.write_bytes(final);print('exact original rest GLB unchanged beyond local weight bytes',sha(final))
