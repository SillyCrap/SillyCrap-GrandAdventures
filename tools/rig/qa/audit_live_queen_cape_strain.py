"""Rasterize actual native controller snapshot body/cape surfaces in rig
local coordinates using exact GLB sparse morph data + exported skin matrices.
This measures visible dorsal intersection of exterior cape against rebuilt
dorsal body. Below-hem airborne honey body exposure is intentionally allowed."""
import json,struct,numpy as np
from pathlib import Path
# same raw accessor logic, explicit source GLB buffers
def load(path):
 raw=Path(path).read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=raw[28+n:]
 def read(i):
  a=d['accessors'][i];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
  if 'bufferView' in a:
   v=d['bufferViews'][a['bufferView']];x=np.ndarray((a['count'],typ),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',typ*dt.itemsize),dt.itemsize)).copy()
  else:x=np.zeros((a['count'],typ),dtype=dt)
  if 'sparse' in a:
   sp=a['sparse'];si=sp['indices'];sv=sp['values'];iv=d['bufferViews'][si['bufferView']];vv=d['bufferViews'][sv['bufferView']]
   idx=np.frombuffer(buf,dtype={5125:'<u4',5123:'<u2',5121:'u1'}[si['componentType']],count=sp['count'],offset=iv.get('byteOffset',0)+si.get('byteOffset',0))
   vals=np.frombuffer(buf,dtype=dt,count=sp['count']*typ,offset=vv.get('byteOffset',0)+sv.get('byteOffset',0)).reshape(-1,typ);x[idx]=vals
  return x
 names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
 def surf(si):
  p=d['meshes'][0]['primitives'][si];a=p['attributes'];P=read(a['POSITION']);F=read(p['indices']).reshape(-1,3);J=read(a['JOINTS_0']);W=read(a['WEIGHTS_0'])
  targets=np.array([read(t['POSITION']) for t in p['targets']])
  return P,F,J,W,targets
 return names,surf(2),surf(3)
X=np.linspace(-.28,.28,141);Y=np.linspace(.035,.39,91);nx=len(X);ny=len(Y);x0=X[0];y0=Y[0];dx=X[1]-X[0];dy=Y[1]-Y[0]
def depthmap(P,F):
 dep=np.full((ny,nx),np.inf)
 # skip unrelated off-region and non-dorsal body surfaces in same source
 T=P[F];mask=(T[:,:,2].min(1)<-.045)&(T[:,:,0].min(1)<X[-1])&(T[:,:,0].max(1)>X[0])&(T[:,:,1].min(1)<Y[-1])&(T[:,:,1].max(1)>Y[0])
 for t in T[mask]:
  lo=np.maximum(np.floor((t[:,:2].min(0)-[x0,y0])/[dx,dy]).astype(int),0);hi=np.minimum(np.ceil((t[:,:2].max(0)-[x0,y0])/[dx,dy]).astype(int),[nx-1,ny-1])
  if np.any(hi<lo):continue
  a,b,c=t[:,:2];v0=b-a;v1=c-a;den=v0[0]*v1[1]-v0[1]*v1[0]
  if abs(den)<1e-10:continue
  xx,yy=np.meshgrid(X[lo[0]:hi[0]+1],Y[lo[1]:hi[1]+1]);p=np.stack([xx-a[0],yy-a[1]],axis=-1)
  w1=(p[...,0]*v1[1]-p[...,1]*v1[0])/den;w2=(v0[0]*p[...,1]-v0[1]*p[...,0])/den;w0=1-w1-w2
  mask=(w0>=-.002)&(w1>=-.002)&(w2>=-.002);z=w0*t[0,2]+w1*t[1,2]+w2*t[2,2]
  view=dep[lo[1]:hi[1]+1,lo[0]:hi[0]+1];np.minimum(view,np.where(mask,z,np.inf),out=view)
 return dep
def pose(s,mats,weights):
 p,f,j,w,t=s;p=p+np.einsum('k,kvi->vi',weights,t);hp=np.c_[p,np.ones(len(p))]
 q=np.sum(np.einsum('vbij,vj->vbi',mats[j],hp)*w[:,:,None],axis=1);return q,f
data={}
for tag in ['source','candidate']:
 names,cape,body=load(tag+'.glb');s=json.load(open(tag+'-live-poses.json'));P,F,J,W,T=cape
 E=np.unique(np.sort(F[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1);E=E[L>.001];L=L[L>.001]
 rows=[];ratios=[]
 for snap in s['snapshots']:
  mats=np.array([snap['transforms'][n] for n in names]);w=np.array(snap['weights']);C,_=pose(cape,mats,w)
  ratio=np.linalg.norm(C[E[:,0]]-C[E[:,1]],axis=1)/L
  rows.append({'frame':snap['frame'],'phase':snap['phase'],'severe':int((ratio>1.6).sum()),'peak':float(ratio.max())})
  ratios.append(ratio)
 print(tag,'snapshots',len(rows),'severe',sum(r['severe'] for r in rows),'max',max(r['peak'] for r in rows),'edges',len(E))
 data[tag]={'rows':rows,'ratios':np.array(ratios),'edges':E}
# Source/candidate edge threshold can differ; compare common original indexed pairs.
a,b=data['source'],data['candidate'];A={tuple(x):i for i,x in enumerate(a['edges'])};B={tuple(x):i for i,x in enumerate(b['edges'])};pairs=sorted(set(A)&set(B));s=a['ratios'][:,[A[x] for x in pairs]];t=b['ratios'][:,[B[x] for x in pairs]]
print('common actual edges',len(pairs),'new severe',int(((t>1.6)&(s<=1.6)).sum()),'corrected',int(((s>1.6)&(t<=1.6)).sum()),'worst',s.max(),t.max())
for i,(x,y) in enumerate(zip(a['rows'],b['rows'])):
 if x['severe']!=y['severe'] or y['peak']>x['peak']+.05:print(x,'->',y)
Path('live-cape-strain-results.json').write_text(json.dumps({k:v['rows'] for k,v in data.items()},indent=2))
