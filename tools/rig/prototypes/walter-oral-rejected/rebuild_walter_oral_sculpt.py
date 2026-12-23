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
# Actual upper/lower rim evidence from original color and connected surfaces.
# Close profile shifts in fitted world frame across x, then inverse-rotate
# to jaw source local. Restrained Z shift preserves original mandible length.
from scipy.interpolate import PchipInterpolator
xp=np.array([-.10,-.08,-.06,-.04,-.02,0.,.02,.04,.06,.08])
dy=np.array([.007,.0081,.0081,.0092,.0183,.022,.0157,.0065,.0037,.003])
dz=np.array([-.004,-.007,-.010,-.008,.005,.009,-.007,-.003,-.002,0])
theta=-.6414;R=np.array([[np.cos(theta),-np.sin(theta)],[np.sin(theta),np.cos(theta)]])
py=PchipInterpolator(xp,dy);pz=PchipInterpolator(xp,dz)
def close_target(pos,normal):
 x=np.clip(pos[:,0],xp[0],xp[-1]);delta=np.column_stack((py(x),pz(x)))@R
 dd=np.zeros_like(pos);dd[:,1:]=delta
 deriv=np.column_stack((py.derivative()(x),pz.derivative()(x)))@R
 nn=normal.copy();nn[:,0]-=(deriv*normal[:,1:]).sum(1);nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
 return {'POSITION':append(att['POSITION'],dd.astype('<f4')),'NORMAL':append(att['NORMAL'],(nn-normal).astype('<f4'))}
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
 q['indices']=append(pr['indices'],remap.reshape(-1,1).astype(T.dtype))
 if kind==1:q['targets']=[close_target(P[inds],read(att['NORMAL'])[inds])]
 return q
# Reconstruct genuine enclosed oral surfaces. The original 51,59,48-edge
# boundaries are retained. Constrained dense tessellation and thin-plate smooth
# fields avoid the earlier angular ear-clip patch. Chin samples genuine feather
# atlas region without touching original authored UVs/exterior.
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree
for kind,nm in enumerate(['Sculpted feather chin and throat','Lower bill interior','Tongue underside']):
 mat={'name':nm,'doubleSided':False,'pbrMetallicRoughness':{'baseColorFactor':[1.,1.,1.,1.],'metallicFactor':0,'roughnessFactor':.74}}
 if kind==0:mat['pbrMetallicRoughness']['baseColorTexture']={'index':d['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']}
 d['materials'].append(mat)
