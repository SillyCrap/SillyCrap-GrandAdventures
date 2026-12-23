#!/usr/bin/env python3
"""Extract actual Stiffles sclera/pupils from fused head geometry, rebuild
posterior eyeball and deeper socket under unchanged eyelids. Exact original
exterior triangles, UV/normal/material and 31 existing articulation controls.
Usage SOURCE.glb OUTPUT.glb. Current source includes rebuilt tongue/bell.
"""
import numpy as np,struct,json,sys,hashlib,copy,io
from pathlib import Path
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from collections import defaultdict,Counter
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='cfee3af93a42cda5a64cda512517c203f68c048a'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];buf=bytearray(orig)
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=orig,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
def view(data,target=None):
 while len(buf)%4:buf.append(0)
 v={'buffer':0,'byteOffset':len(buf),'byteLength':len(data)}
 if target:v['target']=target
 d['bufferViews'].append(v);buf.extend(data);return len(d['bufferViews'])-1
def app(data,typ,comp,target,limits=False):
 data=np.ascontiguousarray(data);a={'bufferView':view(data.tobytes(),target),'componentType':comp,'count':len(data),'type':typ}
 if limits:a.update(min=data.min(0).reshape(-1).tolist(),max=data.max(0).reshape(-1).tolist())
 d['accessors'].append(a);return len(d['accessors'])-1
pr=copy.deepcopy(d['meshes'][0]['primitives'][0]);at=pr['attributes']
P,N,U,J,W=[get(at[k]).copy() for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']];I=get(pr['indices']).reshape(-1,3)
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];G=np.linalg.inv(get(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));head=names.index('head');eyeids=[names.index('eye_L'),names.index('eye_R')]
im=d['images'][0];v=d['bufferViews'][im['bufferView']];img=Image.open(io.BytesIO(orig[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB');pix=np.asarray(img);rgb=pix[np.clip((U[:,1]*img.height).astype(int),0,img.height-1),np.clip((U[:,0]*img.width).astype(int),0,img.width-1)]
vv,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=inv[I];edge_faces=defaultdict(list)
for i,f in enumerate(F):
 for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])):edge_faces[tuple(sorted((int(a),int(b))))].append(i)
adj=np.array([(a,b) for xs in edge_faces.values() for a in xs for b in xs if a!=b])
C=P[I].mean(1);col=rgb[I].mean(1);selections=[];dirs=[]
for bone,t in zip(eyeids,[.02,.03]):
 q=G[bone,:3,3];D=q-G[head,:3,3];D[1]*=.15;D/=np.linalg.norm(D);dirs.append(D)
 depth=(C-q)@D;radial=np.linalg.norm(C-q-depth[:,None]*D,axis=1)
 w=(W*(J==bone)).sum(1);wo=np.zeros(len(vv));np.maximum.at(wo,inv,w);near=wo[F].max(1)>.1
 white=near&(col[:,0]>125)&(col[:,1]>105)&(col[:,1]>col[:,2]*.84)&((col[:,0]-col[:,1])<80);dark=near&(col.mean(1)<100)
 m=near&(depth>t)&(white|dark|(col[:,1]>col[:,2]*.88))
 ee=adj[np.all(m[adj],axis=1)];_,lab=connected_components(coo_matrix((np.ones(len(ee)),(ee[:,0],ee[:,1])),shape=(len(I),len(I))).tocsr(),directed=False);kk,nt=np.unique(lab[m],return_counts=True);m&=lab==kk[np.argmax(nt)]
 white=(col[:,0]>155)&(col[:,1]>120)&(col[:,1]>col[:,2]*.90)&(col[:,0]-col[:,1]<75);allow=near&(depth>-.007)&(radial<.11)&white
 for step in range(10):
  hit=np.unique(adj[m[adj[:,0]],1]);m[hit[allow[hit]]]=True
 for step in range(3):
  count=np.bincount(adj[m[adj[:,0]],1],minlength=len(I));m|=(count>=2)&near&(depth>-.027)&(radial<.125)
 selections.append(m)
assert [int(m.sum()) for m in selections]==[202,178] and not np.any(selections[0]&selections[1])
selected=selections[0]|selections[1]
# Body independent of globe; only existing leaking eye influences are moved
# to the head. Other exact author skin preserved.
oldJ=J.copy();oldW=W.copy()
constraint=np.zeros((len(P),len(names)));np.add.at(constraint,(np.arange(len(P))[:,None],J),W)
affected=constraint[:,eyeids].sum(1)>1e-8
constraint[:,head]+=constraint[:,eyeids].sum(1);constraint[:,eyeids]=0
top=np.argsort(-constraint[affected],axis=1,kind='stable')[:,:4];co=np.take_along_axis(constraint[affected],top,axis=1);J[affected]=top;W[affected]=co/co.sum(1,keepdims=True)
jt=d['accessors'][at['JOINTS_0']]['componentType'];it=d['accessors'][pr['indices']]['componentType']
def mk(PP,NN,UU,JJ,WW,ix,mat):
 return {'attributes':{'POSITION':app(PP.astype('f4'),'VEC3',5126,34962,True),'NORMAL':app(NN.astype('f4'),'VEC3',5126,34962),'TEXCOORD_0':app(UU.astype('f4'),'VEC2',5126,34962),'JOINTS_0':app(JJ.astype(J.dtype),'VEC4',jt,34962),'WEIGHTS_0':app(WW.astype('f4'),'VEC4',5126,34962)},'indices':app(ix.reshape(-1,1).astype(I.dtype),'SCALAR',it,34963),'material':mat}
