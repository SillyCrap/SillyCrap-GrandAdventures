"""Tailored weighted articulation for actual Medusa/Queen Bee models.
Preserves original vertex/triangle/material/UV bytes, existing bone IDs, previous
inverse binds and authored animation channels. Only new weights, joints and
new-only animation tracks are appended. Requires NumPy/SciPy/Pillow.
"""
from pathlib import Path
import argparse, numpy as np
from scipy.spatial.transform import Rotation
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from rig_slug import read_glb,save_glb,read_accessor,add_accessor,rgb_for_uv,ss
def fall(a,b,t):return 1-ss(a,b,t)
def band(a,b,c,d,t):return ss(a,b,t)*fall(c,d,t)

class MultiRig:
 def __init__(self,src):
  self.d,self.b=read_glb(src);self.skin=self.d['skins'][0]
  self.joint_nodes=self.skin['joints']
  self.names=[self.d['nodes'][j]['name'] for j in self.joint_nodes]
  self.before=len(self.names)
  self.ib=read_accessor(self.d,self.b,self.skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
  self.g=list(np.linalg.inv(self.ib))
  self.base_rot={}
  self.parts=[]
  for mesh in self.d['meshes']:
   for pr in mesh['primitives']:
    A=pr['attributes'];P=read_accessor(self.d,self.b,A['POSITION'])
    j=read_accessor(self.d,self.b,A['JOINTS_0']);w=read_accessor(self.d,self.b,A['WEIGHTS_0'])
    dense=np.zeros((len(P),self.before),dtype=np.float64)
    for k in range(4):np.add.at(dense,(np.arange(len(P)),j[:,k]),w[:,k])
    self.parts.append(dict(pr=pr,A=A,P=P,w=dense,j0=j,w0=w,changed=np.zeros(len(P),dtype=bool)))
 def add(self,name,parent,rest):
  i=self.names.index(parent);g=np.eye(4);g[:3,3]=rest
  local=np.linalg.inv(self.g[i]) @ g;rot=Rotation.from_matrix(local[:3,:3]).as_quat()
  node=len(self.d['nodes']);self.d['nodes'].append({'name':name,'translation':local[:3,3].tolist(),'rotation':rot.tolist()})
  self.d['nodes'][self.joint_nodes[i]].setdefault('children',[]).append(node);self.joint_nodes.append(node);self.names.append(name);self.g.append(g);self.base_rot[name]=rot
  for p in self.parts:p['w']=np.pad(p['w'],((0,0),(0,1)))
 def paint(self,p,name,mask):
  m=np.clip(mask,0,1);p['changed']|=m>1e-6;p['w']*=1-m[:,None];p['w'][:,self.names.index(name)]+=m
 def transfer(self,p,name,parent,mask):
  m=np.clip(mask,0,1);i=self.names.index(parent);k=self.names.index(name);q=p['w'][:,i]*m
  p['changed']|=q>1e-6;p['w'][:,i]-=q;p['w'][:,k]+=q
 def clip(self,name,clip,axis,angles):
  a=next((v for v in self.d.get('animations',[]) if v['name']==clip),None)
  if a is None:return
  duration=max(float(read_accessor(self.d,self.b,s['input'])[-1,0]) for s in a['samplers'])
  ts=np.linspace(0,duration,len(angles),dtype='<f4')[:,None]
  base=Rotation.from_quat(self.base_rot[name]);axis=np.asarray(axis,dtype=float)
  val=np.array([(base*Rotation.from_rotvec(axis*np.deg2rad(v))).as_quat() for v in angles],dtype='<f4')
  ii=add_accessor(self.d,self.b,ts,5126,'SCALAR');self.d['accessors'][ii]['min']=[0.];self.d['accessors'][ii]['max']=[duration]
  oo=add_accessor(self.d,self.b,val,5126,'VEC4');a['samplers'].append({'input':ii,'output':oo,'interpolation':'LINEAR'})
  a['channels'].append({'sampler':len(a['samplers'])-1,'target':{'node':self.joint_nodes[self.names.index(name)],'path':'rotation'}})
 def finish(self,out):
  ib=np.concatenate((self.ib,np.array([np.linalg.inv(g) for g in self.g[self.before:]]))).transpose(0,2,1).reshape(-1,16).astype('<f4')
  self.skin['inverseBindMatrices']=add_accessor(self.d,self.b,ib,5126,'MAT4')
  transforms=np.array(self.g)@ib.reshape(-1,4,4).transpose(0,2,1)
  hist=np.zeros(len(self.names),dtype=int);changed_total=0;maxerr=0
  for p in self.parts:
   P=p['P'];W=p['w'];_,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
   sums=np.zeros((inv.max()+1,W.shape[1]));counts=np.bincount(inv)
   np.add.at(sums,inv,W);sm=(np.bincount(inv,weights=p['changed'])>0)[inv]
   if 'locked' in p:sm &= ~(np.bincount(inv,weights=p['locked'])>0)[inv]
   W[sm]=sums[inv[sm]]/counts[inv[sm],None]
   ix=np.argsort(-W,axis=1,kind='stable')[:,:4];w=np.take_along_axis(W,ix,axis=1);w/=w.sum(1,keepdims=True)
   ix[~sm]=p['j0'][~sm];w[~sm]=p['w0'][~sm]
   assert np.max(np.abs(w.sum(1)-1))<1e-5
   vec=np.c_[P,np.ones(len(P))]
   outp=np.zeros((len(P),4))
   for c in range(4):outp+=np.einsum('nij,nj->ni',transforms[ix[:,c]],vec)*w[:,c,None]
   err=np.linalg.norm(outp[:,:3]-P,axis=1).max();assert err<1e-5
   maxerr=max(maxerr,err);changed_total+=int(sm.sum());hist+=np.bincount(ix[w>.05],minlength=len(hist))
   p['A']['JOINTS_0']=add_accessor(self.d,self.b,ix.astype('u1'),5121,'VEC4',34962)
   p['A']['WEIGHTS_0']=add_accessor(self.d,self.b,w.astype('<f4'),5126,'VEC4',34962)
  print(out,self.before,'->',len(self.names),'edited vertices',changed_total,'max bind error',maxerr)
  print({n:int(v) for n,v in zip(self.names[self.before:],hist[self.before:])})
  save_glb(out,self.d,self.b)

def medusa(r):
 p=r.parts[0];P=p['P'];x,y,z=P.T
 # Existing arms work but wrist/fingers, jaws and fine snake hair were
 # previously all rigid subsets of forearm/head. Preserve old clips.
 r.paint(p,'head',ss(.62,.70,y)*(1-ss(.12,.19,np.abs(x))))
 r.add('jaw','head',(0,.716,.090))
 r.transfer(p,'jaw','head',band(.635,.670,.706,.75,y)*ss(.07,.14,z)*fall(.09,.135,np.abs(x)))
 r.add('tongue','jaw',(0,.688,.15))
 r.transfer(p,'tongue','jaw',band(.615,.641,.674,.705,y)*ss(.145,.195,z)*fall(.029,.05,np.abs(x)))
 for side,s in [('L',-1.),('R',1.)]:
  r.add('wrist.'+side,'forearm.'+side,(s*.25,.545,.12))
  mask=ss(.18,.235,x*s)*ss(.50,.555,y)*ss(.025,.08,z)
  r.paint(p,'wrist.'+side,mask)
  for k,(dx,yy,zz) in enumerate([(0.275,.642,.20),(.253,.660,.17),(.217,.614,.22)]):
   name=f'claw{k+1}.{side}';r.add(name,'wrist.'+side,(s*dx,yy-.025,zz-.014))
   dist=np.linalg.norm(P-np.array((s*dx,yy,zz)),axis=1)
   r.transfer(p,name,'wrist.'+side,fall(.018,.045,dist)*ss(.58,.62,y))
  r.clip('wrist.'+side,'act',[0,0,1],[0,s*5,s*8,0])
  for k in range(3):r.clip(f'claw{k+1}.{side}','fidget',[1,0,0],[0,4+k*2,-3,0])
 # Segmented tail: the visible distinct curved tip past the grounded coil.
 r.add('tail.mid','tail',(.265,.105,-.12));r.paint(p,'tail.mid',ss(.20,.265,x)*ss(.05,.10,y)*fall(.28,.36,y))
 r.add('tail.tip','tail.mid',(.273,.20,-.12));r.transfer(p,'tail.tip','tail.mid',ss(.15,.205,y))
 r.clip('tail.mid','idle',[0,1,0],[0,6,0,-6,0]);r.clip('tail.tip','idle',[0,0,1],[0,8,0,-6,0])
 # 12 visibly distinct serpent tips. Seed the actual welded mesh, then
 # use surface geodesic distances to keep one snake's tip from tugging
 # neighboring intersecting snakes or the main face.
 I=read_accessor(r.d,r.b,p['pr']['indices']).ravel().reshape(-1,3)
 U,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=iv[I]
 E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);E=np.unique(np.sort(E,axis=1),axis=0)
 e=np.linalg.norm(U[E[:,0]]-U[E[:,1]],axis=1);G=coo_matrix((e,(E[:,0],E[:,1])),shape=(len(U),len(U))).tocsr()
 tips=[('crown.L',-.064,.979),('crown.R',.075,.983),('high.L',-.18,.932),('high.R',.16,.925),('upper.L',-.226,.824),('upper.R',.221,.854),('middle.L',-.231,.752),('outer.R',.251,.745),('lower.L',-.182,.678),('lower.R',.184,.684),('low.L',-.139,.622),('low.R',.149,.622)]
 seeds=[]
 for name,X,Y in tips:
  q=np.linalg.norm(U[:,:2]-np.array([X,Y]),axis=1);cand=np.argsort(q)[:9]
  seeds.append(cand[np.argmax(U[cand,2])])
 D=dijkstra(G,directed=False,indices=seeds);owner=D.argmin(0)
 for i,(name,X,Y) in enumerate(tips):
  base=U[(D[i]>.10)&(D[i]<.17)&(owner==i)&(U[:,1]>.60)]
  tip=U[(D[i]>.020)&(D[i]<.047)&(owner==i)]
  if not len(base):base=U[(D[i]>.075)&(D[i]<.12)&(owner==i)]
  if not len(base) or not len(tip):raise RuntimeError("Unresolved snake tip "+name)
  r.add("serpent."+name,"head",np.median(base,axis=0))
  r.add("serpent_tip."+name,"serpent."+name,np.median(tip,axis=0))
 dd=D[:,iv].T
 hair=ss(.58,.64,y)*np.maximum(ss(.08,.135,np.abs(x)),ss(.80,.86,y))
 masks=fall(.075,.155,dd)*hair[:,None]
 score=masks*np.exp(-np.minimum((dd/.055)**2,80.))
 score/=np.maximum(score.sum(1,keepdims=True),1e-16)
 strength=np.max(masks,axis=1)
 p['w']*=1-strength[:,None];p['changed']|=strength>1e-6
 for i,(name,_,_) in enumerate(tips):
  head=fall(.028,.075,dd[:,i]);w=strength*score[:,i]
  p['w'][:,r.names.index("serpent."+name)]+=w*(1-head)
  p['w'][:,r.names.index("serpent_tip."+name)]+=w*head
  sign=-1 if name.endswith(".L") else 1
  r.clip("serpent."+name,"idle",[0,0,1],[0,sign*(3+i%4),0,-sign*4,0])
  r.clip("serpent_tip."+name,"idle",[0,1,0],[0,sign*5,0,-sign*4,0])
  r.clip("serpent."+name,"fidget",[0,0,1],[0,sign*8,0,-sign*6,0])
  r.clip("serpent_tip."+name,"act",[1,0,0],[0,6,-5,0])
 r.clip("jaw","act",[1,0,0],[0,5,9,4,0]);r.clip("tongue","act",[1,0,0],[0,-4,8,0])


