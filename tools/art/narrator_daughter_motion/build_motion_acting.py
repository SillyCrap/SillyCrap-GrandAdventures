import numpy as np,json,math,pathlib,struct
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
D=np.load('narrator_daughter_rig/source_data.npz'); v=D['V'].astype(float);F=D['faces'];E=D['edges'];B=json.load(open('narrator_daughter_rig/bones.json'));W=np.load('narrator_daughter_rig/fitted_weights.npz');ids=W['ids'];ws=W['w'];n=len(B);names=[b['name'] for b in B];I={k:i for i,k in enumerate(names)};p=np.array([-1 if b['parent'] is None else I[b['parent']] for b in B]);heads=np.array([b['h']for b in B]);tails=np.array([b['t']for b in B])
def norm(x):return x/max(np.linalg.norm(x),1e-12)
def basis(d,ref=np.array([0.,0.,1.])):
 y=norm(d);z=ref-y*np.dot(y,ref)
 if np.linalg.norm(z)<.05:
  ref=np.array([0.,1.,0.]);z=ref-y*np.dot(y,ref)
 z=norm(z);x=norm(np.cross(y,z));z=np.cross(x,y);return np.stack([x,y,z],1)
R0=np.array([basis(t-h) for h,t in zip(heads,tails)])
G0=np.tile(np.eye(4),(n,1,1));G0[:,:3,:3]=R0;G0[:,:3,3]=heads;IB=np.linalg.inv(G0)
L0=np.array([G0[i] if pa<0 else np.linalg.inv(G0[pa])@G0[i] for i,pa in enumerate(p)]);loc=L0[:,:3,3].copy();rot0=L0[:,:3,:3].copy()
class Pose:
 def __init__(self):
  self.r=rot0.copy();self.t=loc.copy();self.g=G0.copy()
 def recalc(self):
  for i,pa in enumerate(p):
   m=np.eye(4);m[:3,:3]=self.r[i];m[:3,3]=self.t[i];self.g[i]=m if pa<0 else self.g[pa]@m
 def h(self,k):return self.g[I[k],:3,3]
 def world(self,k,axis,angle):
  i=I[k];r=Rotation.from_rotvec(norm(np.array(axis))*math.radians(angle)).as_matrix()@self.g[i,:3,:3];self.set_basis(k,r)
 def set_basis(self,k,r):
  i=I[k];self.r[i]=r if p[i]<0 else self.g[p[i],:3,:3].T@r;self.recalc()
 def rotate_local(self,k,axis,angle):
  i=I[k];self.r[i]=self.r[i]@Rotation.from_rotvec(norm(np.array(axis))*math.radians(angle)).as_matrix();self.recalc()
 def shift(self,k,delta):
  i=I[k];self.t[i]=loc[i]+(np.array(delta) if p[i]<0 else self.g[p[i],:3,:3].T@np.array(delta));self.recalc()
 def aim(self,k,point,ref=None):
  i=I[k];orig=self.g[i,:3,:3];d=norm(point-self.g[i,:3,3]);a=orig[:,1];cross=np.cross(a,d);co=np.clip(a@d,-1,1)
  if np.linalg.norm(cross)<1e-9:
   R=np.eye(3) if co>0 else Rotation.from_rotvec(orig[:,2]*math.pi).as_matrix()
  else:R=Rotation.from_rotvec(norm(cross)*math.acos(co)).as_matrix()
  r=R@orig
  if ref is not None:
   # choose desired world Z projection as local Z, avoid sudden axial flips
   rr=basis(d,np.array(ref));r=rr
  self.set_basis(k,r)
 def ik(self,upper,lower,target,pole):
  u,l=I[upper],I[lower];P=self.h(upper);du=np.linalg.norm(heads[l]-heads[u]);dl=np.linalg.norm(tails[l]-heads[l])
  dx=target-P;dist=np.clip(np.linalg.norm(dx),abs(du-dl)+1e-4,du+dl-1e-4);a=norm(dx)
  pol=np.array(pole)-P;perp=pol-a*np.dot(pol,a)
  if np.linalg.norm(perp)<1e-8:perp=np.cross(a,[0,0,1])
  per=norm(perp);adj=(du*du-dl*dl+dist*dist)/(2*dist);joint=P+a*adj+per*math.sqrt(max(0,du*du-adj*adj))
  self.aim(upper,joint);self.aim(lower,P+a*dist)
 def pose_arrays(self):return Rotation.from_matrix(self.r).as_quat(),self.t.copy()
