"""Separate Super Slug's wrist from the belt at two coincident, non-manifold vertices.
The original hand and belt each already have two closed faces along that edge;
all positions, triangles, normal and UV data remain untouched. Segment the
authored contact via a graph cut on the exact source topology.
"""
from rig_slug import *
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import maximum_flow,breadth_first_order
import sys

def hand_partition(P,F,colors):
 Q,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);T=inv[F];C=Q[T].mean(1);fc=colors[F].mean(1)
 nbr=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]],axis=0);nbr.sort(axis=1);fi=np.tile(np.arange(len(T)),3)
 sort=np.lexsort((nbr[:,1],nbr[:,0]));nb=nbr[sort];ii=fi[sort]
 ok=(nb[1:]==nb[:-1]).all(1)&(ii[1:]!=ii[:-1]);edge=nb[:-1][ok];i,j=ii[:-1][ok],ii[1:][ok];L=np.linalg.norm(Q[edge[:,1]]-Q[edge[:,0]],axis=1)
 x,y,z=C.T;radial=np.sqrt(((x+.105)/.164)**2+((z-.10)/.19)**2)
 region=(x>-.015)&(x<.255)&(y>.275)&(y<.405)&(z>.125)
 body=(~region)|(radial<.96);arm=region&((radial>1.135)|((x>.145)&(y<.405)))
 s=np.zeros(len(T),dtype=int);t=s.copy();s[arm]=100000;t[body]=100000;u=(~body)&(~arm)
 s[u]=(np.clip(radial[u]-1.04,0,.11)*100).astype(int)
 t[u]=(np.clip(1.04-radial[u],0,.11)*100).astype(int)
 cost=np.clip((L*50000*(.6+.4*np.exp(-25*np.linalg.norm(fc[i]-fc[j],axis=1)))).astype(int),1,2000)
 n=len(T);idx=np.arange(n);cap=coo_matrix((np.r_[cost,cost,s,t],(np.r_[i,j,np.full(n,n),idx],np.r_[j,i,idx,np.full(n,n+1)])),shape=(n+2,n+2)).tocsr()
 flow=maximum_flow(cap,n,n+1).flow;res=cap-flow;res.data[res.data<=0]=0;res.eliminate_zeros()
 bfs=breadth_first_order(res,n,directed=True,return_predecessors=False);lab=np.zeros(n+2,dtype=bool);lab[bfs]=True;lab=lab[:n]
 hand=np.zeros(len(P),bool);hand[np.unique(F[lab])]=True
 body_v=np.zeros(len(P),bool);body_v[np.unique(F[~lab])]=True
 contact=np.intersect1d(np.unique(T[lab]),np.unique(T[~lab]));contact=contact[Q[contact,1]<.395]
 assert len(contact)==2,('unexpected welded contact',Q[contact])
 # Each of the two surfaces is independently closed along the doubled edge.
 for face_side in (lab,~lab):
  E=np.sort(np.concatenate([T[face_side][:,[0,1]],T[face_side][:,[1,2]],T[face_side][:,[2,0]]]),axis=1)
  assert np.sum((E==np.sort(contact)).all(1))==2
 assert not np.any(hand&body_v&(P[:,1]<.395))
 return hand,body_v,contact,Q,inv

