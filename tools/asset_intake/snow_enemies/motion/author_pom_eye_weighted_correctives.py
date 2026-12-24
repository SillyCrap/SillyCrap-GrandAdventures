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
report={}
for clip in d['animations']:
 mode=clip['name'];tracks={d['nodes'][c['target']['node']]['name']:c for c in clip['channels'] if c['target']['path']=='rotation'};trs=next(c for c in clip['channels']if c['target']['path']=='translation');times=clip['samplers'][trs['sampler']]['input'];ts=a(times).ravel();rt=a(clip['samplers'][trs['sampler']]['output']);out=[a(clip['samplers'][tracks[nm]['sampler']]['output']) if nm in tracks else np.tile([0.,0.,0.,1.],(len(ts),1))for nm in names];Q0=np.array([Rotation.from_quat(q).as_matrix()for q in out]).transpose(1,0,2,3)
 if mode!='attack':continue
 def candidate(f,g):
  t=float(ts[f]);q=Q0[f].copy();tr=rt[f].copy();a0=interp(t,attack if mode=='attack'else emerge)
  if mode=='attack':
   tr[1]=tr[1]*(1-g)+a0[0]*g;tr[2]+=a0[1]*g
  else:tr[1]+=a0[0]*g
  if mode=='attack':
   q[root_i]=Slerp([0.,1.],Rotation.from_matrix(np.stack([Q0[f,root_i],R[root_i]@xrot(a0[2])])))([g]).as_matrix()[0]
   q[body]=Slerp([0.,1.],Rotation.from_matrix(np.stack([Q0[f,body],R[body]])))([g]).as_matrix()[0]
  else:q[body]=q[body]@xrot(a0[2]*g)
  if mode=='attack':
   target=[];orient=[]
   # The source baseline sole stance is exact at rest. Keep source foot
   # targets planted during load and contact; airborne feet follow the
   # capsule with tucked ankle target offsets and toe articulation.
   for j,i in enumerate(feet_i):
    A=W[i,:3,3].copy();A[1]+=a0[3];A[2]+=a0[4];target.append(A);orient.append(xrot(a0[5])@W[i,:3,:3])
  else:
   g0=worldmat(Q0[f],rt[f]);target=[g0[i,:3,3]+np.array([0,a0[3],a0[4]])for i in feet_i];orient=[xrot(a0[5])@g0[i,:3,:3] for i in feet_i]
  solved=solve(q.copy(),tr,target,orient)
  for i in hips+hocks+feet_i:
   q[i]=Slerp([0.,1.],Rotation.from_matrix(np.stack([Q0[f,i],solved[i]])))([g]).as_matrix()[0]
  pp,rat=eval_pose(q,tr)
  # Exact visible low surface, grounded before/after capsule flight. In
  # air allow modest source foot tuck but never add another root-hop.
  if mode=='attack':
   low=float(pp[:,1].min());want=float(interp(t,[(0,[0]),(.145,[0]),(.25,[.018]),(.35,[.016]),(.455,[0]),(1,[0])])[0]);tr[1]+=want-low;pp,rat=eval_pose(q,tr)
  return q,tr,pp,rat
 # Rig correctives use source native skin positions and local welded edge
 # constraints. These are actual pose-dependent source weight corrections,
 # not a fake leg model, root-scale, or rest geometry swap.
 UV,inv=np.unique(np.round(v,5),axis=0,return_inverse=True);N=len(UV);counts=np.bincount(inv,minlength=N);EU=np.unique(np.sort(inv[edges],axis=1),axis=0);EU=EU[EU[:,0]!=EU[:,1]];EL=np.linalg.norm(UV[EU[:,0]]-UV[EU[:,1]],axis=1);EU=EU[EL>.0018];EL=EL[EL>.0018];ea,eb=EU.T
 def smooth(x):x=np.clip(x,0,1);return x*x*(3-2*x)
 mob=smooth((.42-UV[:,1])/.13)*smooth((np.abs(UV[:,0])-.012)/.07)*smooth((.71-UV[:,2])/.13)
 mob*=1-.90*smooth((.058-UV[:,1])/.038)*smooth((UV[:,2]-.13)/.10)
 active=(mob[ea]+mob[eb])>.001;ea=ea[active];eb=eb[active];EL=EL[active]
 def pbd(pp):
  P=np.zeros((N,3),float);np.add.at(P,inv,pp);P/=counts[:,None];O=P.copy()
  for it in range(460):
   dv=P[eb]-P[ea];length=np.linalg.norm(dv,axis=1);ratio=length/EL;sel=(ratio>1.36)|(ratio<.62)
   if not np.any(sel):break
   ia,ib=ea[sel],eb[sel];target=np.clip(ratio[sel],.62,1.36)*EL[sel];corr=dv[sel]*((length[sel]-target)/np.maximum(length[sel],1e-6))[:,None];den=mob[ia]+mob[ib];da=corr*(mob[ia]/den)[:,None];db=-corr*(mob[ib]/den)[:,None]
   shift=np.zeros_like(P);num=np.zeros(N);np.add.at(shift,ia,da);np.add.at(shift,ib,db);np.add.at(num,ia,1);np.add.at(num,ib,1);P+=shift/np.maximum(num[:,None],1.)*.87;P+=(O-P)*(.00012*mob[:,None])
   if it%60==59:
    delta=(P-O)[inv];p2=pp+delta;rawratio=np.linalg.norm(p2[edges[:,0]]-p2[edges[:,1]],axis=1)/L
    if rawratio.max()<1.575:break
  delta=(P-O)[inv];return pp+delta,delta
 # Source morphs in glTF: indexed sparse actual lower-body local corrective
 # position and normal deltas, zero on all neutral source poses.
 morphs=[];morphnames=[];pose_rows=[];targets_by_frame={};Qs=[];Trs=[];Deltas=[]
 src_n=a(1).astype(float);tri=a(5).reshape(-1,3)
 def geom_normals(points):
  no=np.zeros_like(points);face=np.cross(points[tri[:,1]]-points[tri[:,0]],points[tri[:,2]]-points[tri[:,0]])
  for k in range(3):np.add.at(no,tri[:,k],face)
  no/=np.maximum(np.linalg.norm(no,axis=1)[:,None],1e-9);return no
 def append_view(x):
  while len(new)%4:new.append(0)
  x=np.ascontiguousarray(x);off=len(new);new.extend(x.tobytes());i=len(d['bufferViews']);d['bufferViews'].append({'buffer':buf,'byteOffset':off,'byteLength':x.nbytes});return i
 def sparse_delta(delta,ix):
  iv=append_view(ix.astype('<u4'));vv=append_view(delta[ix].astype('<f4'));i=len(d['accessors']);d['accessors'].append({'componentType':5126,'count':len(v),'type':'VEC3','min':np.minimum(delta[ix].min(0),0).tolist(),'max':np.maximum(delta[ix].max(0),0).tolist(),'sparse':{'count':len(ix),'indices':{'bufferView':iv,'componentType':5125},'values':{'bufferView':vv}}});return i
 for f,t in enumerate(ts):
  g=.72 if 0.11<float(t)<.21 else .78
  if f==0 or f==len(ts)-1:g=1.
  for g2 in [g,.65,.55,.45,.30,.15,0.]:
   q,tr,pp,rat=candidate(f,g2);D=np.zeros_like(pp);P=pp
   if rat.max()>1.58:P,D=pbd(pp)
   newrat=np.linalg.norm(P[edges[:,0]]-P[edges[:,1]],axis=1)/L
   if newrat.max()<1.595 and np.linalg.norm(D,axis=1).max()<.032:break
  # Actual source pose reconstruction stores solver deltas back in bind
  # space through its native weighted skin matrix. Preserve all source UVs.
  ix=np.flatnonzero(np.linalg.norm(D,axis=1)>1e-6);bind_delta=np.zeros_like(D)
  if len(ix):
   mats=matrices(q,tr);B=np.sum(mats[ids[ix],:3,:3]*w[ix,:,None,None],axis=1);bind_delta[ix]=np.linalg.solve(B,D[ix,:,None]).ravel().reshape(-1,3)
   # Derive normal deltas from actual posed source geometry rotation, not
   # painted marks. Keep native original authored normal as reference.
   n0=geom_normals(pp);n1=geom_normals(P);ni=np.flatnonzero(np.linalg.norm(n1-n0,axis=1)>.004);nd=np.zeros_like(D)
   if len(ni):
    BN=np.sum(mats[ids[ni],:3,:3]*w[ni,:,None,None],axis=1);pn=np.einsum('nij,nj->ni',BN,src_n[ni]);pn/=np.maximum(np.linalg.norm(pn,axis=1)[:,None],1e-9)
    for k,idx in enumerate(ni):
     angle=align(n0[idx],n1[idx]);target=angle@pn[k];x=np.linalg.solve(BN[k],target);x/=max(np.linalg.norm(x),1e-9);nd[idx]=x-src_n[idx]
   nix=np.flatnonzero(np.linalg.norm(nd,axis=1)>1e-5)
   target={'POSITION':sparse_delta(bind_delta,ix)}
   if len(nix):target['NORMAL']=sparse_delta(nd,nix)
   targets_by_frame[f]=len(morphs);morphnames.append('leg_contact_correction_%02d'%f);morphs.append(target)
  # Source hock/hip/ankle pose plus weighted root/body load are native,
  # all other owner role rotation bytes and existing toe action retained.
  for i in hips+hocks+feet_i+[body,root_i]:out[i][f]=Rotation.from_matrix(q[i]).as_quat()
  rt[f]=tr;mat=worldmat(q,tr);angles=[];hip_height=[];low=[]
  for h,k,b,s in zip(hips,hocks,feet_i,soles):
   a1=mat[h,:3,3]-mat[k,:3,3];a2=mat[b,:3,3]-mat[k,:3,3];angles.append(float(np.degrees(np.arccos(np.clip(a1@a2/(np.linalg.norm(a1)*np.linalg.norm(a2)),-1,1)))));hip_height.append(float(mat[h,1,3]));low.append(float(P[s,1].min()))
  pose_rows.append(dict(t=float(t),gain=g2,peak=float(newrat.max()),severe=int((newrat>1.6).sum()),pelvis_y=float(mat[body,1,3]),hip_height=hip_height,knee_internal_deg=angles,soles=low,lowest=float(P[:,1].min()),root=tr.tolist(),correction_m=float(np.linalg.norm(D,axis=1).max()),corrected_rows=len(ix)))
  Qs.append(q);Trs.append(tr);Deltas.append(bind_delta)
  print('FINAL KEY',f,'gain',g2,'peak',newrat.max(),'knee',angles,'pelvis',mat[body,1,3],'corrective',len(ix),float(np.linalg.norm(D,axis=1).max()),flush=True)
 assert all(x['severe']==0 for x in pose_rows)
 for i in hocks:add_track(clip,i,times,out[i])
 # Source shape weights are keyed on actual attack time. Other roles
 # explicitly reset all corrective weights to zero to support interrupts.
 mesh=d['meshes'][0];mesh['primitives'][0]['targets']=morphs;mesh['weights']=[0.]*len(morphs);mesh.setdefault('extras',{})['targetNames']=morphnames
 mesh_node=next(i for i,x in enumerate(d['nodes']) if x.get('mesh')==0)
 def add_weights(c,ts,ts_idx,weights):
  j=append_view(weights.astype('<f4').ravel());acc=len(d['accessors']);d['accessors'].append({'bufferView':j,'componentType':5126,'count':weights.size,'type':'SCALAR'});sampler=len(c['samplers']);c['samplers'].append({'input':ts_idx,'output':acc,'interpolation':'LINEAR'});c['channels'].append({'sampler':sampler,'target':{'node':mesh_node,'path':'weights'}})
 for c in d['animations']:
  trs2=next(x for x in c['channels'] if x['target']['path']=='translation');ti=c['samplers'][trs2['sampler']]['input'];tt=a(ti).ravel();weights=np.zeros((len(tt),len(morphs)),np.float32)
  if c['name']=='attack':
   for f,j in targets_by_frame.items():weights[f,j]=1.
  add_weights(c,tt,ti,weights)
 # Dense half-key source interpolation QA (native linear morph/shortest
 # quaternion arc) before doing the actual Godot import/render.
 middles=[]
 for f in range(len(ts)-1):
  q=Slerp([0.,1.],Rotation.from_matrix(np.stack([Qs[f],Qs[f+1]]).reshape(-1,3,3)))([.5])*Rotation.identity() if False else np.array([Slerp([0.,1.],Rotation.from_matrix(np.stack([Qs[f][j],Qs[f+1][j]])))([.5]).as_matrix()[0]for j in range(n)])
  tr=(Trs[f]+Trs[f+1])*.5;pts=v+(Deltas[f]+Deltas[f+1])*.5;m=matrices(q,tr);P=np.sum((np.einsum('vkij,vj->vki',m[ids,:3,:3],pts)+m[ids,:3,3])*w[:,:,None],axis=1);rat=np.linalg.norm(P[edges[:,0]]-P[edges[:,1]],axis=1)/L;middles.append([float((ts[f]+ts[f+1])*.5),float(rat.max()),int((rat>1.6).sum())])
 print('DENSE HALF',max(x[1]for x in middles),sum(x[2]for x in middles),'morphs',len(morphs),'buffer',len(new),flush=True)
 report={'attack':pose_rows,'midpoints':middles,'morphs':morphnames}
 break
(root/d['buffers'][3]['uri']).write_bytes(raw[3]);name='pom_eye_weighted_hock_corrective.bin';(root/name).write_bytes(new);d['buffers'].append({'uri':name,'byteLength':len(new)});d['extras']['weighted_jump_revision']='actual-measured-hocks-load-push-corrective-pose';p.write_text(json.dumps(d,separators=(',',':')));(root/'pom_eye_weighted_jump_final_metrics.json').write_text(json.dumps(report,indent=2))
