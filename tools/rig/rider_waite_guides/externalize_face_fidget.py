"""Create standard glTF rig derivative, sharing exact static owner-derived buffers
when their byte contents match. New skin and animation data use normal external bins."""
import json,struct,pathlib,sys,hashlib
import numpy as np
root=pathlib.Path.cwd();stem=sys.argv[1]
raw=(root/(stem+'_face_fidget.glb')).read_bytes();jlen=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+jlen]);data=raw[28+jlen:]
out=root/'staged_face_fidget';out.mkdir(exist_ok=True)
static=root/'staged_native'
base=json.loads((static/(stem+'.gltf')).read_text())
a=d['meshes'][0]['primitives'][0];b=base['meshes'][0]['primitives'][0]
base_map={}
for sem,idx in b['attributes'].items():base_map[sem]=(base['accessors'][idx]['bufferView'])
base_map['indices']=base['accessors'][b['indices']]['bufferView']
newmap={sem:d['accessors'][idx]['bufferView'] for sem,idx in a['attributes'].items()}
newmap['indices']=d['accessors'][a['indices']]['bufferView']
buffers=[];views=[];mapping={};rigdata=bytearray();rig_queue=[];rig_buf_index=None
def getview(v):return data[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
imgviews=set()
for i,img in enumerate(d.get('images',[])):
 idx=img.pop('bufferView'); imgviews.add(idx);old=base['images'][i]['uri']; assert (static/old).read_bytes()==getview(d['bufferViews'][idx])
 img['uri']=old
for i,v in enumerate(d['bufferViews']):
 if i in imgviews:continue
 chunk=getview(v);matched=False
 for label,j in newmap.items():
  if j!=i or label not in base_map:continue
  oldv=base['bufferViews'][base_map[label]]; oldres=base['buffers'][oldv['buffer']];p=static/oldres['uri']
  blob=p.read_bytes()[oldv.get('byteOffset',0):oldv.get('byteOffset',0)+oldv['byteLength']]
  near_normal=(label=='NORMAL' and len(blob)==len(chunk) and np.max(np.abs(np.frombuffer(blob,dtype='<f4')-np.frombuffer(chunk,dtype='<f4')))<1e-6)
  if blob==chunk or near_normal:
   v['buffer']=len(buffers);v['byteOffset']=oldv.get('byteOffset',0);buffers.append(dict(oldres));matched=True
   print('REUSE SOURCE NORMAL (float roundoff < 1e-6)' if near_normal else 'REUSE EXACT',label,p.name,len(chunk),flush=True)
  break
 if not matched:
  while len(rigdata)%4:rigdata.append(0)
  v['byteOffset']=len(rigdata);rigdata.extend(chunk)
  rig_queue.append(v)
 mapping[i]=len(views);views.append(v)
rigpath=out/(stem+'_face_fidget_skin_and_clips.bin')
rigpath.write_bytes(rigdata)
idx=len(buffers); buffers.append({'uri':rigpath.name,'byteLength':len(rigdata)})
for v in rig_queue:v['buffer']=idx
for ac in d['accessors']:
 if 'bufferView'in ac:ac['bufferView']=mapping[ac['bufferView']]
 if 'sparse'in ac:
  for k in ('indices','values'):ac['sparse'][k]['bufferView']=mapping[ac['sparse'][k]['bufferView']]
d['bufferViews']=views;d['buffers']=buffers
(out/(stem+'_face_fidget.gltf')).write_text(json.dumps(d,separators=(',',':')))
print('RIG_BYTES',rigpath.stat().st_size,'SHA256',hashlib.sha256(rigdata).hexdigest())
