"""Lossless float packing of authentic learned factorized model.
No photographic material texture included. Conventional sky separate."""
import numpy as np,sys,json,hashlib
from pathlib import Path
w=Path(sys.argv[1]);o=Path(sys.argv[2]);o.mkdir(parents=True,exist_ok=True)
info={"modes":{},"presets":[],"tensors":{}}
def write(name,x):
 x=np.ascontiguousarray(x,dtype=np.float32)
 path=o/(name+'.bin');x.tofile(path)
 info["tensors"][name]={"shape":list(x.shape),"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"bytes":path.stat().st_size}
for mode in ['full','no_atlas','geometry']:
 z=np.load(w/f'weights_photo_factorized_{mode}_96_128_1.0.npz')
 a=np.zeros((395,97),np.float32);off=0
 for prefix in 'ML':
  for j in range(3):
   p=z[f'{prefix}W{j}'];b=z[f'{prefix}B{j}'];n=p.shape[1]
   a[off:off+n,:p.shape[0]]=p.T;a[off:off+n,96]=b;off+=n
 assert off==395
 write(mode+'_weights',a)
 if mode=='full':
  for k in ['E','F']:
   latent=z[k].reshape(640,128,8)
   write(k.lower()+'_a',latent[...,:4]);write(k.lower()+'_b',latent[...,4:])
 report=json.loads((w/f'metrics_photo_factorized_{mode}_96_128_1.0.json').read_text())
 info['modes'][mode]={'color_psnr':report['color']['psnr_db'],'albedo_psnr':report['albedo']['psnr_db'],'input_flags':report['input_flags']}
# Paired actual heldout inputs. Eight varied presets/angles suffice for live
# user, while remaining holdout data stays offline. Exact paired depths.
for i in [4,14,19,29,39,49,59,74]:
 d=np.load(w/'data_photo_v2'/f'frame_{i:03d}.npz')
 key=f'proxy_{i:03d}';write(key,d['proxy_depth'])
 info['presets'].append({'frame':i,'camera':d['camera'].tolist(),'light':d['light'].tolist(),'proxy':key})
(o/'tensors.json').write_text(json.dumps(info,indent=2))
print(info['modes'],len(info['tensors']))
