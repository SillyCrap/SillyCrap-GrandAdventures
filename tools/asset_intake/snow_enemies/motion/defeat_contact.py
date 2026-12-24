import sys,pathlib,numpy as np,json
from scipy.spatial.transform import Rotation
p=pathlib.Path(sys.argv[1]);root=p.parent;d=json.load(open(p));raw=[bytearray((root/b['uri']).read_bytes()) for b in d['buffers']]
DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype=DT[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
v=a(0).astype(float);ids=a(3);w=a(4).astype(float);w/=w.sum(1,keepdims=True)
bones=d['skins'][0]['joints'];names=[d['nodes'][i]['name'] for i in bones];n=len(bones);I={b:i for i,b in enumerate(bones)};parents=np.full(n,-1);T=[];R=[];S=[]
for i,b in enumerate(bones):
 nd=d['nodes'][b];T.append(nd.get('translation',[0,0,0]));R.append(nd.get('rotation',[0,0,0,1]));S.append(nd.get('scale',[1,1,1]))
 for k in nd.get('children',[]):
  if k in I:parents[I[k]]=i
T=np.array(T);R=Rotation.from_quat(R).as_matrix();S=np.array(S);IB=a(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
def matrices(Q,tr):
 m=np.tile(np.eye(4),(n,1,1));m[:,:3,:3]=Q*S[:,None,:];m[:,:3,3]=T;m[0,:3,3]=tr
 for i,k in enumerate(parents):
  if k>=0:m[i]=m[k]@m[i]
 return m@IB
def skin(m,sel=None):
 pp=v if sel is None else v[sel];jj=ids if sel is None else ids[sel];ww=w if sel is None else w[sel]
 return np.sum((np.einsum('vkij,vj->vki',m[jj,:3,:3],pp)+m[jj,:3,3])*ww[:,:,None],axis=1)
an=next(a for a in d['animations'] if a['name']=='defeated');ch=an['channels'];tr=a(an['samplers'][ch[-1]['sampler']]['output']);outrots=[a(an['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
Q=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3); count=len(tr)
# First find a ground-contacting side/rest angle on the actual source fur using rigid terminal orientation. Side fur and face retained.
body=np.flatnonzero(ids[np.arange(len(v)),w.argmax(1)]==names.index('body'));print('body source sample',len(body),flush=True)
p0=skin(matrices(Q[-1],tr[-1]));# remove existing whole-root lean, using source-local Q for new rigid contact angle.
q=Q[-1].copy();q[0]=R[0];pbind=skin(matrices(q,T[0]));pivot=T[0];src=pbind-pivot
candidates=[]
for pitch in range(-110,111,10):
 for roll in range(-110,111,10):
  if not 55<=np.hypot(pitch,roll)<=115:continue
  rot=Rotation.from_euler('xyz',[pitch,0,roll],degrees=True).as_matrix()
  points=src@rot.T+pivot;low=float(points[:,1].min());fur=points[body,1]-low
  gap=float(fur.min());near=int(np.sum(fur<.025));candidates.append((gap,-near,-abs(roll),pitch,roll,low,near))
candidates.sort();print('BEST',candidates[:12],flush=True)
# Choose actual broadest body-fur contact, shortest orientation that supported the source.
gap,neg_near,_,pitch,roll,low,near=candidates[0]
print('SELECT',pitch,roll,'body points',near,flush=True)
def sm(t):t=np.clip(t,0,1);return t*t*(3-2*t)
# A short recoil, then a decisive sideways/rearward roll. Ground is defined by true full surface, not a dangling paw.
for f in range(count):
 t=f/(count-1)
 amount=sm((t-.10)/.70)
 Q[f,0]=R[0]@Rotation.from_euler('xyz',[pitch*amount,0,roll*amount],degrees=True).as_matrix()
 tr[f]=T[0]+np.array([.020*amount,0,-.035*amount])
 pos=skin(matrices(Q[f],tr[f]));tr[f,1]-=pos[:,1].min()
outrots[0][:]=Rotation.from_matrix(Q[:,0]).as_quat()
tri=a(5).reshape(-1,3);edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);edges=edges[L>.002];L=L[L>.002]
rows=[];peak=0;severe=0;ground_gap=0
for f in range(count):
 pos=skin(matrices(Q[f],tr[f]));rat=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)/L
 low=float(pos[:,1].min());g=float(pos[body,1].min()-low);near=int(np.sum(pos[body,1]-low<.025));ground_gap=max(ground_gap,abs(low));peak=max(peak,float(rat.max()));severe+=int(np.count_nonzero(rat>1.6));rows.append({'frame':f,'floor':low,'body_floor_gap':g,'body_near_ground':near,'peak':float(rat.max()),'severe':int(np.count_nonzero(rat>1.6))})
print('ROLL',peak,severe,'ground',ground_gap,'final',rows[-1],flush=True)
assert severe==0 and rows[-1]['body_floor_gap']<.002 and rows[-1]['body_near_ground']>250
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1]);metrics=json.load(open(root/'pom_eye_motion_metrics.json'));metrics['defeated']={'frames':count,'peak_ratio':peak,'severe_instances':severe,'max_model_floor_gap':ground_gap,'terminal_roll_pitch_degrees':[pitch,roll],'final_body_near_ground':rows[-1]['body_near_ground'],'samples':rows};(root/'pom_eye_motion_metrics.json').write_text(json.dumps(metrics,indent=2))
fix=json.load(open(root/'pom_eye_motion_contact.json'));pos=skin(matrices(Q[-1],tr[-1]));selected=body[pos[body,1]-pos[:,1].min()<.025];fix['terminal_body_contact_points']=v[selected].tolist();(root/'pom_eye_motion_contact.json').write_text(json.dumps(fix))