def queen(r):
 # Existing four wing pivots, loose legs, nine cape-cloth joints and
 # wing cadence remain completely intact. Body controls only take
 # weight from QueenBody; the special original rig is not replaced.
 r.add('QueenAbdomen','QueenBody',(0,.17,-.02))
 r.add('QueenThorax','QueenBody',(0,.35,-.015))
 r.add('QueenNeck','QueenBody',(0,.46,.02))
 r.add('QueenHead','QueenNeck',(0,.505,.065))
 r.add('QueenJaw','QueenHead',(0,.583,.22))
 r.add('QueenEye.L','QueenHead',(-.108,.674,.266))
 r.add('QueenLid.L','QueenHead',(-.11,.695,.265))
 r.add('QueenEye.R','QueenHead',(.102,.674,.274))
 r.add('QueenLid.R','QueenHead',(.105,.697,.27))
 for side,base,mid,tip in [('L',(-.050,.80,.109),(-.066,.898,.19),(-.068,.953,.264)),('R',(.064,.80,.112),(.101,.854,.213),(.139,.907,.28))]:
  r.add('QueenAntenna.'+side,'QueenHead',base)
  r.add('QueenAntennaMid.'+side,'QueenAntenna.'+side,mid)
  r.add('QueenAntennaTip.'+side,'QueenAntennaMid.'+side,tip)
 for side,s,pivots in [
  ('L',-1,[(-.175,.410,.09),(-.189,.320,.18),(-.094,.306,.274),(-.045,.307,.315)]),
  ('R',1,[(.192,.438,.07),(.246,.366,.20),(.241,.493,.285),(.242,.532,.294)])]:
  parent='QueenThorax'
  for k,point in zip(['QueenUpperarm','QueenForearm','QueenWrist','QueenGrip'],pivots):
   n=k+'.'+side;r.add(n,parent,point);parent=n
 r.add('QueenStaff','QueenGrip.L',(-.135,.313,.277))
 r.add('QueenSpoon','QueenGrip.R',(.225,.552,.31))
 r.add('QueenFoot.L','LooseLeg.L',(.215,.055,.216))
 r.add('QueenFoot.R','LooseLeg.R',(-.185,.049,.232))
 for j,p in enumerate(r.parts):
  P=p['P'];x,y,z=P.T
  if j==2:
   # Separate cape material is already expertly weighted; do not repaint.
   continue
  r.transfer(p,'QueenHead','QueenBody',ss(.455,.565,y))
  r.transfer(p,'QueenNeck','QueenBody',band(.395,.440,.475,.545,y))
  r.transfer(p,'QueenThorax','QueenBody',band(.245,.310,.425,.48,y))
  r.transfer(p,'QueenAbdomen','QueenBody',ss(.025,.07,y)*fall(.20,.30,y))
  # All non-primary surfaces have deliberately retained prior specialized
  # weights; only body torso portions above were transferred.
  if j!=0:continue
  UV=read_accessor(r.d,r.b,p['A']['TEXCOORD_0']);rgb=rgb_for_uv(r.d,r.b,UV);lum=np.mean(rgb,axis=1)
  dark=fall(.35,.56,lum)
  gold=ss(.17,.28,rgb[:,0]-rgb[:,2])*ss(.48,.66,rgb[:,0])
  # Jaw / eyelids. These are fused sculpted facial shapes: restrict them
  # to the front surface and keep the main furry face on QueenHead.
  jaw=band(.501,.542,.581,.622,y)*ss(.20,.255,z)*fall(.085,.13,np.abs(x))
  r.transfer(p,'QueenJaw','QueenHead',jaw)
  for side,s in [('L',-1.),('R',1.)]:
   eye=band(.052,.075,.144,.169,x*s)*band(.625,.651,.688,.709,y)*ss(.215,.275,z)
   r.transfer(p,'QueenEye.'+side,'QueenHead',eye*dark*.85)
   lid=band(.05,.08,.148,.175,x*s)*band(.670,.69,.722,.756,y)*ss(.19,.255,z)
   lid*=ss(.035,.11,np.abs(rgb[:,0]-rgb[:,1])+np.abs(rgb[:,1]-rgb[:,2]))
   r.transfer(p,'QueenLid.'+side,'QueenHead',lid*.80)
   antenna=ss(.765,.82,y)*ss(.10,.19,z)*ss(.012,.037,x*s)*dark
   r.transfer(p,'QueenAntenna.'+side,'QueenHead',antenna)
   r.transfer(p,'QueenAntennaMid.'+side,'QueenAntenna.'+side,ss(.841,.893,y))
   r.transfer(p,'QueenAntennaTip.'+side,'QueenAntennaMid.'+side,ss(.895,.932,y))
  # Arms hold actual accessories. Protect the luminous honey pot, staff,
  # spoon, white cape collar and main fur; dark forelimbs get phased
  # upperarm/elbow/wrist control with a small rigid loaded grip.
  L=ss(.07,.15,-x)*band(.235,.275,.405,.465,y)*ss(.035,.105,z)*dark
  R=ss(.135,.195,x)*band(.31,.36,.535,.595,y)*ss(.03,.10,z)*dark
  for side,mask in [('L',L),('R',R)]:
   r.transfer(p,'QueenUpperarm.'+side,'QueenThorax',mask)
   r.transfer(p,'QueenUpperarm.'+side,'QueenBody',mask)
   r.transfer(p,'QueenUpperarm.'+side,'QueenNeck',mask*.65)
   elbow=ss(.12,.195,z)*(fall(.30,.36,y) if side=='L' else ss(.38,.44,y))
   r.transfer(p,'QueenForearm.'+side,'QueenUpperarm.'+side,elbow)
   if side=='L':
    wrist=ss(.21,.27,z)*band(.047,.08,.14,.19,-x)
    grip=ss(-.12,-.05,x)
   else:
    wrist=ss(.22,.30,z)*ss(.44,.50,y)
    grip=ss(.49,.54,y)
   r.transfer(p,'QueenWrist.'+side,'QueenForearm.'+side,wrist)
   r.transfer(p,'QueenGrip.'+side,'QueenWrist.'+side,grip)
  # Scepter is a narrow diagonal actual item, not a part of fur/torso.
  u=np.array([-.18,.46,.28]);v=np.array([-.085,.18,.29]);t=np.clip(np.dot(P-u,v-u)/np.dot(v-u,v-u),0,1)
  dist=np.linalg.norm(P-(u+t[:,None]*(v-u)),axis=1)
  staff=fall(.020,.041,dist)*gold
  for old in ['QueenBody','QueenThorax','QueenAbdomen','QueenNeck','QueenHead']:
   r.transfer(p,'QueenStaff',old,staff)
  spoon=band(.49,.535,.57,.608,y)*band(-.015,.015,.26,.32,x)*ss(.265,.32,z)*gold
  for old in ['QueenBody','QueenHead','QueenNeck','QueenThorax']:
   r.transfer(p,'QueenSpoon',old,spoon)
  # Existing LooseLeg names map to the actual authored opposite X signs;
  # preserve these names/weights and add distal compliant feet.
  r.transfer(p,'QueenFoot.L','LooseLeg.L',ss(.125,.19,x)*fall(.07,.12,y)*ss(.10,.17,z))
  r.transfer(p,'QueenFoot.R','LooseLeg.R',ss(.11,.18,-x)*fall(.07,.12,y)*ss(.11,.17,z))
  # Keep every original wing/cape influenced source vertex (and its
  # coincident UV seam counterparts) byte-equivalent. Only body root and
  # distal loose-leg weights may change, never the existing flight rig.
  p['locked']=np.any(((p['j0']>=1)&(p['j0']<=4)|(p['j0']>=7)&(p['j0']<=15))&(p['w0']>1e-6),axis=1)

if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('source',type=Path);a.add_argument('out',type=Path);a.add_argument('form',choices=['medusa','queen']);z=a.parse_args();r=MultiRig(z.source);(medusa if z.form=='medusa' else queen)(r);r.finish(z.out)
