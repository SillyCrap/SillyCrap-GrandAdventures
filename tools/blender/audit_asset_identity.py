#!/usr/bin/env python3
"""Read-only GLB structural/embedded texture audit. Never modifies GLB data."""
import struct, json, pathlib, hashlib, io, sys
from PIL import Image

def read(p):
 with open(p,'rb') as f:
  assert f.read(4)==b'glTF';f.read(8);n,t=struct.unpack('<II',f.read(8));d=json.loads(f.read(n));n,t=struct.unpack('<II',f.read(8));offset=f.tell()
  images=[]
  for im in d.get('images',[]):
   view=d['bufferViews'][im['bufferView']];f.seek(offset+view.get('byteOffset',0));raw=f.read(view['byteLength']);pic=Image.open(io.BytesIO(raw));images.append({'name':im.get('name'),'mime':im.get('mimeType'),'size':list(pic.size),'decoded_sha256':hashlib.sha256(pic.convert('RGBA').tobytes()).hexdigest(),'bytes_sha256':hashlib.sha256(raw).hexdigest()})
 meshes=[{'name':x.get('name'),'morphs':x.get('extras',{}).get('targetNames',[]),'primitive_vertices':[d['accessors'][p['attributes']['POSITION']]['count'] for p in x['primitives']],'primitive_triangles':[d['accessors'][p['indices']]['count']//3 for p in x['primitives']]} for x in d['meshes']];skins=[len(s['joints']) for s in d.get('skins',[])];return {'path':str(p),'images':images,'meshes':meshes,'skin_joint_counts':skins,'animations':[a.get('name') for a in d.get('animations',[])]}
a,b=map(read,sys.argv[1:3]);res={'before':a,'after':b,'exact_texture_pixel_hashes':sorted(x['decoded_sha256'] for x in a['images'])==sorted(x['decoded_sha256'] for x in b['images']),'morph_names_match':sorted(y for x in a['meshes'] for y in x['morphs'])==sorted(y for x in b['meshes'] for y in x['morphs']),'skin_joint_counts_match':a['skin_joint_counts']==b['skin_joint_counts'],'triangle_counts_match':sum(sum(x['primitive_triangles']) for x in a['meshes'])==sum(sum(x['primitive_triangles']) for x in b['meshes'])};print(json.dumps(res,indent=2));pathlib.Path(sys.argv[3]).write_text(json.dumps(res,indent=2)+'\n')
