#!/usr/bin/env python3
"""Check indexed actual glTF mesh topology/bounds/openwork from source export."""
import sys,struct,json,numpy as np
from pathlib import Path
p=Path(sys.argv[1]);raw=p.read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);off=28+n
def ac(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];t=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],k),dtype=t,buffer=raw,offset=off+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize))
tri=[];tot=0
for m in d['meshes']:
 pr=m['primitives'][0];v=ac(pr['attributes']['POSITION']);f=ac(pr['indices']).reshape(-1,3);tot+=len(f);tri.append(v[f])
 q,idx=np.unique(np.round(v,6),axis=0,return_inverse=True);F=idx[f]
 edges=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1);_,cnt=np.unique(edges,axis=0,return_counts=True);b=int((cnt==1).sum());nm=int((cnt>2).sum())
 print(m['name'],'tris',len(f),'boundary',b,'nonmanifold',nm)
 assert b==0 and nm==0,m['name']
 assert not np.any((F[:,0]==F[:,1])|(F[:,1]==F[:,2])|(F[:,2]==F[:,0]))
T=np.concatenate(tri).astype(np.float64);print('TOTAL',tot,'bounds',T.min(axis=(0,1)),T.max(axis=(0,1)))
def ray(a,b):
 a=np.array(a);b=np.array(b);dd=b-a;e1=T[:,1]-T[:,0];e2=T[:,2]-T[:,0];h=np.cross(dd,e2);det=np.einsum('ij,ij->i',e1,h);ix=np.abs(det)>1e-12;de=np.where(ix,det,1.0);s=a-T[:,0];u=np.einsum('ij,ij->i',s,h)/de;q=np.cross(s,e1);v=(q@dd)/de;t=np.einsum('ij,ij->i',q,e2)/de
 return int(np.count_nonzero(ix&(u>=0)&(v>=0)&(u+v<=1)&(t>=0)&(t<=1)))
# entry in +Z, throat around z .125, central open axis; rear grid crosses axis.
hits={}
for k,(a,b) in {'mouth':((0,.252,.565),(0,.252,.1)),'rear_grid':((0,.252,-.51),(0,.252,-.57)),'side_gap':((.34,.268,-.01559),(.20,.268,-.01559)),'side_rib':((.34,.2518,-.01559),(.20,.2518,-.01559))}.items():hits[k]=ray(a,b);print(k,hits[k])
assert hits['mouth']==0 and hits['rear_grid']>=2 and hits['side_gap']==0 and hits['side_rib']>=2
assert tot==196464
print('SOURCE TOPOLOGY AND OPENWORK PASS')
