"""Reproduce fitted actual source lens shell samples from the owner Pom-Eye glTF.
Usage: python build_pom_eye_lid_fit.py path/to/pom_eye.gltf path/to/pom_eye_eyelid_fit.gd
Dependencies: NumPy, SciPy, Pillow. Temporary raster stays local.
"""
import sys, json, pathlib, tempfile, os, numpy as np
from scipy.ndimage import binary_closing,binary_fill_holes,binary_dilation,label
p=pathlib.Path(sys.argv[1]).resolve(); out=pathlib.Path(sys.argv[2]).resolve(); d=json.loads(p.read_text())
raw=[(p.parent/b['uri']).read_bytes() for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
texture_path=str(p.parent/d['images'][0]['uri'])
tmp=tempfile.TemporaryDirectory(); os.chdir(tmp.name)
np.savez('eye_fit_data.npz',v=a(0),n=a(1),uv=a(2),ids=a(3),w=a(4),tri=a(5).reshape(-1,3),names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']])
import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes,label
d=np.load('eye_fit_data.npz');v=d['v'].astype(float);uv=d['uv'].astype(float);tri=d['tri'];tex=np.array(Image.open(texture_path).convert('RGB'));W=700;H=700;xmin,xmax=-.42,.42;ymin,ymax=.56,1.18
xy=np.column_stack([(v[:,0]-xmin)/(xmax-xmin)*(W-1),(ymax-v[:,1])/(ymax-ymin)*(H-1)])
depth=np.full((H,W),-100.);uvmap=np.zeros((H,W,2));face=np.full((H,W),-1)
for k,f in enumerate(tri):
 a,b,c=xy[f];low=np.maximum(np.floor([min(a[0],b[0],c[0]),min(a[1],b[1],c[1])]).astype(int),0);high=np.minimum(np.ceil([max(a[0],b[0],c[0]),max(a[1],b[1],c[1])]).astype(int),[W-1,H-1])
 if np.any(high<low):continue
 ab=b-a;ac=c-a;den=ab[0]*ac[1]-ab[1]*ac[0]
 if abs(den)<1e-9:continue
 xs,ys=np.meshgrid(np.arange(low[0],high[0]+1),np.arange(low[1],high[1]+1));px=xs-a[0];py=ys-a[1]
 wb=(px*ac[1]-py*ac[0])/den;wc=(ab[0]*py-ab[1]*px)/den;wa=1-wb-wc
 z=wa*v[f[0],2]+wb*v[f[1],2]+wc*v[f[2],2]
 good=(wa>=-.000001)&(wb>=-.000001)&(wc>=-.000001)&(z>depth[ys,xs])
 if not good.any():continue
 yg,xg=ys[good],xs[good];depth[yg,xg]=z[good];face[yg,xg]=k
 uvmap[yg,xg]=wa[good,None]*uv[f[0]]+wb[good,None]*uv[f[1]]+wc[good,None]*uv[f[2]]
t=(uvmap*np.array([tex.shape[1]-1,tex.shape[0]-1])).astype(int)
for flip in [0,1]:
 c=tex[tex.shape[0]-1-t[:,:,1] if flip else t[:,:,1],t[:,:,0]].copy();c[depth<0]=[25,30,40];Image.fromarray(c).save('eye_front_raster_'+str(flip)+'.png')
np.savez('eye_front_depth.npz',depth=depth,uvmap=uvmap,face=face,extent=[xmin,xmax,ymin,ymax])

im=np.array(Image.open('eye_front_raster_0.png')).astype(float);R,G,B=im.transpose(2,0,1);Y,X=np.indices(R.shape)
mask=(G>R*1.18+5)&(G>B*.85)&(G>40)&(X>170)&(X<530)&(Y>330)
mask=binary_closing(mask,iterations=2);lab,num=label(mask);counts=np.bincount(lab.ravel());counts[0]=0;mask=lab==counts.argmax();mask=binary_fill_holes(mask);mask=binary_dilation(mask,iterations=5);np.save('eye_mask.npy',mask)
"""Fit independent upper/lower eyelid shells to actual owner Pom-Eye lens.
Inputs are original mesh/UV/texture, source raster exact front triangle index
and mask; no source geometry or color is replaced. Runtime evaluates actual
original weighted triangle vertices, then builds movable lids from barycentric
surface samples (so the outline follows mixed source skin weights precisely).
"""
import json,pathlib,numpy as np,sys
from PIL import Image
from scipy.ndimage import distance_transform_edt,gaussian_filter1d
d=np.load('eye_fit_data.npz');r=np.load('eye_front_depth.npz');mask=np.load('eye_mask.npy')
v=d['v'].astype(float);n=d['n'].astype(float);tri=d['tri'];ids=d['ids'];w=d['w'];names=d['names'];H,W=mask.shape
xmin,xmax,ymin,ymax=r['extent'];xy=np.column_stack([(v[:,0]-xmin)/(xmax-xmin)*(W-1),(ymax-v[:,1])/(ymax-ymin)*(H-1)])
im=np.array(Image.open('eye_front_raster_0.png')).astype(float)
ys,xs=np.where(mask)
# The contour is the actual connected iris/pupil mask plus three pixels of
# original inner dark rim. Preserve its irregular oval rather than a circle.
cols=43;rows=35;xx=np.linspace(xs.min(),xs.max(),cols)
top=[];bottom=[];colors=[];rim_texels=[]
for x in xx:
 j=round(x);yy=np.flatnonzero(mask[:,j]);top.append(float(yy.min()));bottom.append(float(yy.max()))
 shades=[]
 for y,sgn in [(yy.min(),-1),(yy.max(),1)]:
  patch=im[max(0,int(y+sgn*14)-6):min(H,int(y+sgn*14)+7),max(0,j-5):min(W,j+6)].reshape(-1,3)
  red=(patch[:,0]>patch[:,1]*1.45)&(patch[:,0]>85)&(patch[:,2]>35)
  shade=np.median(patch[red],axis=0) if red.any() else np.array([169,58,93])
  shades.append((shade/255.).tolist())
 colors.append(shades)
 # Source-specific color microvariation sampled from the immediately
 # adjacent pink rim. Preserve the local real pigment, gently limit deep
 # black cuts and highlights so the closing surface reads as one lid.
 texels=[]
 for yy0,sign,base in [(yy.min(),-1,shades[0]),(yy.max(),1,shades[1])]:
  vals=[]
  for k in range(15):
   u=k/14.;dy=sign*(7.+16.*u);sy=int(np.clip(round(yy0+dy),0,H-1));sx=int(np.clip(j+round(1.3*np.sin(k*1.7+j*.13)),0,W-1));pixel=im[sy,sx]/255.;base=np.asarray(base)
   if not (pixel[0]>pixel[1]*1.25 and pixel[0]>.3 and pixel[2]>.13):pixel=base
   rel=np.clip(pixel/np.maximum(base,.10),.68,1.32)
   vals.append((base*(.48+.52*rel)).round(5).tolist())
  texels.append(vals)
 rim_texels.append(texels)
top=gaussian_filter1d(top,.66);bottom=gaussian_filter1d(bottom,.66)
# Source projected face is exact because the raster saved the foremost real
# triangle at each pixel. At the perimeter snap to an actual lens pixel.
nearest=distance_transform_edt(~mask,return_distances=False,return_indices=True)
source_map={};src=[];samples=[];min_z=10.;max_z=-10.
for j,x0 in enumerate(xx):
 for t in np.linspace(0.,1.,rows):
  y0=top[j]*(1-t)+bottom[j]*t
  px=int(round(x0));py=int(round(y0));py,px=nearest[:,py,px]
  face=int(r['face'][py,px]);assert face>=0
  f=tri[face];a,b,c=xy[f];ab=b-a;ac=c-a;p=np.array([px,py])-a;den=ab[0]*ac[1]-ab[1]*ac[0]
  wb=(p[0]*ac[1]-p[1]*ac[0])/den;wc=(ab[0]*p[1]-ab[1]*p[0])/den;wa=1-wb-wc
  weights=np.array([wa,wb,wc]);weights=np.maximum(weights,0.);weights/=weights.sum()
  ids_small=[]
  for idx in f:
   i=int(idx)
   if i not in source_map:
    source_map[i]=len(src)
    src.append([v[i].round(6).tolist(),n[i].round(6).tolist(),ids[i].astype(int).tolist(),w[i].round(6).tolist()])
   ids_small.append(source_map[i])
  samples.append(ids_small+weights.round(6).tolist())
  z=float(weights@v[f,2]);min_z=min(min_z,z);max_z=max(max_z,z)
# All data is a preloaded script resource, independent of original mesh/UV.
result=dict(revision="actual weighted lens curved eyelid shell",cols=cols,rows=rows,bone_names=names.tolist(),source_vertices=src,samples=samples,rim_colors=np.asarray(colors).round(5).tolist(),rim_texels=rim_texels,source_eye_bounds=[float(xx[0]),float(xx[-1]),min(top),max(bottom)],front_depth=[min_z,max_z])
Path=out;payload=json.dumps(result,separators=(',',':'))
Path.write_text('extends RefCounted\n## Actual owner lens surface fit; see tools asset intake.\nconst DATA = '+payload+'\n')
print('source vertices',len(src),'samples',len(samples),'extent',result['source_eye_bounds'],'depth',result['front_depth'],'bytes',Path.stat().st_size)
