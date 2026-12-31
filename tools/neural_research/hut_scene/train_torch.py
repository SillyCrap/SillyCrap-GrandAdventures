"""Portable GPU whole-scene neural deferred renderer. Train only after authorized PC schedule.
torch + numpy/scipy/pillow. No privileged image or location in inference."""
import argparse,json,pathlib,time
import numpy as np
from PIL import Image,ImageDraw
import torch
import torch.nn as nn
import torch.nn.functional as F
from scene_data import read_view,features,metrics,reproject,warp
p=argparse.ArgumentParser()
p.add_argument('--dataset',required=True);p.add_argument('--out',required=True)
p.add_argument('--steps',type=int,default=3500);p.add_argument('--batch',type=int,default=6);p.add_argument('--patch',type=int,default=96);p.add_argument('--device',default='auto');p.add_argument('--resume',action='store_true');args=p.parse_args()
D=pathlib.Path(args.dataset);O=pathlib.Path(args.out);O.mkdir(parents=True,exist_ok=True)
man=json.loads((D/'manifest.json').read_text())
device=torch.device('cuda' if args.device=='auto' and torch.cuda.is_available() else ('cpu' if args.device=='auto' else args.device))
print('TRAIN DEVICE',device,torch.cuda.get_device_name(0) if device.type=='cuda' else '',flush=True)
torch.manual_seed(18281);rng=np.random.default_rng(18281)
if device.type=='cuda':torch.backends.cudnn.allow_tf32=True
def load(split,teacher=True):return [read_view(D,q,man,teacher) for q in man['views'] if q['split']==split]
train=load('train');val=load('validation')
for r in train+val:r['features']=features(r,man,False)
# train-only channel standardization; no pixel UV, world position, camera index or teacher RGB.
mu=np.mean(np.stack([r['features'].mean((0,1)) for r in train]),axis=0)
sd=np.sqrt(np.maximum(np.mean(np.stack([(r['features']**2).mean((0,1)) for r in train]),axis=0)-mu**2,.035**2))
def f(r):return np.clip((r['features']-mu)/sd,-8,8).transpose(2,0,1)
for r in train+val:r['f']=f(r)
class Block(nn.Module):
 def __init__(self,a,b):
  super().__init__()
  self.seq=nn.Sequential(nn.Conv2d(a,b,3,padding=1),nn.GroupNorm(4,b),nn.SiLU(),nn.Conv2d(b,b,3,padding=1),nn.GroupNorm(4,b),nn.SiLU())
 def forward(self,x):return self.seq(x)
class NeuralRenderer(nn.Module):
 def __init__(self,c):
  super().__init__()
  self.a=Block(c,32);self.b=Block(32,48);self.c=Block(48,72);self.d=Block(72+48,48);self.e=Block(48+32,32);self.out=nn.Conv2d(32,3,3,padding=1)
  nn.init.zeros_(self.out.weight);nn.init.zeros_(self.out.bias)
 def forward(self,x,b):
  a=self.a(x);u=self.b(F.avg_pool2d(a,2));v=self.c(F.avg_pool2d(u,2));z=self.d(torch.cat([F.interpolate(v,size=u.shape[-2:],mode='bilinear',align_corners=False),u],1));z=self.e(torch.cat([F.interpolate(z,size=a.shape[-2:],mode='bilinear',align_corners=False),a],1))
  return b+self.out(z)
m=NeuralRenderer(len(mu)).to(device);opt=torch.optim.AdamW(m.parameters(),lr=1.5e-3,weight_decay=1e-5)
best=1e9;step0=0;hist=[]
ck=O/'resume.pt'
if args.resume and ck.exists():
 q=torch.load(ck,map_location=device,weights_only=False);m.load_state_dict(q['state']);opt.load_state_dict(q['optimizer']);step0=q['step'];best=q['best'];hist=q['history']
def tensor(x):return torch.from_numpy(np.asarray(x,dtype=np.float32)).to(device)
@torch.no_grad()
def infer(r):
 m.eval();x=tensor(r['f'][None]);b=tensor(r['base'].transpose(2,0,1)[None]);y=m(x,b).clamp(0,1)
 return y[0].permute(1,2,0).cpu().numpy()
def loss(y,t):
 e=y-t;l=torch.sqrt(e*e+1e-5).mean()
 # Match teacher image gradient, not synthetic high-frequency inserts.
 gx=(y[...,1:]-y[...,:-1])-(t[...,1:]-t[...,:-1]);gy=(y[...,1:,:]-y[...,:-1,:])-(t[...,1:,:]-t[...,:-1,:])
 return l+.20*(gx.abs().mean()+gy.abs().mean())+.10*(F.avg_pool2d(y,4)-F.avg_pool2d(t,4)).abs().mean()
