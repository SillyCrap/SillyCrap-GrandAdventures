"""Pack exact trained NumPy tensors into uncompressed float textures for
runtime shader. Input is independent trained NPZ, not source model colours."""
import numpy as np,sys,json
from pathlib import Path
w=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
for mode in ('full','bare'):
 z=np.load(w/f'weights_{mode}.npz');tex=np.zeros((195,97),dtype=np.float32)
 offset=0
 for j in range(3):
  a=z[f'W{j}'];b=z[f'B{j}']
  n=a.shape[1];tex[offset:offset+n,:a.shape[0]]=a.T;tex[offset:offset+n,96]=b;offset+=n
  assert a.shape[0]<=96
 assert offset==195
 tex.tofile(out/f'{mode}_weights.bin')
 if mode=='full':
  lat=z['E'].reshape(7*128,128,8)
  np.ascontiguousarray(lat[...,:4]).tofile(out/'latent_a.bin')
  np.ascontiguousarray(lat[...,4:]).tofile(out/'latent_b.bin')
print('Exact float tensors exported, no quantization')
