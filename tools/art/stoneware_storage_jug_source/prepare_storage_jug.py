"""Source-informed glaze PBR. Real CC0 museum photo grain, authored glaze/wear, not measured PBR."""
from PIL import Image,ImageFilter
import numpy as np,sys,pathlib
from scipy.ndimage import gaussian_filter,map_coordinates
p=pathlib.Path(sys.argv[1]).resolve(); out=p/'materials';out.mkdir(exist_ok=True)
n=2048;rng=np.random.default_rng(73146)
# Coordinates in reference previews (Met 525x700, CMA 700x547), converted to original.
def crop(file, box, display):
 im=Image.open(p/file).convert('RGB');w,h=im.size;sx=w/display[0];sy=h/display[1]
 return np.array(im.crop(tuple(round(v*(sx if i%2==0 else sy)) for i,v in enumerate(box))).resize((768,768),Image.Resampling.LANCZOS),dtype=np.float32)/255
# Lower glaze lightly pitted patch, no strong specular stripe; CMA undecorated shoulder.
glaze=crop('met-46757-original.jpg',(202,379,254,446),(525,700))
clay=crop('cma-1989.1-print.jpg',(279,164,348,195),(700,547))
def grain(im):
 l=im.mean(-1);l=l-gaussian_filter(l,15,mode='reflect');l/=max(.012,l.std());return np.clip(l,-3,3)
g1=grain(glaze);g2=grain(clay)
# mirrored tiled samples with periodic independent shifts; mix two photo crops plus fine roughness.
y,x=np.mgrid[0:n,0:n].astype(np.float32);u=x/n;v=1-y/n
def sample(a,scale,offset=(0,0)):
 z=(y*scale+offset[0]);w=(x*scale+offset[1]);return map_coordinates(a,[z,w],order=1,mode='reflect')
g=.58*sample(g1,1.24)+.42*sample(g1,.70,(154,317))
c=.68*sample(g2,1.19)+.32*sample(g2,.76,(341,178))
# remove hard seams from u; the texture is cyclic.
def cyclic(a):
 k=96;w=(.5-.5*np.cos(np.linspace(0,np.pi,k,dtype=np.float32)))[None,:];m=(a[:,:k]+a[:,-k:][:,::-1])*.5
 a[:,:k]=m*(1-w)+a[:,:k]*w;a[:,-k:]=(m*(1-w)+a[:,-k:][:,::-1]*w)[:,::-1];return a
g=cyclic(g);c=cyclic(c)
low=(np.sin(2*np.pi*(u*3+v*.67))+.55*np.sin(2*np.pi*(u*7-v*1.2))+.31*np.cos(2*np.pi*(u*17+v*3.1)))/1.86
# Glaze flows from rim, irregular bottom edge and tiny kiln pooling/drips.
boundary=.115+.025*np.sin(u*2*np.pi*5+.8)+.017*np.sin(u*2*np.pi*11)+.009*np.cos(u*2*np.pi*29)
mask=np.clip((v-boundary)/.035,0,1)
def smooth(t):return t*t*(3-2*t)
mask=smooth(mask)
drips=.5+.5*np.sin(2*np.pi*(u*13+.07*np.sin(v*11)+.09*np.sin(u*2*np.pi*3)))
pool=(drips**6)*smooth(np.clip((v-.25)/.25,0,1))*(1-smooth(np.clip((v-.74)/.23,0,1)))
wheel=(np.sin(v*2*np.pi*74+.4*np.sin(u*2*np.pi*4))+.42*np.sin(v*2*np.pi*133))/1.42
oxide=np.clip(.44+low*.24+pool*.16,0,1)
dark=np.array([.105,.100,.088]);warm=np.array([.284,.210,.142]);cool=np.array([.154,.185,.172])
# charcoal brown-green color, not baked photo reflections
glaze_rgb=dark[None,None,:]*(1-oxide[...,None])+warm[None,None,:]*oxide[...,None]
glaze_rgb=glaze_rgb*.87+cool*.13
glaze_rgb+=((g*.012+wheel*.005-low*.007)-.024*pool)[...,None]
clay_rgb=np.array([.47,.365,.269])[None,None,:]+(c*.024+wheel*.012+low*.025)[...,None]
# sparse oxidized rim, storage dirt towards foot; darker underside/cavity via separate interior material
rgb=glaze_rgb*mask[...,None]+clay_rgb*(1-mask[...,None]);rgb=np.clip(rgb,0,1)
rough=np.clip((.31+.09*oxide+.045*np.abs(g)-.05*pool)*mask+(.69+.045*c)*(1-mask),.19,.86)
height=(g*.26+wheel*.18+pool*.21)*mask+(c*.38+wheel*.22)*(1-mask)
height=gaussian_filter(height,.7,mode='wrap')
dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*.32;dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*.32
norm=np.stack([-dx,dy,np.ones_like(dx)],axis=-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
def save(a,name):Image.fromarray(np.clip(a*255+.5,0,255).astype(np.uint8)).save(out/name,quality=95,subsampling=0)
save(rgb,'storage_albedo.jpg');save(rough,'storage_roughness.jpg');save(norm*.5+.5,'storage_normal.jpg')
print("Prepared actual photo-derived grain 2048² maps",[(f.name,f.stat().st_size) for f in out.iterdir()])
# Independent planar clay floor material: source grain, no lathe pole stretching.
floor_r=np.sqrt((u-.5)**2+(v-.5)**2)
fade=smooth(np.clip((floor_r-.20+.014*low)/.16,0,1))
base_clay=np.array([.31,.236,.169])[None,None,:]+(c*.020+low*.013)[...,None]
base_glaze=np.array([.16,.134,.105])[None,None,:]+(g*.010+wheel*.005)[...,None]
clay_planar=np.clip(base_clay*(1-fade[...,None])+base_glaze*fade[...,None],0,1)
h2=gaussian_filter(c*.40,.8,mode='wrap')
dx2=(np.roll(h2,-1,axis=1)-np.roll(h2,1,axis=1))*.28;dy2=(np.roll(h2,-1,axis=0)-np.roll(h2,1,axis=0))*.28
nn=np.stack([-dx2,dy2,np.ones_like(dx2)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True)
save(clay_planar,'floor_albedo.jpg');save(np.clip((.68+.036*c)*(1-fade)+(.36+.03*g)*fade,.28,.81),'floor_roughness.jpg');save(nn*.5+.5,'floor_normal.jpg')
