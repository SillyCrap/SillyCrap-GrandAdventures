"""Append avian joints to either existing Walter rig without altering old clips.
Usage: python augment_walter.py SOURCE.glb OUT.glb
Only new joints, bind matrices and targeted weight arrays are written. The old
skeleton hierarchy, all clips, corrected web contact and original textures remain.
"""
import struct,json,sys,io
from PIL import Image
import numpy as np
from pathlib import Path
src,out=map(Path,sys.argv[1:3]);b=src.read_bytes(); jl=struct.unpack_from('<I',b,12)[0]; doc=json.loads(b[20:20+jl]);data=bytearray(b[28+jl:])
def read(i):
 a=doc['accessors'][i];bv=doc['bufferViews'][a['bufferView']];n={'VEC3':3,'VEC2':2,'SCALAR':1,'VEC4':4,'MAT4':16}[a['type']]
 return np.frombuffer(data,dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']],count=a['count']*n,offset=bv.get('byteOffset',0)+a.get('byteOffset',0)).copy().reshape(-1,n)
skin=doc['skins'][0]; nodes=doc['nodes']; prim=doc['meshes'][0]['primitives'][0]['attributes']
p=read(prim['POSITION']);x,y,z=p.T
oldj=read(prim['JOINTS_0']);oldw=read(prim['WEIGHTS_0'])
ib=read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
binds=list(ib); globals_=list(np.linalg.inv(ib)); names={nodes[n]['name']:i for i,n in enumerate(skin['joints'])}
w=np.zeros((len(p),len(names)+8))
np.add.at(w,(np.arange(len(p))[:,None],oldj),oldw)
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def attach(name,parent,at):
 pi=names[parent]; i=len(names);names[name]=i
 g=np.eye(4);g[:3,3]=at
 local=np.linalg.inv(globals_[pi])@g
 newnode=len(nodes);nodes.append({'name':name,'matrix':[float(q) for q in local.T.flatten()]})
 nodes[skin['joints'][pi]].setdefault('children',[]).append(newnode)
 skin['joints'].append(newnode);binds.append(np.linalg.inv(g));globals_.append(g)
 return i
def transfer(name,parent,a):
 a=np.clip(a,0,1); i=names[name]; pi=names[parent]
 amount=w[:,pi]*a;w[:,pi]-=amount;w[:,i]+=amount
def rigid(name,a):
 a=np.clip(a,0,1);w[:]*=(1-a)[:,None];w[:,names[name]]+=a
# Rigid upper skull/goggles. Existing aviator cap and lenses belong to the head,
# not the flippers; clean their generic skin spill without changing rest geometry.
rigid('head',smooth(.72,.78,y)*(1-smooth(.16,.22,np.abs(x))))
# Lower beak hinge sits at the mouth root, not at the lower tip. The protruding
# orange lip receives the jaw, while the hat, eyes, cheek and upper bill stay
# on the head. Tongue can curl/retract independently instead of deforming eyes.
attach('walter_jaw','head',(0,.724,.246))
jaw=smooth(.203,.245,z)*(1-smooth(.713,.735,y))*smooth(.615,.647,y)*(1-smooth(.07,.105,np.abs(x)))
rigid('walter_jaw',jaw)
attach('walter_tongue','walter_jaw',(-.018,.695,.275))
uv=read(prim['TEXCOORD_0'])
image_view=doc['bufferViews'][doc['images'][0]['bufferView']]
pixels=np.array(Image.open(io.BytesIO(bytes(data[image_view['byteOffset']:image_view['byteOffset']+image_view['byteLength']]))).convert('RGB'))
color=pixels[np.clip((uv[:,1]*(pixels.shape[0]-1)).astype(int),0,pixels.shape[0]-1),np.clip((uv[:,0]*(pixels.shape[1]-1)).astype(int),0,pixels.shape[1]-1)].astype(float)
# Select the largest connected red oral surface, not the disconnected scarf
# red or cheeks. Geometry connectivity is welded only for classification.
unique,mapping=np.unique(np.round(p,5),axis=0,return_inverse=True)
mean=np.column_stack([np.bincount(mapping,weights=color[:,i])/np.bincount(mapping) for i in range(3)])
ux,uy,uz=unique.T
candidate=(ux>-.125)&(ux<.04)&(uy>.61)&(uy<.74)&(uz>.22)&(mean[:,0]-mean[:,1]>40)&(mean[:,0]-mean[:,2]>25)&(mean[:,1]-mean[:,2]<32)
tri=read(doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
adj=[set() for _ in unique]
for tr in mapping[tri]:
 for i in range(3):
  adj[tr[i]].update(tr[k] for k in range(3) if i!=k)
unseen=set(np.where(candidate)[0]);components=[]
while unseen:
 start=unseen.pop();comp={start};stack=[start]
 while stack:
  n=stack.pop()
  for v in adj[n]:
   if v in unseen:unseen.remove(v);comp.add(v);stack.append(v)
 components.append(comp)
oral=max(components,key=len)
tongue_weights=np.zeros(len(unique))
tongue_weights[list(oral)]=1.
for n in oral:
 for v in adj[n]:
  if v not in oral and ux[v]<.024 and ux[v]>-.12 and uy[v]>.635 and uy[v]<.73 and uz[v]>.244 and mean[v,0]-mean[v,1]>22 and mean[v,1]-mean[v,2]<43:
   tongue_weights[v]=max(tongue_weights[v],.45)
rigid('walter_tongue',tongue_weights[mapping])
# True avian taper instead of a straight human-hand ending. New hinge only
# borrows weights from the forearm, preserving old shoulder/walk/flight clips.
for side,sign,zp in [('L',-1,-.035),('R',1,-.035)]:
 attach('walter_flipper_tip.'+side,'forearm.'+side,(sign*.385,.403,zp))
 a=smooth(.335,.426,x*sign)*(1-smooth(.49,.55,y))*smooth(.29,.31,y)
 transfer('walter_flipper_tip.'+side,'forearm.'+side,a)
 # Webbed feet have their actual front contact row as a single anatomical web
 # hinge, not disconnected human fingers. All original planted stance stays.
 pivot=(sign*(.18 if side=='L' else .165),.026,.025 if side=='L' else .045)
 attach('walter_web_toes.'+side,'foot.'+side,pivot)
 projection=.70*(x*sign-abs(pivot[0]))+.70*(z-pivot[2])
 a=smooth(-.01,.05,projection)*(1-smooth(.045,.076,y))*smooth(.058,.10,x*sign)
 transfer('walter_web_toes.'+side,'foot.'+side,a)
# Two cloth tail joints, attached to head/scarf only, use the existing strip
# protruding to the left of the neck; no head or wing spill.
attach('walter_scarf_tail','head',(-.175,.632,.025))
a=smooth(.18,.25,-x)*smooth(.565,.60,y)*(1-smooth(.70,.74,y))
rigid('walter_scarf_tail',a)
attach('walter_scarf_tip','walter_scarf_tail',(-.28,.653,.015))
transfer('walter_scarf_tip','walter_scarf_tail',smooth(.24,.31,-x))
idx=np.argsort(w,axis=1)[:,-4:][:,::-1]; val=np.take_along_axis(w,idx,axis=1);val/=val.sum(1,keepdims=True)
for n,i in names.items():
 if i>=len(ib):print(n,int((w[:,i]>.05).sum()),round(w[:,i].max(),3))
assert np.isfinite(val).all()
def accessor(arr,component,typ,target=None):
 while len(data)%4:data.append(0)
 start=len(data);raw=arr.tobytes();data.extend(raw);v={'buffer':0,'byteOffset':start,'byteLength':len(raw)}
 if target:v['target']=target
 doc['bufferViews'].append(v);doc['accessors'].append({'bufferView':len(doc['bufferViews'])-1,'componentType':component,'count':len(arr),'type':typ})
 return len(doc['accessors'])-1
prim['JOINTS_0']=accessor(idx.astype('<u2'),5123,'VEC4',34962);prim['WEIGHTS_0']=accessor(val.astype('<f4'),5126,'VEC4',34962)
skin['inverseBindMatrices']=accessor(np.asarray(binds,dtype='<f4').transpose(0,2,1).reshape(-1,16),5126,'MAT4')
doc['buffers'][0]['byteLength']=len(data)
js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data+=b'\0'*((-len(data))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
print('WALTER_RIG_READY',len(p),len(names),len(doc.get('animations',[])),out.stat().st_size)
