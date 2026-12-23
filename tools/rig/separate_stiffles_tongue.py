#!/usr/bin/env python3
"""Extract the real drooping tongue from Stiffles' source skin, close the
original torn tip, and restore the covered jaw floor. Cut only the welded
tongue neighborhood and keep its zero-tongue-influence mouth root seam.
No geometry/texture replacements on the original exterior. Usage: in out.
"""
import struct,json,hashlib,sys,copy,io
import numpy as np
from pathlib import Path
from collections import Counter
from scipy.interpolate import griddata
from PIL import Image
src,out=map(Path,sys.argv[1:3]); raw=src.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='e372feb198cfd53718d084f5de3d5e63d6763c4d'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];buf=bytearray(orig)
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 assert 'sparse' not in a and 'normalized' not in a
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
pr=copy.deepcopy(d['meshes'][0]['primitives'][0]);at=pr['attributes'];P,N,U,J,W=[get(at[k]).copy() for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']];I=get(pr['indices']).reshape(-1,3)
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];tn=[names.index(t) for t in ('tongue','tongue_2','tongue_3')]
p,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=inv[I];own=(W*np.isin(J,tn)).sum(1);wo=np.zeros(len(p));np.maximum.at(wo,inv,own);sel=wo[F].max(1)>1e-6;assert sel.sum()==292
# Only exterior tip vertices have the erroneous jaw authority; weight smoothly
# into the existing tongue tip control. Do not change unrelated body or root.
factor=np.clip((-P[:,1]-.105)/.045,0,1);factor=factor*factor*(3-2*factor);factor*=np.isin(inv,np.unique(F[sel])) & (P[:,2]>.77)
oldJ=J.copy();oldW=W.copy()
weights=np.zeros((len(P),len(names)));np.add.at(weights,(np.arange(len(P))[:,None],J),W);before=weights.copy()
trans=weights[:,names.index('jaw')]*factor;weights[:,names.index('jaw')]-=trans;weights[:,tn[2]]+=trans
changed=trans>1e-7
top=np.argsort(-weights[changed],axis=1,kind='stable')[:,:4];wts=np.take_along_axis(weights[changed],top,axis=1)
assert np.max(abs(wts.sum(1)-1.))<.0001
J[changed]=top;W[changed]=wts/wts.sum(1,keepdims=True)
# Extract exact original exterior faces and their compact indexed rows.
def side(f):
 rows,ix=np.unique(f,return_inverse=True)
 return {'attributes':{'POSITION':app(P[rows], 'VEC3',5126,34962,True),'NORMAL':app(N[rows],'VEC3',5126,34962),'TEXCOORD_0':app(U[rows],'VEC2',5126,34962),'JOINTS_0':app(J[rows], 'VEC4',d['accessors'][at['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app(W[rows], 'VEC4',5126,34962)},'indices':app(ix.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':pr['material']}
body=side(I[~sel]);tongue=side(I[sel])
ec=Counter(tuple(sorted((int(a),int(b)))) for f in F[sel] for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])))
direct=[(int(a),int(b)) for f in F[sel] for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])) if ec[tuple(sorted((int(a),int(b))))]==1];nexts=dict(direct);assert len(nexts)==len(direct);unused=set(nexts);loops=[]
while unused:
 start=min(unused);a=start;loop=[]
 while a in unused:loop.append(a);unused.remove(a);a=nexts[a]
 assert a==start;loops.append(np.array(loop))
