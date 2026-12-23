#!/usr/bin/env python3
"""Exact source binary/channel isolation for authored cane support fit."""
import json,sys,struct,hashlib,copy
from pathlib import Path
def load(p):
 raw=Path(p).read_bytes();n=struct.unpack_from('<I',raw,12)[0];return raw,json.loads(raw[20:20+n]),raw[28+n:]
sr,s,sb=load(sys.argv[1]);cr,c,cb=load(sys.argv[2]);sh=lambda x:hashlib.sha1(b'blob %d\0'%len(x)+x).hexdigest()
assert sh(sr)=='197f62d77fdd4b29ac93f59a6d731fec4e88a65f';assert sh(cr)=='47159a19650cc963455e954a9df3c7226a11f925'
assert cb[:len(sb)]==sb and c['accessors'][:len(s['accessors'])]==s['accessors'] and c['bufferViews'][:len(s['bufferViews'])]==s['bufferViews']
assert len(c['accessors'])-len(s['accessors'])==4 and len(c['bufferViews'])-len(s['bufferViews'])==4
d=copy.deepcopy(c);d['accessors']=s['accessors'];d['bufferViews']=s['bufferViews'];d['buffers']=s['buffers'];changed=[]
for a,b in zip(s['animations'],d['animations']):
 assert a['name']==b['name'] and a['channels']==b['channels']
 for ch in a['channels']:
  i=ch['sampler'];original=a['samplers'][i];candidate=b['samplers'][i]
  if original!=candidate:
   assert a['name'] in ('idle','walk') and ch['target']['path']=='rotation' and s['nodes'][ch['target']['node']]['name']=='forearm.R'
   assert candidate['interpolation']=='LINEAR';assert c['accessors'][candidate['input']]['count']==c['accessors'][candidate['output']]['count']
   changed.append((a['name'],c['accessors'][candidate['input']]['count']));b['samplers'][i]=original
assert len(changed)==2 and d==s
print('PASS exact original geometry, skin, textures, all source buffers, all other source clip samplers and all rest data unchanged. Only',changed,'forearm rotation keys.')