def ss(a,b,t):
 q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
def arm(P,side,target,pole,hand_dir=None,twist=0):
 P.ik('upper_arm.'+side,'forearm.'+side,np.array(target),np.array(pole))
 if hand_dir is not None:
  P.aim('hand.'+side,P.h('hand.'+side)+norm(np.array(hand_dir)),None)
 if twist:P.rotate_local('hand.'+side,[0,1,0],twist)
def leg(P,side,target,foot_pitch=0):
 s=1 if side=='L' else -1
 P.ik('thigh.'+side,'shin.'+side,np.array(target),np.array([s*.16,.53,.9]))
 P.set_basis('foot.'+side,Rotation.from_rotvec(np.array([math.radians(foot_pitch),0,0])).as_matrix()@R0[I['foot.'+side]])
def hand_curl(P,side,degree):
 # Shared modest curl follows actual welded digital lanes. No exaggerated individual spread or full clenched fist from fused skin.
 s=1 if side=='L' else -1
 for i,nm in enumerate(['index','middle','ring','pinky']):
  P.world('finger_'+nm+'.'+side,[0,0,1],-s*degree*(.70+i*.10))
  P.world('finger_'+nm+'_tip.'+side,[0,0,1],-s*degree*(.35+i*.06))
 P.world('thumb.'+side,[0,0,1],-s*degree*.30);P.world('thumb_tip.'+side,[0,0,1],-s*degree*.20)
def secondary(P,t,amount=1,lag=0):
 z=math.sin(t*math.tau-lag);z2=.72*math.sin(t*math.tau-.45-lag)+.28*math.sin(t*math.tau*2-.45-lag)
 P.world('hair_back',[1,0,0],1.8*z*amount);P.world('hair_back_mid',[1,0,0],2.4*z2*amount);P.world('hair_back_tip',[1,0,0],2.9*z2*amount)
 for s,side in [(1,'L'),(-1,'R')]:
  P.world('hair_side.'+side,[0,0,1],s*1.3*z*amount);P.world('hair_side_tip.'+side,[0,0,1],s*2.2*z2*amount)
  P.world('hair_front.'+side,[1,0,0],1.2*z*amount);P.world('hair_front_tip.'+side,[1,0,0],1.6*z2*amount)
  P.world('hip_pouch.'+side,[1,0,0],1.8*z2*amount)
 P.world('hair_top',[1,0,0],2.2*z2*amount);P.world('staff_bell',[1,0,0],4.5*z2*amount);P.world('staff_tassel',[0,0,1],4.0*z*amount);P.world('belt_bell',[1,0,0],3.2*z2*amount);P.world('belt_rope',[1,0,0],2.6*z*amount);P.world('belt_rope_tip',[1,0,0],3.8*z2*amount)
def body(P,t,mood):
 # actual pelvis movement carries hips/torso, not mesh scaling
 if mood=='walk':
  phase=t/1.1;P.shift('pelvis',[.041*math.sin(phase*math.tau),-.073-.026*math.cos(phase*math.tau*2),.00]);P.world('pelvis',[0,1,0],4*math.sin(phase*math.tau));P.world('spine',[0,0,1],-2*math.sin(phase*math.tau));P.world('chest',[0,1,0],-8.5*math.sin(phase*math.tau));P.world('upper_chest',[1,0,0],2.5);P.world('upper_chest',[0,0,1],-1.8*math.cos(phase*math.tau));P.world('head',[0,1,0],3.5*math.sin(phase*math.tau));P.world('head',[1,0,0],-2.5);P.rotate_local('jaw',[1,0,0],.7*math.sin(phase*math.tau))
 else:
  phase=t/3.2;P.shift('pelvis',[.010*math.sin(phase*math.tau),-.027+.006*math.sin(phase*math.tau),0.]);P.world('spine',[1,0,0],1.5*math.sin(phase*math.tau));P.world('chest',[0,0,1],1.3*math.sin(phase*math.tau));P.world('head',[0,1,0],2.4*math.sin(phase*math.tau));P.world('head',[0,0,1],1.5*math.sin(phase*math.tau))
