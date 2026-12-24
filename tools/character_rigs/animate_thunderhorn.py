#!/usr/bin/env python3
"""Derive Thunderhorn's source-specific planted motion from the verified native rig.
Only new animation data are emitted; existing mesh, textures, bind and weights are referenced unchanged.
"""
import json,sys,pathlib,math
import numpy as np
from scipy.spatial.transform import Rotation as R
root=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
doc=json.loads((root/'thunderhorn_bellwraith_rig.gltf').read_text())
raw=[(root/b['uri']).read_bytes() for b in doc['buffers']]
def arr(i):
 a=doc['accessors'][i];b=doc['bufferViews'][a['bufferView']];k={'VEC4':4,'VEC3':3,'VEC2':2,'SCALAR':1,'MAT4':16}[a['type']];dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
 return np.frombuffer(raw[b['buffer']],dtype=dt,count=a['count']*k,offset=b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
attrs=doc['meshes'][0]['primitives'][0]['attributes'];V=arr(attrs['POSITION']).copy().astype(float);F=arr(doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
# Source is one diagonal ram sculpt. A maps rig coordinates into anatomical XYZ (Z up).
A=np.diag([1.,-1.,-1.]);forward=np.array([-.52,-.85,0.]);forward/=np.linalg.norm(forward);lateral=np.array([.85,-.52,0.]);lateral/=np.linalg.norm(lateral);up=np.array([0.,0.,1.])
nodes=doc['nodes'][2:];names=[b['name']for b in nodes];I={k:i for i,k in enumerate(names)};N=len(nodes)
p=np.full(N,-1,int)
for i,n in enumerate(nodes):
 for c in n.get('children',[]):p[c-2]=i
L=np.tile(np.eye(4),(N,1,1))
for i,n in enumerate(nodes):
 L[i,:3,:3]=R.from_quat(n.get('rotation',[0,0,0,1])).as_matrix();L[i,:3,3]=n.get('translation',[0,0,0])
G0=L.copy()
for i in range(N):
 if p[i]>=0:G0[i]=G0[p[i]]@G0[i]
IB=np.linalg.inv(G0);H=G0[:,:3,3];restR=G0[:,:3,:3]
legs=['fore_near','fore_far','hind_near','hind_far']
def unit(x):
 return x/max(np.linalg.norm(x),1.e-12)
def signrot(axis,a):return R.from_rotvec(unit(A@np.asarray(axis))*np.radians(a)).as_matrix()
def ss(a,b,t):
 q=np.clip((t-a)/(b-a),0.,1.);return q*q*(3-2*q)
def envelope(t,a,b,c,d):return ss(a,b,t)*(1-ss(c,d,t))
def pose_ramp(t,points):
 return float(np.interp(t,[x[0]for x in points],[x[1]for x in points]))
class Pose:
 def __init__(self):
  self.t=L[:,:3,3].copy();self.r=L[:,:3,:3].copy();self.g=G0.copy()
 def calc(self):
  for i in range(N):
   m=np.eye(4);m[:3,:3]=self.r[i];m[:3,3]=self.t[i];self.g[i]=m if p[i]<0 else self.g[p[i]]@m
 def h(self,k):return self.g[I[k],:3,3]
 def setbasis(self,k,b):
  i=I[k];self.r[i]=b if p[i]<0 else self.g[p[i],:3,:3].T@b;self.calc()
 def world(self,k,axis,angle):
  if abs(angle)<1.e-9:return
  self.setbasis(k,signrot(axis,angle)@self.g[I[k],:3,:3])
 def shift(self,k,delta):
  if k=='pelvis':delta=np.asarray(delta)-up*.056
  i=I[k];d=A@np.asarray(delta);self.t[i]=L[i,:3,3]+(d if p[i]<0 else self.g[p[i],:3,:3].T@d);self.calc()
 def aim(self,k,target):
  i=I[k];g=self.g[i,:3,:3];a=g[:,1];b=unit(target-self.h(k));cross=np.cross(a,b);cos=np.clip(a@b,-1,1)
  if np.linalg.norm(cross)<1.e-10:r=np.eye(3) if cos>0 else R.from_rotvec(g[:,2]*math.pi).as_matrix()
  else:r=R.from_rotvec(unit(cross)*math.acos(cos)).as_matrix()
  self.setbasis(k,r@g)
 def leg(self,key,delta=(0,0,0),pitch=0.):
  u,m,a,h=[key+'_'+x for x in ['upper','lower','pastern','hoof']];U,M,K,Ft=map(I.__getitem__,[u,m,a,h])
  old_hip,old_knee,old_ankle,old_hoof=H[[U,M,K,Ft]]
  foot_target=old_hoof+A@np.asarray(delta)
  # Actual source pastern and hoof rest geometry, adjusted only for airborne flex.
  pasR=signrot(lateral,pitch)@restR[K];hoofR=signrot(lateral,pitch*.70)@restR[Ft]
  ankle_target=foot_target-pasR@L[Ft,:3,3]
  hip=self.h(u);dx=ankle_target-hip;axis=unit(dx)
  du=np.linalg.norm(old_knee-old_hip);dl=np.linalg.norm(old_ankle-old_knee);dist=np.clip(np.linalg.norm(dx),abs(du-dl)+1.e-6,du+dl-1.e-6)
  # Preserve the character's four asymmetric source knee bend planes.
  rest_axis=unit(old_ankle-old_hip)
  bend=old_knee-old_hip;rest_bend=bend-rest_axis*(bend@rest_axis)
  perp=rest_bend-axis*(rest_bend@axis)
  if np.linalg.norm(perp)<1.e-5:perp=A@forward-axis*np.dot(A@forward,axis)
  perp=unit(perp);along=(du*du-dl*dl+dist*dist)/(2.*dist)
  knee=hip+axis*along+perp*math.sqrt(max(0.,du*du-along*along))
  self.aim(u,knee);self.aim(m,hip+axis*dist)
  self.setbasis(a,pasR);self.setbasis(h,hoofR)
  return np.linalg.norm(self.h(h)-foot_target)

def make(clip,t,factor=1.):
 P=Pose();Q=factor; lift=0.;step=0.;pitch=0.
 if clip=='Thunderhorn — Heavy Vigil':
  phase=t/3.2;breath=math.sin(math.tau*phase);q=math.sin(math.pi*phase)**2
  P.shift('pelvis',lateral*(.013*breath*Q)-up*(.019*q*Q))
  P.world('spine',forward,-1.5*breath*Q);P.world('chest',lateral,2.4*breath*Q);P.world('neck',lateral,-3.7*breath*Q);P.world('head',up,4.6*q*Q)
  P.world('tail_base',up,8.*breath*Q);P.world('tail_tip',up,6.*math.sin(math.tau*phase-.4)*q*Q)
 elif clip=='Thunderhorn — Warning Stomp':
  wind=envelope(t,.05,.48,.86,1.27);air=envelope(t,.30,.76,.81,.94);impact=envelope(t,.82,.94,.96,1.23)
  P.shift('pelvis',(-forward*.046-lateral*.018-up*.037)*wind*Q+up*(-.021*impact*Q))
  P.world('spine',lateral,-3.5*wind*Q);P.world('chest',forward,3.2*wind*Q)
  P.world('neck',lateral,8.5*wind*Q-7.0*impact*Q);P.world('head',lateral,-3.*wind*Q+5.*impact*Q)
  P.world('tail_base',up,7.*wind*Q);P.world('tail_tip',up,-8.*wind*Q)
  lift=.145*air*Q;step=.062*air*Q;pitch=-14.*air*Q
 elif clip=='Thunderhorn — Horn Sweep':
  wind=envelope(t,.03,.42,.45,.74);sweep=envelope(t,.43,.86,.99,1.53);settle=envelope(t,.99,1.12,1.20,1.58)
  P.shift('pelvis',(-forward*.035+lateral*.025-up*.034)*wind*Q+(forward*.040-lateral*.028-up*.032)*sweep*Q)
  P.world('spine',up,-3.*wind*Q+6.*sweep*Q);P.world('chest',lateral,-2.*wind*Q+4.*sweep*Q)
  P.world('neck',up,-10.*wind*Q+15.*sweep*Q);P.world('neck',lateral,-7.*wind*Q+6.*sweep*Q)
  P.world('head',up,-4.5*wind*Q+8.*sweep*Q);P.world('head',lateral,4.*sweep*Q-3.*settle*Q)
  P.world('tail_base',up,-10.*wind*Q+8.*sweep*Q);P.world('tail_tip',up,-7.*wind*Q+9.*sweep*Q)
 elif clip=='Thunderhorn — Ram Recoil':
  q=envelope(t,0.,.18,.25,.93);after=envelope(t,.22,.42,.54,1.02)
  P.shift('pelvis',(-forward*.06+up*-.038+lateral*.018)*q*Q)
  P.world('spine',lateral,-4.5*q*Q);P.world('chest',lateral,-3.5*q*Q)
  P.world('neck',lateral,-9.*q*Q+4.*after*Q);P.world('head',up,-8.*q*Q);P.world('head',lateral,-5.*q*Q+4.*after*Q)
  P.world('tail_base',up,11.*q*Q);P.world('tail_tip',up,-7.*after*Q)
 elif clip=='Thunderhorn — Yielding Kneel':
  Q*=yield_scale
  q=ss(.08,1.44,t);w=envelope(t,0.,.25,.42,.84)
  P.shift('pelvis',(forward*.023-up*.087-lateral*.016)*q*Q+up*(-.010*w*Q))
  P.world('spine',lateral,4.*q*Q);P.world('chest',lateral,5.*q*Q)
  P.world('neck',lateral,12.*q*Q);P.world('head',lateral,5.*q*Q)
  P.world('tail_base',up,-4.*q*Q);P.world('tail_tip',lateral,7.*q*Q)
 else:raise ValueError(clip)
 P.world('spine',lateral,5.)
 err=[]
 for key in legs:
  delta=up*foot_offset[key]+(forward*step+up*lift if key=='fore_near' else np.zeros(3))
  err.append(P.leg(key,delta,pitch if key=='fore_near' else 0.))
 return P,lift,err
clips={'Thunderhorn — Heavy Vigil':3.2,'Thunderhorn — Warning Stomp':1.6,'Thunderhorn — Horn Sweep':1.6,'Thunderhorn — Ram Recoil':1.05,'Thunderhorn — Yielding Kneel':1.8}
# Exact split native position rows share welded skin weights. Audit physical
# mesh edges and source hoof-sole points against original native bind.
j=np.concatenate([arr(attrs['JOINTS_0']),arr(attrs['JOINTS_1'])],axis=1);w=np.concatenate([arr(attrs['WEIGHTS_0']),arr(attrs['WEIGHTS_1'])],axis=1).astype(float)
keys=np.round(V*1e6).astype(np.int32);_,first,rev=np.unique(keys,axis=0,return_index=True,return_inverse=True);v=V[first];j=j[first];w=w[first];w/=w.sum(1,keepdims=True)
e=np.unique(np.sort(rev[np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]])],axis=1),axis=0);e=e[e[:,0]!=e[:,1]];lens=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);valid=lens>=.002
p0=v@A.T
pairs=[np.where((j==i)&(w>1.e-8)) for i in range(N)]
def skin(P):
 M=P.g@IB;out=np.zeros_like(v)
 for i,(ii,jj) in enumerate(pairs):out[ii]+=(v[ii]@M[i,:3,:3].T+M[i,:3,3])*w[ii,jj,None]
 return out
