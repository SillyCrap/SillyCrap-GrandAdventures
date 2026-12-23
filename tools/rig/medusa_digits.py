"""Fit the actual distinct Medusa finger/claw branches using the existing
welded surface graph. Preserve all old geometry, skins/animation channels
and bind matrices. Only new digit controls and their original-source
skin authority are appended; never invent a digit not in the sculpt."""
from refine_boss_rigs import MultiRig, fall, ss
from rig_slug import read_accessor
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
import sys
def augment(src,dst):
 r=MultiRig(src);p=r.parts[0];P=p['P'];I=read_accessor(r.d,r.b,p['pr']['indices']).ravel().reshape(-1,3)
 U,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=iv[I];E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(U[E[:,0]]-U[E[:,1]],axis=1);G=coo_matrix((L,(E[:,0],E[:,1])),shape=(len(U),len(U))).tocsr();G=G+G.T
 # 4 principal open branches each plus the actual short rear left branch.
 # The asymmetry is present in the owner source, not a generated extra digit.
 tips={
 'L':[(-.277772,.677937,.225549),(-.252601,.693476,.216043),(-.226496,.665402,.224351),(-.210105,.616157,.213805),(-.208749,.658827,.156932)],
 'R':[(.264893,.705298,.235324),(.219193,.685872,.247139),(.199224,.636232,.241516),(.211227,.669516,.187196)]}
 x,y,z=P.T
 for side,coords in tips.items():
  sign=-1 if side=='L' else 1
  seed=np.argmin(np.linalg.norm(U-[sign*.256,.574,.155],axis=1));pd=dijkstra(G,indices=seed)
  ids=[np.argmin(np.linalg.norm(U-np.array(v),axis=1)) for v in coords];D=dijkstra(G,indices=ids);owner=D.argmin(0);rad=D.min(0)
  # Confirm every selected end is on the actual hand, not neighboring snakes.
  assert all(.075<pd[i]<.21 for i in ids)
  has_tip=[]
  for k,i in enumerate(ids):
   near=(owner==k)&(D[k]>.029)&(D[k]<.061)&(pd>.035)&(pd<.20)&(sign*U[:,0]>.18)&(U[:,1]>.575)&(U[:,2]>.12)
   mid=(owner==k)&(D[k]>.008)&(D[k]<.035)&(pd>.045)&(pd<.21)
   if near.sum()<3:near=(owner==k)&(D[k]>.018)&(D[k]<.060)&(pd>.03)&(pd<.21)&(sign*U[:,0]>.18)
   if mid.sum()<2:mid=(owner==k)&(D[k]>.004)&(D[k]<.042)&(pd>.035)&(pd<.21)
   assert near.sum()>=3 and mid.sum()>=2,(side,k,near.sum(),mid.sum())
   base=np.median(U[near],axis=0);joint=np.median(U[mid],axis=0)
   n=f'MedusaDigit{k+1}.{side}';r.add(n,'wrist.'+side,base)
   separate=np.linalg.norm(joint-base)>.009
   if separate:r.add(n+'.Tip',n,joint)
   has_tip.append(separate)
   print(side,k+1,'base',base,'tip joint',joint if separate else 'single fitted control (fused short cross-section)','end',U[i])
  # Soft nearest-geodesic ownership only within actual reachable hand.
  # Tip authority reaches its own genuine branch; webbing is blended not torn.
  dd=D[:,iv].T;dist=pd[iv];nearest=rad[iv]
  gate=ss(.045,.082,dist)*fall(.20,.24,dist)*ss(.17,.205,sign*x)*ss(.54,.575,y)*fall(.708,.735,y)*ss(.09,.135,z)
  branch=fall(.022,.072,nearest)*gate
  score=np.exp(-np.minimum((dd/.027)**2,80.));score/=np.maximum(score.sum(1,keepdims=True),1e-18)
  p['w']*=1-branch[:,None];p['changed']|=branch>1e-6
  for k in range(len(ids)):
   n=f'MedusaDigit{k+1}.{side}';w=branch*score[:,k];tip=fall(.011,.032,dd[:,k]) if has_tip[k] else np.zeros(len(P))
   p['w'][:,r.names.index(n)]+=w*(1-tip)
   if has_tip[k]:p['w'][:,r.names.index(n+'.Tip')]+=w*tip
   r.clip(n,'fidget',[1,0,0],[0,5+2*(k%3),-3,0])
   if has_tip[k]:r.clip(n+'.Tip','fidget',[1,0,0],[0,4+1*(k%2),-2,0])
   r.clip(n,'act',[0,0,1],[0,sign*(4+k%3),-sign*3,0])
   if has_tip[k]:r.clip(n+'.Tip','act',[1,0,0],[0,5,-3,0])
 r.finish(dst)
if __name__=='__main__':augment(sys.argv[1],sys.argv[2])