def resting_arms(P,t=0):
 for s,side in [(1,'L'),(-1,'R')]:
  # relaxed wrist at sides, naturally bent elbow and palms toward thighs. Source hips broad due pouches, leave clearance.
  arm(P,side,[s*.257,.984,.072],[s*.44,1.2,.080],[s*.03,-1.,.04],0)
  hand_curl(P,side,5.5)
def standing_legs(P):
 for s,side in [(1,'L'),(-1,'R')]:leg(P,side,[s*.185,.139,.012],0)
def gait_arm(P,s,side,phase):
 # Source shoulder leads opposite the forward leg. Natural slight abduction for wide actual pouches, independent elbow flex follows one beat.
 sw=-math.cos(math.tau*phase);lag=-math.cos(math.tau*phase-.24)
 P.world('clavicle.'+side,[0,1,0],s*4.0*sw)
 P.world('clavicle.'+side,[0,0,1],s*1.7*math.sin(math.tau*phase))
 # Her actual back-mounted staff crosses left hip: swing that hand slightly outside the exposed shaft rather than through it.
 avoid=ss(0,1,max(0.,-sw)) if side=='L' else 0.
 sw0=sw*(1-.50*avoid);lag0=lag*(1-.50*avoid)
 u=norm(np.array([s*(.245+.22*avoid),-.945,.29*sw0]));P.aim('upper_arm.'+side,P.h('upper_arm.'+side)+u)
 low=norm(np.array([s*(.11+.23*avoid),-.96,.31*lag0+.14+.065*avoid]));P.aim('forearm.'+side,P.h('forearm.'+side)+low)
 hd=norm(low+np.array([s*.014,-.035,.02]));P.aim('hand.'+side,P.h('hand.'+side)+hd)
 for i,nm in enumerate(['index','middle','ring','pinky']):
  P.rotate_local('finger_'+nm+'.'+side,[0,0,1],-s*(5.5+i*.65))
  P.rotate_local('finger_'+nm+'_tip.'+side,[0,0,1],-s*(2.6+i*.35))
 P.rotate_local('thumb.'+side,[0,0,1],-s*2.2)
def make(clip,t):
 P=Pose()
 if clip=='idle':
  body(P,t,'idle');standing_legs(P)
  # Adventurer's quick glove/gear check and gaze, breath not a repetitive shoulder wiggle.
  f=ss(.35,1.12,t)*(1-ss(1.6,2.55,t));P.world('head',[0,1,0],5.5*f);P.world('head',[1,0,0],2.6*f)
  P.world('clavicle.L',[0,0,1],-2*f)
  arm(P,'L',[.257+.012*f,.984+.022*f,.072+.065*f],[.41,1.18,.15+.04*f],[.03,-1.,.09+.17*f]);hand_curl(P,'L',5.5+2*f)
  arm(P,'R',[-.257,.984,.072],[-.44,1.2,.08],[-.03,-1.,.04]);hand_curl(P,'R',5.5)
  secondary(P,t/3.2,.55)
 elif clip=='walk':
  body(P,t,'walk');phase=t/1.1
  for s,side,off in [(1,'L',0.),(-1,'R',.5)]:
   u=(phase+off)%1.
   if u<=.58:pos=.355-.71*u/.58;lift=0.;pitch=0.
   else:
    k=(u-.58)/.42;pos=-.355+.71*ss(0,1,k);lift=.105*math.sin(math.pi*k);pitch=8*math.sin(math.pi*k)-7*math.sin(2*math.pi*k)
   leg(P,side,[s*.185,.139+lift,.012+pos],pitch)
   gait_arm(P,s,side,phase+off)
  secondary(P,phase,1.15,.75)
 elif clip=='salute':
  # Clear anticipation, actual right arm rise to eyebrow, hold, release into ready stance.
  rise=ss(.14,.68,t);fall=ss(1.27,1.91,t);q=rise*(1-fall);pulse=math.sin(math.pi*q)
  body(P,t*.7,'idle');P.shift('pelvis',[-.012*q,-.027-.012*pulse,.012*pulse]);P.world('spine',[1,0,0],-3*q);P.world('chest',[0,1,0],-5*q);P.world('head',[0,1,0],5*q);P.world('head',[1,0,0],-3*q);P.world('head',[0,0,1],-2*q)
  standing_legs(P)
  arm(P,'L',[.254-.009*q,.986+.012*q,.073],[.43,1.2,.09],[.02,-1.,.04]);hand_curl(P,'L',5.5)
  rest=np.array([-.257,.984,.072]);sal=np.array([-.215,1.667,.215]);wrist=rest+(sal-rest)*q+np.array([-.09*pulse,.035*pulse,.06*pulse]);pole=np.array([-.46,1.2+.30*q,.085+.06*q])
  dr=norm((1-q)*np.array([-.03,-1.,.04])+q*np.array([.92,.25,-.01]));arm(P,'R',wrist,pole,dr)
  # hand roll aligns palm toward brow in raised pose, rather than arbitrary inverted wrist
  hand_curl(P,'R',5.5*(1-q)+1.2*q);secondary(P,t/2.1,.65,.4)
 elif clip=='shadow_react':
  q=ss(.05,.45,t);hold=1-.28*ss(.85,1.35,t)
  P.shift('pelvis',[0,-.035-.066*q,-.04*q]);P.world('spine',[1,0,0],-8*q);P.world('chest',[0,1,0],5*q);P.world('head',[1,0,0],7*q);P.world('head',[0,1,0],-5*q*hold);P.rotate_local('jaw',[1,0,0],1.5*q);standing_legs(P)
  for s,side in [(1,'L'),(-1,'R')]:
   arm(P,side,[s*(.257+.045*q),.985+.26*q,.07+.23*q],[s*.34,1.10,.18],[s*.12,-.4+.6*q,.28]);hand_curl(P,side,5)
  secondary(P,t/1.35,1.2,.2)
 else:raise ValueError(clip)
 return P
