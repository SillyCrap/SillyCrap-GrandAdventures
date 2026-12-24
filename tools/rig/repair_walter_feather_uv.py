"""Localized existing-atlas UV correction. Preserve source art bytes and original skin."""
import struct,json,sys,io,copy,hashlib
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
from pathlib import Path

def parse(path):
 raw=Path(path).read_bytes();ln=struct.unpack_from('<I',raw,12)[0]
 g=json.loads(raw[20:20+ln]);buf=raw[28+ln:28+ln+g['buffers'][0]['byteLength']]
 return g,buf
def view(g,buf,i):
 v=g['bufferViews'][i];o=v.get('byteOffset',0)
 return buf[o:o+v['byteLength']]
def read(g,buf,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']])
 return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize)).copy()

def choose_offsets(g,buf):
 pr=g['meshes'][0]['primitives'][0]
 uv=read(g,buf,pr['attributes']['TEXCOORD_0']);fs=read(g,buf,pr['indices']).reshape(-1,3)
 image_index=g['textures'][g['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
 im=np.asarray(Image.open(io.BytesIO(view(g,buf,g['images'][image_index]['bufferView']))).convert('RGB'),dtype=np.float32)
 assert im.shape==(1024,1024,3)
 def sample(points):
  u=points[...,0]-.5;v=points[...,1]-.5
  return np.stack([map_coordinates(im[:,:,i],[v,u],order=1,mode='nearest') for i in range(3)],axis=-1)
 x,y=np.meshgrid(np.linspace(0,1,23),np.linspace(0,1,23));bary=np.c_[1-x.ravel()-y.ravel(),x.ravel(),y.ravel()];bary=bary[bary[:,0]>=-1e-8]
 # Dense interior and edge color checks; same UV orientation/scale.
 edge=(bary.min(axis=1)<.05)
 shifts=np.stack(np.meshgrid(np.arange(-96,97),np.arange(-96,97)),axis=-1).reshape(-1,2)
 results={}
 for fid in [2859,7632,7439,6219]:
  q=uv[fs[fid]]*1024.;samples=bary@q;old=sample(samples)
  trusted=(old.mean(1)<55)&(old[:,0]<old[:,2]+8)
  if not np.any(trusted&edge):raise ValueError(fid)
  best=None
  for i in range(0,len(shifts),384):
   sh=shifts[i:i+384]; coords=samples[None,:,:]+sh[:,None,:]
   valid=(coords.min(axis=(1,2))>=3)&(coords.max(axis=(1,2))<1021)
   rgb=sample(coords)
   # Only authentic dark blue-black feathers, no white/skin islands.
   valid &= (rgb.mean(2).max(1)<58)&((rgb[:,:,0]-rgb[:,:,2]).max(1)<10)
   if not np.any(valid):continue
   diff=np.abs(rgb[:,trusted&edge]-old[trusted&edge]).mean(axis=(1,2))
   whole=np.abs(rgb[:,trusted]-old[trusted]).mean(axis=(1,2))
   score=1.9*diff+whole*.8+np.linalg.norm(sh,axis=1)*.06
   score[~valid]=np.inf
   j=int(score.argmin())
   if best is None or score[j]<best[0]:
    best=(float(score[j]),sh[j].tolist(),float(diff[j]),float(whole[j]),float(rgb[j].mean(1).max()))
  if best is None:raise ValueError(f"No valid source patch {fid}")
  results[fid]=best[1]
  print('triangle',fid,'original bright samples',int((old.mean(1)>80).sum()),'offset pixels',best[1],'edge mean RGB error',round(best[2],2),'interior',round(best[3],2),'peak dark',round(best[4],2))
 return results

def build(src,dst,offsets):
 g,buf=parse(src);orig=copy.deepcopy(g);pr=g['meshes'][0]['primitives'][0]
 fs=read(g,buf,pr['indices']).reshape(-1,3)
 n=g['accessors'][pr['attributes']['POSITION']]['count']
 rows=[];uvs=[]
 for fid,shift in offsets.items():
  fid=int(fid); rows+=fs[fid].tolist();uvs += [shift]*3
  fs[fid]=np.arange(n+len(rows)-3,n+len(rows))
 new_views={}
 for attr,ai in pr['attributes'].items():
  a=g['accessors'][ai];v=g['bufferViews'][a['bufferView']]
  assert a.get('byteOffset',0)==0 and not v.get('byteStride')
  old=read(g,buf,ai);extra=old[rows].copy()
  if attr=='TEXCOORD_0':extra+=np.asarray(uvs,dtype=np.float32)/1024
  new_views[a['bufferView']]=old.tobytes()+extra.tobytes()
  a['count']+=len(rows)
 new_views[g['accessors'][pr['indices']]['bufferView']]=fs.astype('<u2').tobytes()
 # Repack original aligned views in order, keeping every untouched
 # payload (including all original image and animation data) verbatim.
 out=bytearray();last=0
 for i,v in sorted(enumerate(g['bufferViews']),key=lambda item:item[1].get('byteOffset',0)):
  original=orig['bufferViews'][i];o=original.get('byteOffset',0);l=original['byteLength'];assert o>=last
  last=o+l
  out+=b'\0'*((-len(out))%4)
  v['byteOffset']=len(out)
  data=new_views.get(i,view(orig,buf,i));v['byteLength']=len(data);out+=data
 out+=b'\0'*((-len(out))%4);g['buffers'][0]['byteLength']=len(out)
 j=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*((-len(j))%4)
 raw=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(out))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(out),b'BIN\0')+out
 Path(dst).write_bytes(raw)
 # Validate exact per-corner geometry, normals, weights, unchanged UVs,
 # animation payloads and source images beyond the four selected faces.
 a,ab=parse(src);b,bb=parse(dst);ap=a['meshes'][0]['primitives'][0];bp=b['meshes'][0]['primitives'][0];fa=read(a,ab,ap['indices']).reshape(-1,3);fb=read(b,bb,bp['indices']).reshape(-1,3)
 changed=np.where(np.any(fa!=fb,axis=1))[0].tolist()
 assert changed==sorted(map(int,offsets))
 for attr in ap['attributes']:
  av=read(a,ab,ap['attributes'][attr]);bv=read(b,bb,bp['attributes'][attr])
  assert np.array_equal(av,bv[:len(av)])
  if attr!='TEXCOORD_0':assert np.array_equal(av[fa],bv[fb]),attr
  else:assert np.array_equal(np.delete(av[fa],changed,axis=0),np.delete(bv[fb],changed,axis=0))
 for i in range(len(a['bufferViews'])):
  if i not in new_views:assert view(a,ab,i)==view(b,bb,i),(i,'untouched view')
 assert a['animations']==b['animations'] and a['nodes']==b['nodes'] and a['skins']==b['skins'] and a['materials']==b['materials']
 print('verified',src,'12 duplicate rows, four UV-only faces; per-corner non-UV and original texture/animation binary exact')
if __name__=='__main__':
 s,d=sys.argv[1:3]
 raw=Path(s).read_bytes(); git=hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\x00'+raw).hexdigest()
 assert git in {'3a41cee16825f032544cc3e8fd0508c5a8c2a49c','702a105a0ff2c1f411e3eb9b67b7d94618c34ed2'}, 'Exact original Walter source required'
 if len(sys.argv)>3:
  offsets=json.loads(Path(sys.argv[3]).read_text())
 else:
  g,b=parse(s);offsets=choose_offsets(g,b);Path(d+'.offsets.json').write_text(json.dumps(offsets,indent=2))
 build(s,d,offsets)
