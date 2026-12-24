# Evaluate source-space skinned triangles and scale unsafe gait excursions globally per clip.
import sys,pathlib,numpy as np,json
from scipy.spatial.transform import Rotation
p=pathlib.Path(sys.argv[1]); root=p.parent;d=json.load(open(p))
raw=[bytearray((root/b['uri']).read_bytes()) for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
v=a(0).astype(float);ids=a(3);w=a(4).astype(float);w/=w.sum(1,keepdims=True)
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

from scipy.optimize import least_squares
sel=np.flatnonzero((ids[np.arange(len(v)),w.argmax(1)]==names.index('staff'))&(v[:,1]<.08));print('shaft tip samples',len(sel),flush=True)
upper=names.index('upper_arm.R');fore=names.index('forearm.R');hand=names.index('hand.R')
active=[upper,fore,hand]
metrics=json.load(open(root/'general_pom_kai_motion_metrics.json'));fixture=json.load(open(root/'general_pom_kai_motion_contact.json'))
def delta_apply(q,x):
 o=q.copy();o[active]=q[active]@Rotation.from_euler('xyz',x.reshape(3,3),degrees=True).as_matrix();return o
for an in d['animations']:
 mode=an['name']
 if mode not in ('idle','walk','run','emerge'):continue
 ch=an['channels'];tr=a(an['samplers'][ch[-1]['sampler']]['output']);outrots=[a(an['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
 qs=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3);nframes=len(tr)
 peak=0.;severe=0;ground=0.;maxgap=0.;lift=0.;rows=[];oldmax=0.;changed=0;maxadj=0.;prev=np.zeros(9)
 for f in range(nframes):
  m=matrices(qs[f],tr[f]);lowfeet=min(float(skin(m,foot)[:,1].min()) for foot in feet);lowstaff=float(skin(m,sel)[:,1].min());oldmax=max(oldmax,lowfeet-lowstaff)
  q0=qs[f].copy()
  def residual(x):
   q=delta_apply(q0,x);low=float(skin(matrices(q,tr[f]),sel)[:,1].min());return np.r_[max(0.,lowfeet+.001-low)*45,x*.014,(x-prev)*.009]
  opt=least_squares(residual,prev,bounds=(-4.5,4.5),max_nfev=22).x
  # Keep the actual safe original leg pose, test proposed right-hand correction on every source edge. Revert unsafe blend.
  for gain in [1.,.75,.50,.25,0.]:
   qq=delta_apply(q0,opt*gain);pp=skin(matrices(qq,tr[f]));ratio=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L
   if ratio.max()<1.55:break
  prev=opt*gain;maxadj=max(maxadj,float(np.max(abs(prev))));changed+=int(np.linalg.norm(prev)>.1)
  qs[f]=qq;tr[f,1]-=pp[:,1].min();pp=skin(matrices(qs[f],tr[f]));lows=[float(pp[ft,1].min()) for ft in feet];actual_floor=float(pp[:,1].min());peak=max(peak,float(ratio.max()));severe+=int(np.count_nonzero(ratio>1.6));ground=max(ground,abs(actual_floor));maxgap=max(maxgap,min(lows));lift=max(lift,max(lows));rows.append([f,float(ratio.max()),int(np.count_nonzero(ratio>1.6)),lows,actual_floor])
 tr[-1]=tr[0];qs[-1]=qs[0]
 for j,q in enumerate(outrots):q[:]=Rotation.from_matrix(qs[:,j]).as_quat();q[-1]=q[0]
 print(mode,'peak',peak,'severe',severe,'before tip/feet gap',oldmax,'after foot gap',maxgap,'lift',lift,'frames adjusted',changed,'max degrees',maxadj,flush=True)
 metrics[mode].update({'peak_ratio':peak,'severe_instances':severe,'max_model_floor_gap':ground,'max_support_foot_gap':maxgap,'max_paw_lift':lift,'shaft_tip_grounding_adjusted_frames':changed,'shaft_tip_max_adjustment_degrees':maxadj,'samples':rows})
# Map high-weight physical points at both ends of rigid staff to native geometry; source staff bone remains child of actual hand.
staffidx=names.index('staff');weighted=np.sum(np.where(ids==staffidx,w,0),axis=1)>.999
points=v[weighted];print('rigid pole pts',len(points),flush=True);assert len(points)>6
pts=np.array([points[np.argmin(points[:,1])],points[np.argmax(points[:,1])]])
fixture['staff_endpoints']=pts.tolist();fixture['staff_length']=float(np.linalg.norm(pts[1]-pts[0]))
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1]);(root/'general_pom_kai_motion_metrics.json').write_text(json.dumps(metrics,indent=2));(root/'general_pom_kai_motion_contact.json').write_text(json.dumps(fixture))
d['extras']['motion_revision']='fitted-commander-v3-shaft-grounding';p.write_text(json.dumps(d,separators=(',',':')))
