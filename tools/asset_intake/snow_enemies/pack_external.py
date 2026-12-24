from pathlib import Path
import hashlib,struct,json,sys
root=Path.cwd();key=sys.argv[1];name='pom_eye' if key=='PomEye' else 'general_pom_kai'
src=root/(key+'_rigged_refined.glb')
p=src.read_bytes();n,t=struct.unpack_from('<II',p,12);j=json.loads(p[20:20+n]);blen,btype=struct.unpack_from('<II',p,20+n);binary=p[28+n:28+n+blen]
assert btype==0x004e4942
dest=root/'native_qa'/'assets'/'models'/'folk'/'snow_enemies'/name;dest.mkdir(parents=True,exist_ok=True)
imageviews={i["bufferView"]:i for i in j['images']}
buffers=[];current=bytearray();views=j['bufferViews'];hashes={}
# preserve original byte sequences exactly; each buffer view remains aligned.
for idx,v in enumerate(views):
 data=binary[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
 hashes[idx]=hashlib.sha256(data).hexdigest()
 if idx in imageviews:
  im=imageviews[idx];png=name+'_owner_base_color.png';(dest/png).write_bytes(data);im['uri']=png;im.pop('bufferView')
  im['name']=name+'_owner_base_color'
  # keep original view index stable; unused image view is a harmless empty buffer data slot
  # Remove the now-unused view afterward and rewrite exact references.
  continue
 if len(current)+len(data)+4>8_000_000:
  buffers.append(bytes(current));current=bytearray()
 while len(current)%4:current.append(0)
 v['buffer']=len(buffers);v['byteOffset']=len(current)
 current.extend(data)
if current:buffers.append(bytes(current))
# remove texture view only, adjusting accessor references.
skip=sorted(imageviews)
for a in j['accessors']:
 if 'bufferView' in a:a['bufferView']-=sum(x<a['bufferView'] for x in skip)
 if 'sparse' in a:
  for n in ['indices','values']:
   ref=a['sparse'][n]['bufferView'];a['sparse'][n]['bufferView']=ref-sum(x<ref for x in skip)
j['bufferViews']=[v for idx,v in enumerate(views) if idx not in skip]
j['buffers']=[]
for idx,b in enumerate(buffers):
 fn=f'{name}_buffer_{idx:02}.bin';(dest/fn).write_bytes(b);j['buffers'].append({'uri':fn,'byteLength':len(b)})
# exact texture PNG and per-bufferView hash parity to original GLB.
for newidx,v in enumerate(j['bufferViews']):
 origidx=[i for i in range(len(views)) if i not in skip][newidx]
 s=buffers[v['buffer']][v['byteOffset']:v['byteOffset']+v['byteLength']]
 assert hashlib.sha256(s).hexdigest()==hashes[origidx]
for origidx,im in imageviews.items():assert hashlib.sha256((dest/im['uri']).read_bytes()).hexdigest()==hashes[origidx]
(dest/(name+'.gltf')).write_text(json.dumps(j,separators=(',',':')))
print(key,'exact parity',len(j['bufferViews']),'views;',len(j['animations']),'clips;',len(j['skins'][0]['joints']),'joints')
for f in dest.iterdir():print(f.name,f.stat().st_size,hashlib.sha256(f.read_bytes()).hexdigest(),flush=True)
