"""Package exact meshopt-decoded geometry and Basis decoded level-zero pixel data in ordinary glTF."""
import pathlib,json,struct,sys,hashlib
from PIL import Image
src=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(exist_ok=True,parents=True)
raw=src.read_bytes();n,_=struct.unpack_from('<II',raw,12);d=json.loads(raw[20:20+n]);data=raw[28+n:]
assert all('KHR_texture_basisu' in t.get('extensions',{}) for t in d['textures'])
# Original decoded accessor byte spans; images are the final views, remove embedded KTX.
used=sorted({a['bufferView'] for a in d['accessors']});assert used==list(range(len(used)))
end=max(d['bufferViews'][i].get('byteOffset',0)+d['bufferViews'][i]['byteLength'] for i in used)
d['bufferViews']=d['bufferViews'][:len(used)]
bname=src.stem.replace('_decoded_geometry','')+'.bin';(out/bname).write_bytes(data[:end]);d['buffers']=[{'uri':bname,'byteLength':end}]
for im in d['images']:
 name=im['name'];p=src.parent/(name+'.ktx2');m=json.loads(pathlib.Path(str(p)+'.json').read_text());pixels=pathlib.Path(str(p)+'.rgba').read_bytes()
 png=out/(name+'.png');Image.frombytes('RGBA',(m['w'],m['h']),pixels).save(png)
 assert Image.open(png).tobytes()==pixels
 im.pop('bufferView');im['mimeType']='image/png';im['uri']=png.name
for t in d['textures']:
 e=t.pop('extensions');t['source']=e['KHR_texture_basisu']['source']
for k in ['extensionsUsed','extensionsRequired']:
 d[k]=[x for x in d.get(k,[]) if x!='KHR_texture_basisu']
 if not d[k]:d.pop(k)
gname=src.stem.replace('_decoded_geometry','')+'.gltf';(out/gname).write_text(json.dumps(d,indent=2))
for p in sorted(out.iterdir()):
 print(p.name,p.stat().st_size,hashlib.sha256(p.read_bytes()).hexdigest())
