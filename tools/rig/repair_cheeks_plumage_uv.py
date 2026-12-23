"""Exact atlas remap for two baked dark plumage stains on both Cheeks variants.
Copies source 48px regions into proven unused atlas space (12px guard),
including matched 256px normal/roughness maps. Duplicates only UV-seam
vertices; original exterior positions, normals, skinning and faces unchanged.
All prior texels outside unused destination patches remain byte-exact after
decoding; embedded original image bytes also retained. No global repaint.
"""
import sys,struct,json,io,hashlib
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt,gaussian_filter
src,dest=sys.argv[1:3]; b=open(src,'rb').read();n=struct.unpack_from('<I',b,12)[0]
g=json.loads(b[20:20+n]);buf=bytearray(b[28+n:28+n+g['buffers'][0]['byteLength']])
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];k={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(dt).itemsize),np.dtype(dt).itemsize)).copy()
def append(data,target=None):
 while len(buf)%4:buf.append(0)
 i=len(g['bufferViews']);v=dict(buffer=0,byteOffset=len(buf),byteLength=len(data))
 if target:v['target']=target
 g['bufferViews'].append(v);buf.extend(data);return i
def write_acc(old,data,target):
 a=dict(g['accessors'][old]);a['bufferView']=append(data.tobytes(),target);a['byteOffset']=0;a['count']=len(data)
 if 'max' in a:a['max']=data.max(axis=0).tolist()
 if 'min' in a:a['min']=data.min(axis=0).tolist()
 new=len(g['accessors']);g['accessors'].append(a);return new
def read_image(i):
 v=g['bufferViews'][g['images'][i]['bufferView']];return bytes(buf[v['byteOffset']:v['byteOffset']+v['byteLength']])
raw=read_image(0);assert hashlib.sha256(raw).hexdigest()=='704539cabc359c3ea46a089eb9d9b0d385e03cf1a1cc6e8232886eaf842543c5'
# source x,y, dest x,y, selected torso faces, stain bounded crop
regions=[(896,308,36,888,[4019],(906,328,928,346)),(584,348,44,784,[2366,2367],(596,364,614,385))]
occ=Image.new('L',(1024,1024));draw=ImageDraw.Draw(occ)
for m in g['meshes']:
 for p in m['primitives']:
  uv=acc(p['attributes']['TEXCOORD_0'])*1024;f=acc(p['indices']).reshape(-1,3)
  for ids in f:draw.polygon([tuple(v) for v in uv[ids]],fill=255)
used=np.asarray(occ)>0
for sx,sy,dx,dy,fs,rect in regions:assert not used[dy-12:dy+60,dx-12:dx+60].any(), 'destination has occupied UVs'
p=g['meshes'][0]['primitives'][0]; attrs={k:acc(v) for k,v in p['attributes'].items()};assert not p.get('targets')
f=acc(p['indices']).reshape(-1,3); oldf=f.copy(); uv=attrs['TEXCOORD_0']; pos=attrs['POSITION']
# localized seam vertex duplicates by (region, original vertex).
duplicates=[]
for ri,(sx,sy,dx,dy,fs,rect) in enumerate(regions):
 remap={}
 for fid in fs:
  ids=oldf[fid]; coords=uv[ids]*1024
  xyz=pos[ids].mean(axis=0);assert .10<xyz[1]<.62 and xyz[2]<.08
  assert np.all(coords>=np.array([sx,sy])) and np.all(coords<np.array([sx+48,sy+48]))
  for k,i in enumerate(ids):
   i=int(i)
   if i not in remap:
    remap[i]=len(pos)+len(duplicates);duplicates.append((i,np.array([dx-sx,dy-sy])/1024))
   f[fid,k]=remap[i]
for k,arr in attrs.items():
 extra=arr[[i for i,_ in duplicates]].copy()
 if k=='TEXCOORD_0':extra+=np.asarray([x for _,x in duplicates],dtype=arr.dtype)
 p['attributes'][k]=write_acc(p['attributes'][k],np.concatenate((arr,extra)),34962)
p['indices']=write_acc(p['indices'],f.reshape(-1,1),34963)
for i in range(3):
 im=Image.open(io.BytesIO(read_image(i))); orig=np.array(im);out=orig.copy()
 dim=im.width;assert im.width==im.height and 1024%dim==0;factor=1024//dim
 for ri,(sx,sy,dx,dy,fs,rect) in enumerate(regions):
  assert not any(v%factor for v in (sx,sy,dx,dy,48))
  crop=orig[sy//factor:(sy+48)//factor,sx//factor:(sx+48)//factor].copy()
  if i==0:
   x0,y0,x1,y1=rect;x0-=sx;x1-=sx;y0-=sy;y1-=sy
   source=crop[y0:y1,x0:x1].copy()
   strength=np.clip((215-source[:,:,0].astype(float))/80.,0,1)
   valid=(source[:,:,0]>225)&(source[:,:,1]>180)&(source[:,:,2]<165)&(source[:,:,0]>source[:,:,1])
   assert valid.any()
   ix=distance_transform_edt(~valid,return_distances=False,return_indices=True)
   target=gaussian_filter(source[ix[0],ix[1]].astype(float),sigma=(1.,1.,0.))
   clean=np.rint(source*(1-strength[:,:,None])+target*strength[:,:,None]).clip(0,255).astype('uint8')
   crop[y0:y1,x0:x1]=clean
   print('stain',ri,'cleaned texels',int(np.any(clean!=source,axis=2).sum()))
  out[dy//factor:(dy+48)//factor,dx//factor:(dx+48)//factor]=crop
 # Outside the two unused tiles exact decoded texture pixels.
 mask=np.zeros(orig.shape[:2],bool)
 for _,_,dx,dy,_,_ in regions: mask[dy//factor:(dy+48)//factor,dx//factor:(dx+48)//factor]=True
 assert np.array_equal(orig[~mask],out[~mask])
 data=io.BytesIO();Image.fromarray(out).save(data,format='PNG',optimize=True)
 g['images'][i]['bufferView']=append(data.getvalue());g['images'][i]['mimeType']='image/png'
while len(buf)%4:buf.append(0)
g['buffers'][0]['byteLength']=len(buf)
j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
res=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(buf))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(buf),0x004e4942)+buf
open(dest,'wb').write(res)
print('duplicated seam vertices',len(duplicates),'triangles remapped',sum(len(r[4]) for r in regions))
