#!/usr/bin/env python3
"""Fit only new independently isolated pipe prop to authored smoking poses.
The original authored bone channels are preserved byte-for-byte.
"""
import struct,json,sys,hashlib,copy
from pathlib import Path
import numpy as np
src,fit,out=map(Path,sys.argv[1:]);raw=src.read_bytes();assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='c61aaba534d0c4db07e9bfe200c1dd3afbbf9f44'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);blob=bytearray(raw[n+28:]);data=json.loads(fit.read_text());i=next(i for i,x in enumerate(d['nodes']) if x['name']=='pipe.prop')
def append(idx,vals):
 vals=np.ascontiguousarray(vals,dtype='<f4')
 while len(blob)%4:blob.append(0)
 a=copy.deepcopy(d['accessors'][idx]);v=copy.deepcopy(d['bufferViews'][a['bufferView']]);v['byteOffset']=len(blob);v['byteLength']=vals.nbytes;v.pop('byteStride',None);d['bufferViews'].append(v);a['bufferView']=len(d['bufferViews'])-1;a.pop('byteOffset',None);a['count']=len(vals)
 if 'min' in a:a['min']=vals.min(0).tolist()
 if 'max' in a:a['max']=vals.max(0).tolist()
 d['accessors'].append(a);blob.extend(vals.tobytes());return len(d['accessors'])-1
for anim in d['animations']:
 q=data[anim['name']];t=np.array(q['times']).reshape(-1,1);r=np.array(q['rotation']);p=np.array(q['translation']);assert len(t)==len(r)==len(p) and np.all(np.diff(t[:,0])>0)
 assert abs(np.linalg.norm(r,axis=1)-1).max()<1e-5
 assert max(q['angles'])<10 and max(map(abs,q['shifts']))<=.03001
 for path,vals in [('rotation',r),('translation',p)]:
  template=next(anim['samplers'][c['sampler']] for c in anim['channels'] if c['target']['path']==path)
  ai=append(template['input'],t);ao=append(template['output'],vals);si=len(anim['samplers']);anim['samplers'].append(dict(input=ai,output=ao,interpolation='LINEAR'));anim['channels'].append(dict(sampler=si,target=dict(node=i,path=path)))
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
z=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob;out.write_bytes(z);print(hashlib.sha1(b'blob %d\0'%len(z)+z).hexdigest())
