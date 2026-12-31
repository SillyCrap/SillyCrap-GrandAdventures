import json, pathlib, numpy as np
from collections import defaultdict
import sys
if len(sys.argv)<2: raise SystemExit('usage: jade_paving_clearance_qa.py PATH_TO_JADE_SURVEY_JSONL [--report-only]')
p=pathlib.Path(sys.argv[1]); failures=[]
step=.04;x0=-143;z0=-134;nx=int(45/step)+1;nz=int(98/step)+1
maps={}; same=defaultdict(int); clashes=defaultdict(int); examples=defaultdict(list)
for line in p.open():
 name,*verts=json.loads(line); v=np.array(verts)
 if name not in maps:maps[name]=np.full((nz,nx),-np.inf,dtype=np.float32)
 a,b,c=v; ux,uz=(b-a)[[0,2]]; vx,vz=(c-a)[[0,2]]; den=ux*vz-uz*vx
 if abs(den)<1e-8:continue
 lo=np.floor((v[:,[0,2]].min(axis=0)-[x0,z0])/step).astype(int);hi=np.ceil((v[:,[0,2]].max(axis=0)-[x0,z0])/step).astype(int)
 i,j=np.maximum(lo,0);ii,jj=np.minimum(hi+1,[nx,nz])
 if i>=ii or j>=jj:continue
 xs=x0+(np.arange(i,ii)+.37)*step; zs=z0+(np.arange(j,jj)+.61)*step
 dx=xs[None,:]-a[0];dz=zs[:,None]-a[2]
 u=(dx*vz-dz*vx)/den;w=(ux*dz-uz*dx)/den;m=(u>.0001)&(w>.0001)&(u+w<.9999)
 y=a[1]+u*(b[1]-a[1])+w*(c[1]-a[1])
 target=maps[name][j:jj,i:ii]
 overlap=m&np.isfinite(target)
 if overlap.any():
  same[name]+=overlap.sum()
  d=np.abs(target[overlap]-y[overlap])
  clashes[name]+=(d<.005).sum()
 target[m]=np.maximum(target[m],y[m])
for n in maps:
 print('same',n,same[n],clashes[n], 'coverage',np.isfinite(maps[n]).sum())
names=list(maps)
assert set(names)=={'GateStreet','MarketStreet','WaterLane','HoneycombSquare','GardenPath','GardenPath2','Ground'}, names
if same['HoneycombSquare'] != 0: failures.append('square kerbs overlap')
covered=0
for i,n in enumerate(names):
 for m in names[i+1:]:
  a,b=maps[n],maps[m]; common=np.isfinite(a)&np.isfinite(b)
  if not common.any():continue
  diff=a[common]-b[common]
  near=np.abs(diff)<.005
  both=np.argwhere(common)
  coords=both[near]
  if n!='Ground' and m!='Ground': failures.append(f'{n}/{m} overlap: {common.sum()} samples')
  else:
   if n=='Ground': diff=-diff
   if (diff<=.005).any():failures.append(f'{n}/{m} ground clearance <=5mm: {(diff<=.005).sum()} samples')
   covered+=int(common.sum())
  print(n,m,'overlap' ,common.sum(),'m2',round(common.sum()*step**2,3),'under',int((diff<0).sum()),'near5mm',near.sum(),'range',float(diff.min()),float(diff.max()),'first',[(round(x0+(i+.37)*step,3),round(z0+(j+.61)*step,3)) for j,i in coords[:5]])

print('JADE PAVING QA', 'PASS' if not failures else 'FAIL', 'covered samples',covered)
for fail in failures: print(fail)
if failures and '--report-only' not in sys.argv: sys.exit(1)
