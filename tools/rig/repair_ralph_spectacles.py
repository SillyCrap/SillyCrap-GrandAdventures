#!/usr/bin/env python3
"""Repair structurally broken Ralph spectacles on the exact authored tongue-rig
source. Remove only the two identified original metal frame components; the
left rim is folded/open, the right rim and bridge absent. Close the real
temple-skin contacts, and reconstruct the original narrow round weathered metal
style around measured asymmetric eye envelopes with source atlas samples.
All original facial geometry (except local temple cap closures), skin textures,
articulation and authored clips retained. Source prop is retained in git.
Usage: python repair_ralph_spectacles.py SOURCE.glb OUT.glb
"""
import json,struct,sys,copy,hashlib,io
from pathlib import Path
from collections import Counter,defaultdict
import numpy as np
from PIL import Image
from scipy.interpolate import CubicSpline
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='1da717c3c6dbbb4221587673bf325a392f9e6132'
nl=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+nl]);oldbin=raw[28+nl:];blob=bytearray(oldbin);pr=copy.deepcopy(d['meshes'][0]['primitives'][0])
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=oldbin,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
def append(srcidx,val):
 val=np.ascontiguousarray(val)
 while len(blob)%4:blob.append(0)
 orig=copy.deepcopy(d['accessors'][srcidx]);cfg=copy.deepcopy(d['bufferViews'][orig['bufferView']]);cfg['byteOffset']=len(blob);cfg['byteLength']=val.nbytes;cfg.pop('byteStride',None);orig['bufferView']=len(d['bufferViews']);d['bufferViews'].append(cfg);orig['count']=len(val);orig.pop('byteOffset',None)
 if 'min' in orig:orig['min']=val.min(axis=0).tolist()
 if 'max' in orig:orig['max']=val.max(axis=0).tolist()
 d['accessors'].append(orig);blob.extend(val.tobytes());return len(d['accessors'])-1
attrs={k:read(a) for k,a in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);uv=attrs['TEXCOORD_0'];C=P[F].mean(1);Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);faces=iv[F]
view=d['bufferViews'][d['images'][0]['bufferView']];o=view.get('byteOffset',0);tex=np.array(Image.open(io.BytesIO(oldbin[o:o+view['byteLength']])).convert('RGB'))
def sample(u):
 return tex[np.clip((u[...,1]*tex.shape[0]).astype(int),0,tex.shape[0]-1),np.clip((u[...,0]*tex.shape[1]).astype(int),0,tex.shape[1]-1)].astype(float)
col=sample(uv[F].mean(1));r,g,b=col.T;x,y,z=C.T
roi=(y>.845)&(y<.96)&(z>-.05)&(x>-.17)&(x<.24)
m=roi&(col.mean(1)<145)&(r-b<40)&(g-b<22)&(r>36)
edge_faces=defaultdict(list)
for i,f in enumerate(faces):
 for a,b in zip(f,np.roll(f,-1)):edge_faces[tuple(sorted((a,b)))].append(i)
adj=defaultdict(set)
for fs in edge_faces.values():
 for a in fs:adj[a].update(set(fs)-{a})
ids=set(np.flatnonzero(m));components=[]
while ids:
 a=ids.pop();q=[a];p=[a]
 while q:
  for b in adj[q.pop()]&ids:ids.remove(b);q.append(b);p.append(b)
 components.append(sorted(p))
