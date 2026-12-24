import json, pathlib, numpy as np, math, sys, shutil
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares
P=pathlib.Path(sys.argv[1]); d=json.load(open(P)); old=json.loads(json.dumps(d)); buffers=[(P.parent/b['uri']).read_bytes() for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];dt=DT[s['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']];return np.frombuffer(buffers[v['buffer']],dtype=dt,count=s['count']*n,offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(-1,n)
v=a(0).astype(float);ids=a(3);weights=a(4).astype(float);weights/=weights.sum(1,keepdims=True)
bones=d['skins'][0]['joints']; names=[d['nodes'][i]['name'] for i in bones]; idx={n:i for i,n in enumerate(names)}; n=len(bones)
parents=np.full(n,-1);trs=[]
for i,b in enumerate(bones):
 node=d['nodes'][b]
 for c in node.get('children',[]):
  if c in bones:parents[bones.index(c)]=i
 trs.append((node.get('translation',[0,0,0]),node.get('rotation',[0,0,0,1]),node.get('scale',[1,1,1])))
T=np.stack([t[0] for t in trs]).astype(float); Q=np.stack([t[1] for t in trs]);S=np.stack([t[2] for t in trs]); R=Rotation.from_quat(Q).as_matrix()
IB=a(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
def mats(e,root):
 M=np.tile(np.eye(4),(n,1,1)); M[:,:3,:3]=(R@Rotation.from_euler('xyz',e,degrees=True).as_matrix())*S[:,None,:];M[:,:3,3]=T;M[0,:3,3]+=root
 for i,p in enumerate(parents):
  if p>=0:M[i]=M[p]@M[i]
 return M@IB
def skin(m,select=None):
 p=v if select is None else v[select];bi=ids if select is None else ids[select];w=weights if select is None else weights[select]
 return np.sum((np.einsum('vkij,vj->vki',m[bi,:3,:3],p)+m[bi,:3,3])*w[:,:,None],axis=1)
assert np.max(np.abs(skin(mats(np.zeros((n,3)),np.zeros(3)))-v))<3e-6
feet=[];markers=[];floor=[]
for nm in ['foot.L','foot.R']:
 dom=ids[np.arange(len(v)),weights.argmax(1)]==idx[nm];mask=np.flatnonzero(dom); vv=v[mask]; low=mask[vv[:,1]<np.quantile(vv[:,1],.10)]; sort=low[np.argsort(v[low,1])];feet.append(sort[:min(400,len(sort))]); markers.append(v[feet[-1]].mean(0));floor.append(v[feet[-1],1].min())
markers=np.stack(markers); floor=np.array(floor);print('CONTACT',markers,floor,flush=True)
def stance(e,root,want,lift):
 # Fit actual source points, preserve anatomical joint rotations and low-foot orientation.
 active=[idx['hip.L'],idx['foot.L'],idx['hip.R'],idx['foot.R']]; ini=e[active,:].copy()
 def residual(x):
  ep=e.copy();ep[active,:]=x[:12].reshape(4,3);rp=root.copy();rp[1]+=x[-1]
  m=mats(ep,rp);out=[]
  for i,foot in enumerate(feet):
   pv=skin(m,foot);c=pv.mean(0);out.extend((c-want[i])*np.array([5,7,6])); out.append((pv[:,1].min()-lift[i])*14)
  out.extend((x[:12]-ini.ravel())*.020);out.append(x[-1]*.15)
  return out
 x=least_squares(residual,np.r_[ini.ravel(),0.],bounds=(np.r_[np.full(12,-15.),-.10],np.r_[np.full(12,15.),.10]),max_nfev=28).x
 e[active,:]=x[:12].reshape(4,3);root[1]+=x[-1]
 return e,root
def smooth(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def interp(t,points):
 for i in range(len(points)-1):
  a0,y=points[i];b0,z=points[i+1]
  if t<=b0:return y+(z-y)*smooth((t-a0)/(b0-a0))
 return points[-1][1]
def pose(mode,t,dt):
 e=np.zeros((n,3)); root=np.zeros(3);want=markers.copy();lift=np.zeros(2);want[:,1]-=floor
 def setp(b,x=0,y=0,z=0):e[idx[b]]=[x,y,z]
 s=math.sin(t*2*math.pi);c=math.cos(t*2*math.pi)
 if mode=='idle':
  setp('body',1.0*s,0,.6*s);setp('head',-1.0*s,1.6*s,1.0*c)
  flick=interp(t,[(0,0),(.22,0),(.32,1),(.44,0),(.76,0),(.83,.8),(1,0)])
  setp('ear.L',-3*flick,1*flick,2*flick);setp('ear.R',2*flick,0,-2.5*flick)
  setp('upper_paw.L',1.5*s,0,0);setp('upper_paw.R',-1.5*s,0,0)
 elif mode in ('walk','run'):
  speed=1 if mode=='walk' else 1.4; freq=1 if mode=='walk' else 2
  phase=t*freq; q=math.sin(phase*2*math.pi)
  setp('body',-1.4*speed+.8*speed*math.cos(phase*4*math.pi),0,.9*speed*q);setp('head',1.4*speed,-1.0*q,-.8*q)
  for i,st in enumerate(['L','R']):
   p=(phase+i*.5)%1
   # Contact moves backward relative to the forward-traveling root; planted low, airborne forward recovery.
   if p<.58: f=1-2*p/.58; h=0
   else: f=-1+2*smooth((p-.58)/.42);h=math.sin(math.pi*(p-.58)/.42)*(.018 if mode=='walk' else .026)
   want[i,2]+=f*(.018 if mode=='walk' else .023);want[i,1]+=h;lift[i]=h
   setp('upper_paw.'+st,-3*speed+(1-i*2)*3*q*speed,0,(1-i*2)*1.5*q)
   setp('claw.'+st,(1-i*2)*1.5*q*speed)
   setp('ear.'+st,2.2*speed*q,0,(1-i*2)*2*q)
 elif mode=='emerge':
  f=interp(t,[(0,0),(.23,-1),(.48,1),(.66,-.7),(.81,.45),(1,0)])
  setp('root',2.5*f,0,0);setp('body',1.2*f,0,1.2*f);setp('head',2*f,2.5*f,-3*f)
  for st,k in [('L',1),('R',-1)]:
   setp('ear.'+st,3*f,0,k*3*f);setp('upper_paw.'+st,1.4*f,0,k*f)
 elif mode=='attack':
  # crouch/reach beat then a quick double claw jab timed to existing 0.48 s damage marker; recover.
  f=interp(t,[(0,0),(.29,-1),(.37,-1),(.48,1),(.56,.65),(.76,0),(1,0)])
  setp('body',-2.3*f,0,.9*f);setp('root',-5*f,0,0);setp('head',-1.4*f,0,-.8*f)
  for st,k in [('L',1),('R',-1)]:
   setp('upper_paw.'+st,-5*f,0,k*1.5*f);setp('claw.'+st,-2.5*f,0,k*.8*f)
   setp('ear.'+st,4*f,0,k*3*f)
  root[2]=.015*f
 elif mode=='hit':
  f=interp(t,[(0,0),(.12,1),(.28,.54),(.62,0),(1,0)])
  setp('root',3*f,0,3*f);setp('body',2*f,0,2*f);setp('head',3*f,1*f,-2*f)
  for st,k in [('L',1),('R',-1)]:
   setp('upper_paw.'+st,2.5*f,0,k*2*f);setp('ear.'+st,-4*f,0,k*4*f)
  root[2]=-.018*f
 elif mode=='defeated':
  f=interp(t,[(0,0),(.17,.24),(.44,.75),(.72,1),(1,1)])
  setp('root',12*f,0,14*f);setp('body',2*f,0,2.5*f);setp('head',3*f,0,3*f);setp('upper_paw.L',2.5*f,0,-1.5*f);setp('upper_paw.R',4*f,0,1.5*f)
  setp('ear.L',-3*f,0,4*f);setp('ear.R',-4*f,0,-4*f)
  root[1]=-.018*f;root[2]=-.025*f
 # Delayed appendages; defeat settles rather than bouncing back, hit and attack flick independently.
 if mode in ('idle','walk','run'):
  phase=t*2*math.pi*(2 if mode=='run' else 1); strength=1 if mode=='idle' else 1.45
  for j,b in enumerate(['tail_base','tail_middle','tail_curl','tail_tip']):setp(b,1.2*strength*math.sin(phase-j*.6),0,2.2*strength*math.sin(phase-j*.62))
  for st,k in [('L',1),('R',-1)]:setp('whisker.'+st,1.2*math.sin(phase+k*.7),0,1.3*k*math.sin(phase+k*.5))
 else:
  for j,b in enumerate(['tail_base','tail_middle','tail_curl','tail_tip']):setp(b,(-1 if mode=='defeated' else 1)*f*(1.7+j*.5),0,f*(1.3+j*.4))
  for st,k in [('L',1),('R',-1)]:setp('whisker.'+st,2*f,0,2*k*f)
 if mode in ('attack','hit','defeated','emerge'):
  m=mats(e,root);lo=min(float(skin(m,foot)[:,1].min()) for foot in feet);root[1]-=lo
  return (e,root),want,lift
 return stance(e,root,want,lift),want,lift
# Geometry audit: true index edges, no ratio claims for near-zero edges.
tri=a(5).reshape(-1,3);edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1); edges=edges[L>.002];L=L[L>.002]
newbuf=bytearray(); bufferid=len(d['buffers'])
def accessor(array,kind):
 arr=np.asarray(array,dtype='<f4');offset=len(newbuf);newbuf.extend(arr.tobytes());view=len(d['bufferViews']); d['bufferViews'].append({'buffer':bufferid,'byteOffset':offset,'byteLength':arr.nbytes});id=len(d['accessors']);x={'bufferView':view,'componentType':5126,'count':len(arr),'type':kind}
 if kind=='SCALAR':x.update(min=[float(arr.min())],max=[float(arr.max())])
 d['accessors'].append(x);return id
metrics={};out=[]
for mode,length in [('idle',1.6),('walk',1),('run',2/3),('attack',1),('hit',.6),('defeated',.8),('emerge',.9)]:
 count=round(length*30)+1;ts=np.linspace(0,length,count);eq=[];rr=[];fdata=[];peak=0.;severe=0;gap=[];lift_actual=[];marker_error=[]
 for j,t in enumerate(ts):
  (e,root),want,lift=pose(mode,t/length,length)
  if j==count-1 and mode in ('idle','walk','run'):e=eq[0].copy();root=rr[0].copy()
  eq.append(e);rr.append(root);m=mats(e,root);p=skin(m);rat=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)/L;peak=max(peak,float(rat.max()));severe+=int(np.count_nonzero(rat>1.6))
  for i,foot in enumerate(feet):
   low=float(p[foot,1].min());gap.append(abs(low) if lift[i]==0 else 0);lift_actual.append(low);marker_error.append(float(np.linalg.norm(p[foot].mean(0)-want[i])))
  fdata.append([float(t),float(rat.max()),int(np.count_nonzero(rat>1.6)),[float(p[foot,1].min()) for foot in feet]])
 eq=np.array(eq);rr=np.array(rr);a0=accessor(ts,'SCALAR'); anim={'name':mode,'samplers':[],'channels':[]}
 def track(b,path,val):
  i=len(anim['samplers']);anim['samplers'].append({'input':a0,'output':accessor(val,'VEC4' if path=='rotation' else 'VEC3'),'interpolation':'LINEAR'});anim['channels'].append({'sampler':i,'target':{'node':int(b),'path':path}})
 for i,b in enumerate(bones):track(b,'rotation',Rotation.from_matrix(R[i]@Rotation.from_euler('xyz',eq[:,i,:],degrees=True).as_matrix()).as_quat())
 track(bones[0],'translation',rr+T[0]);out.append(anim)
 metrics[mode]={'frames':count,'peak_ratio':peak,'severe_instances':severe,'max_planted_floor_error':max(gap),'peak_paw_lift':max(lift_actual),'max_marker_error':max(marker_error),'samples':fdata}
 print(mode,{k:v for k,v in metrics[mode].items() if k!='samples'},flush=True)
d['animations']=out;d['buffers'].append({'uri':'pom_eye_motion.bin','byteLength':len(newbuf)});dest=P.parent;(dest/'pom_eye_motion.bin').write_bytes(newbuf);P.write_text(json.dumps(d,separators=(',',':')));(dest/'pom_eye_motion_metrics.json').write_text(json.dumps(metrics,indent=2));(dest/'pom_eye_motion_contact.json').write_text(json.dumps({'paw_points':[v[x].tolist() for x in feet],'floor':[0,0],'edge_count':len(edges)}))
