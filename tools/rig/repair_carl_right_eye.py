#!/usr/bin/env python3
"""Restore Carl’s authentic right pupil UV continuity using the complete directly neighboring original atlas pigment. All geometry, original images, and authored clips remain unchanged."""
import sys,struct,json,hashlib,copy
from io import BytesIO
from scipy.ndimage import map_coordinates,distance_transform_edt,gaussian_filter,label,binary_erosion
from scipy.optimize import least_squares
from pathlib import Path
from collections import Counter
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,maximum_flow,breadth_first_order,dijkstra
from scipy.spatial.transform import Rotation
source,out=map(Path,sys.argv[1:]);raw=source.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='81dd8e347713410aa0e0960d551d294874039878'
n,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
d=json.loads(raw[20:20+n]);data=bytearray(raw[n+28:]);assert len(data)==struct.unpack_from('<I',raw,n+20)[0];old=bytes(data)
p=d['meshes'][0]['primitives'][0];attr=p['attributes']
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
 assert 'sparse' not in a
 return np.ndarray((a['count'],k),dtype=dt,buffer=old,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(dt).itemsize),np.dtype(dt).itemsize))
def append(a,arr,target=None):
 a=copy.deepcopy(a)
 while len(data)%4:data.append(0)
 start=len(data);buf=arr.tobytes();data.extend(buf)
 a.pop('byteOffset',None);a['bufferView']=len(d['bufferViews']);a['count']=len(arr)
 for k,f in [('min',np.min),('max',np.max)]:
  if k in a:a[k]=f(arr,axis=0).tolist()
 v={'buffer':0,'byteOffset':start,'byteLength':len(buf)}
 if target is not None:v['target']=target
 d['bufferViews'].append(v);i=len(d['accessors']);d['accessors'].append(a);return i
def clone(i,arr):return append(d['accessors'][i],arr,d['bufferViews'][d['accessors'][i]['bufferView']].get('target'))
P,UV,J,W=map(get,[attr['POSITION'],attr['TEXCOORD_0'],attr['JOINTS_0'],attr['WEIGHTS_0']]);F=get(p['indices']).reshape(-1,3);C=P[F].mean(1)
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);wf=inv[F];count=len(F)
# Actual measured right globe: 26 original textured faces/14 welded outer
# edges. No geometric fold: all projected faces point outward in eye-local
# basis, so repair the demonstrably discontinuous source UV only.
fs=np.array([3668,3762,3781,3909,4025,4026,4059,4117,4155,4204,4229,4253,4294,4300,4301,4369,4394,4426,4453,4454,4458,4475,4495,4499,4546,4562])
select=np.isin(np.arange(len(F)),fs)
ec=Counter(tuple(sorted((int(a),int(b)))) for f in wf[select] for a,b in zip(f,np.roll(f,-1)))
assert Counter(ec.values())=={1:14,2:32}
axis=np.array([.5,0,.866]);axis/=np.linalg.norm(axis);right=np.cross([0,1,0],axis);right/=np.linalg.norm(right);R=np.stack([right,np.cross(axis,right),axis],1);Q=P@R;N=get(attr['NORMAL'])
pr=Q[F[fs]];lo=pr[:,:,:2].min((0,1))-.003;hi=pr[:,:,:2].max((0,1))+.003;res=256
GX,GY=np.meshgrid(np.linspace(lo[0],hi[0],res),np.linspace(hi[1],lo[1],res))
dep=np.full(GX.shape,-np.inf);uvs=np.zeros(GX.shape+(2,));idx=np.full(GX.shape,-1);normals=np.zeros(GX.shape+(3,))
for i in fs:
 a,b,c=Q[F[i]];u=b-a;v=c-a;den=u[0]*v[1]-u[1]*v[0];assert den>0
 A=((GX-a[0])*v[1]-(GY-a[1])*v[0])/den;B=(u[0]*(GY-a[1])-u[1]*(GX-a[0]))/den;z=a[2]+A*u[2]+B*v[2];valid=(A>=-1e-7)&(B>=-1e-7)&(A+B<=1+1e-7)&(z>dep)
 dep[valid]=z[valid];uvs[valid]=UV[F[i,0]]+A[valid,None]*(UV[F[i,1]]-UV[F[i,0]])+B[valid,None]*(UV[F[i,2]]-UV[F[i,0]]);idx[valid]=i
 normals[valid]=N[F[i,0]]+A[valid,None]*(N[F[i,1]]-N[F[i,0]])+B[valid,None]*(N[F[i,2]]-N[F[i,0]])
