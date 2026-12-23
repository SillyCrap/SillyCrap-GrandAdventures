"""Split a native GLB into an equivalent external glTF + original images + mesh BIN,
because each connector payload must be small. No resampling or geometry edits."""
import struct,json,sys,pathlib,hashlib
p=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);old=b[28+n:]
ims={x['bufferView'] for x in g['images']};m={}
for i,x in enumerate(g['images']):
 v=g['bufferViews'][x.pop('bufferView')];data=old[v['byteOffset']:v['byteOffset']+v['byteLength']]
 name=x['name']+('.jpg' if x['mimeType']=='image/jpeg' else '.png')
 (out/name).write_bytes(data);x['uri']=name
new=[];buf=bytearray()
for i,v in enumerate(g['bufferViews']):
 if i in ims:continue
 while len(buf)%4:buf.append(0)
 d=old[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']];v['byteOffset']=len(buf);buf.extend(d);m[i]=len(new);new.append(v)
g['bufferViews']=new
for a in g['accessors']:
 if 'bufferView' in a:a['bufferView']=m[a['bufferView']]
while len(buf)%4:buf.append(0)
g['buffers'][0]['byteLength']=len(buf);g['buffers'][0]['uri']='woodcut_yard_prop.bin'
(out/'woodcut_yard_prop.bin').write_bytes(buf);(out/'woodcut_yard_prop.gltf').write_text(json.dumps(g,indent=2))
for f in sorted(out.iterdir()):print(f.name,f.stat().st_size,hashlib.sha256(f.read_bytes()).hexdigest())
