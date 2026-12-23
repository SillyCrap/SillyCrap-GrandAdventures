"""Original artwork only: desiccated chilli epidermis, dried calyx and braided hemp. No source imagery."""
from pathlib import Path
import sys
from PIL import Image
import numpy as np
D=Path(sys.argv[1]); out=D/'maps';out.mkdir(parents=True,exist_ok=True)
N=1024; y,x=np.mgrid[:N,:N]/N; rng=np.random.default_rng(390219)
def write(name,img):
 Image.fromarray(np.uint8(np.clip(img,0,255))).save(out/(name+'.jpg'),quality=92,subsampling=0)
def normal(name,h,scale):
 a=np.stack([-np.gradient(h,axis=1)*scale,np.gradient(h,axis=0)*scale,np.ones_like(h)],axis=-1);a/=np.linalg.norm(a,axis=-1,keepdims=True)
 write(name+'_Normal',(a*.5+.5)*255)
# Deep brick, russet-brown and one brighter vermilion band, kept away from UV borders.
base=[(120,28,21),(99,27,24),(144,43,24),(124,35,26)]
fold=(.51*np.sin(x*2*np.pi*13+.96*np.sin(y*26+x*15))+.27*np.sin(x*2*np.pi*22+y*9.6+np.sin(y*28)*.55)+.18*np.sin(x*2*np.pi*43+y*18))
small=(.064*np.sin(x*2*np.pi*95+np.sin(y*112))*np.sin(y*36+x*11))
patch=np.clip(.64*np.sin(x*2*np.pi*3+x*2.5+y*29)+.52*np.sin(x*2*np.pi*5-y*37)*np.cos(y*13.1),-1,1)
crinkle=np.sin(y*2*np.pi*45+np.sin(x*2*np.pi*9+y*12)*1.45)
scars=np.clip((np.sin(x*2*np.pi*11+y*124)*np.cos(y*210+x*19)-.47)*1.2,0,1)
h=.22*fold + small + .08*crinkle*(.6+.4*np.sin(x*2*np.pi*5+y*7))+.025*rng.normal(size=x.shape)
skin=np.zeros((N,N,3),dtype=float)
for tier,col in enumerate(base):
 a,b=tier*N//4,(tier+1)*N//4
 t=np.asarray(col)+patch[a:b,:,None]*np.array([28.,5.,4.])+fold[a:b,:,None]*np.array([13.,6.,4.])
 t+=rng.normal(0,1.9,(b-a,N,1))+crinkle[a:b,:,None]*np.array([4.7,1.8,.55])-scars[a:b,:,None]*np.array([19.,5.1,2.45])
 dry=np.clip((patch[a:b]-.46)*.8,0,.20)
 skin[a:b]=t*(1-dry[:,:,None])+np.array([165.,71.,43.])*dry[:,:,None]
write('skin_Color',skin);normal('skin',h,5.4);write('skin_Roughness',255*np.clip(.745-h*.54+.08*patch,.52,.93))
for role,tint in [('stems',(104.,77.,45.)),('hemp',(136.,110.,72.))]:
 h=.11*np.sin((x-y*.14)*2*np.pi*28+.45*np.sin(y*23))+.08*np.sin((x+y*.06)*2*np.pi*17)+.025*rng.normal(size=x.shape)
 write(role+'_Color',np.array(tint)+h[:,:,None]*103)
 normal(role,h,4.2);write(role+'_Roughness',255*np.clip(.85+.3*h,.67,.98))
