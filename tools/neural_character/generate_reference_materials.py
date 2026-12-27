"""Original 4096² micro relief teacher maps; no scraped texture or generated RGB target."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageFilter
import hashlib,json
w=Path(__file__).parent/'reference4k';w.mkdir(exist_ok=True)
r=np.random.default_rng(47713)
n=4096
x,y=np.meshgrid(np.linspace(0,1,n,dtype=np.float32,endpoint=False),np.linspace(0,1,n,dtype=np.float32,endpoint=False))
# Weft/warp alternating raised intersections; yarn fuzz and variations.
warp=.5+.5*np.cos(2*np.pi*(x*640+.06*np.sin(y*20*np.pi)))
weft=.5+.5*np.cos(2*np.pi*(y*676+.05*np.sin(x*18*np.pi)))
over=.5+.5*np.cos(np.pi*np.floor(x*640))*np.cos(np.pi*np.floor(y*676))
height=warp**3*over+weft**3*(1-over)
fine=r.normal(0,.045,(n,n)).astype(np.float32)
var=.10*np.sin(x*17*np.pi+.7*np.sin(y*14*np.pi))+.055*np.cos(y*18*np.pi)
cloth=np.clip(.18+.63*height+fine+var,0,1)
Image.fromarray(np.uint8(cloth*255),'L').save(w/'larry_red_wool_weave_height_4k.jpg',quality=95,subsampling=0)
# Uneven combed fibres: continuous oriented and curved strand grooves at
# multiple spacings, patch modulation, individual fine grain.
curl=.0019*np.sin(y*26*np.pi)+.0011*np.sin(y*71*np.pi+x*9*np.pi)+.0009*np.sin(y*122*np.pi)
fine1=.5+.5*np.cos(2*np.pi*(x+curl)*420)
fine2=.5+.5*np.sin(2*np.pi*(x+.62*curl)*911+.6*np.sin(y*37*np.pi))
clump=.5+.5*np.sin((x+.013*np.sin(y*11*np.pi))*26*np.pi)
fur=np.clip(.13+.38*fine1**2+.19*fine2+.13*clump+.10*np.sin(y*117*np.pi+x*46*np.pi)+fine*.45,0,1)
Image.fromarray(np.uint8(fur*255),'L').save(w/'larry_coat_fibre_height_4k.jpg',quality=95,subsampling=0)
items=[]
for p in w.glob('*.jpg'):
 with Image.open(p) as im:items.append({'file':p.name,'width':im.width,'height':im.height,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'provenance':'original deterministic procedural textile micro-height; not photographic scan'})
(w/'manifest.json').write_text(json.dumps(items,indent=2))
print(items)