images=[]
for x in d['images']:
 v=d['bufferViews'][x['bufferView']];o=v['byteOffset'];images.append(np.asarray(Image.open(BytesIO(old[o:o+v['byteLength']])).convert('RGB')).astype(float)/255)
def sample(im,uv):
 return np.stack([map_coordinates(im[:,:,k],[uv[...,1]*(im.shape[0]-1),uv[...,0]*(im.shape[1]-1)],order=1,mode='nearest') for k in range(3)],-1)
tex=sample(images[0],uvs);tex[idx<0]=.25
bad=np.isin(idx,[4475,4454,4495,4499,4546,4562]);healthy=(idx>=0)&~bad
def affine(fi,X,Y):
 a,b,c=Q[F[fi],:2];A=np.c_[np.array([a,b,c]),np.ones(3)];M=np.linalg.solve(A,UV[F[fi]]);return np.stack([X,Y,np.ones_like(X)],-1)@M
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# Fit same-eye healthy pupil boundary (112 original local measured contour
# pixels at this resolution), excluding the actual wrong island discontinuity.
mask=(tex.mean(-1)<.40)&(idx>=0)&(GX>-.16)&(GX<-.126)&(GY>.763)&(GY<.793)
lab,n=label(mask);k=lab[np.unravel_index(np.argmin(np.where(mask,tex.mean(-1),100)),mask.shape)];dark=lab==k
safe=(dark&~binary_erosion(dark))&(distance_transform_edt(~bad)>4)&(GX>-.158)&(GX<-.128)&(GY>.764)&(GY<.792)
coords=np.c_[GX[safe],GY[safe]]
def fitfun(q):
 cx,cy,rx,ry,a=q;rr=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]]);p=(coords-[cx,cy])@rr.T
 return np.sqrt((p[:,0]/rx)**2+(p[:,1]/ry)**2)-1
opt=least_squares(fitfun,[-.145,.777,.01,.010,0],bounds=([-.151,.770,.005,.005,-1],[-.136,.784,.017,.017,1]),loss='soft_l1',f_scale=.1)
assert len(coords)==112 and np.sqrt(np.mean(fitfun(opt.x)**2))<.03
cx,cy,rx,ry,ang=opt.x;xr=(GX-cx)*np.cos(ang)+(GY-cy)*np.sin(ang);yr=-(GX-cx)*np.sin(ang)+(GY-cy)*np.cos(ang);rho=np.sqrt((xr/rx)**2+(yr/ry)**2)
pu=sample(images[0],affine(4394,GX,GY))
pixel=((hi[1]-lo[1])/(res-1),(hi[0]-lo[0])/(res-1))
bound=distance_transform_edt(idx>=0,sampling=pixel);seam_dist=distance_transform_edt(~bad,sampling=pixel)
good=(idx>=0)&(tex.mean(-1)>.60)&(rho>1.30);den=gaussian_filter(good.astype(float),9);sclera=np.stack([gaussian_filter(tex[...,k]*good,9)/np.maximum(den,1e-8) for k in range(3)],-1)
alpha=np.maximum(bad.astype(float),1-smooth(.001,.004,seam_dist))*smooth(.0008,.0035,bound)*smooth(1.12,1.45,rho)
mix=tex*(1-alpha[...,None])+sclera*alpha[...,None];a=(1-smooth(1.16,1.48,rho))*bad;albedo=mix*(1-a[...,None])+pu*a[...,None]
assert np.count_nonzero((albedo.mean(-1)<.4)&bad&(rho<1.2))>650
assert np.max(np.abs(albedo[(bound<.0008)&(idx>=0)]-tex[(bound<.0008)&(idx>=0)]))<1e-7
# Reproject original roughness map and rotate its original tangent-normal
# perturbations into the new eye-local texture axes. No invented maps and
# the original embedded image bytes always remain unmodified.
rough=sample(images[2],uvs);normal=sample(images[1],uvs)*2-1
newuv=np.c_[(Q[:,0]-lo[0])/(hi[0]-lo[0]),(hi[1]-Q[:,1])/(hi[1]-lo[1])]
def normalize(q):return q/np.maximum(np.linalg.norm(q,axis=-1,keepdims=True),1e-12)
def tangents(fi,uv,n):
 e=P[F[fi,1:]]-P[F[fi,0]];duv=uv[F[fi,1:]]-uv[F[fi,0]];det=duv[0,0]*duv[1,1]-duv[0,1]*duv[1,0]
 t=(e[0]*duv[1,1]-e[1]*duv[0,1])/det;b=(e[1]*duv[0,0]-e[0]*duv[1,0])/det
 T=normalize(t-n*np.sum(n*t,axis=-1,keepdims=True));B=np.cross(n,T);sign=np.sign(np.sum(B*b,axis=-1,keepdims=True));return T,B*sign