clips={'idle':3.2,'walk':1.1,'salute':2.1,'shadow_react':1.35}
# weighted source audit, all source data positions. Floor correction by actual source boots.
L=np.linalg.norm(v[E[:,0]]-v[E[:,1]],axis=1);L=np.maximum(L,1e-8);pairs=[np.where((ids==i)&(ws>1e-7)) for i in range(n)]
def skin(P):
 M=P.g@IB;out=np.zeros_like(v)
 for i,(rr,cc) in enumerate(pairs):
  out[rr]+=(v[rr]@M[i,:3,:3].T+M[i,:3,3])*ws[rr,cc,None]
 return out
def floor_correct(P):
 sv=skin(P);floor=sv[:,1].min();P.shift('root',[0,-floor,0]);return sv-floor*np.array([0,1,0])
frames={};metrics={};hot=[]
for clip,length in clips.items():
 times=np.linspace(0,length,int(round(length*30))+1);qs=[];ts=[];m=[]
 for f,t in enumerate(times):
  P=make(clip,float(t));sv=floor_correct(P);q,tr=P.pose_arrays();qs.append(q);ts.append(tr)
  if f%3==0 or f==len(times)-1:
   ratio=np.linalg.norm(sv[E[:,0]]-sv[E[:,1]],axis=1)/L;ratio=np.where(L<1e-5,0,ratio)
   hh=np.flatnonzero(ratio>1.6);hot.extend(hh.tolist());m.append(dict(t=float(t),peak=float(ratio.max()),severe=int(len(hh)),large=int(np.count_nonzero((ratio>1.6)&(L*(ratio-1)>.01))),floor=float(sv[:,1].min()),right_ankle=P.h('foot.R').tolist(),left_ankle=P.h('foot.L').tolist(),right_wrist=P.h('hand.R').tolist(),root_y=float(P.t[0,1])))
 qs=np.array(qs);# maintain quaternion hemisphere continuity
 for f in range(1,len(qs)):
  flip=(qs[f]*qs[f-1]).sum(1)<0;qs[f,flip]*=-1
 frames[clip]=(times,qs,np.array(ts));metrics[clip]=m
 print(clip,'keys',len(times),'peak',max(x['peak']for x in m),'severe',sum(x['severe']for x in m),'large',sum(x['large']for x in m),flush=True)
np.savez_compressed('narrator_daughter_rig/motion_frames_acting.npz',**{f'{name}_{kind}':data for name,(tm,q,tr) in frames.items() for kind,data in [('t',tm),('q',q),('tr',tr)]},G0=G0,L0=L0,parents=p)
np.save('narrator_daughter_rig/hot_edges_acting.npy',np.unique(hot));json.dump(metrics,open('narrator_daughter_rig/motion_acting_metrics.json','w'),indent=2)
