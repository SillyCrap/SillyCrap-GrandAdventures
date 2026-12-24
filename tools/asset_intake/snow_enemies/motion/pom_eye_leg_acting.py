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
def matrices(Q,tr):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=Q*S[:,None,:];m[:,:3,3]=T;m[0,:3,3]=tr
 for i,k in enumerate(parents):
  if k>=0:m[i]=m[k]@m[i]
 return m@IB
def skin(m,sel=None):
 pp=v if sel is None else v[sel];jj=ids if sel is None else ids[sel];ww=w if sel is None else w[sel]
 return np.sum((np.einsum('vkij,vj->vki',m[jj,:3,:3],pp)+m[jj,:3,3])*ww[:,:,None],axis=1)
feet=[]
for nm in ['foot.L','foot.R']:
 sel=np.flatnonzero(ids[np.arange(len(v)),w.argmax(1)]==names.index(nm)); low=sel[v[sel,1]<np.quantile(v[sel,1],.1)];feet.append(low[np.argsort(v[low,1])][:400])
tri=a(5).reshape(-1,3);edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);edges=edges[L>.002];L=L[L>.002]



# Authored Pom-Eye bilateral hind leg action: source actual short two-joint chains.
W=np.linalg.inv(IB);dom=ids[np.arange(len(v)),w.argmax(1)];toe_ids=[names.index('toe.L'),names.index('toe.R')];toe_axis=[W[i,:3,:3].T@np.array([1.,0.,0.]) for i in toe_ids];leg=[names.index(x) for x in ['hip.L','foot.L','hip.R','foot.R']]
soles=[];tips=[]
for side in ['L','R']:
 sel=np.flatnonzero((dom==names.index('foot.'+side))|(dom==names.index('toe.'+side)));soles.append(sel[np.argsort(v[sel,1])[:600]]);tips.append(sel[np.argsort(v[sel,2])[-300:]])
 def_dummy=0
# Positive hip rotation shifts the actual knee rearward. Positive foot
# rotation presses the claws down toward the snow at toe-off.
axis=[W[i,:3,:3].T@np.array([1.,0.,0.]) for i in leg]
axis=[a/np.linalg.norm(a) for a in axis]
def interp(t,keys):
 for i in range(1,len(keys)):
  a,b=keys[i-1],keys[i]
  if t<=b[0]:
   t=np.clip((t-a[0])/(b[0]-a[0]),0,1);t=t*t*(3-2*t);return np.array(a[1])*(1-t)+np.array(b[1])*t
 return np.array(keys[-1][1])
attack=[(0,[0,0,0,0]),(.067,[-23,-17,-21,-16]),(.10,[26,22,24,20]),(.17,[44,28,40,25]),(.25,[-21,-14,-26,-17]),(.34,[16,-9,14,-8]),(.43,[20,15,18,14]),(.49,[-19,-18,-17,-17]),(.62,[12,9,10,7]),(.80,[0,0,0,0]),(.94,[0,0,0,0])]
emerge=[(0,[0,0,0,0]),(.62,[0,0,0,0]),(.70,[-20,-13,-18,-12]),(.80,[39,28,35,25]),(.90,[-22,-15,-18,-12]),(1.00,[18,13,17,11]),(1.10,[-15,-12,-12,-10]),(1.24,[0,0,0,0]),(1.35,[0,0,0,0])]
# Actual capsule hops at .095 then lands at ~.43; source-only foot gap
# stays no lower than capsule floor and does not duplicate ballistic lift.
visual_gap=[(0,[0]),(.10,[0]),(.18,[.014]),(.25,[.045]),(.33,[.025]),(.42,[0]),(.48,[0]),(.94,[0])]
def eval_pose(q,tr):
 pp=skin(matrices(q,tr));rat=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L;return pp,rat
toe_attack=[(0,[0,0]),(.067,[-22,-18]),(.10,[32,29]),(.17,[28,24]),(.25,[-31,-27]),(.34,[-11,-9]),(.43,[16,14]),(.49,[-21,-16]),(.62,[10,9]),(.77,[0,0]),(1,[0,0])]
toe_emerge=[(0,[0,0]),(.61,[0,0]),(.70,[-17,-14]),(.79,[30,28]),(.90,[-32,-25]),(1.,[22,18]),(1.10,[-13,-11]),(1.24,[0,0]),(1.35,[0,0])]
# Store all new control tracks in a dedicated standard external motion
# buffer; explicit neutral tracks on other clips reset the toes after a
# pounce is interrupted by the genuine hit/defeat state.
result={};motion=bytearray();buf=len(d['buffers'])
def add_toe_track(clip,index,times,qs):
 while len(motion)%4:motion.append(0)
 off=len(motion);q=np.array(qs,dtype='<f4');motion.extend(q.tobytes());view=len(d['bufferViews']);d['bufferViews'].append({'buffer':buf,'byteOffset':off,'byteLength':q.nbytes});acc=len(d['accessors']);d['accessors'].append({'bufferView':view,'componentType':5126,'count':len(q),'type':'VEC4'});sampler=len(clip['samplers']);clip['samplers'].append({'input':times,'output':acc,'interpolation':'LINEAR'});clip['channels'].append({'sampler':sampler,'target':{'node':bones[index],'path':'rotation'}})
