# Evaluate source-space skinned triangles and scale unsafe gait excursions globally per clip.
import sys,pathlib,numpy as np,json
from scipy.spatial.transform import Rotation
p=pathlib.Path(sys.argv[1]); root=p.parent;d=json.load(open(p))
raw=[bytearray((root/b['uri']).read_bytes()) for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
v=a(0).astype(float);attrs=d['meshes'][0]['primitives'][0]['attributes'];ids=np.column_stack([a(attrs['JOINTS_0']),a(attrs['JOINTS_1'])]);w=np.column_stack([a(attrs['WEIGHTS_0']),a(attrs['WEIGHTS_1'])]).astype(float);w/=w.sum(1,keepdims=True)
bones=d['skins'][0]['joints'];names=[d['nodes'][i]['name'] for i in bones];n=len(bones);I={b:i for i,b in enumerate(bones)};parents=np.full(n,-1);T=[];R=[];S=[]
for i,b in enumerate(bones):
 nd=d['nodes'][b];T.append(nd.get('translation',[0,0,0]));R.append(nd.get('rotation',[0,0,0,1]));S.append(nd.get('scale',[1,1,1]))
 for k in nd.get('children',[]):
  if k in I:parents[I[k]]=i
T=np.array(T);R=Rotation.from_quat(R).as_matrix();S=np.array(S)
IB=a(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
def worldmat(Q,tr):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=Q*S[:,None,:];m[:,:3,3]=T;m[0,:3,3]=tr;done=set()
 def step(i):
  if i in done:return
  k=parents[i]
  if k>=0:step(k);m[i]=m[k]@m[i]
  done.add(i)
 for i in range(n):step(i)
 return m
def matrices(Q,tr):return worldmat(Q,tr)@IB
def skin(m,sel=None):
 pp=v if sel is None else v[sel];jj=ids if sel is None else ids[sel];ww=w if sel is None else w[sel]
 return np.sum((np.einsum('vkij,vj->vki',m[jj,:3,:3],pp)+m[jj,:3,3])*ww[:,:,None],axis=1)
feet=[]
for nm in ['foot.L','foot.R']:
 sel=np.flatnonzero(ids[np.arange(len(v)),w.argmax(1)]==names.index(nm)); low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
tri=a(5).reshape(-1,3);edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);edges=edges[L>.002];L=L[L>.002]



from scipy.spatial.transform import Slerp
W=np.linalg.inv(IB);hips=[names.index('hip.'+s)for s in ['L','R']];hocks=[names.index('hock.'+s)for s in ['L','R']];feet_i=[names.index('foot.'+s)for s in ['L','R']];toes_i=[names.index('toe.'+s)for s in ['L','R']];body=names.index('body');root_i=names.index('root');dom=ids[np.arange(len(v)),w.argmax(1)];soles=[]
for f,t in zip(feet_i,toes_i):
 sel=np.flatnonzero((dom==f)|(dom==t));soles.append(sel[np.argsort(v[sel,1])[:900]])
def interp(t,keys):
 for i in range(1,len(keys)):
  a,b=keys[i-1],keys[i]
  if t<=b[0]:
   f=np.clip((t-a[0])/(b[0]-a[0]),0.,1.);f=f*f*(3-2*f);return np.asarray(a[1])*(1-f)+np.asarray(b[1])*f
 return np.asarray(keys[-1][1])
def align(a,b):
 a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);c=np.cross(a,b);d=np.clip(a@b,-1,1);ang=np.arctan2(np.linalg.norm(c),d)
 if np.linalg.norm(c)<1e-8:return np.eye(3)
 return Rotation.from_rotvec(c/np.linalg.norm(c)*ang).as_matrix()
