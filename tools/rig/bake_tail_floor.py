#!/usr/bin/env python3
"""Bake only native measured distal-tail tip rotation keys into three grounded clips.
First run solve_tail_floor.gd against original and pure weight candidate. No
air, walk, act, fidget, special tracks or other transform keys are touched.
"""
import json,struct,hashlib,sys
from pathlib import Path
import numpy as np
source,out,measure=map(Path,sys.argv[1:4]);raw=source.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='e9a2419575c4c60790a40c01d7b0e292d0a71c22'
size,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
d=json.loads(raw[20:20+size]);buf=bytearray(raw[size+28:]);measure=json.loads(measure.read_text())
tip=next(i for i,n in enumerate(d['nodes']) if n['name']=='tail.tip')
def add(arr,typ):
 while len(buf)%4:buf.append(0)
 off=len(buf);arr=np.asarray(arr,dtype='<f4');buf.extend(arr.tobytes());v=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':arr.nbytes})
 i=len(d['accessors']);a={'bufferView':v,'componentType':5126,'count':len(arr),'type':typ}
 if typ=='SCALAR':a['min']=[float(arr.min())];a['max']=[float(arr.max())]
 d['accessors'].append(a);return i
for clip in d['animations']:
 name=clip['name']
 if name not in measure:continue
 m=measure[name];assert m['regressed']==0 and m['max_shift_degrees']<=8.00001
 if name=='run' and 'max_lateral_degrees' in m:assert m['max_lateral_degrees']<=18.01 and m['max_combined_degrees']<20.
 q=np.array(m['rotations'],dtype=np.float32)
 for i in range(1,len(q)):
  if np.dot(q[i-1],q[i])<0:q[i]*=-1
 assert np.max(abs(np.linalg.norm(q,axis=1)-1))<1.e-5
 sampler={'input':add(m['times'],'SCALAR'),'output':add(q,'VEC4'),'interpolation':'LINEAR'}
 existing=[ch for ch in clip['channels'] if ch['target']['node']==tip and ch['target']['path']=='rotation']
 if existing:
  assert len(existing)==1
  # Preserve every existing unrelated sampler and channel index.
  clip['samplers'].append(sampler);existing[0]['sampler']=len(clip['samplers'])-1
 else:
  clip['samplers'].append(sampler);clip['channels'].append({'sampler':len(clip['samplers'])-1,'target':{'node':tip,'path':'rotation'}})
 print(name,'grounded tip-only quaternion samples',len(q),'max correction',m.get('max_combined_degrees',m['max_shift_degrees']))
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(buf)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf
out.write_bytes(result);print('sha',hashlib.sha1(b'blob %d\0'%len(result)+result).hexdigest())
