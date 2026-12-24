import numpy as np,json, pathlib
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from PIL import Image
import matplotlib;matplotlib.use('Agg')
import matplotlib.pyplot as plt
S=pathlib.Path('new-cast-source/narrator-daughter/native');G=json.load(open(S/'narrator_daughter.gltf')); B=[(S/x['uri']).read_bytes() for x in G['buffers']]
def acc(i):
 a=G['accessors'][i];v=G['bufferViews'][a['bufferView']];n={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']];dt={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']];return np.frombuffer(B[v['buffer']],dt,a['count']*n,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n).copy()
P=acc(0);N=acc(1);UV=acc(2);F=acc(3).reshape(-1,3)
_,idx,rev=np.unique(np.round(P,6),axis=0,return_index=True,return_inverse=True);V=P[idx];faces=rev[F];edges=np.unique(np.sort(np.concatenate([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1),axis=0);edges=edges[edges[:,0]!=edges[:,1]]
mat=coo_matrix((np.ones(len(edges)),(edges[:,0],edges[:,1])),shape=(len(V),len(V))).tocsr(); k,labels=connected_components(mat,directed=False)
size=np.bincount(labels); order=np.argsort(size)[::-1]
im=np.asarray(Image.open(S/'narrator_daughter_original_albedo.png').convert('RGB'))/255.; uv=UV[idx]; C=im[np.clip((uv[:,1]*im.shape[0]).astype(int),0,im.shape[0]-1),np.clip((uv[:,0]*im.shape[1]).astype(int),0,im.shape[1]-1)]
print('source',len(P),len(F),'welded',len(V),'components',k,'bounds',V.min(0),V.max(0))
for n in order[:30]:
 x=V[labels==n];print(n,len(x),np.round(x.min(0),4),np.round(x.max(0),4),np.round(x.mean(0),4))
np.savez_compressed('narrator_daughter_rig/source_data.npz',P=P,N=N,UV=UV,F=F,V=V,faces=faces,edges=edges,raw=rev,idx=idx,labels=labels,C=C)
fig,axs=plt.subplots(1,3,figsize=(18,11))
for ax,(a,b,c) in zip(axs,[(0,1,2),(2,1,0),(0,1,2)]):
 ids=np.argsort(V[:,c]);ids=ids if ax!=axs[2] else ids[::-1];ax.scatter(V[ids,a],V[ids,b],c=C[ids],s=.8);ax.set_aspect('equal');ax.set_xticks(np.arange(-.8,.81,.1));ax.set_yticks(np.arange(0,2,.1));ax.grid(alpha=.35);ax.set_title(['Front +Z','Side +X','Rear -Z'][list(axs).index(ax)])
fig.savefig('narrator_daughter_rig/source_coordinates.png',dpi=125,bbox_inches='tight')
# Hand views top/front, actual coordinate anatomy
fig,axs=plt.subplots(2,3,figsize=(16,8))
for row,s in enumerate([-1,1]):
 ids0=np.flatnonzero(s*V[:,0]>.61)
 for ax,(a,b,c) in zip(axs[row],[(0,1,2),(0,2,1),(2,1,0)]):
  ids=ids0[np.argsort(V[ids0,c])];ax.scatter(V[ids,a],V[ids,b],s=2,c=C[ids]);ax.set_aspect('equal');ax.grid(alpha=.35);ax.set_title(str(s)+f' axes {a},{b}')
fig.savefig('narrator_daughter_rig/hand_coordinates.png',dpi=150,bbox_inches='tight')
