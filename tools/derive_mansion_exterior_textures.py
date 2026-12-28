"""Authentic game rock-inspired weathered masonry with physical relief maps."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
src,out=map(Path,sys.argv[1:]);out.mkdir(exist_ok=True,parents=True)
N=1024;y,x=np.mgrid[:N,:N];u=x/N;v=y/N
def image(name):
 a=np.array(Image.open(src/name).convert('RGB').resize((N,N),Image.Resampling.BICUBIC),dtype=np.float32)/255
 # periodic actual source sample, not an external texture fetch
 return a
rock=image('rock.png');rh=image('rock_h.png').mean(2);cob=image('cobbles.png')
rng=np.random.default_rng(689154);noise=rng.normal(size=(N,N)).astype(np.float32)
def norm(a):return (a-a.mean())/(a.std()+1e-6)
fine=norm(gaussian_filter(noise,.9,mode='wrap'));medium=norm(gaussian_filter(noise,6.,mode='wrap'));broad=norm(gaussian_filter(noise,31.,mode='wrap'))
def smooth(a,b,q):
 q=np.clip((q-a)/(b-a),0,1);return q*q*(3-2*q)
# Four uneven horizontal coursed masonry rows. The alternate offsets,
# varied block lengths and bevel/chip kernels preserve old masonry,
# unlike an obvious repeated checker texture stretched across a wall.
ys=np.mod(y+3.4*np.sin(u*2*np.pi*4)+1.2*medium,N)
row=np.floor(ys/(N/4)).astype(int);yedge=np.minimum(ys%(N/4),N/4-ys%(N/4))
xedge=np.ones((N,N))*N;var=np.zeros((N,N));patterns=[
 [.00,.24,.56,.80,1.],[.00,.19,.48,.72,1.],[.00,.28,.53,.84,1.],[.00,.20,.46,.74,1.]]
for r,pat in enumerate(patterns):
 shift=[.0,.121,.051,.164][r]
 xx=np.mod(x+N*shift+3.2*np.sin(v*2*np.pi*5+r)+1.2*medium,N)
 rr=row==r
 for k in range(len(pat)-1):
  lo,hi=pat[k]*N,pat[k+1]*N
  mask=rr&(xx>=lo)&(xx<hi)
  xedge[mask]=np.minimum(xx[mask]-lo,hi-xx[mask])
  var[mask]=rng.uniform(-.045,.045)
edge=np.minimum(yedge,xedge);edge+=np.clip(medium,-2,2)*1.10
# Approximate quarried slate/stone face, mortar at recessed joints.
bevel=smooth(2.1,10.4,edge);inner=smooth(11,19,edge)
actual=.67*rock.mean(2)+.33*cob.mean(2)
face=np.clip(.53+(actual-actual.mean())*.52+var+broad*.022+medium*.012+fine*.004,.30,.77)
mort=np.clip(.31+broad*.019+fine*.006,.23,.39)
color=np.dstack([face*.985,face*1.012,face*1.025])
col=color*bevel[...,None]+np.dstack([mort*.96,mort,mort*.98])*(1-bevel[...,None])
# Only subdued localized moss/weather staining. Preserve charcoal/stone.
weather=smooth(.45,1.65,broad)*smooth(-.4,.9,medium)*inner*.065
col*=np.dstack([1-weather*.8,1+weather*.35,1-weather*.55])
h=bevel*.42+inner*(rh-rh.mean())*.12+medium*.013+fine*.004
def normals(h,amp,lim=.58):
 gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5;gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5
 gx*=amp;gy*=amp;s=np.minimum(1.,lim/(np.hypot(gx,gy)+1e-8));n=np.dstack([-gx*s,gy*s,np.ones_like(h)])
 n/=np.linalg.norm(n,axis=2)[...,None]
 return np.round((n*.5+.5)*255).astype('uint8')
def save(name,a):
 Image.fromarray(np.round(np.clip(a,0,1)*255).astype('uint8')).save(out/name,optimize=True)
save('mansion_slate_color.png',col)
Image.fromarray(normals(h,19.0)).save(out/'mansion_slate_normal.png',optimize=True)
save('mansion_slate_roughness.png',np.clip(.87-.09*bevel+.025*medium+.018*(rh-.5),.66,.96))
# Old lime plaster is more conservative than masonry: actual source
# mineral structure at weak amplitude and persistent uneven weathering.
p=np.clip(.84+(actual-actual.mean())*.085+broad*.025+medium*.009+fine*.003,.64,.94)
pcol=np.dstack([p,p*.993,p*.955])
save('mansion_plaster_color.png',pcol)
ph=(rh-rh.mean())*.10+broad*.023+medium*.009+fine*.005
Image.fromarray(normals(ph,7.1,.22)).save(out/'mansion_plaster_normal.png',optimize=True)
save('mansion_plaster_roughness.png',np.clip(.89+medium*.013+fine*.007,.82,.95))
