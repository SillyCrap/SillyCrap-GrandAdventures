#!/usr/bin/env python3
"""Restore Ralph's physically folded right-pupil surface and actual damaged
UV island joins. Retopologize only the measured 42-face interior eye bulb
patch, leaving the actual 16-edge eye contour, eyelids, left eye, spectacles,
role rig and original texture payloads untouched. Transfer the authentic
left-eye pupil/iris artwork by mirrored eye-local projection, then blend into
the right eye's original boundary texels. No generated replacement iris."""
import json,struct,sys,copy,hashlib,io
from pathlib import Path
from collections import Counter,defaultdict
import numpy as np
from PIL import Image
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import map_coordinates,distance_transform_edt
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='165d7f919af3f09151ee0486b2bce894e4c7c03e'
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
attrs={k:read(a) for k,a in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);uv=attrs['TEXCOORD_0'];Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);faces=iv[F]
core=np.array([4862,4901,4953,4974,4980,4989,4997,5026,5036,5087,5115,5155,5183,5197,5218,5229,5247,5344,5347,5354,5358,5431,5435,5470,5488,5492,5493,5498,5508,5511,5521,5529,5561,5638,5702,5787,5349,5417,5467,5624,5832,5607])
m=np.isin(np.arange(len(F)),core)
ring=np.array([2479,2415,2366,2349,2406,2378,2513,2601,2667,2639,2726,2869,2879,2860,2746,2652])
edge_faces=defaultdict(list)
for i,f in enumerate(faces):
 for a,b in zip(f,np.roll(f,-1)):edge_faces[tuple(sorted((a,b)))].append(i)
seams={(a,b) for i in core for a,b in zip(faces[i],np.roll(faces[i],-1)) if any(not m[k] for k in edge_faces[tuple(sorted((a,b)))])}
assert seams=={(a,b) for a,b in zip(ring,np.roll(ring,-1))}
def unit(v):return v/max(np.linalg.norm(v),1e-12)
def basis(side):
 axis=unit(np.array([side*.57,.04,.82]));right=unit(np.cross([0,1,0],axis));vertical=np.cross(axis,right)
 return np.stack([right,vertical,axis],axis=1)
R=basis(1);L=basis(-1);cen=np.array([.169,.931,.14]);leftcen=np.array([-.067,.931,.14]);rp=(P-cen)@R;lp=(P-leftcen)@L
# Eye surface source is folded: two pairs project within 1–3 mm but differ
# in depth by 4–5 mm. Reconstruct only central interior with continuous
# fitted curved surface, fixing the actual left/right upper/lower eyelid boundary.
local=(Q-cen)@R;boundary=local[ring];loop=boundary[:,:2]
interior=np.setdiff1d(np.unique(faces[m]),ring);assert len(interior)==14
# fit source valid eye shape while downweighting near-coincident folded points.
samples=np.r_[boundary,local[interior]]
# average actual near duplicate projected depth in the fold, instead of preserving the seam.
good=[];used=set()
for i in range(len(interior)):
 if i in used:continue
 close=np.flatnonzero(np.linalg.norm(local[interior,:2]-local[interior[i],:2],axis=1)<.004)
 good.append(local[interior[close]].mean(0));used.update(close.tolist())
samples=np.r_[boundary,np.array(good)]
fit=RBFInterpolator(samples[:,:2]/.04,samples[:,2]/.04,smoothing=np.r_[np.zeros(len(boundary)),np.full(len(good),.035)],kernel='thin_plate_spline')
def depth(xy):return fit(np.atleast_2d(xy)/.04).ravel()*.04
def cross(a,b,c):
 v=b-a;w=c-a;return v[0]*w[1]-v[1]*w[0]
