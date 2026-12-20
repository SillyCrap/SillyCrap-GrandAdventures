#!/usr/bin/env python3
import sys, os, json, pathlib, hashlib, time
base=pathlib.Path(os.environ['UPDATE_QA_ROOT'])
assert sys.argv[1] in ('api','release')
mode=(base/'mode').read_text()
pkg=(base/'source-game').read_bytes()
if sys.argv[1]=='api':
 assert sys.argv[2:] == ['--hostname','github.com','repos/SillyCrap/SillyCrap-GrandAdventures/releases/latest']
 c={'tag_name':'v0.3.4','draft':False,'prerelease':False,'assets':[]}
 if mode!='missing':
  c['assets']=[{'name':'GrandAdventures.x86_64','state':'uploaded','size':len(pkg),'digest':'sha256:'+hashlib.sha256(pkg).hexdigest()}]
  if mode=='bad-digest':c['assets'][0]['digest']='sha256:'+'0'*64
 print(json.dumps(c))
else:
 assert sys.argv[2:8] == ['download','v0.3.4','--repo','github.com/SillyCrap/SillyCrap-GrandAdventures','--pattern','GrandAdventures.x86_64']
 dest=pathlib.Path(sys.argv[9])
 assert sys.argv[8]=='--output' and dest.name=='GrandAdventures.x86_64' and dest.parent.name.startswith('.grandadventures-update-')
 with dest.open('xb',buffering=0) as f:
  for i in range(0,len(pkg),2048):
   f.write(pkg[i:i+2048]);time.sleep(.06)
