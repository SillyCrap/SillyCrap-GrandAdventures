#!/usr/bin/env python3
"""Extract the real drooping tongue from Larry' source skin, restore the covered jaw floor and tongue root. Cut only the welded
tongue neighborhood and keep its zero-tongue-influence mouth root seam.
No geometry/texture replacements on the original exterior. Usage: in out.
"""
import struct,json,hashlib,sys,copy,io,os
import numpy as np
from pathlib import Path
from collections import Counter
from scipy.interpolate import griddata
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,dijkstra
from scipy.sparse.linalg import spsolve
from collections import defaultdict
from PIL import Image
src,out=map(Path,sys.argv[1:3]); raw=src.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='3f47f4a6ef4ed278b9bd70ca152f03330e6b520b'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];buf=bytearray(orig)
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 assert 'sparse' not in a and 'normalized' not in a
 return np.ndarray((a['count'],k),dtype=dt,buffer=orig,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
def view(data,target=None):
 while len(buf)%4:buf.append(0)
 v={'buffer':0,'byteOffset':len(buf),'byteLength':len(data)}
 if target:v['target']=target
 d['bufferViews'].append(v);buf.extend(data);return len(d['bufferViews'])-1
def app(data,typ,comp,target,limits=False):
 data=np.ascontiguousarray(data);a={'bufferView':view(data.tobytes(),target),'componentType':comp,'count':len(data),'type':typ}
 if limits:a.update(min=data.min(0).reshape(-1).tolist(),max=data.max(0).reshape(-1).tolist())
 d['accessors'].append(a);return len(d['accessors'])-1
pr=copy.deepcopy(d['meshes'][0]['primitives'][0]);at=pr['attributes'];P,N,U,J,W=[get(at[k]).copy() for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']];I=get(pr['indices']).reshape(-1,3)
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];tn=[names.index(t) for t in ('tongue','tongue_2','tongue_3')]
p,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=inv[I];own=(W*np.isin(J,tn)).sum(1);wo=np.zeros(len(p));np.maximum.at(wo,inv,own);sel=wo[F].max(1)>1e-6;assert sel.sum()==292
# The 30-face pink tongue underside island was incorrectly all jaw weighted.
# Fill the authentic source patch inside the 14-edge internal boundary, not
# unrelated head/teeth/clothing. Face-edge adjacency, no position-only guessing.
edge_faces=defaultdict(list)
for i,f in enumerate(F):
 for x,y in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])):edge_faces[tuple(sorted((x,y)))].append(i)
adj=np.array([(i,j) for fs in edge_faces.values() for i in fs for j in fs if i!=j]);e=adj[np.all((~sel)[adj],axis=1)]
_,lab=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(I),len(I))).tocsr(),directed=False)
options=[]
for k,n in zip(*np.unique(lab[~sel],return_counts=True)):
 if n!=30:continue
 mask=(~sel)&(lab==k);q=P[I[mask]].reshape(-1,3)
 if q[:,1].min()>.35 and q[:,1].max()<.44 and q[:,2].min()>.62 and q[:,2].max()<.73:options.append(mask)
assert len(options)==1
patch=options[0];sel|=patch;assert sel.sum()==322
# Separate source pale lower tooth/lip triangles from actual pink tongue tissue.
im0=d['images'][0];iv=d['bufferViews'][im0['bufferView']];img0=Image.open(io.BytesIO(orig[iv['byteOffset']:iv['byteOffset']+iv['byteLength']])).convert('RGB');pix0=np.asarray(img0)
bary0=np.array([(i/6,j/6,1-(i+j)/6) for i in range(1,5) for j in range(1,6-i)])
coords0=np.einsum('si,fij->fsj',bary0,U[I]);rgb0=pix0[np.clip((coords0[:,:,1]*img0.height).astype(int),0,img0.height-1),np.clip((coords0[:,:,0]*img0.width).astype(int),0,img0.width-1)].astype(float)
col0=np.median(rgb0,axis=1);pale0=(col0[:,0]>150)&(col0[:,1]>130)&(col0[:,0]-col0[:,1]<38)&(col0[:,1]-col0[:,2]>-15)
orig_sel=sel.copy();sel &= ~pale0;assert sel.sum()==298
# Reduce boundary to coherent raised pink tongue bulb, leaving two full
# face rings of surrounding fused gum/lip tissue on the stationary jaw.
for _ in range(2):
 boundary_faces=adj[sel[adj[:,0]] & ~sel[adj[:,1]],0]
 sel[boundary_faces]=False