feet=[]
for leg in legs:
 k=I[leg+'_hoof'];weight=np.sum(np.where(j==k,w,0.),axis=1);m=weight>.50
 sel=np.flatnonzero(m&(p0[:,2]<np.min(p0[m,2])+.030));feet.append(sel)
 print('sole',leg,len(sel),'ground',p0[sel,2].min(),p0[sel,2].max(),flush=True)
floor=float(p0[:,2].min());foot_offset={leg:floor-float(p0[sel,2].min()) for leg,sel in zip(legs,feet)}
print('sole corrections',foot_offset,flush=True)
if (out/'fitted_weights.npz').exists():
 fitted=np.load(out/'fitted_weights.npz');j=fitted['ids'];w=fitted['w'];pairs=[np.where((j==i)&(w>1.e-8)) for i in range(N)]
metrics={};frames={};factor=float(sys.argv[3]) if len(sys.argv)>3 else .72;yield_scale=float(sys.argv[4]) if len(sys.argv)>4 else .73
for clip,length in clips.items():
 t=np.linspace(0,length,int(round(length*30))+1);qq=[];tt=[];res=[]
 for i,tm in enumerate(t):
  P,lift,err=make(clip,float(tm),factor)
  
  qq.append(R.from_matrix(P.r).as_quat());tt.append(P.t.copy())
  if i%2==0 or i==len(t)-1:
   q=skin(P);an=q@A.T;d=np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=1);rr=d[valid]/lens[valid]
   footm=[]
   for k,sel in enumerate(feet):
    dd=an[sel]-p0[sel];footm.append([float(dd[:,2].mean()),float(np.linalg.norm(dd[:,:2],axis=1).mean()),float(dd[:,2].min()),float(dd[:,2].max())])
   res.append({'t':float(tm),'peak':float(rr.max()),'severe':int((rr>1.6).sum()),'large':int(((rr>1.6)&((d[valid]-lens[valid])>.009)).sum()),'motion':float(np.linalg.norm(q-v,axis=1).max()),'body_ground':float(an[:,2].min()-p0[:,2].min()),'lift':float(lift),'ik':err,'feet':footm})
 qq=np.array(qq);tt=np.array(tt)
 for f in range(1,len(qq)):
  swap=(qq[f]*qq[f-1]).sum(1)<0;qq[f,swap]*=-1
 frames[clip]=(t,qq,tt);metrics[clip]=res
 print(clip,'peak',max(x['peak']for x in res),'severe',sum(x['severe']for x in res),'large',sum(x['large']for x in res),'motion',max(x['motion']for x in res),'ik',max(max(x['ik'])for x in res),'ground',min(x['body_ground']for x in res),flush=True)
