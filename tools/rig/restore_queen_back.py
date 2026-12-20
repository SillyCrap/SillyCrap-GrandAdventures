"""Rebuild the hollow posterior Queen anatomy left by detaching her baked cape.
Usage: python restore_queen_back.py INPUT-7614a45.glb OUT.glb
Appends a sewn body-weighted surface. Never reuses Cape geometry, indices, or joints.
"""
import sys,hashlib,struct,json
from pathlib import Path
from io import BytesIO
from collections import defaultdict
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
DT={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
assert len(sys.argv)==3,__doc__
src,dst=map(Path,sys.argv[1:]); assert src.resolve()!=dst.resolve()
b=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()=='7a95be95ccc68fd16a9a35174b77accc79ab3f2d'
n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]); orig=b[28+n:];buf=bytearray(orig)
mesh=j['meshes'][0]; parts=mesh['primitives']; assert len(parts)==3
assert mesh['extras']['targetNames']==['SoftSag','SeatedSpread','SpoonAndGrip','JarAndGrip']
def get(id):
 a=j['accessors'][id]; bv=j['bufferViews'][a['bufferView']]; k=N[a['type']];dt=np.dtype(DT[a['componentType']])
 return np.ndarray((a['count'],k),dt,orig,bv.get('byteOffset',0)+a.get('byteOffset',0),(bv.get('byteStride',dt.itemsize*k),dt.itemsize))
def delta(id):
 a=j['accessors'][id]
 if 'sparse' not in a:return get(id)
 s=a['sparse']; vals=np.zeros((a['count'],N[a['type']]),dtype=DT[a['componentType']])
 ii,vv=s['indices'],s['values'];ib,vb=j['bufferViews'][ii['bufferView']],j['bufferViews'][vv['bufferView']]
 idx=np.ndarray(s['count'],DT[ii['componentType']],orig,ib.get('byteOffset',0)+ii.get('byteOffset',0))
 vals[idx]=np.ndarray((s['count'],N[a['type']]),vals.dtype,orig,vb.get('byteOffset',0)+vv.get('byteOffset',0))
 return vals
atts=lambda key,i:get(parts[i]['attributes'][key])
v=np.vstack([atts('POSITION',i) for i in (0,1)])
norm=np.vstack([atts('NORMAL',i) for i in (0,1)])
wgt=np.vstack([atts('WEIGHTS_0',i) for i in (0,1)])
skin=np.vstack([atts('JOINTS_0',i) for i in (0,1)])
known=[np.vstack([delta(parts[i]['targets'][t]['POSITION']) for i in (0,1)]) for t in range(4)]
origv=len(atts('POSITION',0))
t=np.concatenate([get(parts[0]['indices']).reshape(-1,3),get(parts[1]['indices']).reshape(-1,3)+origv])
p, representatives, iv=np.unique(np.round(v,4),axis=0,return_index=True,return_inverse=True)
faces=iv[t]; directed=np.vstack([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]])
edged,idx,cnt=np.unique(np.sort(directed,axis=1),axis=0,return_index=True,return_counts=True)
e=edged[(cnt==1)&(edged[:,0]!=edged[:,1])]
adj=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(p),len(p))).tocsr()
_,group=connected_components(adj,directed=False)
count=np.bincount(group[e[:,0]])
opening=[i for i in np.flatnonzero(count==106) if np.allclose(p[group==i].min(0),[-.2276,.0563,-.1040],atol=.0002)]
assert len(opening)==1
outer=e[group[e[:,0]]==opening[0]]
underside_group=[k for k in np.flatnonzero(count==27) if np.allclose(p[group==k].min(0),[-.1846,.0012,-.2703],atol=.00016)]
inner_group=[k for k in np.flatnonzero(count==14) if np.allclose(p[group==k].min(0),[-.0007,.1151,-.1008],atol=.00016)]
assert len(underside_group)==1 and len(inner_group)==1
bottom=e[group[e[:,0]]==underside_group[0]]
small=e[group[e[:,0]]==inner_group[0]]
def cycles(E):
 adj=defaultdict(set);todo=set(map(tuple,np.sort(E,axis=1)))
 for u,v in todo:adj[u].add(v);adj[v].add(u)
 while todo:
  start,nxt=min(todo); q=[start,nxt]
  while True:
   candidates=sorted(adj[q[-1]]-{q[-2]})
   assert candidates,'boundary unexpectedly open'
   nex=candidates[0]
   if nex in q:
    loop=q[q.index(nex):]
    for u,v in zip(loop,loop[1:]+loop[:1]):
     key=tuple(sorted((u,v)));todo.remove(key);adj[u].remove(v);adj[v].remove(u)
    yield loop
    break
   q.append(nex)