root,tip=sorted(loops,key=len,reverse=True);assert (len(root),len(tip))==(28,18) and np.max(wo[root])==0
# Original source image and stable edge colors, sampled independently from
# both sides. The added cap uses a small actual-source-color mapped texture.
im=d['images'][0];v=d['bufferViews'][im['bufferView']];img=Image.open(io.BytesIO(orig[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB');pix=np.asarray(img);rgb=pix[np.clip((U[:,1]*img.height).astype(int),0,img.height-1),np.clip((U[:,0]*img.width).astype(int),0,img.width-1)]
def cross(a,b):return a[0]*b[1]-a[1]*b[0]
def ears(xy,forbidden=set()):
 area=sum(cross(xy[i],xy[(i+1)%len(xy)]) for i in range(len(xy)));sg=np.sign(area);ids=list(range(len(xy)));tri=[]
 def inside(q,a,b,c):return min(cross(b-a,q-a)*sg,cross(c-b,q-b)*sg,cross(a-c,q-c)*sg)>=-1e-12
 while len(ids)>3:
  for k,i in enumerate(ids):
   j,l=ids[k-1],ids[(k+1)%len(ids)];a,b,c=xy[[j,i,l]]
   if tuple(sorted((j,l))) in forbidden:continue
   if cross(b-a,c-b)*sg<=1e-10:continue
   if any(inside(xy[q],a,b,c) for q in ids if q not in (j,i,l)):continue
   tri.append([j,i,l]);ids.pop(k);break
  else:raise RuntimeError('invalid non-simple cap')
 tri.append(ids);return np.array(tri,np.int32)
def cap(loop,name,reverse,body_side=False):
 # Use original loop corner positions, exact skin vectors, triangulate a simple
 # projected polygon, preserve source winding across all closure edges.
 loop=loop[::-1] if reverse else loop
 rows=np.array([np.flatnonzero(inv==k)[0] for k in loop]);pos=P[rows].copy()
 assert max(np.ptp(weights[inv==k],axis=0).max() for k in loop)<.00001
 _,_,bases=np.linalg.svd(pos-pos.mean(0),full_matrices=False);xy=(pos-pos.mean(0))@bases[:2].T;
 remain=F[~sel] if body_side else F[sel]
 existing={tuple(sorted((int(a),int(b)))) for f in remain for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0]))}
 forbidden={(a,b) for a in range(len(loop)) for b in range(a+2,len(loop)) if (b+1)%len(loop)!=a and tuple(sorted((int(loop[a]),int(loop[b])))) in existing}
 faces=ears(xy,forbidden)
 # Scale to a 128px texture with seam colors projected from actual source.
 uv=(xy-xy.min(0))/np.maximum(np.ptp(xy,axis=0),1e-8)*.9+.05
 edgecolors=[]
 for k in loop:
  r=np.flatnonzero(inv==k)
  # Body floor takes original adjacent body surface color, tongue uses selected exterior.
  support=np.unique(I[~sel] if body_side else I[sel]); rr=r[np.isin(r,support)]; rr=r if not len(rr) else rr
  edgecolors.append(np.median(rgb[rr],axis=0))
 edgecolors=np.array(edgecolors)
 yy,xx=np.mgrid[0:128,0:128];grid=np.stack([xx/127,yy/127],axis=-1)
 color=griddata(uv,edgecolors,grid,method='linear');nearest=griddata(uv,edgecolors,grid,method='nearest');color=np.where(np.isfinite(color),color,nearest)
 # Mild real tongue color grain from this source, not flat cap paint.
 grain=np.mean(pix.astype(np.float32),axis=2);crop=grain[max(0,int(U[rows[0],1]*img.height)-64):max(0,int(U[rows[0],1]*img.height)-64)+128,max(0,int(U[rows[0],0]*img.width)-64):max(0,int(U[rows[0],0]*img.width)-64)+128];grain=np.asarray(Image.fromarray(crop.astype(np.uint8)).resize((128,128)),np.float32);grain=np.clip((grain-grain.mean())*.045,-3,3)
 color=np.clip(color+grain[:,:,None],0,255).astype(np.uint8);bio=io.BytesIO();Image.fromarray(color).save(bio,format='PNG')
 d['images'].append({'name':name,'mimeType':'image/png','bufferView':view(bio.getvalue())});d['textures'].append({'source':len(d['images'])-1});mat=copy.deepcopy(d['materials'][pr['material']]);mat['name']=name;mat['pbrMetallicRoughness']={'baseColorTexture':{'index':len(d['textures'])-1},'metallicFactor':0,'roughnessFactor':.76};mat.pop('normalTexture',None);mat.pop('occlusionTexture',None);d['materials'].append(mat)
 norm=np.zeros_like(pos)
 for f in faces:
  a,b,c=pos[f];fn=np.cross(b-a,c-a);norm[f]+=fn
 norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-9)
 # tip restores missing outer surface; blend rim's existing original smooth
 # normals only when they agree with cap outward face sign.
 if name=='Stiffles - tongue tip restoration':
  current=N[rows];agree=np.sum(current*norm,axis=1)>.15;norm[agree]=norm[agree]+current[agree];norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-9)
 return {'attributes':{'POSITION':app(pos,'VEC3',5126,34962,True),'NORMAL':app(norm.astype(np.float32),'VEC3',5126,34962),'TEXCOORD_0':app(uv.astype(np.float32),'VEC2',5126,34962),'JOINTS_0':app(J[rows],'VEC4',d['accessors'][at['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app(W[rows],'VEC4',5126,34962)},'indices':app(faces.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':len(d['materials'])-1}
bc=cap(root,'Stiffles - restored oral floor',False,True);tc=cap(root,'Stiffles - tongue root',True);tipc=cap(tip,'Stiffles - tongue tip restoration',True)
d['meshes'][0]['primitives']=[body,bc];mi=len(d['meshes']);d['meshes'].append({'name':'StifflesArticulatedTongue','primitives':[tongue,tc,tipc]});ni=len(d['nodes']);d['nodes'].append({'mesh':mi,'name':'StifflesArticulatedTongue','skin':0});d['nodes'][34]['children'].append(ni)
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data=struct.pack('<III',0x46546c67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x4e4942)+buf;out.write_bytes(data);print('original tongue faces',sel.sum(),'new cap triangles',2*(len(root)-2)+len(tip)-2,'tip weight rows',changed.sum(),sha(data))
