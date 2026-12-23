"""Sculpt only authentic Queen cape's actual dorsal textile outwards to
clear reconstructed original body across real SoftSag/SeatedSpread states.
Keep all source body/wing/goop/face/props, skin, morphs, UVs, textures, cloth
bones and pins. Correct original cape collision sample positions with same
smooth geometric field (body depth grid remains unchanged).
Usage: python sculpt_queen_cape_clearance.py SOURCE.glb ORIGINAL_CLOTH.gd OUT.glb OUT_CLOTH.gd
"""
import sys,json,struct,hashlib,re
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter,maximum_filter
from scipy.interpolate import RegularGridInterpolator
src,cloth,out,outcloth=map(Path,sys.argv[1:]);raw=src.read_bytes();sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='1ded6db6ddb9b58805047824cb5d0ab95c426a61'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=bytearray(raw[28+n:])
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
surfs=d['meshes'][0]['primitives'];assert len(surfs)==4
body=surfs[3];B=read(body['attributes']['POSITION']);F=read(body['indices']).reshape(-1,3)
cape=surfs[2];C=read(cape['attributes']['POSITION']);CF=read(cape['indices']).reshape(-1,3);N=read(cape['attributes']['NORMAL'])
assert len(C)==9550 and len(B)==1228 and len(CF)==7150
x0,x1=-.30,.30;y0,y1=.015,.45;nx,ny=301,219
X=np.linspace(x0,x1,nx);Y=np.linspace(y0,y1,ny)
def depthmap(P,F):
 dep=np.full((ny,nx),np.inf)
 for f in F:
  t=P[f];lo=np.maximum(np.floor((t[:,:2].min(0)-[x0,y0])/[X[1]-X[0],Y[1]-Y[0]]).astype(int),0);hi=np.minimum(np.ceil((t[:,:2].max(0)-[x0,y0])/[X[1]-X[0],Y[1]-Y[0]]).astype(int),[nx-1,ny-1])
  if np.any(hi<lo):continue
  a,b,c=t[:,:2];v0=b-a;v1=c-a;den=v0[0]*v1[1]-v0[1]*v1[0]
  if abs(den)<1e-10:continue
  xx,yy=np.meshgrid(X[lo[0]:hi[0]+1],Y[lo[1]:hi[1]+1]);p=np.stack([xx-a[0],yy-a[1]],axis=-1)
  w1=(p[...,0]*v1[1]-p[...,1]*v1[0])/den;w2=(v0[0]*p[...,1]-v0[1]*p[...,0])/den;w0=1-w1-w2
  mask=(w0>=-.002)&(w1>=-.002)&(w2>=-.002)
  z=w0*t[0,2]+w1*t[1,2]+w2*t[2,2]
  view=dep[lo[1]:hi[1]+1,lo[0]:hi[0]+1];np.minimum(view,np.where(mask,z,np.inf),out=view)
 return dep
depths=[depthmap(B if k<0 else B+read(body['targets'][k]['POSITION']),F) for k in [-1,0,1]]
K=np.min(depths,axis=0)
D=depthmap(C,CF)
# Dorsal back textile front-facing skin only, away from shoulder collar
# and side fur wrap. Account for fabric thickness with frontmost depth.
dorsal=CF[(C[CF][:,:,2]<-.045).all(1)]
Cflip=C.copy();Cflip[:,2]*=-1
front=-depthmap(Cflip,dorsal)
XX,YY=np.meshgrid(X,Y)
region=(abs(XX)<.175)&(YY>.065)&(YY<.34)
valid=np.isfinite(D)&np.isfinite(K)&region
need=np.zeros_like(K);need[valid]=np.maximum(D[valid]-K[valid]+.010,0)
print('required offset peak',need.max(),'samples',np.count_nonzero(need))
# Dilation before smooth filtering constructs the continuous drape bulge
# with a generous margin. Do not independently clamp any individual vertex.
# Broad constant-height clearance where the genuine dorsal patch intrudes.
# Its long, nearly collinear authored textile triangles need an affine
# central surface, not a noisy per-vertex curvature. Smooth roll-off only
# in surrounding cloth, preserving original collar/hem/side shapes.
smooth=lambda z:np.clip(z,0,1)**2*(3-2*np.clip(z,0,1))
field=.056*smooth((.31-abs(XX))/.15)*smooth((YY-.015)/.115)*smooth((.445-YY)/.115)
interp=RegularGridInterpolator((Y,X),field,bounds_error=False,fill_value=0.)
gy,gx=np.gradient(field,Y,X);ix=RegularGridInterpolator((Y,X),gx,bounds_error=False,fill_value=0.);iy=RegularGridInterpolator((Y,X),gy,bounds_error=False,fill_value=0.)
def sample(P):
 q=P[:,[1,0]]
 # Applies to both existing back layers together; source side wrap and
 # front collar untouched, with differentiable z transition.
 zarg=np.clip((.08-P[:,2])/.22,0,1);zmask=smooth(zarg);zd=-6*zarg*(1-zarg)/.22
 val=interp(q)*zmask
 return val,ix(q)*zmask,iy(q)*zmask,1-interp(q)*zd