def xrot(deg):return Rotation.from_euler('x',deg,degrees=True).as_matrix()
def solve(q,tr,targets,orientations):
 for hip,hock,foot,A,F in zip(hips,hocks,feet_i,targets,orientations):
  g=worldmat(q,tr);H=g[hip,:3,3];axis=A-H;dist=np.linalg.norm(axis);direction=axis/max(dist,1e-6);l1=np.linalg.norm(T[hock]);l2=np.linalg.norm(T[foot]);dd=np.clip(dist,abs(l1-l2)+.005,l1+l2-.006);A=H+direction*dd
  restbend=W[hock,:3,3]-W[hip,:3,3];bend=restbend-direction*(restbend@direction);bend/=max(np.linalg.norm(bend),1e-6);aa=(l1*l1-l2*l2+dd*dd)/(2*dd);bb=np.sqrt(max(l1*l1-aa*aa,0));K=H+direction*aa+bend*bb
  GH=align(g[hip,:3,:3]@T[hock],K-H)@g[hip,:3,:3];q[hip]=g[parents[hip],:3,:3].T@GH
  g=worldmat(q,tr);GK=align(g[hock,:3,:3]@T[foot],A-K)@g[hock,:3,:3];q[hock]=g[hip,:3,:3].T@GK
  g=worldmat(q,tr);q[foot]=g[hock,:3,:3].T@F
 return q
def eval_pose(q,tr):
 p=skin(matrices(q,tr));rat=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)/L;return p,rat
# Body center of mass trajectory: load pelvis down/back, extend up and
# drive forward, recoil/tuck, then deep bent-leg impact before follow-through.
# Actual source body has no second fake ballistic lift: capsule owns flight.
# values: source root y, source root z offset, body pitch deg, ankle y offset,
# ankle z offset, foot pitch deg. Both ground targets fixed before launch.
attack=[(0,[0,0,0,0,0,0]),(.09,[-.035,-.025,5,0,0,-3]),(.135,[.075,.025,-4,0,0,6]),(.19,[.10,.04,-5,.015,-.025,8]),(.27,[.045,.02,4,.085,-.038,-6]),(.35,[.06,.015,5,.04,.012,-5]),(.455,[.0,.01,5,0,0,5]),(.515,[-.035,.035,6,0,0,-3]),(.62,[.04,.02,-3,0,0,2]),(.76,[0,0,0,0,0,0]),(1,[0,0,0,0,0,0])]
# Independent emergence kick retains the exact claws-first source root and
# original arm action. New hocks are used only late, after eyes/head emerge.
emerge=[(0,[0,0,0,0,0,0]),(.63,[0,0,0,0,0,0]),(.73,[-.04,0,5,0,0,-7]),(.81,[.035,0,-5,.03,0,12]),(.92,[0,0,3,.05,0,-8]),(1.07,[-.03,0,5,0,0,-5]),(1.22,[0,0,0,0,0,0]),(1.35,[0,0,0,0,0,0])]
# Add actual new hock native tracks rather than modifying root at runtime.
new=bytearray();buf=len(d['buffers'])
def add_track(clip,i,times,qs):
 while len(new)%4:new.append(0)
 q=np.ascontiguousarray(qs,dtype='<f4');off=len(new);new.extend(q.tobytes());view=len(d['bufferViews']);d['bufferViews'].append({'buffer':buf,'byteOffset':off,'byteLength':q.nbytes});acc=len(d['accessors']);d['accessors'].append({'bufferView':view,'componentType':5126,'count':len(q),'type':'VEC4'});ss=len(clip['samplers']);clip['samplers'].append({'input':times,'output':acc,'interpolation':'LINEAR'});clip['channels'].append({'sampler':ss,'target':{'node':bones[i],'path':'rotation'}})
# Local belly-contact corrective specifically for the physical preload and
# touchdown. Source leg hocks/toes remain actual links, existing source
# pounce and arm animation untouched outside six stance keys.
source_mesh=d['meshes'][0];old_targets=source_mesh['primitives'][0]['targets'];old_names=source_mesh['extras']['targetNames'];old_count=len(old_targets);source_node=next(i for i,x in enumerate(d['nodes'])if x.get('mesh')==0)
def sparse_read(i):
 a0=d['accessors'][i];q0=np.zeros((a0['count'],3));ss=a0['sparse'];iv=d['bufferViews'][ss['indices']['bufferView']];vv=d['bufferViews'][ss['values']['bufferView']];ix=np.frombuffer(raw[iv['buffer']],dtype='<u4',offset=iv.get('byteOffset',0),count=ss['count']);vals=np.frombuffer(raw[vv['buffer']],dtype='<f4',offset=vv.get('byteOffset',0),count=ss['count']*3).reshape(-1,3);q0[ix]=vals;return q0
