"""Export an explicitly trusted, locally generated training checkpoint once.
Inference never uses pickle or torch.load.
"""
import argparse,pathlib
import numpy as np
import torch
p=argparse.ArgumentParser()
p.add_argument('--local-checkpoint',required=True);p.add_argument('--out',required=True)
args=p.parse_args()
src=pathlib.Path(args.local_checkpoint)
q=torch.load(src,map_location='cpu',weights_only=False)
values={'format_version':np.asarray(1,dtype=np.int32),'mean':np.asarray(q['mean'],dtype=np.float32),'std':np.asarray(q['std'],dtype=np.float32)}
for k,v in q['state'].items():values['tensor.'+k]=v.detach().cpu().numpy().astype(np.float32,copy=False)
np.savez_compressed(args.out,**values)