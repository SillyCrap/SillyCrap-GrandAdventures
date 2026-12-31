"""Small dependency reader, no teacher inputs to inference. NumPy + SciPy + Pillow."""
from pathlib import Path
import struct, json
import numpy as np
from scipy.ndimage import uniform_filter, map_coordinates, gaussian_filter
from PIL import Image
def read_exr(path):
 b=Path(path).read_bytes();assert b[:4]==b'\x76\x2f\x31\x01'
 i=8;attrs={}
 while b[i]:
  e=b.index(0,i);key=b[i:e].decode();i=e+1;e=b.index(0,i);typ=b[i:e].decode();i=e+1;sz=struct.unpack_from('<I',b,i)[0];i+=4;attrs[key]=(typ,b[i:i+sz]);i+=sz
 i+=1
 assert attrs['compression'][1]==b'\0','Only uncompressed scanline EXR; set exr_codec NONE'
 x0,y0,x1,y1=struct.unpack('<4i',attrs['dataWindow'][1]);W=x1-x0+1;H=y1-y0+1
 d=attrs['channels'][1];j=0;channels=[]
 while d[j]:
  e=d.index(0,j);name=d[j:e].decode();pixel=struct.unpack_from('<i',d,e+1)[0];channels.append((name,pixel));j=e+17
 offs=struct.unpack_from('<'+'Q'*H,b,i)
 out={n:np.empty((H,W),np.float32) for n,_ in channels}
 for o in offs:
  y,s=struct.unpack_from('<ii',b,o);k=o+8
  for name,t in channels:
   typ={0:'<u4',1:'<f2',2:'<f4'}[t];dtype=np.dtype(typ);out[name][y-y0]=np.frombuffer(b,dtype=dtype,count=W,offset=k);k+=W*dtype.itemsize
 return out
def channel(a,suffix):
 # Blender 5.1 names the native object/material passes explicitly. Never substitute RGB or a guessed channel.
 aliases={'IndexOB.X':('IndexOB.X','Object Index.X'),'IndexMA.X':('IndexMA.X','Material Index.X')}
 names=aliases.get(suffix,(suffix,)); matches=[v for k,v in a.items() if any(k.endswith(n) for n in names)]
 if len(matches)!=1:raise ValueError(f'Expected exactly one native channel {suffix}, got {len(matches)}')
 return matches[0]
def linear_to_srgb(c):
 c=np.maximum(np.asarray(c,np.float32),0);return np.where(c<=.0031308,12.92*c,1.055*np.power(c,1/2.4)-.055)
def tonemap(c):
 # Display-space cheap baseline: deterministic approximate filmic shoulder, no teacher pixel.
 x=np.maximum(c,0)*1.35
 return np.clip(linear_to_srgb(x/(1+x*.72)),0,1)
def read_view(d,q,manifest,teacher=True):
 a=read_exr(Path(d)/(f"{q['i']:03d}_cheap.exr"))
 lin=np.stack([channel(a,'Combined.'+k) for k in 'RGB'],axis=-1)
 dep=channel(a,'.Depth.Z')
 norm=np.stack([channel(a,'Normal.'+k) for k in 'XYZ'],axis=-1)
 sem=np.rint(channel(a,'IndexOB.X')).astype(np.int32)
 mat=np.rint(channel(a,'IndexMA.X')).astype(np.int32)
 dep=np.where(np.isfinite(dep)&(dep<300),dep,0)
 base=tonemap(lin)
 r={'q':q,'base':base,'linear':lin,'depth':dep,'normal':np.clip(norm,-1,1),'semantic':sem,'material':mat}
 if teacher:r['target']=np.asarray(Image.open(Path(d)/(f"{q['i']:03d}_teacher.png")).convert('RGB'),dtype=np.float32)/255
 return r
def camera_rays(q,H,W):
 px,py=np.meshgrid((np.arange(W)+.5)/W*2-1,1-(np.arange(H)+.5)/H*2)
 local=np.stack([px,py,np.ones_like(px),np.ones_like(px)],axis=-1)@np.linalg.inv(np.asarray(q['projection'])).T
 ray=local[...,:3]/np.maximum(np.abs(local[...,3:]),1e-8)
 ray=ray/np.maximum(np.linalg.norm(ray,axis=-1,keepdims=True),1e-8)
 ray=ray@np.asarray(q['camera_matrix'])[:3,:3].T
 return ray.astype(np.float32)
