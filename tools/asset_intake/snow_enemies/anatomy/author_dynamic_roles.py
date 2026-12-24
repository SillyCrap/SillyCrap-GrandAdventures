import numpy as np,json,pathlib,math
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares
p=pathlib.Path('general_rig_structural/candidate');F=p/'general_pom_kai.gltf';d=json.load(open(F));D=np.load(p/'general_anatomy_data_final.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parent=D['parents'];rest=D['rest'];IB=np.linalg.inv(rest);N=len(names);idx={n:i for i,n in enumerate(names)};edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
local=np.stack([rest[i] if par<0 else IB[par]@rest[i] for i,par in enumerate(parent)]);T=local[:,:3,3];R=local[:,:3,:3]
# Original glTF pre-existing motion data exactly retained as baseline; append new authored channels only.
raw=[(p/b['uri']).read_bytes() for b in d['buffers']]
def a(i):
 ac=d['accessors'][i];vv=d['bufferViews'][ac['bufferView']];return np.frombuffer(raw[vv['buffer']],dtype='<f4',count=ac['count']*{'SCALAR':1,'VEC3':3,'VEC4':4}[ac['type']],offset=vv.get('byteOffset',0)+ac.get('byteOffset',0)).reshape(ac['count'],-1)
def mats(q,tr):
 m=np.tile(np.eye(4),(N,1,1));m[:,:3,:3]=q;m[:,:3,3]=T;m[0,:3,3]=tr
 for i,par in enumerate(parent):
  if par>=0:m[i]=m[par]@m[i]
 return m@IB
def skin(m,sel=None):
 pp=v if sel is None else v[sel];jj=ids if sel is None else ids[sel];ww=w if sel is None else w[sel]
 return np.sum((np.einsum('vkij,vj->vki',m[jj,:3,:3],pp)+m[jj,:3,3])*ww[:,:,None],axis=1)
control=json.load(open(p/'general_anatomy_control_audit.json'));labels=json.load(open(p/'general_pom_kai_anatomy_labels.json'));sp={x['name']:x for x in labels['controls']}
# Actual source markers: hand flesh/claws, rigid pole blade/grip, actual sole samples; select deterministically.
def select(fn,count=120):
 x=np.flatnonzero(fn);return x[np.linspace(0,len(x)-1,min(count,len(x))).astype(int)]
dom=ids[np.arange(len(v)),w.argmax(1)];x,y,z=v.T
hand=select((x>.43)&(y>.91)&(y<1.16)&(z>.34),180)
pole=select((np.sum(np.where(ids==idx['staff'],w,0),axis=1)>.995)&(y>1.70),100)
grip=select((x<-.64)&(y>.73)&(y<.90)&(z>.13)&(z<.28),120)
shaft=select((np.sum(np.where(ids==idx['staff'],w,0),axis=1)>.95)&(y<.08),100)
feet=[]
for side in ['L','R']:
 m=(dom==idx['foot.'+side])|np.isin(dom,[idx['toe_%d.%s'%(k,side)] for k in range(1,5)])
 sel=np.flatnonzero(m);low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
body=select(np.isin(dom,[idx[k] for k in ['hips','chest','head','thigh.L','thigh.R','pauldron.L','pauldron.R','apron_front']]),1000)
def sm(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def interp(t,points):
 for i in range(len(points)-1):
  a0,y=points[i];b0,z=points[i+1]
  if t<=b0:return np.asarray(y)+(np.asarray(z)-np.asarray(y))*sm((t-a0)/(b0-a0))
 return np.asarray(points[-1][1])
def arc(t,a,b,h):
 if t<=a or t>=b:return 0.
 return h*np.sin(np.pi*(t-a)/(b-a))**2
def gain_sign(item,desired):
 j=idx[item];info=control[item];a=info['bend_axis'];head=np.array(sp[item]['head']);tip=np.array(sp[item]['tip']);axis=rest[j,:3,a];vec=tip-head
 plus=Rotation.from_rotvec(axis*.15).apply(vec)+head;minus=Rotation.from_rotvec(-axis*.15).apply(vec)+head
 return 1 if desired(plus)>desired(minus) else -1
curl={key:gain_sign(key,lambda q:-np.linalg.norm(q-np.array([.53,1.025,.40]))) for key in control if key.startswith('finger_') or key.startswith('claw_')}
curl.update({key:gain_sign(key,lambda q:-np.linalg.norm(q-np.array([-.65,.82,.19]))) for key in control if key.startswith('grip_')})
toe={key:gain_sign(key,lambda q:q[1]) for key in control if key.startswith('toe_')}
def fit_arm(q,tr,active,marker,target,extra_marker=None,extra_target=None,bound=15.):
 active=[idx[n] for n in active];q0=q.copy()
 def corrected(a):
  out=q0.copy();out[active]=q0[active]@Rotation.from_euler('xyz',a.reshape(len(active),3),degrees=True).as_matrix();return out
 def residual(a):
  m=mats(corrected(a),tr);out=(skin(m,marker).mean(0)-target)*10
  if extra_marker is not None:out=np.r_[out,(skin(m,extra_marker).mean(0)-extra_target)*4]
  return np.r_[out,a*.004]
 sol=least_squares(residual,np.zeros(len(active)*3),bounds=(-bound,bound),max_nfev=22).x
 return corrected(sol)
def add_local(q,nm,rot):i=idx[nm];q[i]=q[i]@Rotation.from_euler('xyz',rot,degrees=True).as_matrix()
def set_new(q,nm,intensity,sign=1.):
 j=idx[nm];info=control[nm];ax=np.zeros(3);ax[info['bend_axis']]=np.clip(intensity,-1,1)*info['bend_degrees']*sign;q[j]=R[j]@Rotation.from_euler('xyz',ax,degrees=True).as_matrix()
def pose(mode,t,q0,tr0):
 q=q0.copy();tr=tr0.copy();s=np.sin(t*2*np.pi);c=np.cos(t*2*np.pi)
 delta_hand=np.zeros(3);delta_pole=np.zeros(3);delta_grip=np.zeros(3);claw=0.;flap=0.;shake=0.;toephase=0.;jaw=0.;brow=0.;gaze=0.;hop=0.;root_ang=None
 if mode=='idle':
  # Commander's imperious watch: a deliberate head-turn, foreclaw opens and points, armor follows.
  f=interp(t,[(0,0),(.17,1),(.36,.65),(.58,-.4),(.8,-.25),(1,0)])
  delta_hand=np.array([.035*f,.035*f,.045*f]);claw=-.50*f;flap=.20*s;shake=.4*s;gaze=.65*f;brow=.5*f;jaw=.4*max(0,f)
  add_local(q,'head',[1.5*f,7*f,2.0*f]);root_ang=[1.0*s,3.0*f,1.0*s]
 elif mode in ('walk','run'):
  phase=t*(1 if mode=='walk' else 2);s=np.sin(phase*2*np.pi);c=np.cos(phase*2*np.pi);f=1 if mode=='walk' else 1.35
  delta_hand=np.array([.02*s,.03*c,.055*s])*f;claw=.25*s;flap=.52*s;shake=.65*s;toephase=phase;gaze=.35*s;jaw=.15
  # Root posture is restrained over existing actual fitted contact; stronger free-arm and separate tip acting read as purposeful march.
  root_ang=[-.5*f,2.2*s,1.2*s];add_local(q,'head',[1.2*c,-1.5*s,1.4*s])
 elif mode=='attack':
  # Broad, clear windup and strike. Root motion is purely visual; .74 damage marker remains unchanged.
  f=interp(t,[(0,0),(.20,-.5),(.43,-1),(.60,-1),(.67,-.7),(.74,1),(.82,.65),(1,0)])
  claw=interp(t,[(0,0),(.25,-.8),(.52,-.95),(.66,-.50),(.75,1),(.84,.6),(1,0)])
  delta_hand=interp(t,[(0,[0,0,0]),(.30,[.06,.09,-.04]),(.57,[.07,.14,-.08]),(.74,[-.07,-.025,.16]),(.84,[-.01,-.03,.07]),(1,[0,0,0])])
  delta_pole=interp(t,[(0,[0,0,0]),(.32,[-.02,.065,-.10]),(.57,[-.04,.09,-.18]),(.74,[.045,.02,.23]),(.84,[.015,.02,.09]),(1,[0,0,0])])
  delta_grip=np.array([.012*f,.02*max(0,-f),.055*f]);flap=.90*f;shake=.85*f;gaze=.9*f;brow=.85*f;jaw=.95*max(0,f)
  root_ang=[-8*f,22*f,3.0*f];tr[2]=T[0,2]+.105*f;tr[0]=T[0,0]+.035*f
  hop=arc(t,.37,.72,.265)+arc(t,.77,.92,.035)
  add_local(q,'head',[-4*f,-3*f,3*f])
 elif mode=='hit':
  f=interp(t,[(0,0),(.11,1),(.30,.58),(.63,-.12),(1,0)])
  root_ang=[12*f,0,-8*f];tr[2]=T[0,2]-.065*f;delta_hand=np.array([.045,.12,-.10])*f;claw=-.8*f;flap=.9*f;shake=1*f;jaw=.75*f;gaze=-.7*f;brow=-.8*f;add_local(q,'head',[4*f,3*f,-4*f])
 elif mode=='defeated':
  f=sm((t-.15)/.65);delta_hand=np.array([.02,-.045,.02])*f;claw=.58*f;flap=-.3*f;shake=-.6*f;jaw=.4*f;brow=-.6*f;gaze=-.1*f
 elif mode=='emerge':
  # Actual rising actor .90s. Free claw comes forward from below the snow, opens, paws/rakes,
  # curls and pulls body free. Right hand stays on real pole, then visible snow shake at .65s fraction.
  reach=interp(t,[(0,0),(.19,.12),(.35,.95),(.46,1),(.59,-.8),(.70,-.55),(.88,.12),(1,0)])
  claw=interp(t,[(0,.1),(.22,-.7),(.40,-1),(.52,.9),(.64,.65),(.80,-.15),(1,0)])
  delta_hand=interp(t,[(0,[0,0,0]),(.22,[.025,.08,.055]),(.42,[.045,.18,.15]),(.59,[-.04,-.09,.085]),(.73,[-.015,-.065,-.03]),(1,[0,0,0])])
  delta_pole=interp(t,[(0,[0,0,0]),(.33,[.015,.13,.025]),(.58,[.01,.07,.05]),(.78,[0,.01,0]),(1,[0,0,0])])
  delta_grip=np.array([0,.027*max(0,reach),.03*reach]);shake=interp(t,[(0,0),(.42,0),(.55,.15),(.65,1),(.74,-1),(.83,.7),(.92,-.3),(1,0)])
  flap=.85*reach+.18*shake;gaze=.6*reach;brow=.8*reach;jaw=.8*max(0,reach)+.25*max(0,shake);root_ang=[-8*reach,4*shake,3*shake];tr[2]=T[0,2]+.055*reach
  add_local(q,'head',[4*reach,6*shake,-5*shake])
 # Compute actual source hand/shaft/grip trajectories before rigid whole-model root pose changes.
 m=mats(q,tr0);h0=skin(m,hand).mean(0);p0=skin(m,pole).mean(0);g0=skin(m,grip).mean(0)
 if np.linalg.norm(delta_hand)>.001:q=fit_arm(q,tr0,['upper_arm.L','forearm.L','hand.L'],hand,h0+delta_hand,bound=17.)
 if np.linalg.norm(delta_pole)>.001:q=fit_arm(q,tr0,['upper_arm.R','forearm.R','hand.R'],pole,p0+delta_pole,grip,g0+delta_grip,bound=11.)
 if root_ang is not None:q[0]=R[0]@Rotation.from_euler('xyz',root_ang,degrees=True).as_matrix()
 # Actual finger curling, individual digits with staggered follow-through.
 for i,nm in enumerate(curl):
  strength=claw
  if mode=='attack' and nm.startswith('claw_'):strength+=.20*np.sin(t*2*np.pi-i*.45)*np.sin(np.pi*t)
  if mode=='emerge' and (nm.startswith('claw_') or nm.startswith('finger_')):strength+=.14*np.sin(t*2*np.pi-i*.5)*np.sin(np.pi*t)
  if nm.startswith('grip_'):strength=.24*max(-.5,claw)+.12*shake
  set_new(q,nm,strength*.87,curl[nm])
 for nm,sgn in toe.items():
  side=0 if nm.endswith('.L') else .5
  if mode in ('walk','run'):
   ph=(toephase+side)%1;f=arc(ph,.55,1,.72);k=f
  elif mode=='attack':k=.65*hop/.265-.20*max(0,flap)
  elif mode=='emerge':k=.35*max(0,flap)
  elif mode=='defeated':k=-.30*abs(shake)
  else:k=.07*s
  set_new(q,nm,k,sgn)
 for nm in ['plume_mid','plume_tip','ear_tip.L','ear_tip.R','tail_tip_flex']:
  delay=.40 if 'tip' in nm else .10
  if mode in ('walk','run','idle'):x0=.64*np.sin((t*(2 if mode=='run' else 1))*2*np.pi-delay)
  else:x0=shake*.80 +.14*np.sin(t*2*np.pi-delay)*np.sin(np.pi*t)
  set_new(q,nm,x0,1 if nm.endswith('.L') or 'plume' in nm else -1)
 for i,nm in enumerate([x for x in control if 'panel.' in x]):
  side=1 if nm.endswith('.L') else -1
  amt=flap*.65*side
  if mode in ('idle','walk','run'):amt=.45*np.sin(t*2*np.pi*(2 if mode=='run' else 1)-i*.4)
  if mode=='defeated':amt=.25*side*abs(shake)
  set_new(q,nm,amt)
 for i,nm in enumerate(['pauldron.L','pauldron.R','fauld.L','fauld.R','apron_front']):
  side=1 if nm.endswith('.L') else -1;amt=.60*flap*side
  if mode in ('walk','run'):amt=.5*np.sin(toephase*2*np.pi+(0 if side==1 else np.pi))
  if nm=='apron_front':amt=.45*flap
  set_new(q,nm,amt)
 set_new(q,'jaw_lower',jaw*.8,-1);set_new(q,'eye_gaze',gaze*.75);set_new(q,'brow.L',brow*.7);set_new(q,'brow.R',-brow*.65)
 return q,tr,hop
buf=bytearray();bi=len(d['buffers'])
def acc(ar,kind):
 z=np.asarray(ar,dtype='<f4');off=len(buf);buf.extend(z.tobytes());vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':z.nbytes});ai=len(d['accessors']);x={'bufferView':vi,'componentType':5126,'count':len(z),'type':kind}
 if kind=='SCALAR':x.update(min=[float(z.min())],max=[float(z.max())])
 d['accessors'].append(x);return ai
metrics={};out=[];oldan=d['animations'];nodeids=d['skins'][0]['joints'];nmap={b:i for i,b in enumerate(nodeids)}
for an in oldan:
 mode=an['name'];ch=an['channels'];length=max(float(a(s['input']).max()) for s in an['samplers']);count=round(length*30)+1;times=np.linspace(0,length,count)
 oldQ=np.tile(R,(count,1,1,1));oldTr=np.tile(T[0],(count,1))
 for channel in ch:
  smp=an['samplers'][channel['sampler']];ts=a(smp['input']).ravel();values=a(smp['output']);i=nmap[channel['target']['node']]
  # existing source v5 tracks sampled at uniform frame count; exact endpoint. 
  if len(values)!=count:
   vv=np.stack([np.interp(times,ts,values[:,k]) for k in range(values.shape[1])],axis=1)
  else:vv=values
  if channel['target']['path']=='rotation':oldQ[:,i]=Rotation.from_quat(vv).as_matrix()
  if channel['target']['path']=='translation' and i==0:oldTr=vv
 # Author explicit pose curves from actual source surface marker fitting.
 targets=[];trs=[];hops=[]
 for f in range(count):
  q,tr,h=pose(mode,f/(count-1),oldQ[f],oldTr[f]);targets.append(q);trs.append(tr);hops.append(h)
 targets=np.array(targets);trs=np.array(trs);hops=np.array(hops)
 delta=np.array([Rotation.from_matrix(oldQ[f].transpose(0,2,1)@targets[f]).as_rotvec() for f in range(count)])
 # Rigid root is never attenuated; additional anatomical pose changes are limited by complete actual source skin.
 gains=[];before=[]
 def mesh_ratio(q,tr):
  pos=skin(mats(q,tr));ratio=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L;return pos,ratio
 def compose(f,g):
  q=oldQ[f]@Rotation.from_rotvec(delta[f]*g).as_matrix();q[0]=targets[f,0];return q
 for f in range(count):
  for k in [1.,.80,.65,.50,.38,.25,.12,0.]:
   q=compose(f,k);pos,ratio=mesh_ratio(q,trs[f])
   if ratio.max()<1.565:break
  gains.append(k);before.append(float(ratio.max()))
 # Coherent conservative frame-to-frame gain envelope rather than jerky per-key clipping.
 gg=np.array(gains);smoothgain=np.array([min(gg[max(0,i-1):min(count,i+2)]) for i in range(count)])
 peak=0;severe=0;grounderr=0;max_sole=0;max_lift=0;stats=[];actual_q=[];actual_tr=[];gbody=0
 active=[idx['upper_arm.R'],idx['forearm.R'],idx['hand.R']]
 for f in range(count):
  q=compose(f,smoothgain[f]);tr=trs[f].copy();m=mats(q,tr)
  # Ensure the staff tip doesn't hold both feet aloft. Correct only actual right arm chain by small angles on grounded phases. 
  if mode!='defeated':
   lowfoot=min(float(skin(m,ft)[:,1].min()) for ft in feet);lowstaff=float(skin(m,shaft)[:,1].min())
   if lowfoot-lowstaff>.006:
    q0=q.copy()
    def qc(a):
     qq=q0.copy();qq[active]=q0[active]@Rotation.from_euler('xyz',a.reshape(3,3),degrees=True).as_matrix();return qq
    def re(a):
     lo=float(skin(mats(qc(a),tr),shaft)[:,1].min());return np.r_[max(0.,lowfoot+.001-lo)*50,a*.017]
    sol=least_squares(re,np.zeros(9),bounds=(-4.8,4.8),max_nfev=22).x
    for k in [1.,.75,.5,.25,0.]:
     qq=qc(sol*k);_,rr=mesh_ratio(qq,tr)
     if rr.max()<1.575:break
    q=qq
  pos,ratio=mesh_ratio(q,tr)
  if ratio.max()>1.6:
   # Fall back to previous structural baseline mixed only with rigid new root orientation.
   q=compose(f,0.);pos,ratio=mesh_ratio(q,tr);smoothgain[f]=0
  tr[1]+=hops[f]-float(pos[:,1].min())
  pp=pos.copy();pp[:,1]+=hops[f]-float(pos[:,1].min())
  lows=[float(pp[ft,1].min()) for ft in feet];g=float(pp[:,1].min());peak=max(peak,float(ratio.max()));severe+=int(np.sum(ratio>1.6));grounderr=max(grounderr,abs(g-hops[f]));max_sole=max(max_sole,min(lows)-g);max_lift=max(max_lift,abs(lows[0]-lows[1]))
  stats.append({'frame':f,'time':f/(count-1),'gain':float(smoothgain[f]),'peak':float(ratio.max()),'severe':int(np.sum(ratio>1.6)),'floor':g,'hop':float(hops[f]),'sole':[float(l) for l in lows],'hand':pp[hand].mean(0).tolist(),'blade':pp[pole].mean(0).tolist()})
  actual_q.append(q);actual_tr.append(tr)
  if mode=='defeated' and f==count-1:
   # All physical body vertices except toes/weapon; actual broad surface terminal support fixture.
   bd=np.flatnonzero(np.isin(dom,[idx[k] for k in ['hips','chest','head','thigh.L','thigh.R','pauldron.L','pauldron.R','apron_front']]))
   contact=bd[pp[bd,1]-g<.025];gbody=float(np.min(pp[bd,1])-g);terminal=v[contact].tolist()
 actual_q=np.array(actual_q);actual_tr=np.array(actual_tr)
 if mode in ('idle','walk','run','emerge'):
  actual_q[-1]=actual_q[0];actual_tr[-1]=actual_tr[0]
 input_id=acc(times,'SCALAR');new={'name':mode,'samplers':[],'channels':[]}
 def track(b,path,vals):
  i=len(new['samplers']);new['samplers'].append({'input':input_id,'output':acc(vals,'VEC4' if path=='rotation' else 'VEC3'),'interpolation':'LINEAR'});new['channels'].append({'sampler':i,'target':{'node':int(b),'path':path}})
 for i,b in enumerate(nodeids):track(b,'rotation',Rotation.from_matrix(actual_q[:,i]).as_quat())
 track(nodeids[0],'translation',actual_tr);out.append(new)
 metrics[mode]={'frames':count,'peak':peak,'severe':severe,'minimum_gain':float(smoothgain.min()),'mean_gain':float(smoothgain.mean()),'max_floor_error':grounderr,'max_support_foot_gap':max_sole,'max_paw_airborne_difference':max_lift,'max_hop':float(hops.max()),'terminal_body_gap':gbody,'terminal_body_points':len(terminal) if mode=='defeated' else 0,'samples':stats}
 print('ROLE',mode,{k:v for k,v in metrics[mode].items() if k!='samples'},flush=True)
d['animations']=out;d['buffers'].append({'uri':'general_pom_kai_anatomy_v2_motion.bin','byteLength':len(buf)});d['extras']['motion_revision']='dynamic-67-joint-heavy-dig-and-strike';(p/'general_pom_kai_anatomy_v2_motion.bin').write_bytes(buf);F.write_text(json.dumps(d,separators=(',',':')))
json.dump(metrics,open(p/'general_pom_kai_dynamic_metrics.json','w'),indent=2)
fixture={'paw_points':[v[ix].tolist() for ix in feet],'terminal_body_contact_points':terminal}
weighted=np.sum(np.where(ids==idx['staff'],w,0),axis=1)>.999;pts=v[weighted];end=[pts[np.argmin(pts[:,1])],pts[np.argmax(pts[:,1])]];fixture['staff_endpoints']=np.array(end).tolist();fixture['staff_length']=float(np.linalg.norm(end[1]-end[0]));fixture['free_claw_points']=v[hand].tolist();fixture['blade_points']=v[pole].tolist()
json.dump(fixture,open(p/'general_pom_kai_motion_contact.json','w'))
