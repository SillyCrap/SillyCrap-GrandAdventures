"""Restore the accepted 21-control source attack channels on a 23-control
hock source after authoring its other roles, preceding native correctives.
Usage: python prepare_hock_attack_source.py hock/pom_eye.gltf prior/pom_eye.gltf
Both are local exact standard glTF model folders with external buffers.
"""
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]);prior=pathlib.Path(sys.argv[2]);d=json.loads(p.read_text());orig=json.loads(prior.read_text());old=next(a for a in orig['animations']if a['name']=='attack');d['animations']=[old if a['name']=='attack' else a for a in d['animations']];p.write_text(json.dumps(d,separators=(',',':')))
a=p.parent/d['buffers'][3]['uri'];data=bytearray(a.read_bytes());source=(prior.parent/orig['buffers'][3]['uri']).read_bytes()
for ch in old['channels']:
 acc=d['accessors'][old['samplers'][ch['sampler']]['output']];view=d['bufferViews'][acc['bufferView']]
 if view['buffer']==3:
  st=view.get('byteOffset',0)+acc.get('byteOffset',0);length=acc['count']*{'SCALAR':4,'VEC3':12,'VEC4':16}[acc['type']];data[st:st+length]=source[st:st+length]
a.write_bytes(data)