def patch(src,dst):
 d,b=read_glb(src);p=d['meshes'][0]['primitives'][0];a=p['attributes']
 P=read_accessor(d,b,a['POSITION']);uv=read_accessor(d,b,a['TEXCOORD_0']);F=read_accessor(d,b,p['indices']).reshape(-1,3)
 J=read_accessor(d,b,a['JOINTS_0']);w=read_accessor(d,b,a['WEIGHTS_0']);names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];ids={x:i for i,x in enumerate(names)}
 hands,body,contact,Q,inv=hand_partition(P,F,rgb_for_uv(d,b,uv))
 x,y,z=P.T
 W=np.zeros((len(P),len(names)),np.float32);np.put_along_axis(W,J,w,axis=1)
 orig=W.copy()
 # Rigid lower palm follows forearm flex; thumb/fingers retain local articulation.
 # Gradual wrist partition leaves every shared upper-forearm boundary unchanged.
 h=(1-ss(.367,.394,y))*hands
 target=np.zeros_like(W)
 thumb=ss(.350,.375,y)*ss(.235,.26,z)*(1-ss(.09,.12,x))
 digits=(1-ss(.052,.085,x))*(1-ss(.335,.352,y))
 wrist=ss(.093,.142,x)*ss(.337,.386,y)
 target[:,ids['thumb.R']]=thumb*.45
 target[:,ids['fingers.R']]=digits*.66
 target[:,ids['forearm.R']]=wrist*.75
 target[:,ids['hand.R']]=1-target.sum(1)
 assert target.min()>-1e-6
 blend(W,target,h)
 # Torso-side contact is the original solid gold belt, not knuckle.
 bodybelt=body&(~hands)
 # A broader torso patch also removes leaked arm influence from the
 # gold side band and from the skin immediately under it.
 belt=bodybelt*ss(.235,.27,y)*(1-ss(.414,.454,y))*(1-ss(.075,.105,x))*ss(.025,.065,z)*ss(-.045,.005,x)
 target=np.zeros_like(W)
 target[:,ids['spine']]=ss(.377,.444,y)
 target[:,ids['thigh.R']]=1-ss(.233,.285,y)
 target[:,ids['pelvis']]=1-target.sum(1)
 blend(W,target,belt)
 # The original spatial weights also leaked the right forearm into
 # front ribs and distant red cape. Transfer only the off-anatomy arm
 # influences to spine/chest or cape; preserve other existing influences.
 arm_ids=[ids[a] for a in ('forearm.R','hand.R','thumb.R','fingers.R')]
 rib=bodybelt*ss(.394,.430,y)*(1-ss(.570,.607,y))*(1-ss(.082,.127,x))*ss(-.02,.005,x)*ss(.055,.115,z)
 rgb=rgb_for_uv(d,b,uv)
 cape=bodybelt*ss(.24,.32,x)*ss(.065,.18,rgb[:,0]-rgb[:,1])*ss(.06,.17,rgb[:,0]-rgb[:,2])*(1-ss(.58,.67,y))
 for mask,pair,fac in ((rib,('spine','chest'),ss(.43,.52,y)),(cape,('capeHem.R','cape.R'),ss(.29,.59,y))):
  removed=W[:,arm_ids]*mask[:,None]
  W[:,arm_ids]-=removed
  amount=removed.sum(1)
  W[:,ids[pair[0]]]+=amount*(1-fac)
  W[:,ids[pair[1]]]+=amount*fac
 # Upper arm does not bend at the elbow. The slowly varying axial
 # transition removes distal influence above the measured elbow (y=.441).
 humerus=bodybelt*ss(.412,.516,y)*ss(.071,.130,x)*(1-ss(.265,.320,x))*ss(.025,.095,z)*(1-ss(.596,.632,y))
 removed=W[:,arm_ids]*humerus[:,None]
 W[:,arm_ids]-=removed
 W[:,ids['upperarm.R']]+=removed.sum(1)
 # Weld true UV seams together but keep the two distinct closed surfaces at
 # their coincident contact edge independent. Their input indexed topology
 # and vertex positions are unchanged; only skin ownership is separated.
 group=inv.copy();isolated=np.isin(inv,contact)&hands;group[isolated]+=len(Q)
 _,group=np.unique(group,return_inverse=True);count=np.bincount(group)
 S=np.zeros((len(count),len(names)),dtype=np.float32);np.add.at(S,group,W);W=S[group]/count[group,None]
 # preserve unrelated rows bit-for-bit, not average again
 change=(h>0)|(belt>0)|(rib>0)|(cape>0)|(humerus>0)|np.isin(inv,contact)
 affected=np.isin(inv,np.unique(inv[change]))
 ix=np.argsort(W,axis=1)[:,-4:][:,::-1];vals=np.take_along_axis(W,ix,axis=1);vals/=vals.sum(1,keepdims=True)
 J[affected]=ix[affected];w[affected]=vals[affected]
 assert np.max(abs(w.sum(1)-1))<1e-5
 # preserve source buffers and unchanged bytes exactly; existing accessors are contiguous.
 for k,arr in [('JOINTS_0',J),('WEIGHTS_0',w)]:
  ac=d['accessors'][a[k]];v=d['bufferViews'][ac['bufferView']];off=v.get('byteOffset',0)+ac.get('byteOffset',0);assert v.get('byteStride',arr.dtype.itemsize*4)==arr.dtype.itemsize*4
  b[off:off+arr.nbytes]=arr.tobytes()
 save_glb(dst,d,b)
 print('affected rows',int(affected.sum()),'separate palm/waist edge endpoints',Q[contact], 'rigid hand core',sum((h>.99)&(w[:,0]>.95)), 'original vertex count',len(P))
if __name__=='__main__':patch(sys.argv[1],sys.argv[2])
