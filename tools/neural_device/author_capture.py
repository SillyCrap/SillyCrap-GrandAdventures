"""Reproduce the offline held-out feature sample from existing authored volume."""
import hashlib,io,json,sys
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root.parent/'neural_volume/authoring'))
import study
out=root/'runtime/assets'
x,_,b=study.frame(study.TEST[0],2.17)
buf=io.BytesIO();np.savez_compressed(buf,features=x,base=b)
raw=buf.getvalue()
meta=json.loads((out/'capture_meta.json').read_text())
assert hashlib.sha256(raw).hexdigest()==meta['sample_sha256'], 'Numerical/archive version changed; review exact compiled asset fingerprints before replacing any source.'
for i,start in enumerate(range(0,len(raw),180000)):
 target=out/f'capture_{i:02}.bin';data=raw[start:start+180000]
 assert target.read_bytes()==data, f'Capture chunk differs {target}'
print("Exact captured feature archive reproduced, size",len(raw), "sha",meta['sample_sha256'])