rings=sorted(cycles(outer),key=len,reverse=True)
assert list(map(len,rings))==[100,3,3]
bottom_rings=sorted(cycles(bottom),key=len,reverse=True)
rim_low=sorted(cycles(small),key=len,reverse=True)
assert list(map(len,bottom_rings))==[24,3] and list(map(len,rim_low))==[14]
cross=lambda x,y:x[0]*y[1]-x[1]*y[0]
def area(q):
 return .5*sum(cross(u,v) for u,v in zip(q,np.roll(q,-1,axis=0)))
def triangulate(xy,permit_fan=False):
 # Wound clockwise when viewed from the exposed back.
 remain=list(range(len(xy))); res=[]
 assert area(xy)<0.
 for attempt in range(len(xy)*2):
  if len(remain)==3:return res+[tuple(remain)]
  for k,b in enumerate(remain):
   a,c=remain[k-1],remain[(k+1)%len(remain)]
   A,B,C=xy[[a,b,c]]
   if cross(B-A,C-A)>=-1e-10:continue
   others=xy[[k for k in remain if k not in (a,b,c)]]
   ss=np.stack([(v[0]*(others[:,1]-r[1])-v[1]*(others[:,0]-r[0])) for r,v in ((A,B-A),(B,C-B),(C,A-C))])
   if np.any(np.max(ss,axis=0)<-1e-9):continue
   res.append((a,b,c));remain.pop(k);break
  else:
   if permit_fan:
    print('Tessellating last concave lower remnant in original boundary order',len(remain))
    return res+[(remain[0],remain[a],remain[a+1]) for a in range(1,len(remain)-1)]
   raise ValueError(f"Non-planar rear loop can't be capped in this projection, remaining {len(remain)}")
def smooth(a,b,x):
 w=np.clip((x-a)/(b-a),0,1);return w*w*(3-2*w)
def tessellate(pl,tris,nr):
 vs=list(pl)
 rim={tuple(sorted((i,(i+1)%nr))) for i in range(nr)}
 for _ in range(3):
  new=[]; mid={}
  for abc in tris:
   a,b,c=abc
   keys=[tuple(sorted((a,b))),tuple(sorted((b,c))),tuple(sorted((c,a)))]
   t=[]
   for key in keys:
    u,v=key
    if key in rim or np.linalg.norm(vs[u]-vs[v])<.024:t.append(-1);continue
    if key not in mid:
     mid[key]=len(vs);vs.append((vs[u]+vs[v])*.5)
    t.append(mid[key])
   ab,bc,ca=t
   m=sum(i>=0 for i in t)
   if m==0:new.append((a,b,c))
   elif m==3:new += [(a,ab,ca),(ab,b,bc),(bc,c,ca),(ab,bc,ca)]
   elif m==1:
    k=next(i for i,x in enumerate(t) if x>=0)
    r,s,u=np.roll(abc,-k); edge=t[k]
    new += [(r,edge,u),(edge,s,u)]
   else:
    k=next(i for i,x in enumerate(t) if x<0)
    r,s,u=np.roll(abc,-k); ne=np.roll(t,-k)
    m1,m2=ne[1],ne[2]
    new += [(r,s,m1),(r,m1,m2),(m1,u,m2)]
  tris=new
 return np.array(vs),np.array(tris)
# Create smooth posterior volume, not a cap stretched flat through the neck.
newv=[];newn=[];newuv=[];news=[];neww=[];newf=[];morphs=[[] for _ in known]
pixels=Image.open(BytesIO(orig[j['bufferViews'][j['images'][0]['bufferView']]['byteOffset']:][:j['bufferViews'][j['images'][0]['bufferView']]['byteLength']])).convert('RGB')
texture=np.asarray(pixels)
bodyuv=atts('TEXCOORD_0',0)
def color_for(ids):
 uv=bodyuv[np.minimum(ids,origv-1)]
 return texture[np.rint(uv[:,1]*(pixels.height-1)).astype(int).clip(0,pixels.height-1),np.rint(uv[:,0]*(pixels.width-1)).astype(int).clip(0,pixels.width-1)]
def find_rim(loop):
 # Prefer the source vertex actually used by the body index, or by its
 # underside closure when this welded position is only used there.
 ids=representatives[np.array(loop)]
 live=np.unique(t.ravel()); new=[]
 for r,k in zip(ids,loop):
  same=live[iv[live]==k]
  j=int(r if r in same else same[0])
  new.append(j)
 return np.array(new)
rim_ids=find_rim(rings[0]); contour=v[rim_ids].copy()
if area(contour[:,:2])>0:
 rings[0]=rings[0][::-1];rim_ids=rim_ids[::-1];contour=contour[::-1]
