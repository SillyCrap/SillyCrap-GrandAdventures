#!/usr/bin/env python3
"""Repair detached Casey hat's cross-island texture distortion and localized
ear UV stripes. Preserve geometry, original authored animations, 77 controls,
materials on all other surfaces and every original image byte.
Usage: python repair_casey_hat_uv.py SOURCE.glb OUT.glb
"""
import json,struct,sys,copy,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates,gaussian_filter
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='3d795a8858655614a192e1cb7c232d09fea69be2'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);old=raw[28+n:];blob=bytearray(old)
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=old,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
def append(srcidx,vals):
 vals=np.ascontiguousarray(vals)
 while len(blob)%4:blob.append(0)
 a=copy.deepcopy(d['accessors'][srcidx]);v=copy.deepcopy(d['bufferViews'][a['bufferView']]);v['byteOffset']=len(blob);v['byteLength']=vals.nbytes;v.pop('byteStride',None);d['bufferViews'].append(v);a['bufferView']=len(d['bufferViews'])-1;a.pop('byteOffset',None);a['count']=len(vals)
 if 'min' in a:a['min']=vals.min(0).tolist()
 if 'max' in a:a['max']=vals.max(0).tolist()
 d['accessors'].append(a);blob.extend(vals.tobytes());return len(d['accessors'])-1
def img(i):
 v=d['bufferViews'][d['images'][i]['bufferView']];b=v.get('byteOffset',0);return np.array(Image.open(io.BytesIO(old[b:b+v['byteLength']])).convert('RGB'))
def new_img(im,name):
 b=io.BytesIO();Image.fromarray(np.uint8(np.clip(im,0,255))).save(b,format='PNG',optimize=True);r=b.getvalue()
 while len(blob)%4:blob.append(0)
 d['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':len(r)});blob.extend(r);d['images'].append({'name':name,'bufferView':len(d['bufferViews'])-1,'mimeType':'image/png'});d['textures'].append({'source':len(d['images'])-1,'sampler':0});return len(d['textures'])-1
A=img(0);H,W=A.shape[:2];assert (H,W)==(1024,1024)
def sample(y,x):
 return np.stack([map_coordinates(A[:,:,c].astype(float),[y,x],order=1,mode='nearest') for c in range(3)],axis=-1)
# Hat upper rings unwrap to continuous polar atlas; physical band between two
# original band rings .858/.881 at rear and .892/.915 at front. Preserve
# exactly the geometry and the original single detached hat bone.
p=d['meshes'][1]['primitives'][0];at=p['attributes'];P=read(at['POSITION']);uv=read(at['TEXCOORD_0']);assert len(P)==506
base=(P[:,[0,2]]-[-.007,.371]);angle=np.arctan2(base[:,1]/.109,base[:,0]/.08);R=np.linalg.norm(base/[.08,.109],axis=1);group=np.where(uv[:,0]<.62,0,np.where(uv[:,0]<.68,1,2))
# radius normalized per authored ring, not based on screen projection.
radius=np.zeros(len(P));bottom=(group==0);band=(group==2);top=(group==1)
radius[bottom]=np.where(R[bottom]<.05,0,np.where(R[bottom]<1.1,.6,.985))
radius[band]=np.where((P[band,1]-.159*(P[band,2]-.371))<.885,.63,.51) # outer/bottom vs narrower/upper
# use original normals to distinguish brim and crown despite same source UV island
N=read(at['NORMAL']);brim=top&(N[:,1]>.85)&(R>.5);radius[brim]=np.where(R[brim]>1.4,.985,.69)
cap=top&~brim;radius[cap]=np.interp(R[cap],[0,.46,.70,.88],[0,.17,.30,.42])
uv2=np.zeros_like(uv);uv2[:,0]=np.where(bottom,.775,.265)+radius*np.cos(angle)*np.where(bottom,.207,.245);uv2[:,1]=.5+radius*np.sin(angle)*np.where(bottom,.207,.245)
# Source felt and leather from authentic atlas areas; no old image bytes changed.
S=1024;yy,xx=np.mgrid[0:S,0:S];x=(xx+.5)/S;y=(yy+.5)/S;left=x<.54
qx=(x-np.where(left,.265,.775))/np.where(left,.245,.207);qy=(y-.5)/np.where(left,.245,.207);rad=np.sqrt(qx*qx+qy*qy);theta=np.arctan2(qy,qx)
# Continuous source felt field sampled from original hat crown island.
felt=sample(515+7*np.sin(5*qy+2*qx)+3*np.cos(10*qx),704+5*np.sin(4*qx+3*qy)+3*np.cos(10*qy))
# Source leather strip, not cross-island stripes; darker understated band.
leath=sample(518+13*np.sin(theta*2)+7*np.cos(theta*5),747+6*np.cos(theta*3))
# contrast matches concept dark brown strap; no other surface altered
leath*=np.array([.74,.71,.70])
mix=np.clip((rad-.51)/.008,0,1)*np.clip((.63-rad)/.008,0,1)*left
al=felt*(1-mix[...,None])+leath*mix[...,None]
# Subtle original felt shadow inside underside; fine dark brim binding.
al*=np.where(left,1.,.80)[...,None]
edge=np.clip((rad-.966)/.015,0,1)
al=al*(1-edge[...,None])+leath*edge[...,None]
# Do not create faux metal or stripes; only faint source-grain variation.
rng=np.random.default_rng(822);grain=gaussian_filter(rng.normal(size=(S,S)),.7);al+=grain[...,None]*2.2
newtex=new_img(al,'Casey authentic felt-and-leather hat remap')
p['attributes']['TEXCOORD_0']=append(at['TEXCOORD_0'],uv2)
d['materials'][1]['pbrMetallicRoughness']['baseColorTexture']['index']=newtex
# Ear back/front original UV islands are far apart (U .416 vs .864),
# so shared triangles sample red/white sock and unrelated leather. Remap
# only the 148 ear vertices into a single continuous original brown fur
# patch. Since each ear has existing geometry normals and skin they retain
# true shadow and existing bone behavior; do not alter any other UV row.
p=d['meshes'][0]['primitives'][0];at=p['attributes'];P=read(at['POSITION']);UV=read(at['TEXCOORD_0']);J=read(at['JOINTS_0']);Wg=read(at['WEIGHTS_0']);names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
for name in ('casey_ear.L','casey_ear.R'):
 i=names.index(name);mask=((J==i)&(Wg>.9)).any(1);assert mask.sum()==74
 q=P[mask];h=(q[:,1]-q[:,1].min())/np.ptp(q[:,1]);t=(q[:,2]-q[:,2].min())/np.ptp(q[:,2])
 # Actual source region around original front-side brown fur, avoiding red/white
 # boundary in original outer-side patch; a soft medium brown gradient, no hard stripe.
 UV[mask,0]=(418+20*t)/1024;UV[mask,1]=(434+14*h)/1024
p['attributes']['TEXCOORD_0']=append(at['TEXCOORD_0'],UV)
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob)
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
result=struct.pack('<III',0x46546c67,2,12+8+len(js)+8+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob
out.write_bytes(result)
print('hat UV 506 rows, ear UV 148 rows, one new source-derived albedo; all other old buffers intact',hashlib.sha1(b'blob %d\0'%len(result)+result).hexdigest())