def part(mask,bone=None):
 rows,ix=np.unique(I[mask],return_inverse=True);j=J[rows].copy();w=W[rows].copy()
 if bone is not None:j[:]=bone;w[:]=0;w[:,0]=1
 return mk(P[rows],N[rows],U[rows],j,w,ix,pr['material'])
body=part(~selected);existing=d['meshes'][0]['primitives'][1:];d['meshes'][0]['primitives']=[body]+existing
def boundary(mask):
 counts=Counter(tuple(sorted((int(a),int(b)))) for f in F[mask] for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])))
 edges=[(int(a),int(b)) for f in F[mask] for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])) if counts[tuple(sorted((int(a),int(b))))]==1]
 nexts=dict(edges);assert len(nexts)==len(edges)
 start=min(nexts);q=start;ids=[]
 while q not in ids:ids.append(q);q=nexts[q]
 assert q==start and len(ids)==len(edges);return np.asarray(ids)
def material(name,base):
 # use scanned RGB grain from actual chosen white/purple pixel values;
 # small interior/hidden mesh texture derived from real source, no new pupil art.
 rng=np.random.default_rng(11);grain=rng.normal(0,.9,(96,96,1));c=np.clip(np.array(base)[None,None,:]+grain,0,255).astype(np.uint8);z=io.BytesIO();Image.fromarray(c).save(z,format='PNG');d['images'].append({'name':name,'mimeType':'image/png','bufferView':view(z.getvalue())});d['textures'].append({'source':len(d['images'])-1});d['materials'].append({'name':name,'pbrMetallicRoughness':{'baseColorTexture':{'index':len(d['textures'])-1},'metallicFactor':0,'roughnessFactor':.67}});return len(d['materials'])-1
def posterior(loop,bone,D,socket,mask):
 # body socket needs the selected perimeter winding; posterior globe closure
 # is reverse. Spherical tapered nested contours, exact original first ring.
 if not socket:loop=loop[::-1]
 rows=np.array([np.flatnonzero(inv==k)[0] for k in loop]);P0=P[rows];q=G[bone,:3,3];rel=P0-q;ax=rel@D;tang=rel-ax[:,None]*D;rad=np.linalg.norm(rel,axis=1)
 depth=float(np.median(rad))*(1.22 if socket else .93)
 pp=[P0];jj=[];ww=[];uv=[];faces=[];k=len(loop);rings=5
 if not socket:
  j=np.full((k,4),bone,J.dtype);w=np.zeros((k,4),np.float32);w[:,0]=1
 else:
  j=J[rows].copy();w=W[rows].copy()
 jj.append(j);ww.append(w)
 # cap original root position/weight; all deeper rings follow their own head/globe.
 rid=head if socket else bone
 for i in range(1,rings):
  f=i/rings;ang=np.pi*.5*f
  p=q+tang*np.cos(ang)+D*(ax*np.cos(ang)-depth*np.sin(ang))[:,None]
  pp.append(p);t=np.full((k,4),rid,J.dtype);v=np.zeros((k,4),np.float32);v[:,0]=1;jj.append(t);ww.append(v)
 pp.append(np.array([q-D*depth]));jj.append(np.full((1,4),rid,J.dtype));w=np.zeros((1,4),np.float32);w[:,0]=1;ww.append(w)
 pos=np.concatenate(pp);j=np.concatenate(jj);w=np.concatenate(ww)
 for i in range(rings-1):
  for a in range(k):
   b=(a+1)%k;off=i*k;nxt=(i+1)*k;faces.extend([[off+a,off+b,nxt+b],[off+a,nxt+b,nxt+a]])
 for a in range(k):faces.append([(rings-1)*k+a,(rings-1)*k+(a+1)%k,rings*k])
 faces=np.asarray(faces)
 normal=np.zeros_like(pos)
 for ids in faces:
  a,b,c=pos[ids];normal[ids]+=np.cross(b-a,c-a)
 normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1e-10)
 if not socket:
  match=(N[rows]*normal[:k]).sum(1)>.2;normal[:k][match]+=N[rows][match];normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1e-10)
 # map onto source-sampled texture, no procedural/artificial pupil introduced.
 basis=np.linalg.svd(tang,full_matrices=False)[2][:2];uv=(pos-q)@basis.T;uv=(uv-uv.min(0))/np.maximum(np.ptp(uv,axis=0),1e-9)*.9+.05
 sampled=rgb[np.unique(I[mask])];white=sampled[(sampled[:,0]>160)&(sampled[:,1]>140)&(sampled[:,1]>sampled[:,2]*.86)]
 purple=rgb[np.isin(inv,loop)];purple=purple[(purple[:,2]>purple[:,1]*1.12)&(purple[:,1]<145)]
 base=(np.median(purple,axis=0)*.62 if len(purple) else np.array([71,36,77])) if socket else (np.median(white,axis=0) if len(white) else np.array([223,215,200]))
 name=names[bone]+(' covered purple socket' if socket else ' fitted sclera back')
 return mk(pos,normal,uv,j,w,faces,material(name,base))
for key,bone,mask,D,expected in zip(['StifflesEyeL','StifflesEyeR'],eyeids,selections,dirs,[30,32]):
 loop=boundary(mask);assert len(loop)==expected
 d['meshes'][0]['primitives'].append(posterior(loop,bone,D,True,mask))
 mi=len(d['meshes']);d['meshes'].append({'name':key,'primitives':[part(mask,bone),posterior(loop,bone,D,False,mask)]});ni=len(d['nodes']);d['nodes'].append({'mesh':mi,'name':key,'skin':0});d['nodes'][34]['children'].append(ni)
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data=struct.pack('<III',0x46546c67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x4e4942)+buf;out.write_bytes(data)
print('real sclera original faces',list(map(np.sum,selections)),'old weighted skin rows',affected.sum(),'sha',sha(data))