components=sorted(components,key=len,reverse=True)
assert [len(v) for v in components]==[93,50,2,1]
m[:]=False;m[components[0]+components[1]+[3455,3535,3547,2865,2939,3181,2445,2211,2220,2313,5937,5993,6012,6017,6047]]=True
assert m.sum()==158
loops=[[1123,1113,1141,1131,1134],[2927,2922,2942]]
seams={(a,b) for i in np.flatnonzero(m) for a,b in zip(faces[i],np.roll(faces[i],-1)) if any(not m[k] for k in edge_faces[tuple(sorted((a,b)))])}
assert seams=={(a,b) for ring in loops for a,b in zip(ring,np.roll(ring,-1))}
skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']];head=names.index('head');newb=len(names)
pivot=np.array([.05,.926,.192],np.float64);oldibm=read(skin['inverseBindMatrices']);ib=oldibm.reshape(-1,4,4).transpose(0,2,1);parent=np.linalg.inv(ib[head]);local=(ib[head]@np.r_[pivot,1])[:3];node=len(d['nodes']);d['nodes'].append({'name':'spectacles.prop','translation':local.tolist()});d['nodes'][skin['joints'][head]].setdefault('children',[]).append(node);skin['joints'].append(node)
rest=parent.copy();rest[:3,3]=pivot;skin['inverseBindMatrices']=append(skin['inverseBindMatrices'],np.concatenate([oldibm,np.linalg.inv(rest).astype(np.float32).T.reshape(1,16)]))
def unit(v):return v/max(np.linalg.norm(v),1e-12)
def unit_rows(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
# Preserve every original body-face and attributes outside true frame selection.
# Compact only removed original rows; no position/normal/UV rewrites of intact
# eye, mouth or robe surface.
br=np.unique(F[~m]);reindex=np.full(len(P),-1,int);reindex[br]=np.arange(len(br))
bv={k:v[br].tolist() for k,v in attrs.items()};bf=reindex[F[~m]].tolist()
gv={k:[] for k in attrs};gf=[]
# Measured original skin-side boundary; slight protruding gray root triangles
# on left/right temples belong to body. Close exactly these two loop contours
# using ear clipping and same-face skin weight/nearby intact frog atlas sample.
def add(dst,values):
 i=len(dst['POSITION'])
 for k in dst:dst[k].append(np.asarray(values[k]).tolist())
 return i
def earclip(points):
 n=len(points);origin=points.mean(0);_,_,vt=np.linalg.svd(points-origin,full_matrices=False);pts=(points-origin)@vt[:2].T
 def cross(a,b,c):u=b-a;v=c-a;return u[0]*v[1]-u[1]*v[0]
 ar=sum(pts[i,0]*pts[(i+1)%n,1]-pts[(i+1)%n,0]*pts[i,1] for i in range(n));sign=1 if ar>0 else -1
 rem=list(range(n));out=[]
 while len(rem)>3:
  ears=[]
  for j,b in enumerate(rem):
   a=rem[j-1];c=rem[(j+1)%len(rem)]
   if sign*cross(pts[a],pts[b],pts[c])<=1e-11:continue
   if any(min(sign*cross(pts[a],pts[b],pts[k]),sign*cross(pts[b],pts[c],pts[k]),sign*cross(pts[c],pts[a],pts[k]))>1e-12 for k in rem if k not in (a,b,c)):continue
   ears.append((abs(cross(pts[a],pts[b],pts[c])),j,a,b,c))
  assert ears,points
  _,j,a,b,c=max(ears);out.append([a,b,c]);rem.pop(j)
 out.append(rem);return out
# Deform only 8 actual body-side contact welds inward to locally fitted
# frog forehead/temple curvature. Source had tiny visible fin-like protrusions
# where the original damaged metal tips were fused. Preserve the eye itself.
contact=np.array(sorted(set(i for ring in loops for i in ring)))
moved={}
for i in contact:
 side=np.sign(Q[i,0]);ns=br[(~np.isin(iv[br],contact))&(side*P[br,0]>(.11 if side<0 else .18))&(P[br,1]>.87)&(P[br,1]<.96)&(P[br,2]<.10)&(P[br,2]>-.075)&(side*attrs['NORMAL'][br,0]>.12)]
 points=np.unique(np.round(P[ns],6),axis=0);at=Q[i];delta=points-at;dist=np.linalg.norm(delta,axis=1);ids=np.argsort(dist)[:23];ds=delta[ids];xy=ds[:,1:]/.04
 X=np.c_[np.ones(len(xy)),xy[:,0],xy[:,1],xy[:,0]**2,xy[:,0]*xy[:,1],xy[:,1]**2];ww=np.exp(-.5*(dist[ids]/.032)**2)
 fit=np.linalg.solve(X.T@(ww[:,None]*X)+np.diag([.001,.01,.01,.06,.06,.06]),X.T@(ww*ds[:,0]))
 shift=side*float(np.clip(fit[0]*side,-.012,0));Q[i,0]+=shift;moved[int(i)]=shift
 for row in np.flatnonzero(iv[br]==i):bv['POSITION'][row][0]=float(Q[i,0])
# Smooth only contact seam normals using reconstructed local triangle surface.
fp=np.asarray(bf);pp=np.asarray(bv['POSITION']);gn=np.cross(pp[fp[:,1]]-pp[fp[:,0]],pp[fp[:,2]]-pp[fp[:,0]])
for i in contact:
 rows=np.flatnonzero(iv[br]==i);n=unit(gn[np.isin(fp,rows).any(1)].sum(0))
 for row in rows:
  orig=np.array(bv['NORMAL'][row]);target=n if np.dot(n,orig)>0 else -n;bv['NORMAL'][row]=unit(.68*orig+.32*target).tolist()
print('reconstructed authentic temple contacts',len(moved),'max inward',max(abs(v) for v in moved.values()))
r,g,b=col.T;x,y,z=C.T
clean_body=np.flatnonzero((~m)&(r>g*1.12)&(g>b*1.5)&(r>85)&(y>.875)&(y<.96))
# Local source texture triangles nearest to cap, avoiding metallic bleed.
for ring in loops:
 pts=Q[ring];pieces=earclip(pts)
 for t in pieces:
  p=pts[t];normal=unit(np.cross(p[1]-p[0],p[2]-p[0]))
  chosen=int(clean_body[np.argmin(np.linalg.norm(C[clean_body]-p.mean(0),axis=1))])
  u=uv[F[chosen]];uc=u.mean(0);mapuv=.70*u+.30*uc
  idx=[]
  for i,ri in enumerate(t):
   weld=ring[ri];rows=br[iv[br]==weld];assert len(rows)
   # Preserve true body weights at contact; pick closest original normal.
   row=int(rows[np.argmax(attrs['NORMAL'][rows]@normal)])
   row_data={k:attrs[k][row].copy() for k in attrs};row_data['POSITION']=pts[ri];row_data['NORMAL']=unit(.65*np.array(bv['NORMAL'][reindex[row]])+.35*normal);row_data['TEXCOORD_0']=mapuv[i]
   idx.append(add(bv,row_data))
  bf.append(idx)
print('physical removed frame faces',m.sum(),'skin cap faces',len(bf)-int((~m).sum()))
# Authored metal atlas retained: choose original gray-brown genuine frame
# triangles by interior sampling (not bright eye/brow or robe spill).
coeff=np.array([(a/12,b/12,1-(a+b)/12) for a in range(1,11) for b in range(1,12-a)])
pix=sample(np.einsum('sj,fjk->fsk',coeff,uv[F]));rr,gg,bb=pix.transpose(2,0,1)
warm=(rr-bb<45)&(gg-bb<25)&(pix.mean(2)>38)&(pix.mean(2)<155);score=warm.mean(1)
delta=uv[F][:,1]-uv[F][:,0];delta2=uv[F][:,2]-uv[F][:,0];area=np.abs(delta[:,0]*delta2[:,1]-delta[:,1]*delta2[:,0])
clean=np.flatnonzero(m&(score>.92)&(area>1e-7));assert len(clean)>20
print('authentic frame texture patches',len(clean))
# Source-derived frame cross section ~4–6 mm wide; rounded polygonal ring
# profile, no generic substituted material or oversized goggles. Measured
# eye centers differ and are fitted separately. Round frame follows actual
# face depth, subtly asymmetrical like the source.
def rod(points,radii,closed,zone):
 points=np.array(points,float);N=len(points);nside=8;rad=np.broadcast_to(np.array(radii), (N,))
 # Curve tangent and an orthogonal frame, consistent outward normals.
 rings=[]
 for i in range(N):
  t=unit(points[(i+1)%N]-points[(i-1)%N]) if closed else unit(points[min(i+1,N-1)]-points[max(i-1,0)])
  basis=unit(np.cross(t,np.array([0,0,1.])))
  if np.linalg.norm(basis)<.01:basis=unit(np.cross(t,[0,1,0]))
  v=unit(np.cross(t,basis))
  rings.append([(points[i]+rad[i]*(np.cos(a)*basis+np.sin(a)*v),np.cos(a)*basis+np.sin(a)*v) for a in np.linspace(0,2*np.pi,nside,endpoint=False)])
 def face(corners,patch_index):
  ps=np.array([p for p,n in corners]);nr=np.array([n for p,n in corners]);gn=np.cross(ps[1]-ps[0],ps[2]-ps[0])
  if np.dot(gn,nr.mean(0))<0:ps=ps[[0,2,1]];nr=nr[[0,2,1]]
  # sample a nearby original piece on the corresponding actual temple/rim.
  choices=clean[(C[clean,0]<.07) if zone=='left' else (C[clean,0]>.10)] if zone!='bridge' else clean
  # Prefer neutral metal samples and source zone; avoid checker variation.
  center=ps.mean(0);target=center.copy()
  if zone=='bridge':target[0]=-.04;target[1]=.862;target[2]=.213
  dist=np.linalg.norm(C[choices]-target,axis=1)
  patch=int(choices[np.argmin(dist+.00015*abs(col[choices].mean(1)-84))])
  u=uv[F[patch]];mapuv=.73*u+.27*u.mean(0)
  ii=[]
  for k in range(3):
   row={'POSITION':ps[k],'NORMAL':unit(nr[k]),'TEXCOORD_0':mapuv[k],'JOINTS_0':[newb,0,0,0],'WEIGHTS_0':[1,0,0,0],'JOINTS_1':[0,0,0,0],'WEIGHTS_1':[0,0,0,0]}
   ii.append(add(gv,row))
  gf.append(ii)
 for i in range(N if closed else N-1):
  j=(i+1)%N
  for k in range(nside):
   l=(k+1)%nside
   face([rings[i][k],rings[j][k],rings[j][l]],i)
   face([rings[i][k],rings[j][l],rings[i][l]],i)
 if not closed:
  for i,sgn in [(0,-1),(N-1,1)]:
   tangent=unit(points[min(i+1,N-1)]-points[max(i-1,0)])*sgn
   for k in range(nside):
    l=(k+1)%nside
    face([(points[i],tangent),(rings[i][k][0],tangent),(rings[i][l][0],tangent)],i)
def rim(cx,cy,rx,ry,slope,cz,angle,zone):
 t=np.linspace(0,2*np.pi,40,endpoint=False);x=rx*np.cos(t);y=ry*np.sin(t);a=np.deg2rad(angle)
 xx=cx+x*np.cos(a)-y*np.sin(a);yy=cy+x*np.sin(a)+y*np.cos(a);zz=cz+slope*(xx-cx)-.13*(yy-cy)
 points=np.c_[xx,yy,zz];rod(points,.0031,True,zone);return points
L=rim(-.071,.925,.043,.042,.85,.176,5,'left');R=rim(.170,.924,.043,.043,-.85,.149,-4,'right')
# Curved, discreet single metal bridge following nasal surface with enough
# clearance. Ends overlap rim material by only ~2 mm, like actual joined metal.
a=L[0];b=R[20];t=np.linspace(0,1,20);bridge=a[None,:]*(1-t[:,None])+b[None,:]*t[:,None];bridge[:,1]+=.009*np.sin(np.pi*t);bridge[:,2]-=.011*np.sin(np.pi*t);rod(bridge,.0025,False,'bridge')
# Retopology of actual temple paths, preserving the original contour and
# measured attachment positions. Outer arms follow the side-of-head, avoiding
# eye bulbs, and meet the original fused temple contacts.
def curve(ctrl):
 ctrl=np.array(ctrl);u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(ctrl,axis=0),axis=1))];return CubicSpline(u,ctrl,axis=0,bc_type='natural')(np.linspace(0,u[-1],24))