def family_map(manifest):
 out={}
 for q in manifest['materials']:
  n=q['name'].lower()
  if 'ground' in n:k=1
  elif 'plant_bark' in n:k=2
  elif 'plant_needles' in n:k=3
  elif 'plant_snow' in n or n.endswith('_7'):k=4
  elif 'plant_solid' in n:k=5
  elif n.endswith(('_0','_1','_4','_17','_25','_26')):k=6
  elif n.endswith(('_8','_16','_27')):k=7
  elif n.endswith(('_2','_3','_10','_14','_15','_19','_22','_23')):k=8
  elif 'glass' in n:k=9
  elif 'jar' in n or 'honey' in n:k=10
  elif 'stiffles' in n or 'larry' in n or 'character' in n:k=11
  else:k=12
  out[q['id']]=k
 return out
def features(v,man,context=True):
 rgb=v['base'];H,W=rgb.shape[:2];depth=v['depth'];normal=v['normal'];sem=v['semantic'];mat=v['material']
 fm=family_map(man);family=np.zeros_like(mat)
 for i,k in fm.items():family[mat==i]=k
 one=np.eye(7,dtype=np.float32)[np.clip(sem,0,6)]
 mone=np.eye(13,dtype=np.float32)[np.clip(family,0,12)]
 z=np.log1p(depth)/5
 rays=camera_rays(v['q'],H,W)
 sun=np.array(v['q']['sun_direction'],np.float32)
 light=np.broadcast_to(sun,(H,W,3))
 ndl=np.clip(-np.sum(normal*light,axis=-1),0,1)
 # Camera-relative directional features only, no pixel coordinate, absolute world position,
 # reference image, per-view identity/time embedding or detailed teacher textures.
 arr=[rgb,z[...,None],normal,one,mone,rays,light,ndl[...,None],(depth>0)[...,None]]
 if context:
  continuous=np.concatenate([rgb,z[...,None],normal,one],axis=-1)
  for size in [3,7,13]:
   mu=uniform_filter(continuous,size=(size,size,1),mode='nearest')
   arr.append(mu)
   if size!=13:arr.append(np.sqrt(np.maximum(uniform_filter(continuous*continuous,size=(size,size,1),mode='nearest')-mu*mu,0)))
 return np.concatenate(arr,axis=-1).astype(np.float32)
def read_dataset(path,teacher=True):
 d=Path(path);man=json.loads((d/'manifest.json').read_text());views=[read_view(d,q,man,teacher) for q in man['views']]
 return man,views
def reproject(a,b):
 H,W=a['depth'].shape;ra=camera_rays(a['q'],H,W);oa=np.array(a['q']['camera_matrix'])[:3,3]
 w=ra*a['depth'][...,None]+oa
 bm=np.array(b['q']['camera_matrix']);bp=np.array(b['q']['projection'])
 wh=np.concatenate([w,np.ones((H,W,1))],axis=-1)
 cp=wh@np.linalg.inv(bm).T@bp.T
 xy=cp[...,:2]/np.maximum(cp[...,3:],1e-8)
 bx=(xy[...,0]+1)*W/2-.5;by=(1-xy[...,1])*H/2-.5
 coord=np.stack([by,bx])
 d2=map_coordinates(b['depth'],coord,order=1,mode='constant',cval=0)
 sem2=map_coordinates(b['semantic'].astype(float),coord,order=0,mode='constant',cval=-1)
 exp=np.linalg.norm(w-bm[:3,3],axis=-1)
 mask=(a['depth']>0)&(d2>0)&(np.abs(d2-exp)<np.maximum(.12,exp*.018))&(a['semantic']==sem2)&(bx>=0)&(bx<W-1)&(by>=0)&(by<H-1)&(cp[...,3]>0)
 return coord,mask
def warp(x,c):return np.stack([map_coordinates(x[...,i],c,order=1,mode='nearest') for i in range(3)],axis=-1)
def metrics(pred,target):
 mse=np.mean((pred-target)**2);mae=np.mean(abs(pred-target))
 # true local structural similarity on display luma
 a=pred@np.array([.2126,.7152,.0722]);b=target@np.array([.2126,.7152,.0722])
 ma=gaussian_filter(a,1.5);mb=gaussian_filter(b,1.5);va=gaussian_filter(a*a,1.5)-ma*ma;vb=gaussian_filter(b*b,1.5)-mb*mb;cov=gaussian_filter(a*b,1.5)-ma*mb
 ss=((2*ma*mb+.0001)*(2*cov+.0009))/((ma*ma+mb*mb+.0001)*(va+vb+.0009))
 grad=np.mean(abs(np.diff(a,axis=0)-np.diff(b,axis=0)))+np.mean(abs(np.diff(a,axis=1)-np.diff(b,axis=1)))
 return {'MAE':float(mae),'PSNR':float(-10*np.log10(max(mse,1e-12))),'SSIM':float(ss.mean()),'gradient_MAE':float(grad)}
