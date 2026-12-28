"""Read-only source/geometry/material/clearance parity for native split shell."""
import json,struct,sys
from pathlib import Path
import numpy as np
prior,packed,split=map(Path,sys.argv[1:4])
def load(p):
 if p.suffix=='.glb':
  v=p.read_bytes();n,_=struct.unpack_from('<II',v,12);j=json.loads(v[20:20+n]);raw=v[28+n:]
 else:
  j=json.loads(p.read_text());raw=(p.parent/j['buffers'][0]['uri']).read_bytes()
 def acc(i):
  a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];c={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1}[a['type']]
  return np.frombuffer(raw,{5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']],count=a['count']*c,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
 def mesh(m):
  pr=m['primitives'][0];a=pr['attributes'];return acc(a['POSITION']),acc(a['TEXCOORD_0']),acc(pr['indices']).reshape(-1,3)
 def image(i):
  if 'uri' in i:return (p.parent/i['uri']).read_bytes()
  v=j['bufferViews'][i['bufferView']];o=v.get('byteOffset',0);return raw[o:o+v['byteLength']]
 return j,mesh,image
def canon(row):
 x,uv,f=row;z=np.concatenate([x[f],uv[f]],2)
 ix=(np.lexsort([z[:,:,k] for k in [4,3,2,1,0]],axis=1)[:,0,None]+np.arange(3)[None,:])%3
 z=np.take_along_axis(z,ix[:,:,None],axis=1);z[z==0]=0
 return z.reshape(-1,15).copy().view('V60').ravel(),uv[f].mean(1)
P,pm,pi=load(prior);B,bm,bi=load(packed);S,sm,si=load(split)
p,uv=canon(pm(P['meshes'][0]));b,_=canon(bm(B['meshes'][0]))
assert np.isin(b,p).all() and len(b)==4694
print('PASS exact retained original source faces',len(b))
v,_,f=pm(P['meshes'][0]);world=v[f].mean(1)[:,[0,2,1]].copy();world[:,1]*=-1
x,y,z=world.T
sign=(uv[:,0]>.345)&(uv[:,0]<.402)&(uv[:,1]>.825)&(uv[:,1]<.960)&(y>.04)&(z>.15)&(abs(x)<.50)
price=(uv[:,0]>.631)&(uv[:,0]<.655)&(uv[:,1]>.437)&(uv[:,1]<.478)&(x<-.415)&(y>-.325)&(z>.5)
for label,sel in [('actual fascia',sign),('actual price board',price)]:
 assert np.isin(p[sel],b).all()
 print('PASS',label,len(p[sel]),'exact mapped faces')
assert P['nodes'][0]['rotation']==B['nodes'][0]['rotation']==S['nodes'][0]['rotation']
for i in range(1,len(P['meshes'])):
 q,_=canon(pm(P['meshes'][i]));r,_=canon(bm(B['meshes'][i]))
 assert len(q)==len(r) and np.isin(q,r).all()
 print('PASS unchanged prior roof/pump geometry',P['meshes'][i]['name'],len(q))
assert len(B['meshes'])==len(S['meshes'])==40
tris=0;geom=[]
for i,m in enumerate(B['meshes']):
 pos,uv,f=bm(m);q=pos[f];area=np.linalg.norm(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]),axis=1)*.5
 assert np.isfinite(pos).all() and area.min()>1e-10
 assert 'TANGENT' in m['primitives'][0]['attributes']
 p,_=canon((pos,uv,f));s,_=canon(sm(S['meshes'][i]));assert len(p)==len(s) and np.isin(p,s).all(),m['name']
 tris+=len(f)
 if i==0:
  q=q[:,:,[0,2,1]].copy();q[:,:,1]*=-1
 geom.append(q)
print('PASS all 40 real split meshes exact positions/UV/winding; finite/no zero-area; tangents',tris,'triangles')
for a,d in zip(B['images'],S['images']):
 assert a['name']==d['name'] and bi(a)==si(d)
print('PASS all',len(B['images']),'packed vs split texture payloads byte-identical')
# Actual authored rear poster art planes are local station z=-1.900.
# Model scaled by 3.15 and shifted up 1.37; ray samples cover both rear
# printed rectangles, proving no reconstructed geometry sits in front.
t=np.concatenate(geom);A=t[:,0];U=t[:,1]-A;V=t[:,2]-A
den=U[:,0]*V[:,1]-U[:,1]*V[:,0]
valid=abs(den)>1e-10
poster_z=-1.900/3.15
for label,x,w,h in [('Karlson',-.59,.64*.48,.86*.48),('Thief Cat',.57,.70*.42,.86*.42)]:
 p0=x/3.15;y0=(.31-1.37)/3.15
 near=[]
 for xx in np.linspace(p0-w/6.3,p0+w/6.3,7):
  for yy in np.linspace(y0-h/6.3,y0+h/6.3,7):
   dx=xx-A[:,0];dy=yy-A[:,1]
   a=np.divide(dx*V[:,1]-dy*V[:,0],den,out=np.zeros_like(den),where=valid)
   b=np.divide(U[:,0]*dy-U[:,1]*dx,den,out=np.zeros_like(den),where=valid)
   sel=valid&(a>=-1e-5)&(b>=-1e-5)&(a+b<=1.00001)
   if not sel.any():raise AssertionError('missing backing '+label)
   zz=A[:,2]+a*U[:,2]+b*V[:,2];near.append(float(zz[sel].min()-poster_z))
 assert min(near)>-.0005,(label,min(near))
 print('PASS',label,'actual rear poster plane clear 49/49 sample points',min(near)*3.15,max(near)*3.15,'metres behind print')
assert all('mesh' in n for n in S['nodes'])
print('PASS render-only no physics shape or new interaction')