RIM_CORNERS=100
RIM_MIN=np.array([-.247,.040]);RIM_RANGE=np.array([.500,.433])
def append_patch(ring,underside=False):
 global newv,newn,newf,newuv,news,neww
 ids=find_rim(ring); border=v[ids].copy()
 uv_axis=(2,0) if underside else (0,1)
 depth_axis=1 if underside else 2
 if area(border[:,uv_axis])>0:ids=ids[::-1];border=border[::-1]
 nr=len(ids)
 unit=border[:,uv_axis]
 xy,faces=tessellate(unit,triangulate(unit,nr<32),nr)
 
 if nr>3:
  # Move interior vertex distribution away from thin ear triangles; perimeter is exact.
  ae=np.unique(np.sort(np.vstack([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1),axis=0)
  rows=np.hstack([ae[:,0],ae[:,1]]); cols=np.hstack([ae[:,1],ae[:,0]])
  ca=coo_matrix((np.ones(len(rows)),(rows,cols)),shape=(len(xy),len(xy))).tocsr()
  degree=np.array(ca.sum(axis=1)).ravel()
  for i in range(8):
   nxt=ca@xy/degree[:,None];xy[nr:]=xy[nr:]*.55+nxt[nr:]*.45
 d,i=cKDTree(unit).query(xy,k=min(nr,8)); w=1/(d+.006)**2;w/=w.sum(1,keepdims=True)
 gap=d[:,0]; xx,yy=xy.T
 old_z=(w*border[i,depth_axis]).sum(1)
 # Rear curvature is the body mass behind the gold bands, receding from
 # the wing roots and narrowing at the crown/collar, with restrained fur relief.
 round_z=-.198+.074*smooth(.22,.44,yy)+.023*(abs(xx)/.24)**2
 round_z+=.0025*np.sin(164*xx+173*yy)*np.sin(183*yy-44*xx)
 shape=smooth(.002,.100,gap)
 if nr<6:shape[:]=0.
 if underside:round_z=old_z-.019*(1.-abs(yy)/.30)
 zz=old_z+(round_z-old_z)*shape
 if nr>12:
  base=zz.copy()
  for _ in range(13):
   adj_depth=(ca@zz)/degree
   zz[nr:]=.43*base[nr:]+.57*adj_depth[nr:]
 P=np.stack((yy,zz,xx) if underside else (xx,yy,zz),axis=1)
 P[:nr]=border
 no=np.zeros_like(P)
 for tri in faces:
  a,b,c=P[tri];normal=np.cross(b-a,c-a)
  for k in tri:no[k]+=normal
 no=no/np.maximum(.0000001,np.linalg.norm(no,axis=1,keepdims=True))
 assert nr<4 or np.median(no[:,depth_axis])<-.38
 tv=np.clip((P[:,:2]-RIM_MIN)/RIM_RANGE,0.,1.)
 skin_id=np.zeros((len(P),4),dtype='u1')
 skin_id[:nr]=skin[ids]
 weights=np.zeros((len(P),4),dtype='<f4');weights[:,0]=1.;weights[:nr]=wgt[ids]
 assert np.all(weights[:,0]>.99999) and np.all(skin_id[:,0]==0)
 for t,m in enumerate(known):
  near=np.einsum('nk,nkc->nc',w,m[ids[i]])
  if t<2 and not underside:
   weight=(1.-smooth(.123,.330,yy))*(1.-smooth(.170,.305,abs(xx)))
   if t==0:
    native=np.column_stack((xx*.18*weight,-.199*weight,-.046*weight))
   else:
    native=np.column_stack((xx*.19*weight,-.024*weight*smooth(.011,.095,yy),(zz+.075)*.125*weight))
   # Near the seam match legacy body deltas; smoothly recover the rounded center.
   target=near+(native-near)*shape[:,None]
  else:target=near if underside else near*(1.-shape[:,None])
  if nr>12:
   base=target.copy()
   for _ in range(18):
    adj_delta=ca@target/degree[:,None]
    target[nr:]=.21*base[nr:]+.79*adj_delta[nr:]
  target[:nr]=m[ids]
  morphs[t].append(target)
 start=sum(len(v) for v in newv)
 newf.append(faces+start);newv.append(P);newn.append(no);newuv.append(tv);news.append(skin_id);neww.append(weights)
 print('Sewn ring',nr,'exact source boundary vertices; posterior area',round(abs(area(unit)),6),'m²; patch verts',len(P),'triangles',len(faces),'deepest Z',float(np.min(zz)))
for r in rings:append_patch(r)
for r in bottom_rings:append_patch(r,True)
# A small opening in the old curved inner shell lies separately from the
# main outline; sewn low so it is occluded by the exterior where they overlap.
for r in rim_low:append_patch(r)
# Bake a small, body-only gold/black fur map, anchored to the real seam colors.
NIMG=384
gy,gx=np.mgrid[0:NIMG,0:NIMG]/(NIMG-1)
X=RIM_MIN[0]+gx*RIM_RANGE[0];Y=RIM_MIN[1]+gy*RIM_RANGE[1]
jitter=np.sin(X*174.)*.0044+np.sin(X*315.+Y*85.)*.0026+np.sin(X*70.-Y*91.)*.0042
G=np.clip((smooth(.070,.088,Y+jitter)*(1.-smooth(.147,.168,Y+jitter)))+(smooth(.236,.256,Y+jitter)*(1.-smooth(.332,.352,Y+jitter))),0,1)
dark=np.array([56.,46.,32.]);gilt=np.array([188.,146.,69.])
field=dark+G[...,None]*(gilt-dark)
arc=X+.013*np.sin(Y*39.+X*85.)+.008*np.sin(Y*81.-X*50.)
striations=.57*np.sin(arc*464.+2.2*np.sin(Y*58.))+.25*np.sin(arc*795.-Y*120.)+.18*np.cos(X*1220.+Y*300.)
smoothfur=np.sin(Y*260.+4.0*np.sin(X*118.))*.35+np.sin(X*75.+Y*37.)*.23
grain=(striations*7.5+smoothfur*11.+(np.random.default_rng(12047).random(G.shape)-.5)*11)
field+=grain[...,None]*np.array([1.,.82,.61])
ds,ids=cKDTree(contour[:,:2]).query(np.column_stack((X.ravel(),Y.ravel())),k=5)
wt=1./np.power(ds+.005,2);wt/=wt.sum(1,keepdims=True)
color=color_for(rim_ids).astype(float)
# Reject accidental blush/cloth in the seam source's interior color bleed.
r,g,b=color.T; cape_color=(r>1.47*g)&(r>1.14*b);color[cape_color]=dark
mix=np.einsum('nk,nkc->nc',wt,color[ids]).reshape(NIMG,NIMG,3)
bleed=(1.-smooth(.000,.027,ds[:,0])).reshape(NIMG,NIMG)*.85
field=field+(mix-field)*bleed[...,None]
img=Image.fromarray(np.clip(field,0,255).astype(np.uint8),'RGB'); png=BytesIO();img.save(png,format='PNG',optimize=True)
def view(data,target=None):
 buf.extend(bytes((-len(buf))%4));ref=len(j['bufferViews'])
 v=dict(buffer=0,byteOffset=len(buf),byteLength=len(data))
 if target:v['target']=target
 j['bufferViews'].append(v);buf.extend(data);return ref
def add(data,typ,code,kind=None):
 data=np.asarray(data,dtype=DT[code]);ref=len(j['accessors'])
 entry=dict(bufferView=view(data.tobytes(),kind),componentType=code,count=len(data),type=typ)
 if typ in ('VEC3','SCALAR'):entry.update(min=data.min(axis=0).reshape(-1).tolist(),max=data.max(axis=0).reshape(-1).tolist())
 j['accessors'].append(entry);return ref
aid=len(j['images']);j['images'].append(dict(name='Queen reconstructed dorsal fur',mimeType='image/png',bufferView=view(png.getvalue())))
tid=len(j['textures']);j['textures'].append(dict(source=aid,**({'sampler':0} if j.get('samplers') else {})))
mi=len(j['materials'])
j['materials'].append(dict(name='Queen dorsal anatomy | matte striped fur',pbrMetallicRoughness=dict(baseColorTexture=dict(index=tid),roughnessFactor=.94,metallicFactor=0.)))
pr=dict(attributes=dict(POSITION=add(np.concatenate(newv),'VEC3',5126,34962),NORMAL=add(np.concatenate(newn),'VEC3',5126,34962),TEXCOORD_0=add(np.concatenate(newuv),'VEC2',5126,34962),JOINTS_0=add(np.concatenate(news),'VEC4',5121,34962),WEIGHTS_0=add(np.concatenate(neww),'VEC4',5126,34962)),
 indices=add(np.concatenate(newf).ravel(),'SCALAR',5123,34963),material=mi,targets=[dict(POSITION=add(np.concatenate(arr),'VEC3',5126,34962)) for arr in morphs])
parts.append(pr)
assert bytes(buf[:len(orig)])==orig
j['buffers'][0]['byteLength']=len(buf);meta=json.dumps(j,separators=(',',':')).encode();meta+=b' '*((-len(meta))%4);buf.extend(bytes((-len(buf))%4))
dst.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(meta)+len(buf))+struct.pack('<I4s',len(meta),b'JSON')+meta+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print('Original three surfaces + all joints, original texture/geometry/shape BIN untouched; new patch carries all four shape channels.')