v,dx,dy,denom=sample(C);Q=C.copy();Q[:,2]-=v
# Actual original normal transformed by inverse transpose of local smooth
# displacement, preserving authored fur/cloth shading and UVs.
NN=N.copy();NN[:,0]+=dx*N[:,2]/denom;NN[:,1]+=dy*N[:,2]/denom;NN[:,2]/=denom;NN/=np.maximum(1e-10,np.linalg.norm(NN,axis=1,keepdims=True));NN[v<1e-8]=N[v<1e-8]
print('moved rows',np.sum(v>1e-7),'max displacement',v.max(),'positions of max',C[v.argmax()])
old_norm=np.cross(C[CF[:,1]]-C[CF[:,0]],C[CF[:,2]]-C[CF[:,0]])
new_norm=np.cross(Q[CF[:,1]]-Q[CF[:,0]],Q[CF[:,2]]-Q[CF[:,0]])
cos=(old_norm*new_norm).sum(1)/np.maximum(1e-12,np.linalg.norm(old_norm,axis=1)*np.linalg.norm(new_norm,axis=1))
en=np.unique(np.sort(CF[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);ol=np.linalg.norm(C[en[:,0]]-C[en[:,1]],axis=1);nl=np.linalg.norm(Q[en[:,0]]-Q[en[:,1]],axis=1)
active=ol>.0005;print('source local face fold count',(cos<0).sum(),'edge ratio',np.max(nl[active]/ol[active]))
print("flips robust",int((cos[np.linalg.norm(old_norm,axis=1)>1e-8]<0).sum()),"min cos",cos.min());assert not (cos[np.linalg.norm(old_norm,axis=1)>1e-8]<0).any()
assert np.max(nl[active]/ol[active])<1.6
after=depthmap(Q,CF)
for name,dep in zip(['rest','sag','seat'],depths):
 ok=np.isfinite(after)&np.isfinite(dep)&region;before=D-dep;cur=after-dep
 print(name,'back exposed depth pixels',np.count_nonzero(ok&(before>.001)),'->',np.count_nonzero(ok&(cur>.001)),'peak',np.max(before[ok]),'->',np.max(cur[ok]))
# original cap position/normal arrays only, source min/max update if needed.
for key,arr in [('POSITION',Q),('NORMAL',NN)]:
 ac=d['accessors'][cape['attributes'][key]];v0=d['bufferViews'][ac['bufferView']];off=v0.get('byteOffset',0)+ac.get('byteOffset',0)
 assert not v0.get('byteStride')
 buf[off:off+arr.nbytes]=arr.astype('<f4').tobytes()
 if 'min' in ac:ac['min']=arr.min(0).tolist()
 if 'max' in ac:ac['max']=arr.max(0).tolist()
# original solver's exact source texture sample locations now follow the
# same measured geometric sculpt. The existing body depth grid, weights,
# rest control points, dynamics, pins, contact algorithm are untouched.
s=cloth.read_text();m=re.search(r'var CLOTH_SAMPLES := PackedFloat32Array\(\[(.*?)\]\)',s,re.S);assert m
vals=np.array([float(z) for z in re.findall(r'-?\d+\.\d+',m.group(1))]).reshape(-1,9)
dv=sample(vals[:,:3])[0];vals[:,2]-=dv
new='\n'+''.join('\t'+','.join(f'{v:.4f}' for v in row)+',\n' for row in vals).rstrip(',\n')+'\n'
s=s[:m.start(1)]+new+s[m.end(1):];outcloth.write_text(s)
print('cloth samples updated',np.count_nonzero(dv>.00005),'max',dv.max())
js=json.dumps(d,separators=(',',':'),ensure_ascii=False).encode('utf8');js+=b' '*(-len(js)%4);out.write_bytes(struct.pack('<III',0x46546c67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x004e4942)+buf)
print('FINAL',sha(out.read_bytes()))
np.savez(out.with_suffix('.field.npz'),X=X,Y=Y,field=field)
