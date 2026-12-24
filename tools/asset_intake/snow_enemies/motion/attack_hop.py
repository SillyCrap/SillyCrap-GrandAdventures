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

is_eye='pom_eye' in p.name; stem=p.stem; attack=next(x for x in d['animations'] if x['name']=='attack');ch=attack['channels'];tr=a(attack['samplers'][ch[-1]['sampler']]['output']);outrots=[a(attack['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
Q=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3);count=len(tr);marker=.48 if is_eye else .74
def sm(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def arc(t,start,end,height):
 if t<=start or t>=end:return 0.
 u=(t-start)/(end-start);return height*mathsin(np.pi*u)**2
mathsin=np.sin
peak=0;severe=0;rows=[];motion_gain=[]
for f in range(count):
 t=f/(count-1);q0=Q[f].copy();q=q0.copy()
 if is_eye:
  # A staggered little two-claw rake: left first then right, no extra damage markers.
  l=arc(t,.29,.51,3.7);r=arc(t,.40,.62,3.7);additional=[('upper_paw.L',[-l,0,l*.30]),('claw.L',[-l*.48,0,0]),('upper_paw.R',[-r,0,-r*.3]),('claw.R',[-r*.48,0,0])]
 else:
  # Heavier commander: weapon remains attached to grip and the free claw points before landing.
  l=arc(t,.48,.75,3.0);additional=[('upper_arm.L',[-l,0,-l*.25]),('forearm.L',[l*.75,0,0])]
 for gain in [1.,.75,.5,.25,0.]:
  q=q0.copy()
  for name,rot in additional:
   i=names.index(name);q[i]=q0[i]@Rotation.from_euler('xyz',np.array(rot)*gain,degrees=True).as_matrix()
  pos=skin(matrices(q,tr[f]));rat=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L
  if rat.max()<1.575:break
 Q[f]=q
 # The whole model is placed on the actual source support then lifted just for the visible hop.
 # Hit frames are grounded; mesh remains close to fixed actor collision origin.
 hop=arc(t,.26,.47,.155)+arc(t,.51,.67,.028) if is_eye else arc(t,.40,.72,.115)+arc(t,.77,.92,.019)
 tr[f,1]+=hop-pos[:,1].min()
 pp=skin(matrices(q,tr[f]));floor=float(pp[:,1].min());peak=max(peak,float(rat.max()));severe+=int(np.count_nonzero(rat>1.6));rows.append({'frame':f,'time':t,'whole_model_floor':floor,'target_hop':hop,'peak_ratio':float(rat.max()),'severe':int(np.count_nonzero(rat>1.6)),'extra_claw_gain':gain});motion_gain.append(gain)
for j,q in enumerate(outrots):q[:]=Rotation.from_matrix(Q[:,j]).as_quat()
assert severe==0 and max(r['whole_model_floor'] for r in rows)>.08
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1]);d['extras']=dict(d.get('extras',{}),motion_revision='spring-claw-attack-v4' if is_eye else 'heavy-bounce-polearm-v4',attack_visual_hop=True,attack_hit_marker=marker);p.write_text(json.dumps(d,separators=(',',':')))
metrics=json.load(open(root/(stem+'_motion_metrics.json')));metrics['attack']={'frames':count,'peak_ratio':peak,'severe_instances':severe,'max_visual_hop':max(r['whole_model_floor'] for r in rows),'damage_marker':marker,'max_hop_near_hit':max(r['whole_model_floor'] for r in rows if abs(r['time']-marker)<1/30),'samples':rows};(root/(stem+'_motion_metrics.json')).write_text(json.dumps(metrics,indent=2))
print(stem,metrics['attack']['max_visual_hop'],metrics['attack']['max_hop_near_hit'],peak,severe,'minimum additional-claw-gain',min(motion_gain),flush=True)
