import sys, json, struct, hashlib, copy, io
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src,out=map(Path,sys.argv[1:]);raw=src.read_bytes()
sha=lambda raw:hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()
assert sha(raw) in ['d3be006865d8023e72d144a4b00f09d2d9d34559','7746660a892e1e86f5c39560183cff8d8f0d21d2']
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];data=bytearray(orig)
pr=d['meshes'][0]['primitives'][0];att=pr['attributes'];assert 'targets' not in pr
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.frombuffer(orig,dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*typ).reshape(-1,typ)
P=read(att['POSITION']);UV=read(att['TEXCOORD_0']);J=read(att['JOINTS_0']);W=read(att['WEIGHTS_0']);T=read(pr['indices']).reshape(-1,3)
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];tj=names.index('walter_tongue')
p,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);t=iv[T];tw=(W*(J==tj)).sum(1);w=np.zeros(len(p));np.add.at(w,iv,tw);w/=np.bincount(iv)
# Historical original actual tongue has pink/red exterior. Select by sampled
# authored texture and actual tongue ownership, excluding upper palate.
view=d['bufferViews'][d['images'][0]['bufferView']];i0=view.get('byteOffset',0)
im=np.array(Image.open(io.BytesIO(orig[i0:i0+view['byteLength']])).convert('RGB'))/255
ix=(UV[T].mean(1)*[im.shape[1]-1,im.shape[0]-1]).astype(int);col=im[ix[:,1],ix[:,0]]
fe=np.sort(np.stack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]],axis=1).reshape(-1,2),axis=1)
ue,fei=np.unique(fe,axis=0,return_inverse=True)
inc=coo_matrix((np.ones(len(fei)),(np.repeat(np.arange(len(t)),3),fei)),shape=(len(t),len(ue))).tocsr();adj=inc@inc.T;adj.setdiag(0);adj.eliminate_zeros()
def comps(m):
 f=np.flatnonzero(m);n,l=connected_components(adj[f][:,f],directed=False);return [f[l==i] for i in np.argsort(np.bincount(l))[::-1]]
red=(col[:,0]>.45)&(col[:,0]>col[:,1]+.19)&(col[:,2]>col[:,1]-.08)
mask=red&(w[t].mean(1)>.03)&(p[t][:,:,1].mean(1)<.728)
s=np.zeros(len(t),bool);s[comps(mask)[0]]=True
for c in comps(~s)[1:]:
 if len(c)<=8:s[c]=True
for k in range(4):s|=(~s)&(np.ravel(adj@s.astype(int))>=2)&(w[t].mean(1)>.15)&(p[t][:,:,1].mean(1)<.732)
assert s.sum()==365 and len(comps(s))==1 and len(comps(~s))==1
# Lower bill's real yellow/black shape is a crescent below the upper palate,
# segmented by original texture and existing jaw ownership. Includes tongue
# temporarily to make one narrow 51-edge attachment contour.
cf=p[t].mean(1);x,y,z=cf.T
jw=(W*(J==names.index('walter_jaw'))).sum(1);j=np.zeros(len(p));np.add.at(j,iv,jw);j/=np.bincount(iv);jf=j[t].mean(1)
yellow=(col[:,0]>.45)&(col[:,0]>col[:,1]+.10)&(col[:,1]>col[:,2]+.115)
dark=(col.max(1)<.32)
top=.73-.030*(np.maximum(z-.255,0)/.1)
L=s|((abs(x)<.11)&(y>.625)&(z>.235)&(y<top)&(jf>.12)&(yellow|dark|red))
sel=np.zeros(len(t),bool);sel[comps(L)[0]]=True;L=sel
for c in comps(~L)[1:]:
 if len(c)<=12:L[c]=True
for k in range(4):L|=(~L)&(np.ravel(adj@L.astype(int))>=2)&(abs(x)<.115)&(y<.748)&(z>.195)
assert L.sum()==563 and (L&s).sum()==365
tiny=comps(L&~s)
assert len(tiny)==2 and len(tiny[1])==1 and int(tiny[1][0])==9081
s[tiny[1]]=True
masks=[~L,L&~s,s];assert [int(m.sum()) for m in masks]==[17674,197,366]
def bnd(mask):
 f=t[mask];e=np.stack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]],axis=1).reshape(-1,2)
 u,ix,c=np.unique(np.sort(e,axis=1),axis=0,return_inverse=True,return_counts=True);return e[c[ix]==1]