P=min(args.patch,train[0]['base'].shape[0],train[0]['base'].shape[1]);P=P//4*4
if device.type=='cuda':torch.cuda.synchronize();torch.cuda.reset_peak_memory_stats()
train_started=time.perf_counter()
for step in range(step0+1,args.steps+1):
 m.train();xs=[];bs=[];ts=[]
 for j in range(args.batch):
  r=train[int(rng.integers(len(train)))];H,W=r['base'].shape[:2];y=int(rng.integers(H-P+1));x=int(rng.integers(W-P+1))
  xs.append(r['f'][:,y:y+P,x:x+P]);bs.append(r['base'][y:y+P,x:x+P].transpose(2,0,1));ts.append(r['target'][y:y+P,x:x+P].transpose(2,0,1))
 opt.zero_grad(set_to_none=True);target=tensor(np.stack(ts));pred=m(tensor(np.stack(xs)),tensor(np.stack(bs)));l=loss(pred,target);l.backward();torch.nn.utils.clip_grad_norm_(m.parameters(),2.);opt.step()
 for g in opt.param_groups:g['lr']=1.5e-3*(.15+.85*.5*(1+np.cos(np.pi*step/args.steps)))
 if step==1 or step%100==0 or step==args.steps:
  v=np.mean([np.mean((infer(r)-r['target'])**2) for r in val]);hist.append({'step':step,'validation_PSNR':float(-10*np.log10(v))})
  if v<best:
   best=v;torch.save({'state':m.state_dict(),'mean':mu,'std':sd,'step':step,'feature_count':len(mu)},O/'best_neural_renderer.pt')
  torch.save({'state':m.state_dict(),'optimizer':opt.state_dict(),'step':step,'best':best,'history':hist},ck)
  print('step',step,'validation PSNR',hist[-1]['validation_PSNR'],flush=True)
if device.type=='cuda':torch.cuda.synchronize()
train_seconds=time.perf_counter()-train_started
train_peak_allocated=torch.cuda.max_memory_allocated() if device.type=='cuda' else 0
train_peak_reserved=torch.cuda.max_memory_reserved() if device.type=='cuda' else 0
# Do not load heldout teacher before all predictions.
q=torch.load(O/'best_neural_renderer.pt',map_location=device,weights_only=False);m.load_state_dict(q['state'])
test=load('test',False);inference_seconds=[]
for r in test:
 r['features']=features(r,man,False);r['f']=f(r)
 if device.type=='cuda':torch.cuda.synchronize()
 started=time.perf_counter();r['pred']=infer(r)
 if device.type=='cuda':torch.cuda.synchronize()
 inference_seconds.append(time.perf_counter()-started)
 for k in ['base','pred']:Image.fromarray(np.uint8(r[k]*255+.5)).save(O/f"{r['q']['i']:03d}_{k}.png")
# Comparable non-neural learned linear calibration, fit solely on train features (no test target).
X=np.concatenate([r['f'].reshape(len(mu),-1).T for r in train]);Y=np.concatenate([(r['target']-r['base']).reshape(-1,3) for r in train]);ix=rng.choice(len(X),min(100000,len(X)),replace=False);A=np.column_stack([X[ix],np.ones(len(ix),np.float32)])
coef=np.linalg.solve(A.T@A+np.eye(A.shape[1])*40,A.T@Y[ix])
for r in test:
 x=r['f'].reshape(len(mu),-1).T;r['linear']=np.clip(r['base']+(x@coef[:-1]+coef[-1]).reshape(r['base'].shape),0,1)
for r in test:r['target']=np.asarray(Image.open(D/f"{r['q']['i']:03d}_teacher.png").convert('RGB'),np.float32)/255
rows=[]
for r in test:rows.append({'view':r['q']['i'],**{k:metrics(r[k],r['target']) for k in ['base','linear','pred']}})
temporal=[]
for a,b in zip(test,test[1:]):
 c,mask=reproject(a,b)
 if mask.sum()<10:continue
 td=warp(b['target'],c)-a['target'];temporal.append({'pair':[a['q']['i'],b['q']['i']],'valid_fraction':float(mask.mean()),**{k:float(np.mean(abs((warp(b[k],c)-a[k]-td)[mask]))) for k in ['base','linear','pred']}})
summary={'actual_device':str(device),'device_name':torch.cuda.get_device_name(device) if device.type=='cuda' else 'CPU','train_seconds':train_seconds,'train_peak_cuda_allocated_bytes':train_peak_allocated,'train_peak_cuda_reserved_bytes':train_peak_reserved,'heldout_inference_seconds':inference_seconds,'parameters':sum(x.numel() for x in m.parameters()),'validation_selected_step':int(q['step']),'views':rows,'temporal':temporal,'history':hist}
for k in ['base','linear','pred']:summary[k]={v:float(np.mean([r[k][v] for r in rows])) for v in rows[0][k]}
(O/'metrics.json').write_text(json.dumps(summary,indent=2));print(json.dumps({k:summary[k] for k in ['base','linear','pred','temporal']},indent=2),flush=True)
h,w=test[0]['base'].shape[:2];canvas=Image.new('RGB',(w*4,h*len(test)+40),(14,21,28));draw=ImageDraw.Draw(canvas)
for j,l in enumerate(['CHEAP INPUT','CALIBRATED LINEAR','LEARNED NEURAL','CYCLES TEACHER']):draw.text((j*w+8,10),l,fill='white')
for i,r in enumerate(test):
 for j,k in enumerate(['base','linear','pred','target']):canvas.paste(Image.fromarray(np.uint8(r[k]*255+.5)),(j*w,40+i*h))
canvas.save(O/'Hut-Whole-Scene-Neural-Comparison.png')
