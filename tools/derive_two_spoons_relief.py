"""Texture-informed OpenGL +Y normal variants. Original color untouched."""
import json,struct,sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter,distance_transform_edt
gltf,atlas,panel_a,panel_b,out=map(Path,sys.argv[1:])
out.mkdir(exist_ok=True,parents=True)
def normal_from_grad(gx,gy,limit=.43):
 mag=np.hypot(gx,gy);s=np.minimum(1.,limit/(mag+1e-10));gx*=s;gy*=s
 n=np.dstack([-gx,gy,np.ones_like(gx)]);n/=np.linalg.norm(n,axis=2)[...,None]
 return np.round((n*.5+.5)*255).astype('uint8')
rgb=np.asarray(Image.open(atlas).convert('RGB'),dtype=np.float32)/255
h,w,_=rgb.shape;r,g,b=rgb.transpose(2,0,1);lum=r*.2126+g*.7152+b*.0722
vmax=rgb.max(2);sat=(vmax-rgb.min(2))/(vmax+1e-4)
# Use actual retained UV coverage as a safe mask. No arbitrary height ridges
# at neighboring packed islands, no bigger displacement or albedo changes.
d=json.loads(gltf.read_text());raw=(gltf.parent/d['buffers'][0]['uri']).read_bytes()
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];c={'VEC2':2,'SCALAR':1}[a['type']]
 return np.frombuffer(raw,{5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']],count=a['count']*c,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
pr=d['meshes'][0]['primitives'][0];uv=acc(pr['attributes']['TEXCOORD_0']);f=acc(pr['indices']).reshape(-1,3)
im=Image.new('L',(w,h),0);draw=ImageDraw.Draw(im)
for tri in uv[f]:
 draw.polygon([(float(u*(w-1)),float(v*(h-1))) for u,v in tri],fill=255)
inside=np.asarray(im)>0
edge_weight=np.clip((distance_transform_edt(inside)-.9)/3.8,0,1)
# Multi-scale height from persistent illustrated wood grain, stone joints,
# and plaster structure, not the raw JPEG (no noisy specular highlighting).
fine=gaussian_filter(lum,.90)-gaussian_filter(lum,2.7)
medium=gaussian_filter(lum,1.45)-gaussian_filter(lum,8.0)
rough_structure=.70*medium+.33*fine
gy,gx=np.gradient(rough_structure)
warm=np.clip((r-b-.025)/.22,0,1)*np.clip((.74-lum)/.36,0,1)
vivid=np.clip((sat-.36)/.38,0,1)*np.clip((vmax-.45)/.4,0,1)
# Wood grain is most tactile, cool stone/plaster less; real painted light,
# glazed lamps and signs remain conservative and readable.
strength=(8.5+5.3*warm)*(1-.82*vivid)
y,x=np.mgrid[:h,:w];u=x/w;v=y/h
sign=(u>.34)&(u<.409)&(v>.82)&(v<.965)
price=(u>.626)&(u<.657)&(v>.433)&(v<.481)
strength[sign|price]=0
gx*=strength*edge_weight;gy*=strength*edge_weight
n=normal_from_grad(gx,gy,.52)
Image.fromarray(n).save(out/'station_structural_relief_n.png',optimize=True)
# Authentic panel source: coarse painted face gains local relief from its
# recognizable frame and grooves. Keep the text center and enamel dial flat.
for i,pp in enumerate([panel_a,panel_b]):
 im=Image.open(pp).convert('RGB');im=im.resize((256,448),Image.Resampling.LANCZOS)
 lum=np.asarray(im,dtype=np.float32).mean(2)/255.
 hh,ww=lum.shape;y,x=np.mgrid[:hh,:ww];u=x/ww;v=y/hh
 detail=gaussian_filter(lum,1.4)-gaussian_filter(lum,10.)
 gy,gx=np.gradient(detail)
 # Avoid the printed label's actual interior; physical gauge already modeled.
 label=(u>.20)&(u<.79)&(v>.13)&(v<.47)
 gauge=(u-.50)**2/(.28**2)+(v-.63)**2/(.17**2)<1
 weight=np.maximum(0,np.minimum.reduce([u/.09,(1-u)/.09,v/.045,(1-v)/.045,np.ones_like(u)]))
 gain=np.where(label|gauge,0.8,17.0)*weight
 n2=normal_from_grad(gx*gain,gy*gain,.31)
 Image.fromarray(n2).save(out/f'pump_panel_{i+1}_relief_n.png',optimize=True)
# Fine seamless cast-metal micro relief: much smaller-scale than the actual
# lathed fittings; deterministic periodic fields, no scratches on glass.
rng=np.random.default_rng(137554);N=256;y,x=np.mgrid[:N,:N]/N
H=np.zeros((N,N),dtype=np.float32)
for _ in range(38):
 a,b=rng.integers(4,22,size=2);phase=rng.uniform(0,2*np.pi);amp=rng.uniform(.018,.052)
 H+=amp*np.sin(2*np.pi*(a*x+b*y)+phase)
gxx=(np.roll(H,-1,1)-np.roll(H,1,1))*.5;gyy=(np.roll(H,-1,0)-np.roll(H,1,0))*.5
cast=normal_from_grad(gxx*4.0,gyy*4.0,.27)
Image.fromarray(cast).save(out/'pump_cast_brass_n.png',optimize=True)
def report(name,im,where=None):
 n=im.astype(np.float32)/255*2-1;a=np.degrees(np.arctan2(np.linalg.norm(n[:,:,:2],axis=2),n[:,:,2]))
 print(name,im.shape,'angle median/p90/p99/max',np.percentile(a if where is None else a[where],[50,90,99,100]))
report('STATION coverage',n,inside);report('CAST',cast)
