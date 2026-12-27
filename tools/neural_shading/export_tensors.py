"""Export initial 66→64→64→3 tested model tensors to standalone project/assets.
The teacher data and actual model source are intentionally not runtime textures.
Usage: python export_tensors.py weights_proxy64.npz data_v2 ./project/assets
Then Godot --headless --path ./project --script pack.gd.
"""
import sys,json
from pathlib import Path
import numpy as np
model,data,dest=map(Path,sys.argv[1:4]);dest.mkdir(parents=True,exist_ok=True)
d=np.load(model);w=np.zeros((131,67),np.float32)
for j,offset in enumerate((0,64,128)):
    mat,b=d[f'W{j}'],d[f'B{j}'];n,m=mat.shape
    w[offset:offset+m,:n]=mat.T;w[offset:offset+m,n]=b
w.tofile(dest/'weights.bin')
e=d['E'].reshape(5*64,64,8)
np.ascontiguousarray(e[...,:4]).tofile(dest/'latent_a.bin')
np.ascontiguousarray(e[...,4:]).tofile(dest/'latent_b.bin')
meta=[]
for j,i in enumerate((4,9,14,19,24,29,34,39)):
    d=np.load(data/f'frame_{i:03d}.npz');d['proxy_depth'].astype(np.float32).tofile(dest/f'proxy{j}.bin')
    meta.append({'frame':i,'light':d['light'].tolist(),'camera':d['camera'].tolist()})
(dest/'lighting.json').write_text(json.dumps(meta))
