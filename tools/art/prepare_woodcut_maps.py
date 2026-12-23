"""Prepare 2K runtime maps and cut-log silhouette from downloaded 4K originals."""
import sys,pathlib,zipfile,math,json,numpy as np
from PIL import Image
base=pathlib.Path(sys.argv[1]);(base/'runtime').mkdir(exist_ok=True)
for stem,dir in [('TreeEnd004','end'),('Bark014','bark')]:
 target=base/'master'/dir;target.mkdir(parents=True,exist_ok=True)
 with zipfile.ZipFile(base/f'{stem}_4K-JPG.zip') as z:z.extractall(target)
 for channel in ('Color','NormalGL','Roughness','Displacement'):
  im=Image.open(target/f'{stem}_4K-JPG_{channel}.jpg')
  assert im.size==(4096,4096)
  im.resize((2048,2048),Image.Resampling.LANCZOS).save(base/'runtime'/f'{dir}_{channel}.jpg',quality=94,subsampling=0)
for f in (base/'axe'/'textures').glob('*.jpg'):
 if '4k' not in f.name:continue
 im=Image.open(f);assert im.size==(4096,4096)
 im.resize((2048,2048),Image.Resampling.LANCZOS).save(base/'runtime'/f.name.replace('4k','2k'),quality=94,subsampling=0)
a=np.asarray(Image.open(base/'master/end/TreeEnd004_4K-JPG_Opacity.jpg').convert('L'))
cx,cy=2085,2037;n=160;ds=[]
for i in range(n):
 t=2*math.pi*i/n;r=np.arange(1200,1900,1);x=np.round(cx+np.cos(t)*r).astype(int);y=np.round(cy-np.sin(t)*r).astype(int)
 ii=np.flatnonzero(~(a[y,x]>128));dist=r[ii[0]]-8 if len(ii) else r[-1]-8
 ds.append(float(dist))
json.dump(dict(cx=cx,cy=cy,radii=ds),open(base/'ring.json','w'))
