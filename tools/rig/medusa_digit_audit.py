from rig_slug import *
from scipy.spatial.transform import Rotation
import sys
src,dst=sys.argv[1:3]
a,b=read_glb(src);d,c=read_glb(dst);old=a['meshes'][0]['primitives'][0];p=d['meshes'][0]['primitives'][0];A=p['attributes']
for name in ['POSITION','NORMAL','TEXCOORD_0']:assert np.array_equal(read_accessor(a,b,old['attributes'][name]),read_accessor(d,c,A[name]))
assert np.array_equal(read_accessor(a,b,old['indices']),read_accessor(d,c,p['indices']))
assert b==c[:len(b)]
P=read_accessor(d,c,A['POSITION']);J=read_accessor(d,c,A['JOINTS_0']);W=read_accessor(d,c,A['WEIGHTS_0']);F=read_accessor(d,c,p['indices']).reshape(-1,3)
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];nodes=d['skins'][0]['joints'];IB=read_accessor(d,c,d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);oldIB=read_accessor(a,b,a['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);assert np.array_equal(IB[:len(oldIB)],oldIB)
G=np.linalg.inv(IB);parents={q:i for i,n in enumerate(d['nodes']) for q in n.get('children',[])}
E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1),axis=0);i,j=E.T;L=np.linalg.norm(P[i]-P[j],axis=1)
new_ids=[idx for idx,n in enumerate(names) if n.startswith('MedusaDigit')]
for idx in new_ids:
 affected=[idx]
 for k,node in enumerate(nodes):
  if parents.get(node)==nodes[idx]:affected.append(k)
 w=(W*np.isin(J,affected)).sum(1)
 assert sum(w>.05)>=5
 pivot=G[idx,:3,3];mask=(w[i]>.001)|(w[j]>.001);mask&=L>.0002
 for a_deg in [-15,15]:
  # world X curling, same axis as fitted act/fidget.
  rot=Rotation.from_rotvec(np.deg2rad(a_deg)*np.array([1,0,0])).as_matrix();Q=P+( (P-pivot)@rot.T+pivot-P)*w[:,None];R=np.linalg.norm(Q[i]-Q[j],axis=1)/np.maximum(L,1e-9);v=R[mask]
  print(names[idx],a_deg,'edges',len(v),'max',round(v.max(),4),'p99',round(np.quantile(v,.99),4),'over1.6',sum(v>1.6))
  assert v.max()<1.6 and not np.any(v>1.6)
# Simultaneously curl all roots 15 degrees and all distal hinges 8 degrees;
# ensure the snake hair, torso, face and all unrelated skin remain still.
for sign in (-1,1):
 poses=[]
 for k,node in enumerate(nodes):
  pnode=parents.get(node);parent_index=nodes.index(pnode) if pnode in nodes else -1
  local=np.linalg.inv(G[parent_index])@G[k] if parent_index>=0 else G[k].copy()
  if k in new_ids:
   ang=sign*(8 if names[k].endswith('.Tip') else 15)
   local[:3,:3]=local[:3,:3]@Rotation.from_rotvec(np.deg2rad(ang)*np.array([1,0,0])).as_matrix()
  poses.append(poses[parent_index]@local if parent_index>=0 else local)
 B=np.array(poses)@IB
 Q=np.einsum('nkj,nk->nj',np.einsum('nkij,nj->nki',B[J],np.c_[P,np.ones(len(P))])[:,:,:3],W)
 w=(W*np.isin(J,new_ids)).sum(1);mask=((w[i]>.0001)|(w[j]>.0001))&(L>.0002)
 ratio=np.linalg.norm(Q[i]-Q[j],axis=1)/np.maximum(L,1e-9);v=ratio[mask]
 still=np.linalg.norm(Q[w<1e-7]-P[w<1e-7],axis=1).max()
 print('all digits',sign,'max',v.max(),'p99',np.quantile(v,.99),'nonhand motion max',still)
 assert v.max()<1.6 and still<1e-5
print('MEDUSA DIGIT SOURCE QA PASS')