def contained(p,a,b,c,tol=1e-11):return min(cross(a,b,p),cross(b,c,p),cross(c,a,p))>=-tol
# Constrained ear clipping then insert interior ~7mm samples and improve
# triangle quality by flipping legal internal edges. Every original border
# edge is fixed; no new cracks or overlapping projected triangles.
points=loop.tolist();rem=list(range(len(loop)));tri=[]
while len(rem)>3:
 ears=[]
 for j,b in enumerate(rem):
  a=rem[j-1];c=rem[(j+1)%len(rem)]
  if cross(loop[a],loop[b],loop[c])<=1e-10:continue
  if any(contained(loop[k],loop[a],loop[b],loop[c],-1e-11) for k in rem if k not in (a,b,c)):continue
  ears.append((cross(loop[a],loop[b],loop[c]),j,a,b,c))
 assert ears;_,j,a,b,c=max(ears);tri.append([a,b,c]);rem.pop(j)
tri.append(rem)
for x in np.arange(-.035,.047,.008):
 for y in np.arange(-.043,.041,.008):
  p=np.array([x,y]);pts=np.asarray(points)
  if np.min(np.linalg.norm(pts-p,axis=1))<.0045:continue
  for i,(a,b,c) in enumerate(tri):
   if contained(p,pts[a],pts[b],pts[c],-1e-7):
    j=len(points);points.append(p.tolist());tri[i]=[a,b,j];tri.extend([[b,c,j],[c,a,j]]);break
pts=np.array(points);border={tuple(sorted((i,(i+1)%len(loop)))) for i in range(len(loop))}
def quality(f):
 q=pts[f];return cross(*q)/(sum(np.linalg.norm(q-np.roll(q,-1,axis=0),axis=1)**2)+1e-12)
for _ in range(300):
 sedges=defaultdict(list)
 for i,f in enumerate(tri):
  for a,b in zip(f,np.roll(f,-1)):sedges[tuple(sorted((a,b)))].append(i)
 changed=False
 for (a,b),ff in sedges.items():
  if len(ff)!=2 or (a,b) in border:continue
  c=next(x for x in tri[ff[0]] if x not in (a,b));e=next(x for x in tri[ff[1]] if x not in (a,b))
  if (min(c,e),max(c,e)) in sedges:continue
  if cross(pts[c],pts[e],pts[a])*cross(pts[c],pts[e],pts[b])>=0:continue
  alt=[[c,e,a],[e,c,b]];alt=[f if quality(f)>0 else f[::-1] for f in alt]
  if min(quality(f) for f in alt)>min(quality(tri[i]) for i in ff)+1e-5:
   tri[ff[0]],tri[ff[1]]=alt;changed=True;break
 if not changed:break
fs=np.array(tri);E=Counter(tuple(sorted((a,b))) for f in fs for a,b in zip(f,np.roll(f,-1)));assert {e for e,n in E.items() if n==1}==border and all(n in (1,2) for n in E.values())
assert min(quality(f) for f in fs)>0
Z=depth(pts);Z[:len(loop)]=boundary[:,2];pos=np.c_[pts,Z]@R.T+cen
# Preserve exact original boundary world positions (no weld shift).
for k,weld in enumerate(ring):pos[k]=P[np.flatnonzero(iv==weld)[0]]
print('42 actual folded pupil/iris faces,',len(interior),'interior source welds ->',len(fs),'clean triangles',len(pts),'welds; 16 exact boundary welds preserved')
# Build an original-source-derived local eye texture. Rasterize exact left and
# right atlas UVs onto eye-local planes, selecting visible frontmost triangles.
# The local patch mirror uses actual source slit pupil, not generated art.
image_arrays=[]
for image in d['images']:
 v=d['bufferViews'][image['bufferView']];o=v.get('byteOffset',0);im=Image.open(io.BytesIO(oldbin[o:o+v['byteLength']])).convert('RGB');image_arrays.append(np.asarray(im).astype(float)/255)