orig_d=[sparse_read(t['POSITION'])for t in old_targets];new=bytearray();buf=len(d['buffers'])
def append_view(x):
 while len(new)%4:new.append(0)
 x=np.ascontiguousarray(x);off=len(new);new.extend(x.tobytes());i=len(d['bufferViews']);d['bufferViews'].append({'buffer':buf,'byteOffset':off,'byteLength':x.nbytes});return i
def sparse_delta(delta,ix):
 iv=append_view(ix.astype('<u4'));vv=append_view(delta[ix].astype('<f4'));i=len(d['accessors']);d['accessors'].append({'componentType':5126,'count':len(v),'type':'VEC3','min':np.minimum(delta[ix].min(0),0).tolist(),'max':np.maximum(delta[ix].max(0),0).tolist(),'sparse':{'count':len(ix),'indices':{'bufferView':iv,'componentType':5125},'values':{'bufferView':vv}}});return i
clip=next(c for c in d['animations']if c['name']=='attack');tracks={d['nodes'][c['target']['node']]['name']:c for c in clip['channels']if c['target']['path']=='rotation'};trs=next(c for c in clip['channels']if c['target']['path']=='translation');ti=clip['samplers'][trs['sampler']]['input'];ts=a(ti).ravel();rt=a(clip['samplers'][trs['sampler']]['output']);out=[a(clip['samplers'][tracks[nm]['sampler']]['output'])for nm in names];Q0=np.array([Rotation.from_quat(q).as_matrix()for q in out]).transpose(1,0,2,3);wc=next(c for c in clip['channels']if c['target']['path']=='weights');oldw=a(clip['samplers'][wc['sampler']]['output']).reshape(len(ts),old_count);base_d=[sum((orig_d[j]*float(row[j])for j in range(old_count)if row[j]>.00001),np.zeros_like(v))for row in oldw]
UV,inv=np.unique(np.round(v,5),axis=0,return_inverse=True);N=len(UV);counts=np.bincount(inv,minlength=N);EU=np.unique(np.sort(inv[edges],axis=1),axis=0);EU=EU[EU[:,0]!=EU[:,1]];EL=np.linalg.norm(UV[EU[:,0]]-UV[EU[:,1]],axis=1);EU=EU[EL>.0018];EL=EL[EL>.0018];ea,eb=EU.T
def smooth(x):x=np.clip(x,0,1);return x*x*(3-2*x)
# Lower body including centrally weighted fur can compress only where floor
# contact occurs. The face/eye, upper fur, tail and all arms stay untouched.
mob=smooth((.42-UV[:,1])/.12)*smooth((.71-UV[:,2])/.13);mob*=1-.80*smooth((.05-UV[:,1])/.035)*smooth((UV[:,2]-.14)/.10);active=(mob[ea]+mob[eb])>.001;ea=ea[active];eb=eb[active];EL=EL[active]
# Source foot/leg weighting helps protect actual distal sole surface.
legids=hips+hocks+feet_i+toes_i;distal=np.sum(w*np.isin(ids,feet_i+toes_i),axis=1)
bodyweight=np.sum(w*(ids==body),axis=1)
bodyfactor=np.clip(1-distal,.0,1.0)
def contact_pbd(pp):
 P=np.zeros((N,3));np.add.at(P,inv,pp);P/=counts[:,None];O=P.copy()
 # Source fleshy/furry lower belly has an actual soft contact patch. A
 # smooth local floor flatten lets the center of mass lower into the bent
 # legs while the already-planted distal toes remain on solid snow.
 lowest=float(P[:,1].min());h=.095
 if lowest<0:
  eligible=P[:,1]<h;P[eligible,1]=np.maximum(P[eligible,1],(P[eligible,1]-lowest)/(h-lowest)*h)
 contact=P.copy()
 for it in range(480):
  dv=P[eb]-P[ea];length=np.linalg.norm(dv,axis=1);ratio=length/EL;sel=(ratio>1.36)|(ratio<.58)
  if not sel.any():break
  ia,ib=ea[sel],eb[sel];target=np.clip(ratio[sel],.58,1.36)*EL[sel];corr=dv[sel]*((length[sel]-target)/np.maximum(length[sel],1e-6))[:,None];den=mob[ia]+mob[ib];shift=np.zeros_like(P);num=np.zeros(N);np.add.at(shift,ia,corr*(mob[ia]/den)[:,None]);np.add.at(shift,ib,-corr*(mob[ib]/den)[:,None]);np.add.at(num,ia,1);np.add.at(num,ib,1);P+=shift/np.maximum(num[:,None],1.)*.87;P+=(contact-P)*(.00010*mob[:,None]);P[:,1]=np.maximum(P[:,1],0.)
  if it%60==59:
   delta=(P-O)[inv];p2=pp+delta;rr=np.linalg.norm(p2[edges[:,0]]-p2[edges[:,1]],axis=1)/L
   if rr.max()<1.575 and p2[:,1].min()>-.002:break
 Delta=(P-O)[inv];return pp+Delta,Delta