(out/'thunderhorn_motion_audit.json').write_text(json.dumps(metrics,indent=2))
np.savez_compressed(out/'pose_frames.npz',L=L,G0=G0,parents=p,**{str(k)+'_'+typ:val for k,(_,data) in enumerate(frames.items()) for typ,val in zip(['t','q','tr'],data)})
np.savez_compressed(out/'source_data.npz',v=v,E=e,j=j,w=w,rev=rev,feet=np.array([x.tolist() for x in feet],dtype=object))

# New animation data only; existing source glTF buffers, skins, UVs and clips unchanged.
if (out/'fitted_weights.npz').exists():
 raw_j=j[rev];raw_w=w[rev]
 for group in range(2):
  for attr,data,ctype,dt in [('JOINTS',raw_j,5121,'u1'),('WEIGHTS',raw_w,5126,'<f4')]:
   ar=np.ascontiguousarray(data[:,group*4:group*4+4],dtype=dt)
   uri=f'thunderhorn_bellwraith_motion_{attr.lower()}_{group}.bin';(out/uri).write_bytes(ar.tobytes());bn=len(doc['buffers']);doc['buffers'].append({'uri':uri,'byteLength':ar.nbytes})
   bv=len(doc['bufferViews']);doc['bufferViews'].append({'buffer':bn,'byteOffset':0,'byteLength':ar.nbytes,'target':34962})
   aid=len(doc['accessors']);doc['accessors'].append({'bufferView':bv,'componentType':ctype,'count':len(ar),'type':'VEC4'});attrs[attr+'_'+str(group)]=aid
