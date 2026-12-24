import numpy as np,json,pathlib,math
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares
p=pathlib.Path('general_rig_structural/expressive_candidate');F=p/'general_pom_kai.gltf';d=json.load(open(F));D=np.load(p/'general_anatomy_data_final.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parent=D['parents'];rest=D['rest'];IB=np.linalg.inv(rest);N=len(names);idx={n:i for i,n in enumerate(names)};edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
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
from scipy.spatial.transform import Slerp
buf=bytearray();bi=len(d['buffers']);nodeids=d['skins'][0]['joints'];nmap={b:i for i,b in enumerate(nodeids)}
def acc(ar,kind):
 z=np.asarray(ar,dtype='<f4');off=len(buf);buf.extend(z.tobytes());vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':z.nbytes});ai=len(d['accessors']);rec={'bufferView':vi,'componentType':5126,'count':len(z),'type':kind}
 if kind=='SCALAR':rec.update(min=[float(z.min())],max=[float(z.max())])
 d['accessors'].append(rec);return ai
metrics={};out=[]
arm=['upper_arm.L','forearm.L','hand.L']
changed=[idx[n] for n in arm+[n for n in curl if n.startswith(('finger_','claw_'))]]
# Include descendants of affected bones; exact full-source edge audit retained at final.
family=set(changed)
for i,par in enumerate(parent):
 if par in family:family.add(i)
local_vertex=np.any(np.isin(ids,list(family))&(w>1e-8),axis=1)
local_mask=local_vertex[edges].any(1);local_edges=edges[local_mask];local_ids,local_remap=np.unique(local_edges,return_inverse=True);local_remap=local_remap.reshape(-1,2);local_L=L[local_mask]
print('local affected source vertices/edges',len(local_ids),len(local_edges),flush=True)
# Only the actual free hand changes. Existing guarded weapon chain, root, feet, head and all other roles remain identical.
for an in d['animations']:
 mode=an['name']
 if mode=='emerge':out.append(an);continue
 ts=a(an['samplers'][0]['input']).ravel();count=len(ts);Q=np.tile(R,(count,1,1,1));tr=np.tile(T[0],(count,1))
 for ch in an['channels']:
  s=an['samplers'][ch['sampler']];vals=a(s['output']);i=nmap[ch['target']['node']]
  if ch['target']['path']=='rotation':Q[:,i]=Rotation.from_quat(vals).as_matrix()
  elif ch['target']['path']=='translation':tr=vals
 target=[];gain=[];basehand=[]
 for f,t in enumerate(np.linspace(0,1,count)):
  q=Q[f].copy();m=mats(q,tr[f]);h=skin(m,hand).mean(0);basehand.append(h);s=np.sin(t*2*np.pi);c=np.cos(t*2*np.pi)
  if mode=='idle':
   # Point outward as command, snap hand back toward chest, open claws under nose, then rest.
   shift=interp(t,[(0,[0,0,0]),(.13,[.08,.07,.09]),(.29,[.13,.10,.15]),(.42,[.055,.04,.04]),(.57,[-.09,.10,.11]),(.76,[-.06,.05,.04]),(1,[0,0,0])]);claw=interp(t,[(0,0),(.15,-.85),(.32,-.9),(.49,.75),(.68,-.7),(1,0)])
  elif mode in ('walk','run'):
   z=np.sin(t*2*np.pi*(2 if mode=='run' else 1));zz=np.cos(t*2*np.pi*(2 if mode=='run' else 1))
   shift=np.array([.02*z,.045*(1-zz),.10*z])*(1.30 if mode=='run' else 1);claw=.75*z
  elif mode=='attack':
   shift=interp(t,[(0,[0,0,0]),(.25,[.09,.07,-.04]),(.53,[.10,.15,-.08]),(.65,[.04,.10,-.04]),(.74,[-.10,-.02,.13]),(.81,[.02,-.08,.09]),(1,[0,0,0])]);claw=interp(t,[(0,0),(.40,-.9),(.60,-.65),(.74,1),(.82,.75),(1,0)])
  elif mode=='hit':
   shift=interp(t,[(0,[0,0,0]),(.13,[.10,.15,-.09]),(.32,[.09,.10,-.03]),(.64,[-.04,.025,.06]),(1,[0,0,0])]);claw=-np.sin(np.pi*t)
  else:
   shift=interp(t,[(0,[0,0,0]),(.25,[.08,.06,.07]),(.53,[.07,-.055,.045]),(.79,[.025,-.02,.025]),(1,[0,0,0])]);claw=.8*np.sin(np.pi*t)
  if np.linalg.norm(shift)>.001:q=fit_arm(q,tr[f],arm,hand,h+shift,bound=18.)
  # Stagger claw tips distinctively. Point digit remains comparatively straight for command gesture.
  for k,nm in enumerate([n for n in curl if n.startswith(('finger_','claw_'))]):
   j=idx[nm];a0=np.zeros(3);factor=1.0 if not ('point' in nm and mode=='idle') else -.30
   a0[control[nm]['bend_axis']]=curl[nm]*claw*factor*control[nm]['bend_degrees']*.65
   q[j]=q[j]@Rotation.from_euler('xyz',a0,degrees=True).as_matrix()
  target.append(q)
  dr=Rotation.from_matrix(Q[f].transpose(0,2,1)@q).as_rotvec()
  for g in [1,.85,.7,.55,.4,.25,.12,0]:
   zq=Q[f]@Rotation.from_rotvec(dr*g).as_matrix();pos=skin(mats(zq,tr[f]),local_ids);rat=np.linalg.norm(pos[local_remap[:,0]]-pos[local_remap[:,1]],axis=1)/local_L
   if rat.max()<1.565 or g==0:break
  gain.append(g)
 target=np.array(target);gain=np.array(gain);final=[];peak=0.;severe=0;deviation=[];gaps=[]
 for f in range(count):
  g=min(gain[max(0,f-1):min(count,f+2)]);dr=Rotation.from_matrix(Q[f].transpose(0,2,1)@target[f]).as_rotvec();q=Q[f]@Rotation.from_rotvec(dr*g).as_matrix()
  # Restore every unaffected transform exactly instead of re-rounding. 
  changed=[idx[n] for n in arm+[n for n in curl if n.startswith(('finger_','claw_'))]]
  keep=np.ones(N,bool);keep[changed]=False;q[keep]=Q[f,keep]
  pos=skin(mats(q,tr[f]));rat=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L;peak=max(peak,float(rat.max()));severe+=int(np.sum(rat>1.6));deviation.append(float(np.linalg.norm(pos[hand].mean(0)-basehand[f])));gaps.append(float(pos[:,1].min()-skin(mats(Q[f],tr[f]))[:,1].min()));final.append(q)
 # Retain exact existing role data except selected free arm tracks. 
 n=json.loads(json.dumps(an));f=np.array(final);changed_nodes=[nodeids[j] for j in changed]
 for ch in n['channels']:
  if ch['target']['node'] in changed_nodes and ch['target']['path']=='rotation':
   j=nmap[ch['target']['node']];n['samplers'][ch['sampler']]['output']=acc(Rotation.from_matrix(f[:,j]).as_quat(),'VEC4')
 out.append(n);metrics[mode]={'peak':peak,'severe':severe,'added_hand_travel':max(deviation),'gain_min':float(gain.min()),'max_floor_delta':max(map(abs,gaps))};print(mode,metrics[mode],flush=True)
 assert severe==0 and max(map(abs,gaps))<.003
d['animations']=out;d['buffers'].append({'uri':'general_pom_kai_expressive_arms.bin','byteLength':len(buf)});d['extras']['motion_revision']='commander-expressive-arms-v1';(p/'general_pom_kai_expressive_arms.bin').write_bytes(buf);F.write_text(json.dumps(d,separators=(',',':')));(p/'expressive_arm_metrics.json').write_text(json.dumps(metrics,indent=2))
