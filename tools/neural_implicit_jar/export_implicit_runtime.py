"""Pack exact learned volume axes as Godot x-fastest byte chunks; derive
only one source picture and its existing deterministic color fallbacks."""
import numpy as np,json,hashlib,sys
from scipy.ndimage import gaussian_filter1d
from PIL import Image
from pathlib import Path
src=Path(sys.argv[1]);dst=Path(sys.argv[2]);dst.mkdir(parents=True,exist_ok=True)
z=np.load(src/'learned_implicit_field_int8.npz')
# np field is x,y,z, Godot volume bytes rows are x then y then z.
base=np.ascontiguousarray(z['base'].transpose(2,1,0).astype('<f2'))
res=np.ascontiguousarray(z['residual'].transpose(2,1,0).astype('i2')+128,dtype='u1')
photo=np.asarray(Image.open(src/'reference_card.png').convert('RGBA'),dtype=np.uint8)
p=photo.astype('f')/255;allfg=p[...,3]>.9;globalcol=np.median(p[...,:3][allfg],axis=0);rows=np.empty((384,3),dtype='f')
for i in range(384):
 f=allfg[max(0,i-5):min(384,i+6)]
 c=p[max(0,i-5):min(384,i+6),:,:3][f];rows[i]=np.median(c,axis=0) if len(c) else globalcol
rows=np.ascontiguousarray(gaussian_filter1d(rows,9,axis=0,mode='nearest').astype('<f4'))
data={};tensors={}
def pack(name,arr,format,width,height,chunks):
 b=arr.tobytes();tensors[name]={'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'chunks':[]}
 off=0
 for j,count in enumerate(chunks):
  n=len(b)*count//sum(chunks); piece=b[off:off+n];off+=n
  key=f'{name}_{j}';(dst/(key+'.bin')).write_bytes(piece)
  data[key]={'width':width,'height':height*count,'format':format,'bytes':len(piece),'sha256':hashlib.sha256(piece).hexdigest()};tensors[name]['chunks'].append(key)
 assert off==len(b)
pack('base',base,'RH',28,28,[28])
pack('residual',res,'R8',112,112,[16]*7)
pack('photo',photo,'RGBA8',384,1,[128,128,128])
pack('fallback',rows,'RGBF',1,1,[384])
meta={'chunks':data,'tensors':tensors,'residual_scale':float(z['residual_scale']),'lo':z['lo'].tolist(),'hi':z['hi'].tolist()}
(dst/'manifest.json').write_text(json.dumps(meta,indent=2))
print('chunks',len(data),'largest',max(x['bytes'] for x in data.values()),'total',sum(x['bytes'] for x in data.values()))
