# Evaluate source-space skinned triangles and scale unsafe gait excursions globally per clip.
import sys,pathlib,numpy as np,json
from scipy.spatial.transform import Rotation
p=pathlib.Path(sys.argv[1]); root=p.parent;d=json.load(open(p))
raw=[bytearray((root/b['uri']).read_bytes()) for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
v=a(0).astype(float);ids=a(3);w=a(4).astype(float);w/=w.sum(1,keepdims=True)
bones=d['skins'][0]['joints'];names=[d['nodes'][i]['name'] for i in bones];n=len(bones);I={b:i for i,b in enumerate(bones)};parents=np.full(n,-1);T=[];R=[];S=[]
for i,b in enumerate(bones):
 nd=d['nodes'][b];T.append(nd.get('translation',[0,0,0]));R.append(nd.get('rotation',[0,0,0,1]));S.append(nd.get('scale',[1,1,1]))
 for k in nd.get('children',[]):
  if k in I:parents[I[k]]=i
T=np.array(T);R=Rotation.from_quat(R).as_matrix();S=np.array(S)
IB=a(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
def matrices(Q,tr):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=Q*S[:,None,:];m[:,:3,3]=T;m[0,:3,3]=tr
 for i,k in enumerate(parents):
  if k>=0:m[i]=m[k]@m[i]
 return m@IB
def skin(m,sel=None):
 pp=v if sel is None else v[sel];jj=ids if sel is None else ids[sel];ww=w if sel is None else w[sel]
 return np.sum((np.einsum('vkij,vj->vki',m[jj,:3,:3],pp)+m[jj,:3,3])*ww[:,:,None],axis=1)
feet=[]
for nm in ['foot.L','foot.R']:
 sel=np.flatnonzero(ids[np.arange(len(v)),w.argmax(1)]==names.index(nm)); low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
tri=a(5).reshape(-1,3);edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);edges=edges[L>.002];L=L[L>.002]

from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from PIL import Image
from collections import Counter
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
p0=skin(matrices(R,T[0]));dom=ids[np.arange(len(v)),w.argmax(1)]
print('neutral parity',float(np.max(np.abs(p0-v))),flush=True)
# Weld exact source duplicates (UV joins), inspect topological components.
keys,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=keys.astype(float)/1e6
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]]
g=coo_matrix((np.ones(len(we)*2),(np.r_[we[:,0],we[:,1]],np.r_[we[:,1],we[:,0]])),shape=(len(P),len(P))).tocsr()
nc,comp=connected_components(g,directed=False);mass=np.bincount(comp);print('COMPONENTS',nc,sorted(mass)[-20:][::-1],flush=True)
uv=a(2);image=np.array(Image.open(root/d['images'][0]['uri']).convert('RGB'))/255
# glTF texture UV origin as exported: image top.
rgb=image[np.clip((uv[:,1]*(image.shape[0]-1)).astype(int),0,image.shape[0]-1),np.clip((uv[:,0]*(image.shape[1]-1)).astype(int),0,image.shape[1]-1)]
for name in names:
 i=names.index(name);sel=np.flatnonzero(dom==i)
 if len(sel):print('JOINT',name,len(sel),'bounds',np.round(v[sel].min(0),3),np.round(v[sel].max(0),3),flush=True)
# Native source skin hotspots at 5-degree signed cape/chest, thighs; exact endpoints, physical edge elongation and texture.
sus=['chest','cape_upper','cape_middle','thigh.L','shin.L']
rows=[];hotset=set()
for name in sus:
 ix=names.index(name);worst=np.zeros(len(edges));dmax=np.zeros(len(edges))
 for axis in range(3):
  for sign in [-1,1]:
   q=R.copy();ang=np.zeros(3);ang[axis]=sign*5;q[ix]=R[ix]@Rotation.from_euler('xyz',ang,degrees=True).as_matrix()
   pp=skin(matrices(q,T[0]));length=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1);worst=np.maximum(worst,length/L);dmax=np.maximum(dmax,length-L)
 hot=np.where(worst>1.6)[0];hotset.update(hot.tolist());print('HOT',name,len(hot),'max',worst.max(),'dist',dmax.max(),'midbounds',np.min(v[edges[hot]].mean(1),0) if len(hot) else '',np.max(v[edges[hot]].mean(1),0) if len(hot) else '',flush=True)
 for edgei in hot:
  x,y=edges[edgei];rows.append({'bone':name,'ratio':float(worst[edgei]),'delta':float(dmax[edgei]),'indices':[int(x),int(y)],'points':[v[x].tolist(),v[y].tolist()],'colors':[rgb[x].tolist(),rgb[y].tolist()],'weights':[[(names[j],float(ww)) for j,ww in zip(ids[x],w[x]) if ww>.001],[(names[j],float(ww)) for j,ww in zip(ids[y],w[y]) if ww>.001]]})
json.dump(rows,open('general_rig_structural/hot_edges.json','w'));np.savez_compressed('general_rig_structural/source_data.npz',v=v,ids=ids,w=w,edges=edges,parents=parents,T=T,R=R,S=S,IB=IB,rgb=rgb,dom=dom,comp=comp,inv=inv,names=np.array(names))
# Ortho source scatter with coordinates, draw only visible-most samples in bins for reference.
def draw(ax,mask,axes,depth,title,colors=None):
 vv=v[mask];col=rgb[mask] if colors is None else colors[mask];order=np.argsort(vv[:,depth]);ax.scatter(vv[order,axes[0]],vv[order,axes[1]],c=col[order],s=.7,linewidths=0);ax.set_aspect('equal');ax.set_title(title);ax.grid(alpha=.25)
fig,ax=plt.subplots(2,3,figsize=(15,10));m=np.ones(len(v),bool)
draw(ax[0,0],m,(0,1),2,'Front X/Y (frontmost Z)')
draw(ax[0,1],m,(2,1),0,'Side Z/Y (leftmost X)')
draw(ax[0,2],m,(0,2),1,'Top X/Z')
palette=plt.cm.tab20(np.arange(n)%20);colors=palette[dom,:3]
draw(ax[1,0],m,(0,1),2,'Dominant joint front',colors)
draw(ax[1,1],m,(2,1),0,'Dominant joint side',colors)
draw(ax[1,2],m,(0,2),1,'Dominant joint top',colors)
plt.tight_layout();plt.savefig('general_rig_structural/source_overview.png',dpi=140)
h=np.array(list(hotset));hmid=v[edges[h]].mean(1)
fig,ax=plt.subplots(1,3,figsize=(15,5))
for axis,axes,dep in [(ax[0],(0,1),2),(ax[1],(2,1),0),(ax[2],(0,2),1)]:
 draw(axis,m,axes,dep,'Hot endpoints overlay');axis.scatter(hmid[:,axes[0]],hmid[:,axes[1]],c='cyan',s=4,alpha=.9)
plt.tight_layout();plt.savefig('general_rig_structural/hot_overview.png',dpi=140)
