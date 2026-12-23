'''Repair one baked angular reflection on Alf's rose spectacle. Exact asset preimage only.'''
import hashlib,io,json,struct
from pathlib import Path
import numpy as np
from jpeg_lens_roi import splice
from PIL import Image
source=Path('alf.glb')
output=Path('alf-lens.glb')
raw=source.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='9b9116d2359e09dccd52c31eb02504a4c2cabd38'
n=struct.unpack_from('<I',raw,12)[0]
g=json.loads(raw[20:20+n]); binary=raw[28+n:]
image=g['images'][0]; bv=image['bufferView']; view=g['bufferViews'][bv]; off=view['byteOffset']; no=view['byteLength']
src=np.asarray(Image.open(io.BytesIO(binary[off:off+no])).convert('RGB')).copy()
y,x=np.mgrid[0:1024,0:1024]+.5
uu=(x/1024-.0253);vv=(y/1024-.2827)
# Camera-fit local texel coordinates: original rose-lens UV island (not pupil UV on opposite lens).
t=np.linalg.inv(np.array([[-.000355,-.000085],[.000121,-.000349]]))
sx=t[0,0]*uu+t[0,1]*vv;sy=t[1,0]*uu+t[1,1]*vv
def ease(a,b,q):
 t=np.clip((q-a)/(b-a),0,1)
 return t*t*(3.-2.*t)
rad=np.sqrt(((sx+1.)/71.)**2+((sy+1.)/64.)**2)
# Blend around the viewport-right glare/struck reflection only. Preserve metallic
# rim, center iris/pupil and specular dot, and original opposite-lens shading.
coverage=ease(-0.5,19.,sx)*(1.-ease(.78,.98,rad))
eye=(1.-ease(.88,1.10,np.sqrt(((sx+15.)/36.)**2+((sy+4.)/23.)**2)))
coverage*=1.-eye*.98
target=np.empty_like(src,dtype=np.float64)
glow=np.clip(.55+sx*.005-sy*.0018,0,1)*8
target[:,:,0]=115+glow+sy*.045
target[:,:,1]=43+glow*.53+sy*.034
target[:,:,2]=73+glow*.76+sy*.033
# Small residual of original grain and a soft rim difference from the living eye.
amount=(.82+ease(19.,38.,sx)*.11)*coverage
out=np.rint(src*(1.-amount[:,:,None])+target*amount[:,:,None]).clip(0,255).astype('uint8')
mask=np.any(out!=src,axis=2); yy,xx=np.where(mask)
assert mask.sum()<1600 and xx.min()>=0 and xx.max()<58 and yy.min()>=258 and yy.max()<=326
payload,mcus,(gx,gy)=splice(binary[off:off+no],out,mask)
# Replace only the old albedo section; other buffer views slide but their bytes are identical.
old_end=(off+no+3)&~3
delta=len(payload)+(-len(payload)%4)-(old_end-off)
assert off%4==0 and all(v.get('byteOffset',0)<off or v.get('byteOffset',0)>=old_end for i,v in enumerate(g['bufferViews']) if i!=bv)
for i,v in enumerate(g['bufferViews']):
 if i!=bv and v.get('byteOffset',0)>=old_end:v['byteOffset']+=delta
newbuf=binary[:off]+payload+b'\0'*(-len(payload)%4)+binary[old_end:]
assert len(newbuf)%4==0
view['byteLength']=len(payload)
g['buffers'][0]['byteLength']=len(newbuf)
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
head=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(newbuf))
output.write_bytes(head+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(newbuf),b'BIN\0')+newbuf)
displayed=np.asarray(Image.open(io.BytesIO(payload)).convert('RGB'))
difference=np.any(displayed!=src,axis=2)
permitted=np.zeros_like(difference)
for x,y in mcus:permitted[max(0,y*gy-2):(y+1)*gy+2,max(0,x*gx-2):(x+1)*gx+2]=True
assert np.count_nonzero(difference&~permitted)==0
print('ALF_LENS ',len(mcus),'localized DCT MCUs only; non-ROI pixels bit-identical; changed display texels=',int(difference.sum()))
print(f'ALF_LENS {mask.sum()} changed decoded texels ({xx.min()},{yy.min()})..({xx.max()},{yy.max()}); all other texels exact')
print(f'ALF_LENS {no} -> {len(payload)} embedded albedo bytes; 1024x1024, no added runtime texture slots')

