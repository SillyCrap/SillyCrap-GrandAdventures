"""Append motion-only glTF channels without replacing any canonical source mesh,
skin, nodes, materials, textures, or original native buffer bytes."""
import json,struct,pathlib,sys,hashlib
old=pathlib.Path(sys.argv[1]); generated=pathlib.Path(sys.argv[2]); out=pathlib.Path(sys.argv[3]);out.mkdir(parents=True,exist_ok=True)
orig=json.loads(old.read_text());raw=generated.read_bytes()
magic,ver,size=struct.unpack_from('<III',raw);assert (magic,ver,size)==(0x46546c67,2,len(raw))
jl,jt=struct.unpack_from('<II',raw,12);assert jt==0x4e4f534a
new=json.loads(raw[20:20+jl]);bl,bt=struct.unpack_from('<II',raw,20+jl);assert bt==0x004e4942
binnew=raw[28+jl:28+jl+bl];assert len(new['buffers'])==1
assert orig['nodes']==new['nodes'], 'local bind transforms or original source node IDs changed'
assert orig['skins'][0]['joints']==new['skins'][0]['joints'], 'native joint ordering changed'
assert orig['scenes']==new['scenes']
oldbuf=[(old.parent/x['uri']).read_bytes() for x in orig['buffers']]
def span(doc,buffers,index):
 b=doc['bufferViews'][index];return buffers[b['buffer']][b.get('byteOffset',0):b.get('byteOffset',0)+b['byteLength']]
def acc(doc,buffers,i):return span(doc,buffers,doc['accessors'][i]['bufferView'])
assert acc(orig,oldbuf,orig['skins'][0]['inverseBindMatrices'])==acc(new,[binnew],new['skins'][0]['inverseBindMatrices'])
# Independent parity proof with exported new source; still retain old data exactly.
op=orig['meshes'][0]['primitives'][0];np=new['meshes'][0]['primitives'][0]
parity={}
for key in op['attributes']:
 parity[key]=(acc(orig,oldbuf,op['attributes'][key])==acc(new,[binnew],np['attributes'][key]))
parity['indices']=(acc(orig,oldbuf,op['indices'])==acc(new,[binnew],np['indices']))
print('Exporter actual geometry parity',parity)
assert all(parity.values()), 'new source exporter altered geometry; investigate before splice'
name=old.stem+'_motion_20261224.bin'
data=bytearray();mapping={};vm={}
def copy_view(i):
 if i in vm:return vm[i]
 ov=new['bufferViews'][i];chunk=span(new,[binnew],i)
 while len(data)%4:data.append(0)
 v=dict(ov);v['buffer']=len(orig['buffers']);v['byteOffset']=len(data);data.extend(chunk)
 vm[i]=len(orig['bufferViews']);orig['bufferViews'].append(v);return vm[i]
def copy_acc(i):
 if i in mapping:return mapping[i]
 a=dict(new['accessors'][i]);assert 'sparse' not in a
 a['bufferView']=copy_view(a['bufferView'])
 mapping[i]=len(orig['accessors']);orig['accessors'].append(a);return mapping[i]
anims=[]
for anim in new['animations']:
 for s in anim['samplers']:
  s['input']=copy_acc(s['input']);s['output']=copy_acc(s['output'])
 anims.append(anim)
orig['animations']=anims
orig['buffers'].append({'uri':name,'byteLength':len(data)})
(out/name).write_bytes(data);(out/old.name).write_text(json.dumps(orig,indent=2))
# Hard link source untouched assets for isolated fresh native import.
for b in old.parent.iterdir():
 if b==old or b.name.endswith('.import'):continue
 if b.suffix in ['.bin','.png']:
  p=out/b.name
  if p.exists():p.unlink()
  p.hardlink_to(b)
print('exact retained original native buffer hashes',[(x['uri'],hashlib.sha256(y).hexdigest()) for x,y in zip(orig['buffers'],oldbuf)])
print('new clip names',[(x['name'],len(x['channels'])) for x in anims])
print('motion bytes',len(data),hashlib.sha256(data).hexdigest())