def getloop(mask,n):
 b=bnd(mask);g={int(a):int(b) for a,b in b};loops=[]
 while g:
  k=min(g);l=[k]
  while l[-1] in g:
   k=g.pop(l[-1])
   if k==l[0]:break
   l.append(k)
  if k==l[0]:loops.append(l)
  else:assert len(l)==2 # old distant single unmatched edge, unchanged
 l=max(loops,key=len);assert len(l)==n;return l
def cr(a,b):return a[0]*b[1]-a[1]*b[0]
def append(i,arr,target=None):
 a=copy.deepcopy(d['accessors'][i]);old=d['bufferViews'][a['bufferView']]
 while len(data)%4:data.append(0)
 b0=len(data);payload=arr.tobytes();data.extend(payload)
 a['bufferView']=len(d['bufferViews']);a['count']=len(arr);a.pop('byteOffset',None)
 if 'min'in a:a['min']=arr.min(0).tolist()
 if 'max'in a:a['max']=arr.max(0).tolist()
 d['bufferViews'].append({'buffer':0,'byteOffset':b0,'byteLength':len(payload),'target':old.get('target',34962) if target is None else target})
 idx=len(d['accessors']);d['accessors'].append(a);return idx
head=names.index('head');jaw=names.index('walter_jaw')
def pure_weights(n,b):
 ji=np.zeros((n,4),dtype=J.dtype);ji[:,0]=b
 ww=np.zeros((n,4),dtype=W.dtype);ww[:,0]=1
 return ji,ww
def exterior(mask,kind):
 f=T[mask];inds,remap=np.unique(f,return_inverse=True)
 q=copy.deepcopy(pr);q['attributes']={key:append(i,read(i)[inds]) for key,i in att.items() if key not in ['JOINTS_0','WEIGHTS_0']}
 if kind==0:
  ji=J[inds].copy();ww=W[inds].copy()
  bad=((ji==jaw)|(ji==tj)) & (ww>0)
  # replace just former mouth authority in head; no change to other body data.
  for r in np.flatnonzero(bad.any(1)):
   vals={}
   for k,v in zip(ji[r],ww[r]):
    if v<1e-8:continue
    k=head if k in [jaw,tj] else k;vals[k]=vals.get(k,0)+v
   ji[r]=0;ww[r]=0
   for k,(a,b) in enumerate(sorted(vals.items(),key=lambda x:-x[1])):ji[r,k]=a;ww[r,k]=b
 else:ji,ww=pure_weights(len(inds),[head,jaw,tj][kind])
 q['attributes']['JOINTS_0']=append(att['JOINTS_0'],ji)
 q['attributes']['WEIGHTS_0']=append(att['WEIGHTS_0'],ww)
 q['indices']=append(pr['indices'],remap.reshape(-1,1).astype(T.dtype));return q
# actual topology closed from original boundary. Each cap uses a simple
# projection, then triangulated, subdivided interior edges and recess.
for nm in ['Reconstructed oral/cheek cavity','Reconstructed lower bill lining','Reconstructed tongue underside']:
 d['materials'].append({'name':nm,'doubleSided':False,'pbrMetallicRoughness':{'baseColorFactor':[1.,1.,1.,1.],'metallicFactor':0,'roughnessFactor':.70}})
