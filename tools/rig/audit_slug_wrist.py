from rig_slug import *
from scipy.spatial.transform import Rotation
from repair_slug_wrist import hand_partition
from collections import defaultdict
from pathlib import Path
import sys

old,new=sys.argv[1:3]
def state(path):
 d,b=read_glb(path);p=d['meshes'][0]['primitives'][0];a=p['attributes'];P=read_accessor(d,b,a['POSITION']);F=read_accessor(d,b,p['indices']).reshape(-1,3);j=read_accessor(d,b,a['JOINTS_0']);w=read_accessor(d,b,a['WEIGHTS_0'])
 names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
 A={k:read_accessor(d,b,v) for k,v in a.items()}
 return d,b,P,F,j,w,names,A
o=state(old);n=state(new)
for k in ('POSITION','NORMAL','TEXCOORD_0'):assert np.array_equal(o[-1][k],n[-1][k])
assert np.array_equal(o[3],n[3])
assert o[0]['skins']==n[0]['skins'] and o[0]['nodes']==n[0]['nodes']
for img in o[0]['images']:
 v=o[0]['bufferViews'][img['bufferView']]; off=v.get('byteOffset',0);ln=v['byteLength'];assert o[1][off:off+ln]==n[1][off:off+ln]
d,b,P,F,j,w,names,A=n;hand,body,contact,Q,inv=hand_partition(P,F,rgb_for_uv(d,b,A['TEXCOORD_0']))
E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1);E=np.unique(E,axis=0)
i,k=E.T;L=np.linalg.norm(P[i]-P[k],axis=1);ok=L>.0002
m=(hand[i]|hand[k])&ok
# calculate normalized LBS from actual inverse bind and hierarchy.
B=d['skins'][0]
inv_bind=read_accessor(d,b,B['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
nodes=B['joints']; parents={i:p for p,nd in enumerate(d['nodes']) for i in nd.get('children',[])}
def deform(j,w,rot):
 M=[]
 for i,node in enumerate(nodes):
  name=names[i];mat=np.eye(4);mat[:3,3]=d['nodes'][node]['translation']
  if name in rot:
   mat[:3,:3]=Rotation.from_rotvec(rot[name]).as_matrix()
  pa=parents.get(node,-1);M.append(M[nodes.index(pa)]@mat if pa in nodes else mat)
 M=np.array(M)@inv_bind
 return np.einsum('nkj,nk->nj',np.einsum('nkij,nj->nki',M[j],np.c_[P,np.ones(len(P))])[:,:,:3],w)
for a in [-.18,-.35,-.50,-.70]:
 rot={'shoulder.R':[0,0,.09],'forearm.R':[0,0,a],'hand.R':[.05,0,0]}
 for tag,data in [('old',o),('new',n)]:
  de=deform(data[4],data[5],rot);ratio=np.linalg.norm(de[i]-de[k],axis=1)/np.maximum(L,1e-9);v=ratio[m];print(a,tag,'contact arm edges',len(v),'max',round(v.max(),3),'p99',round(np.quantile(v,.99),3),'>1.6',sum(v>1.6))
  if tag=='new':
   assert v.max()<1.12 and not np.any(v>1.6)
   for c in contact:
    u=(inv==c)&hand;v=(inv==c)&body;delta=np.linalg.norm(de[u].mean(0)-de[v].mean(0));drift=np.max(np.linalg.norm(de[v]-P[v],axis=1));print('  separate edge',delta,'body movement',drift);assert delta>.02 and drift<.00001

# At the full .70-radian pose inspect the lower belt independently.
x,y,z=P.T; belt=(x>-.035)&(x<.135)&(y>.285)&(y<.40)&(z>.06)&(~hand)
de=deform(j,w,{'shoulder.R':[0,0,.09],'forearm.R':[0,0,-.70],'hand.R':[.05,0,0]});ratio=np.linalg.norm(de[i]-de[k],axis=1)/np.maximum(L,1e-9); belt_edges=ratio[(belt[i]|belt[k])&ok];delt=np.linalg.norm(de-P,axis=1);print('belt max',belt_edges.max(),'belt displacement',delt[belt].max());assert belt_edges.max()<1.12 and delt[belt].max()<.001
region=(x>-.045)&(y>.23)&(y<.64)&(z>.02);m=ok&(region[i]|region[k]);print('wider shoulder/arm region remaining >1.6',sum(ratio[m]>1.6),'p99',np.quantile(ratio[m],.99));assert np.quantile(ratio[m],.99)<1.4
print('SOURCE WRIST CONTACT PASS')
