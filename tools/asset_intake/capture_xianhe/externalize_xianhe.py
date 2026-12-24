"""Standard glTF export: preserve native mesh/skin/animation bufferViews and
exact owner texture bytes, group aligned bufferViews without runtime reconstruction."""
import json,struct,sys,pathlib,hashlib
src=pathlib.Path(sys.argv[1]); out=pathlib.Path(sys.argv[2]); out.mkdir(exist_ok=True)
raw=src.read_bytes(); magic,ver,n=struct.unpack_from('<III',raw); assert (magic,ver,n)==(0x46546c67,2,len(raw))
jlen,jtype=struct.unpack_from('<II',raw,12); assert jtype==0x4e4f534a
doc=json.loads(raw[20:20+jlen]); blen,btype=struct.unpack_from('<II',raw,20+jlen); assert btype==0x004e4942
data=raw[28+jlen:28+jlen+blen]; assert len(doc['buffers'])==1
stem=src.stem; old_views=doc['bufferViews']; static_texture=pathlib.Path(sys.argv[3]); assert static_texture.name=='shadow_wing_crane_xianhe_original_albedo.png'
def span(v):return data[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
imgs=set()
for i,v in enumerate(doc.get('images',[])):
 if 'bufferView' not in v: continue
 idx=v.pop('bufferView'); image=span(old_views[idx]); assert v['mimeType']=='image/png'
 assert i==0 and image==static_texture.read_bytes()
 v['uri']='../'+static_texture.name; imgs.add(idx)
views=[]; mapping={}; parts=[bytearray()]; cap=7*1024*1024
for i,v in enumerate(old_views):
 if i in imgs:continue
 chunk=span(v); assert len(chunk)==v['byteLength']
 if len(parts[-1])+len(chunk)+3>cap and parts[-1]: parts.append(bytearray())
 b=parts[-1]
 while len(b)%4:b.append(0)
 at=len(b);b.extend(chunk)
 new=dict(v);new['buffer']=len(parts)-1;new['byteOffset']=at
 mapping[i]=len(views);views.append(new)
for acc in doc['accessors']:
 if 'bufferView' in acc:acc['bufferView']=mapping[acc['bufferView']]
 if 'sparse' in acc:
  for k in ['indices','values']:acc['sparse'][k]['bufferView']=mapping[acc['sparse'][k]['bufferView']]
assert not doc.get('extensionsRequired')
buffers=[]
for j,b in enumerate(parts):
 p=out/(stem+f'_native_{j:02d}.bin');p.write_bytes(b)
 buffers.append({'uri':p.name,'byteLength':len(b)})
doc['bufferViews']=views;doc['buffers']=buffers
# Read back every original native span and compare including animation, joints, weights.
for i,v in enumerate(old_views):
 if i in imgs: continue
 n=views[mapping[i]];begin=n.get('byteOffset',0)
 assert bytes(parts[n['buffer']][begin:begin+n['byteLength']])==span(v)
(out/(stem+'.gltf')).write_text(json.dumps(doc,indent=2))
for p in sorted(out.iterdir()):
 print(p.name,p.stat().st_size,hashlib.sha256(p.read_bytes()).hexdigest())
