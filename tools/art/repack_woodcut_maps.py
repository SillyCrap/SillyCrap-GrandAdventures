"""Use original derived 2K roughness JPEG, rather than redundant packed RGB PNG.
Exact G channel equality and metallicFactor zero make this a lossless shader
equivalent repackage. Original 4K archives are preserved separately."""
import struct,json,io,sys
from pathlib import Path
import numpy as np
from PIL import Image
src=Path(sys.argv[1]);target=Path(sys.argv[2]);maps=Path(sys.argv[3]);b=src.read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);data=b[28+n:];new=bytearray();replacements={}
for x in g['images']:
 if x['name'] not in ('bark_Roughness','end_Roughness'):continue
 v=g['bufferViews'][x['bufferView']];original=data[v['byteOffset']:v['byteOffset']+v['byteLength']]
 jpeg=(maps/(x['name']+'.jpg')).read_bytes()
 a=np.array(Image.open(io.BytesIO(original)).convert('RGB'));c=np.array(Image.open(io.BytesIO(jpeg)).convert('RGB'))
 assert np.array_equal(a[:,:,1],c[:,:,1])
 replacements[x['bufferView']]=jpeg;x['mimeType']='image/jpeg'
for i,v in enumerate(g['bufferViews']):
 while len(new)%4:new.append(0)
 body=replacements.get(i,data[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]);v['byteOffset']=len(new);v['byteLength']=len(body);new.extend(body)
while len(new)%4:new.append(0)
g['buffers'][0]['byteLength']=len(new);j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
target.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(new))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(new),0x004e4942)+new)
print(len(b),target.stat().st_size,'exact roughness channels')