# Full native-source pose six stance keys; couple of independent hock
# corrections no model-bound scale. Grounded actual source foot targets
# from exact prior accepted source pose retained throughout loading.
extra={1:.020,2:.052,3:.035,14:.014,15:.046,16:.038,17:.014};targets=[];names_new=[];frame_target={};Deltas=base_d.copy();Qs=list(Q0.copy());Trs=list(rt.copy());report=[]
for f,amount in extra.items():
 q0=Q0[f].copy();tr0=rt[f].copy();M0=worldmat(q0,tr0);foot_target=[M0[i,:3,3] for i in feet_i];orientation=[M0[i,:3,:3] for i in feet_i];
 for g in [1.,.85,.65,.45,.25,0.]:
  tr=tr0.copy();tr[1]-=amount*g;q=solve(q0.copy(),tr,foot_target,orientation);pp,rat=eval_pose(q,tr);P,D=contact_pbd(pp);newrat=np.linalg.norm(P[edges[:,0]]-P[edges[:,1]],axis=1)/L
  if newrat.max()<1.595 and P[:,1].min()>-.004 and np.linalg.norm(D,axis=1).max()<.082:break
 # Corrective in bind space relative to true native skin pose; add source
 # normals adapted to actual geometric change to avoid dark creases.
 if g<=0.:print('hold original frame',f,flush=True);continue
 ix=np.flatnonzero(np.linalg.norm(D,axis=1)>1e-6);bind_delta=np.zeros_like(D);mats=matrices(q,tr);B=np.sum(mats[ids[ix],:3,:3]*w[ix,:,None,None],axis=1);bind_delta[ix]=np.linalg.solve(B,D[ix,:,None]).ravel().reshape(-1,3)
 source_n=a(1).astype(float);tri=a(5).reshape(-1,3)
 def geom(points):
  no=np.zeros_like(points);cross=np.cross(points[tri[:,1]]-points[tri[:,0]],points[tri[:,2]]-points[tri[:,0]])
  for k in range(3):np.add.at(no,tri[:,k],cross)
  return no/np.maximum(np.linalg.norm(no,axis=1)[:,None],1e-9)
 a0=geom(pp);a1=geom(P);ni=np.flatnonzero(np.linalg.norm(a1-a0,axis=1)>.004);nd=np.zeros_like(D)
 if len(ni):
  BN=np.sum(mats[ids[ni],:3,:3]*w[ni,:,None,None],axis=1);pn=np.einsum('nij,nj->ni',BN,source_n[ni]);pn/=np.maximum(np.linalg.norm(pn,axis=1)[:,None],1e-9)
  for k,idx in enumerate(ni):
   target=align(a0[idx],a1[idx])@pn[k];x=np.linalg.solve(BN[k],target);x/=max(np.linalg.norm(x),1e-9);nd[idx]=x-source_n[idx]
 nix=np.flatnonzero(np.linalg.norm(nd,axis=1)>1e-5)
 tar={'POSITION':sparse_delta(bind_delta,ix)}
 if len(nix):tar['NORMAL']=sparse_delta(nd,nix)
 frame_target[f]=old_count+len(targets);targets.append(tar);names_new.append('belly_ground_load_%02d'%f);Deltas[f]=bind_delta;Qs[f]=q;Trs[f]=tr
 for i in hips+hocks+feet_i:out[i][f]=Rotation.from_matrix(q[i]).as_quat()
 rt[f]=tr;mat=worldmat(q,tr);knee=[]
 for h,k,b in zip(hips,hocks,feet_i):
  u=mat[h,:3,3]-mat[k,:3,3];v0=mat[b,:3,3]-mat[k,:3,3];knee.append(float(np.degrees(np.arccos(np.clip(u@v0/(np.linalg.norm(u)*np.linalg.norm(v0)),-1,1)))))
 report.append(dict(frame=f,t=float(ts[f]),gain=g,pelvis_y=float(mat[body,1,3]),knee_internal_deg=knee,floor=float(P[:,1].min()),peak=float(newrat.max()),severe=int((newrat>1.6).sum()),max_contact_correction=float(np.linalg.norm(D,axis=1).max())))
 print('CONTACT',report[-1],flush=True)