la=L[20];ra=R[0]
rod(curve([la,[-.130,.925,.106],[-.140,.929,.084],[-.137,.925,.040],[-.132,.916,.002]]),np.linspace(.0031,.0034,24),False,'left')
rod(curve([ra,[.219,.925,.084],[.220,.925,.045],[.215,.921,.017],[.207,.911,-.036]]),np.linspace(.0031,.0034,24),False,'right')
def primitive(vs,fs):
 p=copy.deepcopy(pr)
 for k,accidx in pr['attributes'].items():p['attributes'][k]=append(accidx,np.asarray(vs[k],dtype=attrs[k].dtype))
 ind=np.asarray(fs,dtype=F.dtype).reshape(-1,1);p['indices']=append(pr['indices'],ind)
 return p
d['meshes'][0]['primitives'][0]=primitive(bv,bf);mi=len(d['meshes']);d['meshes'].append({'name':'Ralph_CompleteSpectacles','primitives':[primitive(gv,gf)]})
# Match the existing detached honey weed mesh node and skin hierarchy.
oldnode=next(n for n in d['nodes'] if n.get('name')=='RalphRolledHoneyWeed');new_mesh_node=len(d['nodes']);d['nodes'].append({**oldnode,'name':'Ralph_CompleteSpectacles','mesh':mi})
for n in d['nodes']:
 if oldnode is not n and d['nodes'].index(oldnode) in n.get('children',[]):n['children'].append(new_mesh_node);break
else:
 for s in d['scenes']:
  if d['nodes'].index(oldnode) in s.get('nodes',[]):s['nodes'].append(new_mesh_node);break
 else:raise RuntimeError('missing prior prop parent')
print('body raw rows',len(bv['POSITION']),'frame rebuilt rows',len(gv['POSITION']),'frame triangles',len(gf),'old frames original rows',len(np.unique(F[m])))
d['buffers'][0]['byteLength']=len(blob);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);blob+=b'\0'*((-len(blob))%4)
out.write_bytes(b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(blob))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(blob),0x004e4942)+blob)
