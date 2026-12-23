#!/usr/bin/env python3
"""Apply the source-derived native support fit, preserving every original
geometry/weight/texture/accessor and every non-target authored clip channel.
Generate solve.json first using tests/granny_cane_support_solve.gd in Godot:
 godot --headless --path PROJECT --script tests/granny_cane_support_solve.gd -- SOURCE.glb solve.json
Then python repair_granny_cane_support.py SOURCE.glb solve.json OUT.glb.
No player/NPC role script changes; only forearm.R rotation in idle/walk.
"""
from pathlib import Path
import json,sys,struct,hashlib,copy
import numpy as np
src,fit,out=map(Path,sys.argv[1:4]);raw=src.read_bytes();assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='197f62d77fdd4b29ac93f59a6d731fec4e88a65f'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);old=raw[28+n:];blob=bytearray(old);solve=json.loads(fit.read_text())
def append(idx,vals):
 vals=np.ascontiguousarray(vals,dtype='<f4')
 while len(blob)%4:blob.append(0)
 a=copy.deepcopy(d['accessors'][idx]);v=copy.deepcopy(d['bufferViews'][a['bufferView']]);v['byteOffset']=len(blob);v['byteLength']=vals.nbytes;v.pop('byteStride',None);d['bufferViews'].append(v);a['bufferView']=len(d['bufferViews'])-1;a.pop('byteOffset',None);a['count']=len(vals)
 if 'min' in a:a['min']=vals.min(0).tolist()
 if 'max' in a:a['max']=vals.max(0).tolist()
 d['accessors'].append(a);blob.extend(vals.tobytes());return len(d['accessors'])-1
for name in ('idle','walk'):
 a=next(a for a in d['animations'] if a['name']==name);c=next(c for c in a['channels'] if c['target']['path']=='rotation' and d['nodes'][c['target']['node']]['name']=='forearm.R');s=a['samplers'][c['sampler']];q=solve[name];T=np.array(q['times'],dtype=np.float32).reshape(-1,1);R=np.array(q['rotations'],dtype=np.float32)
 assert len(T)==len(R) and len(T)>40 and np.all(np.diff(T[:,0])>0) and abs(np.linalg.norm(R,axis=1)-1).max()<1e-5 and np.array_equal(R[0],R[-1]);assert min(q['angles'])> -18 and max(q['angles'])<=0
 assert max(map(abs,q['errors']))<.0003
 s['input']=append(s['input'],T);s['output']=append(s['output'],R);s['interpolation']='LINEAR'
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
result=struct.pack('<III',0x46546c67,2,12+8+len(js)+8+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob
out.write_bytes(result);print('Only idle/walk forearm.R tracks updated',hashlib.sha1(b'blob %d\0'%len(result)+result).hexdigest())