source_mesh['primitives'][0]['targets']=old_targets+targets;source_mesh['weights']=[0.]*(old_count+len(targets));source_mesh['extras']['targetNames']=old_names+names_new
for c in d['animations']:
 ch=next(x for x in c['channels']if x['target']['path']=='weights');sam=c['samplers'][ch['sampler']];tt=a(sam['input']).ravel();ww=np.zeros((len(tt),old_count+len(targets)),dtype='<f4')
 if c['name']=='attack':
  ww[:,:old_count]=oldw
  for f,i in frame_target.items():ww[f]=0;ww[f,i]=1.
 vi=append_view(ww.ravel());acc=len(d['accessors']);d['accessors'].append({'bufferView':vi,'componentType':5126,'count':ww.size,'type':'SCALAR'});sam['output']=acc
middles=[]
for f in range(len(ts)-1):
 q=np.array([Slerp([0.,1.],Rotation.from_matrix(np.stack([Qs[f][j],Qs[f+1][j]])))([.5]).as_matrix()[0]for j in range(n)]);tr=(Trs[f]+Trs[f+1])*.5;pts=v+(Deltas[f]+Deltas[f+1])*.5;m=matrices(q,tr);P=np.sum((np.einsum('vkij,vj->vki',m[ids,:3,:3],pts)+m[ids,:3,3])*w[:,:,None],axis=1);rat=np.linalg.norm(P[edges[:,0]]-P[edges[:,1]],axis=1)/L;middles.append([float((ts[f]+ts[f+1])*.5),float(rat.max()),int((rat>1.6).sum()),float(P[:,1].min())])
print('MID',max(x[1]for x in middles),sum(x[2]for x in middles),'lowest',min(x[3]for x in middles),'new shapes',len(targets),'buffer',len(new),flush=True)
for i,b in enumerate(d['buffers']):
 if b['uri']in ['pom_eye_motion.bin','pom_eye_weighted_hock_corrective.bin']:(root/b['uri']).write_bytes(raw[i])
name='pom_eye_belly_contact_corrective.bin';(root/name).write_bytes(new);d['buffers'].append({'uri':name,'byteLength':len(new)});d['extras']['weight_contact']='localized source belly floor compression on stance loading and impact, preserves actual planted lower limbs';p.write_text(json.dumps(d,separators=(',',':')));(root/'pom_eye_belly_contact_metrics.json').write_text(json.dumps({'frames':report,'midpoints':middles},indent=2))