new_normal=np.zeros_like(normal)
for fi in fs:
 m=idx==fi;n=normalize(normals[m]);t,b=tangents(fi,UV,n);t2,b2=tangents(fi,newuv,n);v=normal[m];world=normalize(t*v[:,0,None]+b*v[:,1,None]+n*v[:,2,None]);new_normal[m]=np.stack([np.sum(world*t2,-1),np.sum(world*b2,-1),np.sum(world*n,-1)],-1)
new_normal=(new_normal+1)*.5
# Fill padding by nearest original projected border so mipmaps never pick
# an unrelated color. No changes inside the actual original border.
near=distance_transform_edt(idx<0,return_distances=False,return_indices=True)
def pad(x):
 q=x.copy();q[idx<0]=x[near[0][idx<0],near[1][idx<0]];return q
def image(a,name):
 b=BytesIO();Image.fromarray(np.uint8(np.clip(pad(a),0,1)*255+.5)).save(b,format='PNG');p=b.getvalue()
 while len(data)%4:data.append(0)
 v=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(data),'byteLength':len(p)});data.extend(p);i=len(d['images']);d['images'].append({'name':name,'bufferView':v,'mimeType':'image/png'});t=len(d['textures']);d['textures'].append({'name':name,'sampler':0,'source':i});return t
al=image(albedo,'Carl_RightEye_AuthenticPupilProjection');rr=image(rough,'Carl_RightEye_OriginalRoughnessProjection');nn=image(new_normal,'Carl_RightEye_OriginalNormalProjection')
mat=copy.deepcopy(d['materials'][0]);mat['name']='Carl_RightEye_AuthenticSourceRepair';mat['pbrMetallicRoughness']['baseColorTexture']={'index':al};mat['pbrMetallicRoughness']['metallicRoughnessTexture']={'index':rr};mat['normalTexture']={'index':nn};mi=len(d['materials']);d['materials'].append(mat)
# Retain every original body and eye triangle, original normals and weights.
# Only 26 right eye UV triangles switch to their repaired source projection.
def piece(choose,patch):
 f=F[choose];use,remap=np.unique(f,return_inverse=True);remap=remap.astype(F.dtype).reshape(-1,1);a={}
 for key,i in attr.items():
  x=get(i)[use]
  if patch and key=='TEXCOORD_0':x=newuv[use].astype(x.dtype)
  a[key]=clone(i,x)
 result=copy.deepcopy(p);result['attributes']=a;result['indices']=clone(p['indices'],remap)
 if patch:result['material']=mi
 return result
d['meshes'][0]['primitives']=[piece(~select,False),piece(select,True)]
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('right eye',len(fs),'faces',len(np.unique(F[select])),'raw rows',14,'welded boundary; fitted source pupil',opt.x,'recovered dark pixels',int(np.count_nonzero((albedo.mean(-1)<.4)&bad&(rho<1.2))),'sha',sha(result))