for clip in d['animations']:
 mode=clip['name']
 tracks={d['nodes'][c['target']['node']]['name']:c for c in clip['channels'] if c['target']['path']=='rotation'}; trs=next(c for c in clip['channels'] if c['target']['path']=='translation');ts=a(clip['samplers'][trs['sampler']]['input']).ravel();root_trans=a(clip['samplers'][trs['sampler']]['output']);times=clip['samplers'][trs['sampler']]['input'];out=[a(clip['samplers'][tracks[nm]['sampler']]['output']) if nm in tracks else np.tile([0.,0.,0.,1.],(len(ts),1)) for nm in names];
 if mode not in ['attack','emerge']:
  for i in toe_ids:add_toe_track(clip,i,times,out[i])
  continue
 Q0=np.array([Rotation.from_quat(q).as_matrix() for q in out]).transpose(1,0,2,3);frames=len(ts)
 def candidate(f,g,tg):
  q=Q0[f].copy();ang=interp(float(ts[f]),attack if mode=='attack' else emerge)
  for i,ax,deg in zip(leg,axis,ang):q[i]=q[i]@Rotation.from_rotvec(ax*np.deg2rad(deg*g)).as_matrix()
  ang=interp(float(ts[f]),toe_attack if mode=='attack'else toe_emerge)
  for i,ax,deg in zip(toe_ids,toe_axis,ang):q[i]=q[i]@Rotation.from_rotvec(ax*np.deg2rad(deg*tg)).as_matrix()
  return q
 baseline=[];gain=[];toe_gain=[]
 for f,t in enumerate(ts):
  pp,rat=eval_pose(Q0[f],root_trans[f]);baseline.append((float(rat.max()),float(pp[:,1].min()),[pp[tip].mean(0) for tip in tips]))
  for g in [1.,.85,.70,.55,.4,.30,.2,.1,0.]:
   q=candidate(f,g,0.);pp,rat=eval_pose(q,root_trans[f]);safe=rat.max()<=max(1.588,baseline[-1][0]+1e-6)
   if mode=='emerge':safe=safe and abs(float(pp[:,1].min())-baseline[-1][1])<.025
   if safe:break
  gain.append(g)
  for tg in [1.,.9,.8,.65,.5,.35,.2,.1,0.]:
   q=candidate(f,g,tg);pp,rat=eval_pose(q,root_trans[f]);safe=rat.max()<=max(1.588,baseline[-1][0]+1e-6)
   if mode=='emerge':safe=safe and abs(float(pp[:,1].min())-baseline[-1][1])<.06
   if safe:break
  toe_gain.append(tg)
 tgains=[min(toe_gain[max(f-1,0):min(f+2,frames)]) for f in range(frames)]
 gains=[min(gain[max(f-1,0):min(f+2,frames)]) for f in range(frames)]
 report=[]
 for f,t in enumerate(ts):
  q=candidate(f,gains[f],tgains[f]);tr=root_trans[f].copy();pp,rat=eval_pose(q,tr)
  if mode=='attack':
   # Ground the actual whole source surface (the feet are the lowest
   # support, confirmed by actual native sole contact test). Physical
   # flight belongs to CharacterBody3D, not a duplicated animated hop.
   tr[1]+=float(interp(float(t),visual_gap)[0])-float(pp[:,1].min());pp,rat=eval_pose(q,tr)
   root_trans[f]=tr
  for i in leg+toe_ids:out[i][f]=Rotation.from_matrix(q[i]).as_quat()
  report.append(dict(t=float(t),gain=gains[f],toe_gain=tgains[f],toe_degrees=(interp(float(t),toe_attack if mode=='attack'else toe_emerge)*tgains[f]).tolist(),peak=float(rat.max()),severe=int((rat>1.6).sum()),floor=float(pp[:,1].min()),soles=[float(pp[s,1].min()) for s in soles],toe=[pp[x].mean(0).tolist() for x in tips],original_toe=[x.tolist()for x in baseline[f][2]],root_y=float(tr[1]),degrees=(interp(float(t),attack if mode=='attack'else emerge)*gains[f]).tolist()))
 print(mode,'peak',max(x['peak'] for x in report),'severe',sum(x['severe'] for x in report),'gain',min(gains),max(gains),'frames',frames,flush=True)
 result[mode]=report
 for i in toe_ids:add_toe_track(clip,i,times,out[i])
(root/d['buffers'][3]['uri']).write_bytes(raw[3]);(root/'pom_eye_toe_motion.bin').write_bytes(motion);d['buffers'].append({'uri':'pom_eye_toe_motion.bin','byteLength':len(motion)});d['extras']['leg_acting_revision']='grounded-hip-ankle-push-tuck-landing';p.write_text(json.dumps(d,separators=(',',':')));(root/'pom_eye_leg_acting_metrics.json').write_text(json.dumps(result,indent=2))