assert sel.sum()==213

# All true root seam points have no tongue weights. For interior patch points,
# interpolate only on connected actual tongue surface with fixed original
# curve controls and exact fixed mouth-root constraints.
se=F[sel];edges=np.sort(np.concatenate([se[:,[0,1]],se[:,[1,2]],se[:,[2,0]]]),axis=1);unique,cts=np.unique(edges,axis=0,return_counts=True)
rootv=np.unique(unique[cts==1]);assert len(rootv)==47
weights=np.zeros((len(P),len(names)));np.add.at(weights,(np.arange(len(P))[:,None],J),W)
vv=np.unique(se);lookup={int(k):i for i,k in enumerate(vv)}
wv=np.zeros((len(vv),len(names)))
for i,k in enumerate(vv):
 rr=np.flatnonzero(inv==k);wv[i]=weights[rr[np.argmax(own[rr])]]
# harmonic interpolation for unweighted true internal vertices in the filled
# tongue island plus immediate internal zeros, excluding the mouth seam.
unknown=np.flatnonzero((wv[:,tn].sum(1)<1e-6)&(~np.isin(vv,rootv)))
keep=np.setdiff1d(np.arange(len(vv)),unknown)
A=np.zeros((len(vv),len(vv)))
for a,b in unique:
 i,j=lookup[int(a)],lookup[int(b)];w=1/max(np.linalg.norm(p[a]-p[b]),1e-5);A[i,j]=A[j,i]=w
L=np.diag(A.sum(1))-A
wv[unknown]=np.linalg.solve(L[np.ix_(unknown,unknown)],-L[np.ix_(unknown,keep)]@wv[keep]);wv=np.maximum(wv,0)
# The welded loop wraps around the entire tongue exterior, including its actual
# free end. Keep only the proximal attachment pinned; the reconstructed oral
# floor is stationary and closed when the distal tongue separates.
origJ=J.copy();origW=W.copy()
# All source tooth/lip and oral floor rows that were previously tongue-owned
# now stay jaw/head-owned. Preserve other original influence whenever present.
body_rows=np.unique(I[~sel]);bweights=weights[body_rows].copy()
affected=np.flatnonzero(bweights[:,tn].sum(1)>1e-7)
jawj=names.index('jaw')
bweights[affected,jawj]+=bweights[affected][:,tn].sum(1)
bweights[affected[:,None],tn]=0
bt=np.argsort(-bweights[affected],axis=1,kind='stable')[:,:4]
bw=np.take_along_axis(bweights[affected],bt,axis=1)
origJ[body_rows[affected]]=bt;origW[body_rows[affected]]=bw/bw.sum(1,keepdims=True)
# Seam groups include UV duplicates; use one consistent jaw-owned vector for all stationary body corners.
for k in rootv:
 rows=np.flatnonzero(inv==k)
 cand=rows[np.argmin(own[rows])]
 z=weights[cand].copy();z[jawj]+=z[tn].sum();z[tn]=0
 ids=np.argsort(-z,kind='stable')[:4];z=z[ids];z=z/z.sum()
 origJ[rows]=ids;origW[rows]=z

center=np.array([[-.1036875,.40939504,.5554183],[-.11871797,.39322218,.5932506],[-.08496103,.36141264,.67138183],[-.060,.33,.736]],float)
Lseg=np.linalg.norm(np.diff(center,axis=0),axis=1);cumulative=np.r_[0,np.cumsum(Lseg)]
points=p[vv];closest=np.full(len(points),np.inf);param=np.zeros(len(points))
for i in range(3):
 edge=center[i+1]-center[i];t=np.clip((points-center[i])@edge/(edge@edge),0,1)
 error=np.linalg.norm(points-(center[i]+t[:,None]*edge),axis=1);mask=error<closest;closest[mask]=error[mask];param[mask]=cumulative[i]+t[mask]*Lseg[i]