def closure(mask,kind):
 loop=getloop(mask,[51,59,48][kind]);rows=np.array([np.flatnonzero(iv==v)[0] for v in loop])
 pts=P[rows];v=np.array([[-.43643578,-.21821789,-.87287156],[-.66666667,.66666667,-.33333333],[-.69631062,.69631062,.17407766]][kind]);v/=np.linalg.norm(v)
 a=np.cross(v,[0,0,1] if abs(v[2])<.9 else [0,1,0]);a/=np.linalg.norm(a);b=np.cross(v,a)
 axis=np.stack([a,b]);xy=pts@axis.T;hh=pts@v;sign=np.sign(sum(cr(xy[i],xy[(i+1)%len(xy)]) for i in range(len(xy))))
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
 cfaces.append(remain);faces=np.asarray(cfaces)[:,::-1]
 pp=[z.copy() for z in xy];bset={tuple(sorted([i,(i+1)%len(rows)])) for i in range(len(rows))}
 # subdivide only internal edges and triangle centers, never split original
 # external seam. Smooth dense samples instead of a few stretched triangles.
 for iteration in range(2):
  edgeids={};nf=[]
  for a,b,c in faces:
   fan=[]
   for i,jj in [(a,b),(b,c),(c,a)]:
    fan.append(i);key=tuple(sorted([i,jj]))
    if key not in bset:
     if key not in edgeids:edgeids[key]=len(pp);pp.append((pp[i]+pp[jj])*.5)
     fan.append(edgeids[key])
   q=len(pp);pp.append((pp[a]+pp[b]+pp[c])/3)
   for i,jj in zip(fan,fan[1:]+fan[:1]):nf.append([i,jj,q])
  faces=np.asarray(nf)
 pp=np.asarray(pp)
 if kind==0:
  # The 51-edge opening has two real anatomy chains: upper throat 0..25,
  # lower feather rim 25..50..0. Rebuild as a continuous sculpted ruled strip
  # rather than many arbitrary fill triangles. Exact original boundary edges
  # preserved; internal rows are fit from the two source curves.
  from scipy.interpolate import PchipInterpolator
  upidx=list(range(26));loidx=[0]+list(range(50,24,-1))
  def param(ids):
   q=pts[ids];dur=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))];return dur/dur[-1]
  us=param(upidx);ls=param(loidx);fs=np.unique(np.r_[us,ls,np.linspace(0,1,33)])
  uf=PchipInterpolator(us,pts[upidx],axis=0);lf=PchipInterpolator(ls,pts[loidx],axis=0)
  vv=[v.copy() for v in pts];tex=[None]*len(rows);coords=[]
  for i,x in zip(loidx,ls):tex[i]=(x,0.)
  for i,x in zip(upidx,us):tex[i]=(x,1.)
  ring=[(ls,loidx)]
  for k in range(1,9):
   f=k/9.;ids=[0]
   for x in fs[1:-1]:
    l,u=lf(x),uf(x);q=l*(1-f)+u*f;bow=np.sin(np.pi*x)*np.sin(np.pi*f)
    # convex feathered lower half and recessed throat transition
    q[2]+=(.013*(1-f)-.012*f)*bow
    ids.append(len(vv));vv.append(q);tex.append((x,f))
   ids.append(25);ring.append((fs,ids))
  ring.append((us,upidx))
  ff=[]
  for (xs,A),(ys,B) in zip(ring,ring[1:]):
   i=j=0
   while i<len(A)-1 or j<len(B)-1:
    if j==len(B)-1 or (i<len(A)-1 and xs[i+1]<=ys[j+1]):
     q=[A[i],A[i+1],B[j]];i+=1
    else:q=[A[i],B[j+1],B[j]];j+=1
    if len(set(q))==3:ff.append(q)
  pos=np.asarray(vv,dtype='<f4');faces=np.asarray(ff,dtype=int)
  # orient against actual source border (new cap's boundary edge reversed)
  if not any(list(x)==[0,50] for x in faces[:,[0,1]].tolist()+faces[:,[1,2]].tolist()+faces[:,[2,0]].tolist()):faces=faces[:,::-1]
  tex=np.asarray(tex)
  nrm=np.cross(pos[faces[:,1]]-pos[faces[:,0]],pos[faces[:,2]]-pos[faces[:,0]])
  nn=np.zeros_like(pos)
  for i in range(3):np.add.at(nn,faces[:,i],nrm)
  nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
  # use real head-side source normals at seam and taper to sculpt normals
  vn=np.zeros((len(p),3));n0=read(att['NORMAL']);fs=T[mask]
  np.add.at(vn,iv[fs.ravel()],n0[fs.ravel()]);bn=vn[loop];bn/=np.maximum(1e-10,np.linalg.norm(bn,axis=1,keepdims=True))
  dst,near=cKDTree(pts).query(pos);blend=np.clip(1-dst/.009,0,1)
  lower=np.clip(1-tex[:,1]*2,0,1);smooth=blend*lower
  nn=nn*(1-smooth[:,None])+bn[near]*smooth[:,None];nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
  # actual source neutral-white cheek atlas; no invented feather stripe
  uv=np.column_stack((.519+tex[:,0]*.055,.296+tex[:,1]*.015))
  f=tex[:,1];tt=np.clip((f-.40)/.38,0,1);tt=tt*tt*(3-2*tt)
  colors=np.array([1.,1.,1.])*(1-tt[:,None])+np.array([.22,.06,.065])*tt[:,None]
  ji,ww=pure_weights(len(pos),head)
  qa={'POSITION':append(att['POSITION'],pos),'NORMAL':append(att['NORMAL'],nn.astype('<f4')),'TEXCOORD_0':append(att['TEXCOORD_0'],uv.astype('<f4')),'JOINTS_0':append(att['JOINTS_0'],ji),'WEIGHTS_0':append(att['WEIGHTS_0'],ww),'COLOR_0':append(att['NORMAL'],colors.astype('<f4'))}
  print('sculpted head strip',len(faces),'faces',len(loop),'contour')
  return {'attributes':qa,'indices':append(pr['indices'],faces.reshape(-1,1).astype(T.dtype)),'material':len(d['materials'])-3}
 # Nearby actual original part normals determine the cap's edge tangents. Add
 # reliable derivative probes just inside the contour; ignore nearly grazing
 # original surfaces. These are guide points, not geometry or source edits.
 vn=np.zeros((len(p),3));nv=read(att['NORMAL']);fs=T[mask]
 np.add.at(vn,iv[fs.ravel()],nv[fs.ravel()])
 bn=vn[loop];bn/=np.maximum(1e-10,np.linalg.norm(bn,axis=1,keepdims=True))
 samp=[z.copy() for z in xy];val=hh.tolist()
 for i in range(0):
  j=(i+1)%len(xy);edge=xy[j]-xy[i];norm=np.array([-edge[1],edge[0]])*sign;norm/=max(1e-9,np.linalg.norm(norm));dist=.0018 if kind==0 else .0012
  N=bn[i]+bn[j];N/=max(1e-9,np.linalg.norm(N));nv0=N@v
  if abs(nv0)<.35:continue
  grad=-(N@axis.T)/nv0
  d0=np.clip(float(grad@norm)*dist,-.003,.003)
  samp.append((xy[i]+xy[j])*.5+norm*dist);val.append(float((hh[i]+hh[j])*.5+d0))
 # Fit a smooth field in normalized projection coordinates for numerical
 # stability. Preserve exact boundary positions after interpolation.
 samp=np.asarray(samp);val=np.asarray(val);center=xy.mean(0);scale=np.ptp(xy,axis=0).max()
 f=RBFInterpolator((samp-center)/scale,val,kernel='thin_plate_spline',smoothing=.00015)
 height=f((pp-center)/scale)
 # Reject runaway extrapolation around concave sections.
 height=np.clip(height,hh.min()-.008,hh.max()+.008)
 pos=pp@axis+height[:,None]*v
 pos[:len(rows)]=pts
 # Head lower rim should continue the feather chin, while deeper upper part
 # remains the throat. Mouth/jaw/tongue lining remains recessed, not a plate.
 pos=pos.astype('<f4')
 nrm=np.cross(pos[faces[:,1]]-pos[faces[:,0]],pos[faces[:,2]]-pos[faces[:,0]])
 nn=np.zeros_like(pos)
 for i in range(3):np.add.at(nn,faces[:,i],nrm)
 nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
 # Align original perimeter normals, blending only the first few millimeters.
 dst,closest=cKDTree(pts).query(pos);mix=np.clip(1-dst/.006,0,1)
 # only use exterior normal where it faces the cap in same hemisphere
 aligned=(nn*bn[closest]).sum(1)>.15
 mix*=aligned
 nn=nn*(1-mix[:,None])+bn[closest]*mix[:,None]
 nn/=np.maximum(1e-10,np.linalg.norm(nn,axis=1,keepdims=True))
 def smooth(a,b,v):
  u=np.clip((v-a)/(b-a),0,1);return u*u*(3-2*u)
 if kind==0:
  # Genuine neutral white cheek grain from original texture island. Tint
  # interior where the mouth curves back; no false white plate inside.
  u=.519+np.clip((pos[:,0]+.092)/.158,0,1)*.055
  vv=.296+np.clip((pos[:,1]-.656)/.083,0,1)*.015
  uv=np.column_stack((u,vv))
  lower=smooth(.232,.251,pos[:,2])
  # high at throat only if rearward; material shaded smoothly through edge
  mouth=np.array([.22,.060,.065]);white=np.array([1.,1.,1.])
  colors=mouth*(1-lower[:,None])+white*lower[:,None]
  # match original part-side boundary color directly using actual source UV
  # and atlas samples. Convert sRGB to linear then account feather texture.
  cand=fs.ravel();uvraw=UV[cand];ij=(uvraw*[im.shape[1]-1,im.shape[0]-1]).astype(int);rgb=im[ij[:,1],ij[:,0]]
  capij=(uv*[im.shape[1]-1,im.shape[0]-1]).astype(int);caprgb=im[capij[:,1],capij[:,0]]
  def lin(q):return np.where(q<=.04045,q/12.92,((q+.055)/1.055)**2.4)
  for i,vi in enumerate(loop):
   vv=rgb[iv[cand]==vi];c=np.median(vv,axis=0)
   colors[i]=np.clip(lin(c)/np.maximum(.1,lin(caprgb[i])),0,1)
  # Blend source-edge sampled color into smooth oral-to-feather interior.
  tint=colors[:len(rows)][closest]
  colors=colors*(1-mix[:,None])+tint*mix[:,None]
 elif kind==1:
  uv=np.zeros((len(pos),2))
  lower=1-smooth(.675,.700,pos[:,1]);mouth=np.array([.19,.034,.042]);lip=np.array([.34,.076,.052]);colors=mouth*(1-lower[:,None])+lip*lower[:,None]
 else:
  uv=np.zeros((len(pos),2))
  lower=smooth(.65,.72,pos[:,1]);tip=np.array([.47,.105,.14]);root=np.array([.25,.04,.06]);colors=tip*(1-lower[:,None])+root*lower[:,None]
 ji,ww=pure_weights(len(pos),[head,jaw,tj][kind])
 qa={'POSITION':append(att['POSITION'],pos),'NORMAL':append(att['NORMAL'],nn.astype('<f4')),'TEXCOORD_0':append(att['TEXCOORD_0'],uv.astype('<f4')),'JOINTS_0':append(att['JOINTS_0'],ji),'WEIGHTS_0':append(att['WEIGHTS_0'],ww),'COLOR_0':append(att['NORMAL'],colors.astype('<f4'))}
 print('part',kind,'cap faces',len(faces),'closed contour',len(loop),'exterior',sum(mask))
 q={'attributes':qa,'indices':append(pr['indices'],faces.reshape(-1,1).astype(T.dtype)),'material':len(d['materials'])-3+kind}
 if kind==1:q['targets']=[close_target(pos,nn)]
 return q
d['meshes'][0]['primitives']=[exterior(masks[0],0),closure(masks[0],0)]
for kind,nm in [(1,'WalterLowerBill'),(2,'WalterTongue')]:
 idx=len(d['meshes']);d['meshes'].append({'name':nm,'primitives':[exterior(masks[kind],kind),closure(masks[kind],kind)]})
 if kind==1:d['meshes'][-1].update({'weights':[0.0],'extras':{'targetNames':['WalterCloseBill']}})
 ni=len(d['nodes']);d['nodes'].append({'mesh':idx,'name':nm,'skin':0});d['nodes'][17]['children'].append(ni)
while len(data)%4:data.append(0)
assert bytes(data[:len(orig)])==orig;d['buffers'][0]['byteLength']=len(data)
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
final=struct.pack('<4sII',b'glTF',2,28+len(js)+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(final);print('FINAL',sha(final))
