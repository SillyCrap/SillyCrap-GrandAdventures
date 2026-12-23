"""Separate Casey's already-authored discrete hat, crown hair and saddle jug
surfaces into independently selectable skinned mesh objects. No reweighting,
welding, mirroring, vertex/UV changes or animation changes. The right foreleg
repair stays in the body. Re-run only on the audited exact source.
Usage: python separate_casey_accessories.py casey_overdrive.glb output.glb
"""
import struct, hashlib, json, sys
from pathlib import Path
source, out = map(Path, sys.argv[1:])
raw=source.read_bytes()
sha=lambda b: hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='5f23990699858eb06710e55fd38fd1aebe549539', 'source changed; audit first'
length, kind=struct.unpack_from('<I4s',raw,12)
assert kind==b'JSON'
g=json.loads(raw[20:20+length]); binary=raw[20+length:]
assert len(g['meshes'])==1 and len(g['skins'][0]['joints'])==75
original=g['meshes'][0]['primitives']
assert len(original)==5 and [x['material'] for x in original]==[0,1,2,0,3]
assert g['nodes'][14]=={'mesh':0,'name':'Meshy_AI_Casey_20261215_texture','skin':0}
assert g['nodes'][15]['children']==[14,13]
assert all(c['target']['node'] in g['skins'][0]['joints'] for a in g['animations'] for c in a['channels'])
g['meshes'][0]['primitives']=[original[0],original[4]]
for primitive,name in [(1,'CaseyDetachedHat'),(2,'CaseyCrownHair'),(3,'CaseySaddleJug')]:
    mesh_index=len(g['meshes']);node_index=len(g['nodes'])
    g['meshes'].append({'name':name,'primitives':[original[primitive]]})
    g['nodes'].append({'name':name,'mesh':mesh_index,'skin':0})
    g['nodes'][15]['children'].append(node_index)
newjson=json.dumps(g,separators=(',',':')).encode();newjson+=b' '*(-len(newjson)%4)
new=struct.pack('<4sII',b'glTF',2,20+len(newjson)+len(binary))+struct.pack('<I4s',len(newjson),b'JSON')+newjson+binary
out.write_bytes(new)
assert new[20+len(newjson):]==binary
print('Source BIN, accessors, original materials, original joint animation tracks unchanged; 3 accessory mesh nodes.')
print(sha(new),len(new))