# Use actual chain positions; root attachments blend from original jaw/head
# weights, mid and tip overlap smoothly with neighboring anatomical joints.
def smooth(t):t=np.clip(t,0,1);return t*t*(3-2*t)
fit=np.zeros_like(wv)
jaw=names.index('jaw')
for i,t in enumerate(param):
 if t<cumulative[1]:
  f=smooth(t/cumulative[1]);fit[i,tn[0]]=1-f;fit[i,tn[1]]=f
 elif t<cumulative[2]:
  f=smooth((t-cumulative[1])/(cumulative[2]-cumulative[1]));fit[i,tn[1]]=1-f;fit[i,tn[2]]=f
 else:fit[i,tn[2]]=1
 anchor=smooth((t-.012)/.055)
 original=wv[i].copy();original[tn]=0
 if original.sum()<1e-8:original[jaw]=1
 original/=original.sum()
 fit[i]=fit[i]*anchor+original*(1-anchor)
# source root anchor at the back of the oral floor remains identical.
proximal=points[:,2]<.585
fit[proximal]=wv[proximal]
# True proximal junction shares exact stationary jaw weights with restored floor.
for hi in np.flatnonzero(proximal):
 k=vv[hi]; rr=np.flatnonzero(inv==k)[0];z=np.zeros(len(names));np.add.at(z,origJ[rr],origW[rr]);fit[hi]=z
wv=fit
changed=np.isin(inv,vv);target=wv[[lookup[int(k)] for k in inv[changed]]]
top=np.argsort(-target,axis=1,kind='stable')[:,:4];wts=np.take_along_axis(target,top,axis=1)
J[changed]=top;W[changed]=wts/wts.sum(1,keepdims=True)
# Extract exact original exterior faces and their compact indexed rows.
def side(f,body_side=False):
 rows,ix=np.unique(f,return_inverse=True)
 return {'attributes':{'POSITION':app(P[rows], 'VEC3',5126,34962,True),'NORMAL':app(N[rows],'VEC3',5126,34962),'TEXCOORD_0':app(U[rows],'VEC2',5126,34962),'JOINTS_0':app((origJ if body_side else J)[rows], 'VEC4',d['accessors'][at['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app((origW if body_side else W)[rows], 'VEC4',5126,34962)},'indices':app(ix.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':pr['material']}
body=side(I[~sel],True);tongue=side(I[sel])
ec=Counter(tuple(sorted((int(a),int(b)))) for f in F[sel] for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])))
direct=[(int(a),int(b)) for f in F[sel] for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])) if ec[tuple(sorted((int(a),int(b))))]==1];nexts=dict(direct);assert len(nexts)==len(direct);unused=set(nexts);loops=[]
while unused:
 start=min(unused);a=start;loop=[]
 while a in unused:loop.append(a);unused.remove(a);a=nexts[a]
 assert a==start;loops.append(np.array(loop))
