"""Score native Queen cape motion against the actual posterior body mesh.

Usage: python score_queen_cape_clearance.py QUEEN_GLB NATIVE_TRACE_JSON
Needs NumPy only. Tests severity greater than 0.015 model-local meters.
"""
import json,sys,struct
from pathlib import Path
import numpy as np

DT={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
SAMPLES=(0.,0.),(1.,0.),(0.,.84)
BOX=(-.292,-.145,.292,.438)
W=22;H=23
def smooth(a,b,u):
 t=np.clip((u-a)/(b-a),0.,1.); return t*t*(3-2*t)

class Asset:
 def __init__(self,path):
  b=Path(path).read_bytes()
  n=struct.unpack_from('<I',b,12)[0];self.j=json.loads(b[20:20+n]);self.raw=b[28+n:];self.ps=self.j['meshes'][0]['primitives']
  assert len(self.ps)==4
 def field(self,ref,count=None):
  a=self.j['accessors'][ref]; bv=self.j['bufferViews'][a['bufferView']];n=K[a['type']]
  dt=np.dtype(DT[a['componentType']])
  return np.ndarray((count or a['count'],n),dt,self.raw,bv.get('byteOffset',0)+a.get('byteOffset',0),(bv.get('byteStride',dt.itemsize*n),dt.itemsize))
 def data(self,s,k):return self.field(self.ps[s]['attributes'][k])
 def face(self,s):return self.field(self.ps[s]['indices']).reshape(-1,3)
 def m(self,s,i):
  ref=self.ps[s]['targets'][i]['POSITION'];a=self.j['accessors'][ref]
  if 'sparse' not in a:return self.field(ref)
  s=a['sparse']; iv=s['indices'];vv=s['values']
  ib=self.j['bufferViews'][iv['bufferView']]; vb=self.j['bufferViews'][vv['bufferView']]
  idx=np.ndarray(s['count'],dtype=DT[iv['componentType']],buffer=self.raw,offset=ib.get('byteOffset',0)+iv.get('byteOffset',0))
  val=np.ndarray((s['count'],3),dtype='<f4',buffer=self.raw,offset=vb.get('byteOffset',0)+vv.get('byteOffset',0))
  res=np.zeros((a['count'],3));res[idx]=val
  return res
 def torso(self):
  out=[]
  for s in (0,1,3):
   v=self.data(s,'POSITION');t=self.face(s);j=self.data(s,'JOINTS_0');w=self.data(s,'WEIGHTS_0');mid=v[t].mean(1)
   torso=(abs(mid[:,0])<.296)&(mid[:,1]>.008)&(mid[:,1]<.436)&(mid[:,2]<.19)&(mid[:,2]>-.29)
   torso&=np.all((w[t,0]>.9999)&(j[t,0]==0),axis=1)
   t=t[torso];out.append((v[t],self.m(s,0)[t],self.m(s,1)[t]))
  return tuple(np.concatenate([entry[i] for entry in out]) for i in range(3))
 def cape(self):
  src=self.data(2,'POSITION')
  face=self.face(2); j=self.data(2,'JOINTS_0'); w=self.data(2,'WEIGHTS_0')
  bones=[self.j['nodes'][i]['name'] for i in self.j['skins'][0]['joints']]
  ns=np.zeros((len(src),9))
  for i in range(9):ns[:,i]=(w*(j==bones.index(f'CapeCloth.{i}'))).sum(1)
  return src,face,ns
def raster(body,W,H,box=BOX):
 xmin,ymin,xmax,ymax=box
 px0=(body[:,:,0]-xmin)*(W-1)/(xmax-xmin)
 py0=(body[:,:,1]-ymin)*(H-1)/(ymax-ymin)
 field=np.full((H,W),np.nan,dtype=float)
 for x,y,z in zip(px0,py0,body[:,:,2]):
  x0=max(0,int(np.ceil(x.min()))); x1=min(W-1,int(np.floor(x.max())))
  y0=max(0,int(np.ceil(y.min()))); y1=min(H-1,int(np.floor(y.max())))
  if x1<x0 or y1<y0:continue
  xx,yy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
  a,b,c=x[1]-x[0],x[2]-x[0],y[1]-y[0];d=y[2]-y[0]
  det=a*d-b*c
  if abs(det)<1e-11:continue
  fu=((xx-x[0])*d-(yy-y[0])*b)/det
  fv=((yy-y[0])*a-(xx-x[0])*c)/det
  valid=(fu>=-1e-6)&(fv>=-1e-6)&(fu+fv<=1.+1e-6)
  zz=z[0]+fu*(z[1]-z[0])+fv*(z[2]-z[0])
  stored=field[y0:y1+1,x0:x1+1]
  stored[:]=np.where(valid,np.fmin(stored,zz),stored)
 return field
def sample_field(field,x,y):
 h,w=field.shape;xmin,ymin,xmax,ymax=BOX
 u=(x-xmin)*(w-1)/(xmax-xmin);v=(y-ymin)*(h-1)/(ymax-ymin)
 i=np.floor(u).astype(int).clip(0,w-2);j=np.floor(v).astype(int).clip(0,h-2);s=u-i;t=v-j
 f=np.array([field[j,i],field[j,i+1],field[j+1,i],field[j+1,i+1]])
 wt=np.array([(1-s)*(1-t),s*(1-t),(1-s)*t,s*t])
 keep=np.isfinite(f); total=(keep*wt).sum(0)
 z=(np.where(keep,f,0.)*wt).sum(0)/np.maximum(total,1e-8)
 return np.where((total>.58)&(u>=0)&(u<=w-1)&(v>=0)&(v<=h-1),z,np.nan)
def sample_face(src,face,ns):
 bary=np.array([(1/3,1/3,1/3),(0.7,.15,.15),(.15,.7,.15),(.15,.15,.7)])
 p=np.einsum('ij,njk->nik',bary,src[face]).reshape(-1,3)
 w=np.einsum('ij,njk->nik',bary,ns[face]).reshape(-1,9)
 return p,w

if len(sys.argv)!=3:
 raise SystemExit("usage: score_queen_cape_clearance.py QUEEN_GLB NATIVE_TRACE_JSON")
a=Asset(sys.argv[1]);v,t,w=a.cape(); p,m=sample_face(v,t,w)
rest,sag,seat=a.torso()
frames=json.loads(Path(sys.argv[2]).read_text())
assert len(frames)>100 and {row[1] for row in frames}==set(range(5)), "incomplete native trace"
F={}

out=[]
for frame in frames:
 i,mode,s,se,before,after=frame
 key=round(s,3),round(se,3)
 if i%9!=0 and i not in (230,416):continue
 if key not in F:F[key]=raster(rest+s*sag+se*seat,90,88)
 for k,delta in enumerate((before,after)):
  q=p+m@np.asarray(delta)
  # The intentionally fixed white collar and seam have essentially zero
  # movable fabric travel; measure the actual free cloak face interiors only.
  active=(m[:,3:].sum(1)>.32)&(p[:,1]<.413)&(q[:,1]>.025)&(q[:,1]<.405)
  z=sample_field(F[key],q[:,0],q[:,1])
  gap=q[:,2]-z
  hit=active&np.isfinite(z)&(gap>.015)
  deep=active&np.isfinite(z)&(gap>.035)
  out.append((i,mode,k,int(hit.sum()),int(deep.sum()),float(np.max(gap[hit],initial=0)),int(sum(active&np.isfinite(z)))))
arr=np.array(out)
for mode in range(5):
 print("mode",mode, "max counts, median counts, deep maximum, worst depth, covered sample count")
 for k in range(2):
  q=arr[(arr[:,1]==mode)&(arr[:,2]==k)]
  assert len(q)>=8, f"missing pose coverage in mode {mode}, solver {k}"
  print(k,np.max(q[:,3]),np.median(q[:,3]),np.max(q[:,4]),np.max(q[:,5]).round(4),np.max(q[:,6]))
for k in range(2):
 q=arr[arr[:,2]==k]
 print("worst",k,q[np.argmax(q[:,3])], "total counts",q[:,3].sum(),q[:,4].sum(), 'p95 depth', np.quantile(q[:,5],.95))

old=arr[arr[:,2]==0]
new=arr[arr[:,2]==1]
assert old[:,3].sum()>500, "baseline did not reproduce the original cloth contacts"
assert np.min(new[:,6])>3_000, "test did not sample enough visible movable fabric"
assert not np.any(new[:,3]>0), f"candidate has {int(new[:,3].sum())} sampled cloth contacts deeper than 15 mm"
print("PASS exact-face sampled Queen cape rear clearance: 0 deeper than 15 mm")
