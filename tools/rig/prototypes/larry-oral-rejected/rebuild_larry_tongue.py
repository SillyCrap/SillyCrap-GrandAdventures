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
# All true root seam points have no tongue weights. For interior patch points,
# interpolate only on connected actual tongue surface with fixed original
# curve controls and exact fixed mouth-root constraints.
se=F[sel];edges=np.sort(np.concatenate([se[:,[0,1]],se[:,[1,2]],se[:,[2,0]]]),axis=1);unique,cts=np.unique(edges,axis=0,return_counts=True)
rootv=np.unique(unique[cts==1]);assert len(rootv)==48 and wo[rootv].max()==0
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
assert len(loops)==1;root=loops[0];assert len(root)==48 and np.max(wo[root])==0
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
 assert max(np.ptp(weights[inv==k],axis=0).max() for k in loop)<.00001
 norm=np.array([.37735574,.91334575,.15297776]);norm/=np.linalg.norm(norm);X=np.cross(norm,[1.,0.,0.]);X/=np.linalg.norm(X);Y=np.cross(norm,X);xy=(pos-pos.mean(0))@np.stack([X,Y],axis=1);
 remain=F[~sel] if body_side else F[sel]
 existing={tuple(sorted((int(a),int(b)))) for f in remain for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0]))}
 forbidden={(a,b) for a in range(len(loop)) for b in range(a+2,len(loop)) if (b+1)%len(loop)!=a and tuple(sorted((int(loop[a]),int(loop[b])))) in existing}
 faces=ears(xy,forbidden)
 # Scale to a 128px texture with seam colors projected from actual source.
 uv=(xy-xy.min(0))/np.maximum(np.ptp(xy,axis=0),1e-8)*.9+.05
 edgecolors=[]
 for k in loop:
  r=np.flatnonzero(inv==k)
  # Body floor takes original adjacent body surface color, tongue uses selected exterior.
  support=np.unique(I[~sel] if body_side else I[sel]); rr=r[np.isin(r,support)]; rr=r if not len(rr) else rr
  edgecolors.append(np.median(rgb[rr],axis=0))
 edgecolors=np.array(edgecolors)
 yy,xx=np.mgrid[0:128,0:128];grid=np.stack([xx/127,yy/127],axis=-1)
 color=griddata(uv,edgecolors,grid,method='linear');nearest=griddata(uv,edgecolors,grid,method='nearest');color=np.where(np.isfinite(color),color,nearest)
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
 return {'attributes':{'POSITION':app(pos,'VEC3',5126,34962,True),'NORMAL':app(norm.astype(np.float32),'VEC3',5126,34962),'TEXCOORD_0':app(uv.astype(np.float32),'VEC2',5126,34962),'JOINTS_0':app((origJ if body_side else J)[rows],'VEC4',d['accessors'][at['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app((origW if body_side else W)[rows],'VEC4',5126,34962)},'indices':app(faces.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':len(d['materials'])-1}
bc=cap(root,'Larry - restored oral floor',False,True);tc=cap(root,'Larry - tongue root',True)
d['meshes'][0]['primitives']=[body,d['meshes'][0]['primitives'][1],bc];mi=len(d['meshes']);d['meshes'].append({'name':'LarryArticulatedTongue','primitives':[tongue,tc]});ni=len(d['nodes']);d['nodes'].append({'mesh':mi,'name':'LarryArticulatedTongue','skin':0});d['nodes'][33]['children'].append(ni)
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data=struct.pack('<III',0x46546c67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x4e4942)+buf;out.write_bytes(data);print('original tongue faces',sel.sum(),'new cap triangles',2*(len(root)-2),'internal weight rows',changed.sum(),sha(data))