assert len(loops)==1;root=loops[0];assert len(root)==47
# Original source image and stable edge colors, sampled independently from
# both sides. The added cap uses a small actual-source-color mapped texture.
im=d['images'][0];v=d['bufferViews'][im['bufferView']];img=Image.open(io.BytesIO(orig[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB');pix=np.asarray(img);rgb=pix[np.clip((U[:,1]*img.height).astype(int),0,img.height-1),np.clip((U[:,0]*img.width).astype(int),0,img.width-1)]
def cross(a,b):return a[0]*b[1]-a[1]*b[0]
def ears(xy,forbidden=set()):
 area=sum(cross(xy[i],xy[(i+1)%len(xy)]) for i in range(len(xy)));sg=np.sign(area);ids=list(range(len(xy)));tri=[]
 def inside(q,a,b,c):return min(cross(b-a,q-a)*sg,cross(c-b,q-b)*sg,cross(a-c,q-c)*sg)>=-1e-12
 while len(ids)>3:
  for k,i in enumerate(ids):
   j,l=ids[k-1],ids[(k+1)%len(ids)];a,b,c=xy[[j,i,l]]
   if tuple(sorted((j,l))) in forbidden:continue
   if cross(b-a,c-b)*sg<=1e-10:continue
   if any(inside(xy[q],a,b,c) for q in ids if q not in (j,i,l)):continue
   tri.append([j,i,l]);ids.pop(k);break
  else:raise RuntimeError('invalid non-simple cap')
 tri.append(ids);return np.array(tri,np.int32)
def cap(loop,name,reverse,body_side=False):
 # Use original loop corner positions, exact skin vectors, triangulate a simple
 # projected polygon, preserve source winding across all closure edges.
 loop=loop[::-1] if reverse else loop
 rows=np.array([np.flatnonzero(inv==k)[0] for k in loop]);pos=P[rows].copy()
 
 norm=np.array([.37735574,.91334575,.15297776]);norm/=np.linalg.norm(norm);X=np.cross(norm,[1.,0.,0.]);X/=np.linalg.norm(X);Y=np.cross(norm,X);xy=(pos-pos.mean(0))@np.stack([X,Y],axis=1);
 remain=F[~sel] if body_side else F[sel]
 existing={tuple(sorted((int(a),int(b)))) for f in remain for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0]))}
 forbidden={(a,b) for a in range(len(loop)) for b in range(a+2,len(loop)) if (b+1)%len(loop)!=a and tuple(sorted((int(loop[a]),int(loop[b])))) in existing}
 faces=ears(xy,forbidden)
 # Split every ear triangle with an interior center and shared interior edge
 # midpoints. Boundary edges retain exact original exterior topology.
 original_pos=pos.copy();original_xy=xy.copy();n0=len(loop)
 bary=[np.eye(n0)[i] for i in range(n0)]
 is_boundary={tuple(sorted((i,(i+1)%n0))) for i in range(n0)}
 middle={};newfaces=[]
 def mid(i,j):
  edge=tuple(sorted((i,j)))
  if edge in is_boundary:return None
  if edge not in middle:
   middle[edge]=len(bary);bary.append((bary[i]+bary[j])/2)
  return middle[edge]
 for face in faces:
  center_i=len(bary);bary.append(np.mean([bary[i] for i in face],axis=0))
  poly=[]
  for i,j in zip(face,np.roll(face,-1)):
   poly.append(i);m=mid(i,j)
   if m is not None:poly.append(m)
  for i,j in zip(poly,poly[1:]+poly[:1]):newfaces.append([i,j,center_i])
 faces=np.asarray(newfaces,dtype=np.int32);bary=np.asarray(bary);xy=bary@original_xy
 pos=bary@original_pos
 # The fitted underside and stationary oral floor both curve inward behind
 # the original tissue. A planar cap intersects the convex/concave tongue.
 # The inner cap is shallower; the floor lies deeper in the cavity.
 # Offset only new interior vertices according to their distance from the actual
 # loop, leaving observed skin contact vertices byte-exact.
 e=original_xy[(np.arange(n0)+1)%n0]-original_xy
 dist=[]
 for q in xy:
  t=np.clip(((q-original_xy)*e).sum(1)/np.maximum((e*e).sum(1),1e-15),0,1)
  dist.append(np.min(np.linalg.norm(q-original_xy-t[:,None]*e,axis=1)))
 dist=np.asarray(dist);depth=np.minimum(.045 if body_side else .024,dist*(1.3 if body_side else .82));depth[:n0]=0
 inward=np.array([-.106,.925,.364]);inward/=np.linalg.norm(inward)
 pos=(pos-depth[:,None]*inward).astype(np.float32)
 # Derive skin for newly fitted inner vertices from matching exact loop controls.
 basej=origJ[rows] if body_side else J[rows]
 basew=origW[rows] if body_side else W[rows]
 dense=np.zeros((n0,len(names)));np.add.at(dense,(np.arange(n0)[:,None],basej),basew)
 fitted=bary@dense;ji=np.argsort(-fitted,axis=1,kind='stable')[:,:4];ww=np.take_along_axis(fitted,ji,axis=1);ww=ww/ww.sum(1,keepdims=True)
 ji[:n0]=basej;ww[:n0]=basew
 # Scale to a 128px texture with seam colors projected from actual source.
 uv=(xy-xy.min(0))/np.maximum(np.ptp(xy,axis=0),1e-8)*.9+.05
 edgecolors=[]
 for k in loop:
  r=np.flatnonzero(inv==k)
  # Body floor takes original adjacent body surface color, tongue uses selected exterior.
  support=np.unique(I[~sel] if body_side else I[sel]); rr=r[np.isin(r,support)]; rr=r if not len(rr) else rr
  c0=np.median(rgb[rr],axis=0)
  # New closure is pink oral tissue (tooth surfaces remain original in the stationary body).
  if c0[0]-c0[1]<27 or c0[1]>190 and c0[0]-c0[1]<40:
   r0=np.flatnonzero((rgb[:,0].astype(float)-rgb[:,1]>45)&(rgb[:,2].astype(float)>rgb[:,1]-15)&(P[:,2]>.55)&(P[:,2]<.77)&(P[:,1]>.3)&(P[:,1]<.46))
   near_ord=r0[np.argsort(np.linalg.norm(P[r0]-p[k],axis=1))[:8]]
   c0=np.median(rgb[near_ord],axis=0)
  edgecolors.append(c0)
 edgecolors=np.array(edgecolors)
 yy,xx=np.mgrid[0:128,0:128];grid=np.stack([xx/127,yy/127],axis=-1)
 color=griddata(uv[:n0],edgecolors,grid,method='linear');nearest=griddata(uv[:n0],edgecolors,grid,method='nearest');color=np.where(np.isfinite(color),color,nearest)
 # Mild real tongue color grain from this source, not flat cap paint.
 grain=np.mean(pix.astype(np.float32),axis=2);crop=grain[max(0,int(U[rows[0],1]*img.height)-64):max(0,int(U[rows[0],1]*img.height)-64)+128,max(0,int(U[rows[0],0]*img.width)-64):max(0,int(U[rows[0],0]*img.width)-64)+128];grain=np.asarray(Image.fromarray(crop.astype(np.uint8)).resize((128,128)),np.float32);grain=np.clip((grain-grain.mean())*.045,-3,3)
 color=np.clip(color+grain[:,:,None],0,255).astype(np.uint8);bio=io.BytesIO();Image.fromarray(color).save(bio,format='PNG')
 d['images'].append({'name':name,'mimeType':'image/png','bufferView':view(bio.getvalue())});d['textures'].append({'source':len(d['images'])-1});mat=copy.deepcopy(d['materials'][pr['material']]);mat['name']=name;mat['pbrMetallicRoughness']={'baseColorTexture':{'index':len(d['textures'])-1},'metallicFactor':0,'roughnessFactor':.76};mat.pop('normalTexture',None);mat.pop('occlusionTexture',None);d['materials'].append(mat)
 norm=np.zeros_like(pos)
 for f in faces:
  a,b,c=pos[f];fn=np.cross(b-a,c-a);norm[f]+=fn
 norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-9)
 # tip restores missing outer surface; blend rim's existing original smooth
 # normals only when they agree with cap outward face sign.
 if name=='Larry - tongue tip restoration':
  current=N[rows];agree=np.sum(current*norm,axis=1)>.15;norm[agree]=norm[agree]+current[agree];norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-9)
 return {'attributes':{'POSITION':app(pos,'VEC3',5126,34962,True),'NORMAL':app(norm.astype(np.float32),'VEC3',5126,34962),'TEXCOORD_0':app(uv.astype(np.float32),'VEC2',5126,34962),'JOINTS_0':app(ji.astype(J.dtype),'VEC4',d['accessors'][at['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app(ww.astype(np.float32),'VEC4',5126,34962)},'indices':app(faces.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':len(d['materials'])-1}
def tongue_shell():
 # Build the actual underside from a tiny inward shell of the original
 # tongue surface rather than spanning its folded contour with planar triangles.
 # The original tongue exterior remains unchanged, and each inner surface
 # follows its original local inward normal (not a single global direction).
 f0=F[sel];i0=I[sel];ids=np.unique(f0);lut={int(k):i for i,k in enumerate(ids)}
 av=np.zeros((len(ids),3))
 for f in f0:
  a,b,c=p[f];norm=np.cross(b-a,c-a)
  for v in f:av[lut[int(v)]]+=norm
 av/=np.maximum(np.linalg.norm(av,axis=1,keepdims=True),1e-9)
 # Inward shell remains slim at the folded lip boundary, fuller at center.
 edge_set=set(root.tolist());depth=np.array([.0045 if int(k) in edge_set else .0065 for k in ids])
 inside=p[ids]-av*depth[:,None]
 pp=[];nn=[];uv=[];jj=[];ww=[];ff=[]
 def add(coords,tex,rows):
  start=len(pp);a,b,c=coords;n=np.cross(b-a,c-a);n/=max(np.linalg.norm(n),1e-12)
  pp.extend(coords);nn.extend([n]*3);uv.extend(tex);jj.extend(J[rows]);ww.extend(W[rows]);ff.append([start,start+1,start+2])
 for wf,rf in zip(f0,i0):
  # Reverse inner surfaces, retain exact per-triangle sampled original texture.
  wf=wf[::-1];rf=rf[::-1]
  add(inside[[lut[int(k)] for k in wf]],U[rf],rf)
 for a,b in zip(root,np.roll(root,-1)):
  # Find actual exterior triangle with adjacent original UV corner rows.
  idx=next(i for i,f in enumerate(f0) if a in f and b in f)
  f=f0[idx];r=i0[idx];ra=r[np.flatnonzero(f==a)[0]];rb=r[np.flatnonzero(f==b)[0]]
  A=P[ra];B=P[rb];AI=inside[lut[int(a)]];BI=inside[lut[int(b)]]
  # Boundary directed as original outer. Construct reverse edge on cap.
  add(np.asarray([B,A,AI]),U[[rb,ra,ra]],np.asarray([rb,ra,ra]))
  add(np.asarray([B,AI,BI]),U[[rb,ra,rb]],np.asarray([rb,ra,rb]))
 # duplicate original material descriptor solely to identify true underside
 # in native diagnostics. The recorded texture pixels are still original.
 # Smooth the fitted shell along real welded geometry. Preserve existing
 # exterior source normals at its rim where compatible with the sidewall.
 pp0=np.asarray(pp,np.float32);ff0=np.asarray(ff,np.int32);un,wi=np.unique(np.round(pp0,6),axis=0,return_inverse=True)
 accum=np.zeros_like(un)
 for f in ff0:
  a,b,c=pp0[f];normal=np.cross(b-a,c-a)
  for u in wi[f]:accum[u]+=normal
 accum/=np.maximum(np.linalg.norm(accum,axis=1,keepdims=True),1e-12)
 base_normals=np.asarray(nn,np.float32);newn=accum[wi]
 # Blend rather than fully hard facets, maintaining the original exterior's
 # intentional crisp shape. Side-wall interior has no front-surface normal map.
 nn=(newn*.86+base_normals*.14)
 nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-12)
 mat=copy.deepcopy(d['materials'][pr['material']]);mat['name']='Larry - contoured tongue underside';mat.pop('normalTexture',None);d['materials'].append(mat)
 return {'attributes':{'POSITION':app(np.asarray(pp,dtype=np.float32),'VEC3',5126,34962,True),'NORMAL':app(np.asarray(nn,dtype=np.float32),'VEC3',5126,34962),'TEXCOORD_0':app(np.asarray(uv,dtype=np.float32),'VEC2',5126,34962),'JOINTS_0':app(np.asarray(jj,dtype=J.dtype),'VEC4',d['accessors'][at['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app(np.asarray(ww,dtype=np.float32),'VEC4',5126,34962)},'indices':app(np.asarray(ff,dtype=I.dtype).reshape(-1,1),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':len(d['materials'])-1}
bc=cap(root,'Larry - restored oral floor',False,True);tc=tongue_shell()
d['meshes'][0]['primitives']=[body,d['meshes'][0]['primitives'][1],bc];mi=len(d['meshes']);d['meshes'].append({'name':'LarryArticulatedTongue','primitives':[tongue,tc]});ni=len(d['nodes']);d['nodes'].append({'mesh':mi,'name':'LarryArticulatedTongue','skin':0});d['nodes'][33]['children'].append(ni)
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data=struct.pack('<III',0x46546c67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x4e4942)+buf;out.write_bytes(data);print('original tongue faces',sel.sum(),'new cap counts',d['accessors'][bc['indices']]['count']//3,d['accessors'][tc['indices']]['count']//3,'internal weight rows',changed.sum(),sha(data))

