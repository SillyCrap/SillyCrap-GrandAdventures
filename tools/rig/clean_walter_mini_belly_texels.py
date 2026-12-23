"""Remove only actual isolated orange/dark baking specks on white mini
Walter belly, sampling adjacent authentic feather pixels. Gold throat,
face, scarf, feet, rear plumage and other PBR textures unchanged.
"""
import sys,hashlib,struct,json,io
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import median_filter,label,binary_dilation
src,out=map(Path,sys.argv[1:]);raw=src.read_bytes();sha=lambda x:hashlib.sha1(b'blob %d\0'%len(x)+x).hexdigest()
assert sha(raw) in ['fca5eb2dda4e6de54e0fa948a2b08f24f3368375','c3bd2b0de967562871b85a1a50a222f99457b1ef']
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];data=bytearray(orig)
pr=d['meshes'][0]['primitives'][0];att=pr['attributes']
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.frombuffer(orig,dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*typ).reshape(-1,typ)
P=read(att['POSITION']);UV=read(att['TEXCOORD_0']);T=read(pr['indices']).reshape(-1,3);x,y,z=P[T].mean(1).T
v=d['bufferViews'][d['images'][1]['bufferView']];off=v.get('byteOffset',0);img=Image.open(io.BytesIO(orig[off:off+v['byteLength']]));assert img.mode=='RGB' and img.size==(512,512)
im=np.array(img).astype(float);m=median_filter(im,size=(7,7,1));e=np.linalg.norm(im-m,axis=2);white=(m.min(2)>175)&(m[:,:,0]-m[:,:,2]<42);yy,xx=np.indices(e.shape)
roi=(xx>=324)&(xx<419)&(yy>=272)&(yy<=353)
seed=roi&white&(e>26)&((im.min(2)<m.min(2)-14)|(im[:,:,0]-im[:,:,2]>m[:,:,0]-m[:,:,2]+20))
l,k=label(seed)
# exact visual-reviewed isolated artifacts in original white belly patch:
# blacklist atlas-edge black padding components 1..5.
assert k==17
seeds=(l>=6)
target=binary_dilation(seeds,iterations=2)&white&roi&(e>9)&(im.min(2)>10)
# prove affected UV texels are mapped to actual front/belly terrain of this
# character, and not another body material island.
def raster(mask):
 canvas=Image.new('1',(512,512));dr=ImageDraw.Draw(canvas)
 for j in np.flatnonzero(mask):
  pts=[tuple(v) for v in UV[T[j]]*511]
  dr.polygon(pts,fill=1)
 return np.array(canvas)
belly=(y>.12)&(y<.435)&(z>.08)&(abs(x)<.22)
valid=raster(belly);other=raster(~belly)
target&=valid&~other
assert target.any()
new=im.copy();new[target]=m[target]
assert np.array_equal(im[~target],new[~target])
print('target texels',target.sum(),'seed pixels retained',int((target&seeds).sum()),'components',len(np.unique(l[target&seeds])))
print('actual final source coordinate bounds',np.argwhere(target).min(0),np.argwhere(target).max(0))
o=io.BytesIO();Image.fromarray(new.astype('uint8')).save(o,format='PNG',optimize=True);payload=o.getvalue()
while len(data)%4:data.append(0)
d['images'][1]['bufferView']=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(data),'byteLength':len(payload)});data.extend(payload)
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
final=struct.pack('<4sII',b'glTF',2,28+len(js)+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
assert bytes(data[:len(orig)])==orig
out.write_bytes(final);print('FINAL',sha(final))