res=384;lo=np.array([-.053,-.054]);hi=np.array([.053,.054])
gridx=np.linspace(lo[0],hi[0],res);gridy=np.linspace(hi[1],lo[1],res)
GX,GY=np.meshgrid(gridx,gridy)
def raster(coords,ids,xx,yy):
 shape=xx.shape;dep=np.full(shape,-np.inf);UV=np.zeros(shape+(2,));faceid=np.full(shape,-1,int)
 for fi in ids:
  p=coords[F[fi]];a,b,c=p[:,:2];den=cross(a,b,c)
  if abs(den)<1e-12:continue
  u=((xx-a[0])*(c[1]-a[1])-(yy-a[1])*(c[0]-a[0]))/den
  v=((b[0]-a[0])*(yy-a[1])-(b[1]-a[1])*(xx-a[0]))/den
  zz=p[0,2]+u*(p[1,2]-p[0,2])+v*(p[2,2]-p[0,2])
  mask=(u>=-1e-7)&(v>=-1e-7)&(u+v<=1+1e-7)&(zz>dep)
  if not mask.any():continue
  dep[mask]=zz[mask];UV[mask]=uv[F[fi,0]]+u[mask,None]*(uv[F[fi,1]]-uv[F[fi,0]])+v[mask,None]*(uv[F[fi,2]]-uv[F[fi,0]]);faceid[mask]=fi
 good=faceid>=0
 assert good.any()
 nearest=distance_transform_edt(~good,return_distances=False,return_indices=True)
 UV[~good]=UV[nearest[0][~good],nearest[1][~good]]
 return UV,good
lc=lp[F].mean(1)
# Complete actual left eye projection source contains true intact iris/pupil
# plus its surrounding boundary. Source-side pupil local coordinates are
# mirrored into right eye and shifted slightly to match original pupil center.
leftids=np.flatnonzero((np.abs(lc[:,0])<.063)&(np.abs(lc[:,1])<.060)&(lc[:,2]>-.045))
# Source right original boundary texels remain in final blend. Raster all
# local right triangles to ensure edge padding matches adjacent original art.
rc=rp[F].mean(1);rightids=np.flatnonzero((np.abs(rc[:,0])<.063)&(np.abs(rc[:,1])<.060)&(rc[:,2]>-.045))
rightuv,_=raster(rp,rightids,GX,GY)
leftuv,leftvalid=raster(lp,leftids,-GX+.008,GY)
_,patch_mask=raster(rp,core,GX,GY)
# ensure exact projected NEW outline, no holes where old folded projection
# had cracks; derive polygon mask from actual preserved contour winding.
inside=np.zeros_like(GX,dtype=bool)
for a,b in zip(loop,np.roll(loop,-1,axis=0)):
 if abs(a[1]-b[1])>1e-12:inside^=((a[1]>GY)!=(b[1]>GY))&(GX<(b[0]-a[0])*(GY-a[1])/(b[1]-a[1])+a[0])
dist=distance_transform_edt(inside)*(hi[0]-lo[0])/(res-1)
alpha=np.clip(dist/.007,0,1);alpha=alpha*alpha*(3-2*alpha)
# Broader center mirror removes actual wrong-atlas white pupil faces.
alpha*=inside
def sample_texture(tex,uvs):
 x=np.clip(uvs[...,0]*(tex.shape[1]-1),0,tex.shape[1]-1);y=np.clip(uvs[...,1]*(tex.shape[0]-1),0,tex.shape[0]-1)
 return np.stack([map_coordinates(tex[:,:,k],[y,x],order=1,mode='nearest') for k in range(3)],axis=-1)
leftcolor=sample_texture(image_arrays[0],leftuv);rightcolor=sample_texture(image_arrays[0],rightuv)
albedo=rightcolor*(1-alpha[...,None])+leftcolor*alpha[...,None]
# The new eye UV axes differ from the original source islands; keep the
# material smooth and derive actual roughness from the same mirrored source
# samples. Avoid misoriented tangent normal spikes from source robe islands.
rightrough=sample_texture(image_arrays[2],rightuv);leftrough=sample_texture(image_arrays[2],leftuv)
rough=rightrough*(1-alpha[...,None])+leftrough*alpha[...,None]
def append_image(a,name):
 im=Image.fromarray(np.uint8(np.clip(a,0,1)*255+.5));buf=io.BytesIO();im.save(buf,format='PNG');data=buf.getvalue()
 while len(blob)%4:blob.append(0)
 view=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':len(data)});blob.extend(data);ii=len(d['images']);d['images'].append({'name':name,'bufferView':view,'mimeType':'image/png'});ti=len(d['textures']);d['textures'].append({'name':name,'sampler':0,'source':ii});return ti