def closure(mask,kind):
 loop=getloop(mask,[51,59,48][kind]);rows=np.array([np.flatnonzero(iv==v)[0] for v in loop])
 pts=P[rows];v=np.array([[-.43643578,-.21821789,-.87287156],[-.66666667,.66666667,-.33333333],[-.69631062,.69631062,.17407766]][kind]);a=np.cross(v,[0,0,1] if abs(v[2])<.9 else [0,1,0]);a/=np.linalg.norm(a);b=np.cross(v,a)
 xy=pts@np.stack([a,b]).T;sign=np.sign(sum(cr(xy[i],xy[(i+1)%len(xy)]) for i in range(len(xy))))
 remain=list(range(len(xy)));cfaces=[]
 while len(remain)>3:
  found=False
  for k,b in enumerate(remain):
   a=remain[k-1];c=remain[(k+1)%len(remain)];A,B,C=xy[[a,b,c]]
   if cr(B-A,C-A)*sign<=1e-10:continue
   def inside(q):return min(cr(B-A,q-A)*sign,cr(C-B,q-B)*sign,cr(A-C,q-C)*sign)>=-1e-10
   if any(inside(xy[r]) for r in remain if r not in [a,b,c]):continue
   cfaces.append([a,b,c]);remain.remove(b);found=True;break
  assert found
 cfaces.append(remain);cfaces=np.asarray(cfaces)[:,::-1]
 pp=[v.copy() for v in pts];uv=[v.copy() for v in UV[rows]];edgeids={}
 bset={tuple(sorted([i,(i+1)%len(rows)])) for i in range(len(rows))}
 recess=np.array([[0,0,-.026],[0,-.008,-.004],[0,.004,-.003]][kind])
 def add(ids):
  q=len(pp);v=pts[ids].mean(0)
  # Rebuild external chin as rounded, white facial surface below mouth,
  # with a smoothly recessed throat above. Taper displacement into seam.
  f=min(1.,float(np.linalg.norm(pts-v,axis=1).min())/.014)
  if kind==0:
   lower=1-np.clip((v[1]-.683)/.023,0,1);lower=lower*lower*(3-2*lower)
   off=np.array([0,0,(-.024*(1-lower)+.012*lower)*f])
  else:off=recess*f
  pp.append(v+off);uv.append(UV[rows[ids]].mean(0));return q
 faces=[]
 for a,b,c in cfaces:
  fan=[]
  for i,jj in [(a,b),(b,c),(c,a)]:
   fan.append(i);key=tuple(sorted([i,jj]))
   if key not in bset:
    if key not in edgeids:edgeids[key]=add(np.array([i,jj]))
    fan.append(edgeids[key])
  q=add(np.array([a,b,c]))
  for i,jj in zip(fan,fan[1:]+fan[:1]):faces.append([i,jj,q])
 pp=np.asarray(pp,dtype='<f4');uv=np.asarray(uv,dtype='<f4');faces=np.asarray(faces)
 nrm=np.cross(pp[faces[:,1]]-pp[faces[:,0]],pp[faces[:,2]]-pp[faces[:,0]])
 nn=np.zeros_like(pp)
 for i in range(3):np.add.at(nn,faces[:,i],nrm)
 nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
 # Reconstructed cavity material graded to original feather ivory at lower
 # chin and dark oral flesh in recessed upper interior. Jaw lining and tongue
 # understrokes smooth matte red, not source UV stretching.
 def smooth(a,b,v):
  u=np.clip((v-a)/(b-a),0,1);return u*u*(3-2*u)
 if kind==0:
  lower=1-smooth(.685,.707,pp[:,1]);mouth=np.array([.14,.027,.033]);white=np.array([.96,.95,.91])
  colors=mouth*(1-lower[:,None])+white*lower[:,None]
  outward=np.column_stack([pp[:,0]*2.8,(pp[:,1]-.69)*2.5,np.ones(len(pp))]);outward/=np.linalg.norm(outward,axis=1,keepdims=True)
  nn=nn*(1-lower[:,None])+outward*lower[:,None]
  nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
 elif kind==1:
  lower=1-smooth(.675,.700,pp[:,1]);mouth=np.array([.20,.036,.04]);lip=np.array([.28,.058,.048]);colors=mouth*(1-lower[:,None])+lip*lower[:,None]
 else:
  lower=smooth(.65,.72,pp[:,1]);tip=np.array([.47,.105,.14]);root=np.array([.25,.04,.06]);colors=tip*(1-lower[:,None])+root*lower[:,None]
 ji,ww=pure_weights(len(pp),[head,jaw,tj][kind])
 qa={'POSITION':append(att['POSITION'],pp),'NORMAL':append(att['NORMAL'],nn),'TEXCOORD_0':append(att['TEXCOORD_0'],uv),'JOINTS_0':append(att['JOINTS_0'],ji),'WEIGHTS_0':append(att['WEIGHTS_0'],ww),'COLOR_0':append(att['NORMAL'],colors.astype('<f4'))}
 print('part',kind,'cap faces',len(faces),'closed contour',len(loop),'exterior',sum(mask))
 return {'attributes':qa,'indices':append(pr['indices'],faces.reshape(-1,1).astype(T.dtype)),'material':len(d['materials'])-3+kind}
d['meshes'][0]['primitives']=[exterior(masks[0],0),closure(masks[0],0)]
for kind,nm in [(1,'WalterLowerBill'),(2,'WalterTongue')]:
 idx=len(d['meshes']);d['meshes'].append({'name':nm,'primitives':[exterior(masks[kind],kind),closure(masks[kind],kind)]})
 ni=len(d['nodes']);d['nodes'].append({'mesh':idx,'name':nm,'skin':0});d['nodes'][17]['children'].append(ni)
while len(data)%4:data.append(0)
assert bytes(data[:len(orig)])==orig;d['buffers'][0]['byteLength']=len(data)
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
final=struct.pack('<4sII',b'glTF',2,28+len(js)+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(final);print('FINAL',sha(final))
