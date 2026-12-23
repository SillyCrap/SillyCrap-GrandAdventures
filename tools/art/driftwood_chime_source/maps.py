'''CC0 Bark014 and TreeEnd004 (ambientCG) plus authored driftwood/hemp derivatives.'''
import sys
from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np
root=Path(sys.argv[1]);d=Path(sys.argv[2])/'maps';d.mkdir(parents=True,exist_ok=True)
for key,sub,prefix in [('bark','bark','Bark014'),('end','end','TreeEnd004')]:
 for tag in ('Color','NormalGL','Roughness'):
  p=root/sub/(prefix+'_4K-JPG_'+tag+'.jpg')
  im=Image.open(p).convert('RGB').resize((1024,1024),Image.Resampling.LANCZOS)
  if tag=='Color':
   a=np.asarray(im).astype(float)
   a=a*.68+a.mean(axis=2,keepdims=True)*.32
   a*=np.array([.77,.73,.67]) if key=='end' else np.array([.82,.85,.84])
   im=Image.fromarray(np.uint8(np.clip(a,0,255)))
  im.save(d/f'{key}_{tag}.jpg',quality=89,subsampling=0)
N=1024;py,px=np.mgrid[:N,:N]/N;rng=np.random.default_rng(7142)
kn=((px-.44)**2/.043+(py-.67)**2/.028)
kn2=((px-.82)**2/.016+(py-.27)**2/.048)
w=px+.027*np.sin(py*7+px*12)+.009*np.sin(py*18+px*21)+.095*np.exp(-kn)*(px-.44)+.28*np.exp(-kn2)*(px-.82)
h=.12*np.sin(w*47+np.sin(py*6)*1.6)+.092*np.sin(w*101+2*np.sin(py*8+px*7))+.061*np.sin(w*252+np.sin(py*15)*1.2)+.036*np.sin(w*545+px*3)
h+=.08*np.sin(w*16+np.sin(py*7)*1.6)+rng.normal(0,.012,w.shape)
bark=np.asarray(Image.open(d/'bark_Color.jpg')).astype(float)
scan=bark.mean(axis=2)/255.
weather=.5+.5*np.sin(px*13+2*np.sin(py*15.+px*14.))
grain=np.clip(.42+1.2*h+.22*scan+weather*.11,0,1)
lo=np.array([57.,43.,32.]);hi=np.array([157.,148.,130.])
col=lo+(hi-lo)*grain[:,:,None]
col-=np.exp(-kn*13.)[:,:,None]*np.array([25.,22.,18.])
col-=np.exp(-kn2*14.)[:,:,None]*np.array([27.,23.,19.])
# Photo bark survives as irregular islands in stripped wood, not polygon material tiles.
lobe=(.38*np.sin(px*24+py*15+np.sin(py*6)*3.)+.28*np.sin(px*52-py*7)+.15*np.sin(py*59+px*25))
gate=np.clip((lobe-.39)*5,0,1)**2 * (.60+.40*scan)
col=col*(1-gate[:,:,None])+bark*gate[:,:,None]
h=h*(1.-gate)+.34*(scan-.38)*gate
def write(name,a):
 # Equalize a narrow, feathered border to avoid a hard wrap along the back.
 if name.startswith('silver'):
  a=a.copy();edge=(a[:,0].astype(float)+a[:,-1].astype(float))*.5
  for k in range(44):
   strength=(1-k/44.)**2
   a[:,k]+=strength*(edge-a[:,k]);a[:,-1-k]+=strength*(edge-a[:,-1-k])
 Image.fromarray(np.uint8(np.clip(a,0,255))).save(d/(name+'.jpg'),quality=90,subsampling=0)
def normal(tag,potential,s):
 nx=-np.gradient(potential,axis=1)*s;ny=np.gradient(potential,axis=0)*s
 a=np.stack((nx,ny,np.ones_like(nx)),axis=-1);a/=np.linalg.norm(a,axis=-1,keepdims=True);write(tag+'_NormalGL',(a*.5+.5)*255)
write('silver_Color',col);normal('silver',h,4.4);write('silver_Roughness',255*np.clip(.77+.35*h+.07*weather,.6,.97))
# Cord strip coordinates mapped along the real vines/threads in the mesh.
f=np.sin((px-py*.14)*np.pi*88+np.sin(py*28)*.8)*.06+np.sin((px+py*.065)*np.pi*30)*.09+rng.normal(0,.027,px.shape)
write('hemp_Color',np.array([110.,94.,69.])+f[:,:,None]*205);normal('hemp',f,3.6);write('hemp_Roughness',255*np.clip(.82+f*.41,.67,.99))