al=append_image(albedo,'Ralph_RightEye_AuthenticIrisProjection');rr=append_image(rough,'Ralph_RightEye_OriginalRoughnessProjection')
mat=copy.deepcopy(d['materials'][0]);mat['name']='Ralph_RightEye_RepairedSourceIris';mat['pbrMetallicRoughness']['baseColorTexture']={'index':al};mat['pbrMetallicRoughness']['metallicRoughnessTexture']={'index':rr};mat.pop('normalTexture',None);mi=len(d['materials']);d['materials'].append(mat)
# Body original geometry/material remains exactly for all nonpatch faces.
br=np.unique(F[~m]);reindex=np.full(len(P),-1,int);reindex[br]=np.arange(len(br));body={k:v[br] for k,v in attrs.items()};bf=reindex[F[~m]]
# Smooth curve normals from actual fitted graph, exact neighboring body seam
# normals and weights. Blend internal material skin from source nearby eye
# original joint weighting to head-centric globe while leaving boundary intact.
eye={k:[] for k in attrs};head=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']].index('head')
J=np.concatenate([attrs['JOINTS_0'],attrs['JOINTS_1']],axis=1);W=np.concatenate([attrs['WEIGHTS_0'],attrs['WEIGHTS_1']],axis=1);K=len(d['skins'][0]['joints'])
def dense(rows):
 result=np.zeros((len(rows),K))
 for i,row in enumerate(rows):np.add.at(result[i],J[row],W[row])
 return result
eye_rows=np.unique(F[m]);DW=dense(eye_rows);orig_uv_points=rp[eye_rows,:2]
for i,p in enumerate(pts):
 if i<len(loop):
  rows=br[iv[br]==ring[i]];assert len(rows);ri=int(rows[np.argmax(attrs['NORMAL'][rows]@R[:,2])])
  n=attrs['NORMAL'][ri];j=J[ri];w=W[ri]
 else:
  eps=.0003;dx=(depth(p+[eps,0])-depth(p-[eps,0]))[0]/(2*eps);dy=(depth(p+[0,eps])-depth(p-[0,eps]))[0]/(2*eps);n=unit(R@np.array([-dx,-dy,1.]))
  distances=np.linalg.norm(orig_uv_points-p,axis=1);k=np.argsort(distances)[:8];q=1/np.maximum(distances[k],.002)**2;q/=q.sum();weights=DW[k].T@q
  # Actual eye bulb predominantly follows head, unlike source incidental arm
  # influence. Ramp only within central region, never at preserved contour.
  de=min(np.linalg.norm(p-loop,axis=1));blend=.5*np.clip(de/.025,0,1);weights*=1-blend;weights[head]+=blend
  j=np.argsort(weights)[-8:][::-1];w=weights[j];w/=w.sum()
 uvnew=np.array([(p[0]-lo[0])/(hi[0]-lo[0]),(hi[1]-p[1])/(hi[1]-lo[1])])
 row={'POSITION':pos[i],'NORMAL':n,'TEXCOORD_0':uvnew,'JOINTS_0':j[:4],'WEIGHTS_0':w[:4],'JOINTS_1':j[4:],'WEIGHTS_1':w[4:]}
 for k in eye:eye[k].append(row[k])
def makeprim(vs,f,material):
 pp=copy.deepcopy(pr);pp['material']=material
 for k,accidx in pr['attributes'].items():pp['attributes'][k]=append(accidx,np.asarray(vs[k],dtype=attrs[k].dtype))
 pp['indices']=append(pr['indices'],np.asarray(f,dtype=F.dtype).reshape(-1,1));return pp
d['meshes'][0]['primitives'][0]=makeprim(body,bf,pr.get('material',0))
# Retain old tiny mouth fixture surface index 1. New iris is a material
# surface of the same body mesh, not a detached skin or new eyeball object.
d['meshes'][0]['primitives'].append(makeprim(eye,fs,mi))
d['buffers'][0]['byteLength']=len(blob);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);blob+=b'\0'*((-len(blob))%4)
out.write_bytes(b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(blob))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(blob),0x004e4942)+blob)
Image.fromarray(np.uint8(np.clip(albedo,0,1)*255+.5)).save(out.with_suffix('.eye.png'))
