import hashlib,io,json,struct
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
def info(path):
 raw=path.read_bytes();n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);b=raw[28+n:]
 data=[b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in g['bufferViews']]
 return raw,g,data
s,g0,b0=info(Path('alf.glb'));t,g1,b1=info(Path('alf-lens.glb'));iv=g0['images'][0]['bufferView']
assert len(b0)==len(b1) and all(a==b for i,(a,b) in enumerate(zip(b0,b1)) if i!=iv)
allowed={'bufferViews','buffers'}
assert all(g0[k]==g1[k] for k in g0 if k not in allowed)
ima=np.asarray(Image.open(io.BytesIO(b0[iv])).convert('RGB'));imb=np.asarray(Image.open(io.BytesIO(b1[iv])).convert('RGB'))
yb,xb=np.where(np.any(ima!=imb,axis=-1))
info={'original':{'size':len(s),'albedo_sha256':hashlib.sha256(b0[iv]).hexdigest()},'candidate':{'size':len(t),'git_blob':hashlib.sha1(b'blob %d\0'%len(t)+t).hexdigest(),'sha256':hashlib.sha256(t).hexdigest(),'albedo_sha256':hashlib.sha256(b1[iv]).hexdigest(),'mean_rgb':list(np.round(imb.mean((0,1)),2))},'changed_decoded_texels':len(xb),'texture_pixel_bounds':[int(xb.min()),int(yb.min()),int(xb.max()),int(yb.max())],'unchanged_buffer_views':len(b0)-1,'rigs':{'authentic':{'triangles':8056,'joints':22},'guitar_free':{'triangles':6964,'joints':22,'git_blob':'73d723a63c7dea962ff909459c3abfa184576e13'}},'texture_size':[1024,1024],'normal_and_roughness_payloads_identical':True}
Path('qa-metrics.json').write_text(json.dumps(info,indent=2)+'\n')
print(json.dumps(info))
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',25)
for kind,tag in [(0,'front'),(1,'ears'),(1,'side')]:
 a,b=[Image.open(Path(state)/f'alf-{kind}-{tag}.jpg').convert('RGB') for state in ['before','after-compact']]
 for p in [a,b]:p.thumbnail((700,600))
 w,h=a.size; out=Image.new('RGB',(w*2+12,h+50),(22,29,42));drawing=ImageDraw.Draw(out)
 mode='Original guitar variant' if kind==0 else 'Guitar-free playable body'
 drawing.text((12,9),'Before · '+mode,font=f,fill='#e8eff6')
 drawing.text((w+24,9),'After · '+mode,font=f,fill='#e8eff6')
 out.paste(a,(0,50));out.paste(b,(w+12,50));out.save(f'alf-lens-A-B-{kind}-{tag}.jpg',quality=94,subsampling=0)

