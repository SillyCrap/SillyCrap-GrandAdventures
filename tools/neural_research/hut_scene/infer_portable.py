"""Independent portable tensor-only StumpHome source-scene inference.

No PyTorch pickle, RGB teacher, camera-index feature, hidden geometry or model
provider is used. Inputs are the explicitly authored reduced-geometry EXR
channels, camera/light cues and the saved numeric model state.
"""
import argparse, hashlib, json, pathlib, time
import numpy as np
from PIL import Image
import torch
import torch.nn as nn
import torch.nn.functional as F
from scene_data import read_view, features

class Block(nn.Module):
    def __init__(self, a, b):
        super().__init__()
        self.seq = nn.Sequential(nn.Conv2d(a,b,3,padding=1),nn.GroupNorm(4,b),nn.SiLU(),
                                 nn.Conv2d(b,b,3,padding=1),nn.GroupNorm(4,b),nn.SiLU())
    def forward(self,x): return self.seq(x)

class NeuralRenderer(nn.Module):
    def __init__(self,c):
        super().__init__()
        self.a=Block(c,32);self.b=Block(32,48);self.c=Block(48,72)
        self.d=Block(72+48,48);self.e=Block(48+32,32);self.out=nn.Conv2d(32,3,3,padding=1)
    def forward(self,x,b):
        a=self.a(x);u=self.b(F.avg_pool2d(a,2));v=self.c(F.avg_pool2d(u,2))
        z=self.d(torch.cat([F.interpolate(v,size=u.shape[-2:],mode='bilinear',align_corners=False),u],1))
        z=self.e(torch.cat([F.interpolate(z,size=a.shape[-2:],mode='bilinear',align_corners=False),a],1))
        return b+self.out(z)

def load_numeric(path):
    if path.stat().st_size>8*1024*1024: raise ValueError("oversized tensor pack")
    with np.load(path,allow_pickle=False) as data:
        if int(data['format_version'])!=1:raise ValueError("unsupported format")
        mu=np.asarray(data['mean'],np.float32);sd=np.asarray(data['std'],np.float32)
        if not 1<=len(mu)<=64 or sd.shape!=mu.shape or not np.isfinite(mu).all() or not np.isfinite(sd).all() or (sd<=0).any():raise ValueError("invalid normalization")
        model=NeuralRenderer(len(mu))
        expected=model.state_dict()
        if set(data.files)!=set(['format_version','mean','std']+['tensor.'+k for k in expected]):raise ValueError("unexpected tensor keys")
        state={}
        for key, ref in expected.items():
            value=data['tensor.'+key]
            if value.shape!=tuple(ref.shape) or value.dtype!=np.float32 or not np.isfinite(value).all():raise ValueError("invalid tensor "+key)
            state[key]=torch.from_numpy(value.copy())
        model.load_state_dict(state,strict=True)
    return model,mu,sd

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--weights',required=True);p.add_argument('--dataset',required=True);p.add_argument('--out',required=True)
    p.add_argument('--device',default='cuda');p.add_argument('--split',default='test')
    args=p.parse_args()
    w=pathlib.Path(args.weights);d=pathlib.Path(args.dataset);o=pathlib.Path(args.out);o.mkdir(parents=True,exist_ok=True)
    dev=torch.device(args.device)
    if dev.type=='cuda' and not torch.cuda.is_available():raise RuntimeError("CUDA requested but unavailable")
    if dev.type=='cuda':torch.backends.cudnn.allow_tf32=True
    m,mu,sd=load_numeric(w);m=m.to(dev).eval()
    man=json.loads((d/'manifest.json').read_text())
    rows=[]
    for q in man['views']:
        if q['split']!=args.split:continue
        r=read_view(d,q,man,teacher=False)
        raw=features(r,man,False)
        if raw.shape[-1]!=len(mu):raise ValueError("feature count")
        f=np.clip((raw-mu)/sd,-8,8).transpose(2,0,1)
        if dev.type=='cuda':torch.cuda.synchronize()
        start=time.perf_counter()
        with torch.no_grad():
            x=torch.from_numpy(np.asarray(f[None],np.float32)).to(dev)
            b=torch.from_numpy(np.asarray(r['base'].transpose(2,0,1)[None],np.float32)).to(dev)
            pred=m(x,b).clamp(0,1)[0].permute(1,2,0).cpu().numpy()
            if dev.type=='cuda':torch.cuda.synchronize()
        dt=time.perf_counter()-start
        out=o/f"{q['i']:03d}_pred.png";Image.fromarray(np.uint8(pred*255+.5)).save(out)
        rows.append({'view':int(q['i']),'inference_seconds':dt,'prediction_sha256':hashlib.sha256(out.read_bytes()).hexdigest()})
    if not rows:raise ValueError("no requested camera views")
    summary={'device':str(dev),'device_name':torch.cuda.get_device_name(dev) if dev.type=='cuda' else 'CPU',
             'weights_sha256':hashlib.sha256(w.read_bytes()).hexdigest(),'parameters':sum(x.numel() for x in m.parameters()),
             'teacher_images_read':0,'rows':rows}
    (o/'portable_inference.json').write_text(json.dumps(summary,indent=2))
    print(json.dumps(summary,indent=2))
if __name__=='__main__':main()