blob=bytearray();bi=len(doc['buffers'])
def acc(a,typ,mins=False):
 a=np.ascontiguousarray(a,dtype='<f4');off=len(blob);blob.extend(a.tobytes());bv=len(doc['bufferViews']);doc['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':a.nbytes});idx=len(doc['accessors']);d={'bufferView':bv,'componentType':5126,'count':len(a),'type':typ}
 if mins:d.update(min=a.min(0).reshape(-1).tolist(),max=a.max(0).reshape(-1).tolist())
 doc['accessors'].append(d);return idx
for clip,(t,q,tr) in frames.items():
 a={'name':clip,'channels':[],'samplers':[],'extras':{'dev_motion_preview':True,'loop':clip.endswith('Vigil')}};ta=acc(t,'SCALAR',True)
 for i in range(N):
  for kind,values,base in [('rotation',q[:,i],R.from_matrix(L[i,:3,:3]).as_quat()),('translation',tr[:,i],L[i,:3,3])]:
   if kind=='translation' and np.max(np.abs(values-base))<1.e-8:continue
   if kind=='rotation' and np.max(np.linalg.norm(values-values[0],axis=1))<1.e-8:continue
   k=acc(values,'VEC4' if kind=='rotation' else 'VEC3');a['channels'].append({'sampler':len(a['samplers']),'target':{'node':i+2,'path':kind}});a['samplers'].append({'input':ta,'output':k,'interpolation':'LINEAR'})
 doc['animations'].append(a)
uri='thunderhorn_bellwraith_motion_clips.bin';(out/uri).write_bytes(blob);doc['buffers'].append({'uri':uri,'byteLength':len(blob)})
doc['asset']['extras']={'source_rig':'thunderhorn_bellwraith_rig.gltf','motion':'fitted hoof IK, real weight transfer, existing geometry unchanged; source-local fitted motion weights if present','preview_only':True}
(out/'thunderhorn_bellwraith_motion.gltf').write_text(json.dumps(doc,separators=(',',':')))
print('DONE',len(v),len(e),len(blob),flush=True)
