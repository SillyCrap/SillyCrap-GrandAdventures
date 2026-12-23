#!/usr/bin/env python3
"""Repair Ja-Wu's one clipped source pupil, preserving other eye, asymmetric gaze,
original sclera, all anatomy, clothing, pipe, geometry, skin and original maps.
Usage: python repair_jawu_pupil.py SOURCE.glb OUT.glb
"""
import json,struct,sys,copy,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates,distance_transform_edt,gaussian_filter
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes();assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='b4c528f7d2697445d28ba1af9b43173a1c308997'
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
def sample(im,uv):
 h,w=im.shape[:2];return np.stack([map_coordinates(im[:,:,c].astype(float),[uv[...,1]*h-.5,uv[...,0]*w-.5],order=1,mode='nearest') for c in range(3)],axis=-1)
pr=d['meshes'][0]['primitives'][0];ats=pr['attributes'];A={k:read(v) for k,v in ats.items()};P=A['POSITION'];U=A['TEXCOORD_0'];F=read(pr['indices']).reshape(-1,3);assert len(F)==11974
# Native ray-to-source mapping confirms that the authentic pupil spans a
# discontinuous seam at source vertex (.0161,.7484,.1995). Four triangles
# surrounding the seam + immediate neighbor carry the original eye surface;
# its own atlas motif at (425.8,503.8) remains intact. Only these five
# existing triangles are projected into a padded chart.
left=[5031,5319,5524,5700,5953]
maps=[img(i) for i in range(3)]
def patch(ids,cen,tx,rx,ry,threshold=182):
 cen=np.array(cen);tx=np.array(tx);ty=np.array([0,1,0]);XY=(P-cen)@np.stack([tx,ty],axis=1)
 R=XY[F[ids]];lo=R.min((0,1))-.003;hi=R.max((0,1))+.003;size=512
 Y,X=np.mgrid[0:size,0:size];X=lo[0]+(X+.5)/size*(hi-lo)[0];Y=hi[1]-(Y+.5)/size*(hi-lo)[1];Q=np.stack([X,Y],axis=-1)
 outputs=[np.zeros((size,size,3),float) for _ in maps];valid=np.zeros((size,size),bool)
 for f,tri in zip(ids,R):
  M=np.stack([tri[1]-tri[0],tri[2]-tri[0]],axis=1);ab=(Q-tri[0])@np.linalg.inv(M).T;bary=np.stack([1-ab[...,0]-ab[...,1],ab[...,0],ab[...,1]],axis=-1);mask=(bary>=-1e-7).all(-1);suv=bary[mask]@U[F[f]]
  for i,im in enumerate(maps):outputs[i][mask]=sample(im,suv)
  valid|=mask
 ind=distance_transform_edt(~valid,return_distances=False,return_indices=True)
 for im in outputs:im[~valid]=im[tuple(ind[:,~valid])]
 rad=np.sqrt((X/rx)**2+(Y/ry)**2);oldcol=outputs[0];brightness=oldcol.mean(-1);clean=(brightness>threshold)&(rad<2.1)&valid
 ix=distance_transform_edt(~clean,return_distances=False,return_indices=True);filled=oldcol[tuple(ix)]
 blend=np.clip((1.65-rad)/.22,0,1)*np.clip((threshold-brightness)/42,0,1)*valid
 al=oldcol*(1-blend[...,None])+filled*blend[...,None]
 uv=np.stack([(425.8+3.2*X/rx)/1024,(503.8-3.7*Y/ry)/1024],axis=-1)
 motif=sample(maps[0],uv);alpha=np.clip((1.18-rad)/.22,0,1)
 al=al*(1-alpha[...,None])+motif*alpha[...,None];outputs[0]=al
 for im in outputs:im[~valid]=im[tuple(ind[:,~valid])]
 return outputs,XY,lo,hi
L,LXY,Llo,Lhi=patch(left,[.0161,.7484,.1995],[1,0,0],.0090,.0090,205)
outputs=L
mat=copy.deepcopy(d['materials'][0]);mat['name']='Ja-Wu · localized clipped pupil restoration';mat['pbrMetallicRoughness']['baseColorTexture']['index']=new_img(outputs[0],'Ja-Wu authentic pupil albedo');mat['normalTexture']['index']=new_img(outputs[1],'Ja-Wu original pupil normals projected');mat['pbrMetallicRoughness']['metallicRoughnessTexture']['index']=new_img(outputs[2],'Ja-Wu original pupil roughness projected');d['materials'].append(mat)
oldF=F.copy();cut=left;mask=~np.isin(np.arange(len(F)),cut);pr['indices']=append(pr['indices'],F[mask].reshape(-1,1))
ri=np.unique(F[left]);rr=np.searchsorted(ri,F[left])
rpr=copy.deepcopy(pr);rpr['material']=len(d['materials'])-1
for k,vals in A.items():
 q=vals[ri].copy()
 if k=='TEXCOORD_0':
  q=np.column_stack([(LXY[ri,0]-Llo[0])/(Lhi[0]-Llo[0]),(Lhi[1]-LXY[ri,1])/(Lhi[1]-Llo[1])]).astype(vals.dtype)
 rpr['attributes'][k]=append(pr['attributes'][k],q)
rpr['indices']=append(pr['indices'],rr.astype(oldF.dtype).reshape(-1,1));d['meshes'][0]['primitives'].append(rpr)
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
result=struct.pack('<III',0x46546c67,2,12+8+len(js)+8+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob
out.write_bytes(result);print('5 local eye triangles, original art intact',hashlib.sha1(b'blob %d\0'%len(result)+result).hexdigest())
Image.fromarray(np.uint8(np.clip(outputs[0],0,255))).save(out.with_suffix('.png'))
