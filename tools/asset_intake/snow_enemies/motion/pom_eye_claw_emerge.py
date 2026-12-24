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



# Owner's authentic Pom-Eye emerges claw-first. This clip alone contains its
# buried-to-ready source-root translation; native gameplay seeks this track
# exactly, instead of applying a second model-wide lift. Other clips unchanged.
assert p.name=='pom_eye.gltf'
an=next(x for x in d['animations'] if x['name']=='emerge');ch=an['channels']
ts=a(an['samplers'][0]['input']);assert ts.shape[1]==1
trans=a(an['samplers'][ch[-1]['sampler']]['output'])
outrots=[a(an['samplers'][cc['sampler']]['output']) for cc in ch[:-1]]
Q0=np.array([Rotation.from_quat(q).as_matrix() for q in outrots]).transpose(1,0,2,3)
Q=Q0.copy();nframe=len(trans)
def ease(u):u=np.clip(u,0.,1.);return u*u*(3-2*u)
def interp(t,keys):
 for i in range(1,len(keys)):
  a0,b0=keys[i-1],keys[i]
  if t<=b0[0]:return b0[1] if a0[0]==b0[0] else a0[1]+(b0[1]-a0[1])*ease((t-a0[0])/(b0[0]-a0[0]))
 return keys[-1][1]
def pulse(t,l,m,r):return interp(t,[(0,0),(l,0),(m,1),(r,0),(1,0)])
def pose(f,gain):
 t=f/(nframe-1);q=Q0[f].copy()
 pitch=interp(t,[(0,-111),(.10,-106),(.22,-104),(.34,-100),(.42,-92),(.52,-57),(.63,-14),(.70,10),(.80,-9),(.89,4),(1,0)])
 roll=interp(t,[(0,0),(.095,17),(.18,-6),(.27,-17),(.36,7),(.43,0),(.56,8),(.65,-8),(.74,4),(.81,-9),(.88,8),(.95,-3),(1,0)])
 yaw=interp(t,[(0,0),(.25,-5),(.4,0),(.67,6),(.76,-11),(.84,11),(.92,-6),(1,0)])
 q[0]=Rotation.from_euler('xyz',[pitch,yaw,roll],degrees=True).as_matrix()@q[0]
 l_up=pulse(t,0,.09,.16);l_scrape=pulse(t,.10,.185,.28)
 r_up=pulse(t,.13,.25,.31);r_scrape=pulse(t,.26,.35,.45)
 kick=pulse(t,.43,.59,.74);shake=pulse(t,.62,.79,.98)
 moves={
 'upper_paw.L':[-22*l_up+24*l_scrape-12*kick,0,10*l_up-9*l_scrape],
 'claw.L':[-18*l_up+25*l_scrape,0,-8*l_scrape],
 'upper_paw.R':[-22*r_up+24*r_scrape-12*kick,0,-10*r_up+9*r_scrape],
 'claw.R':[-18*r_up+25*r_scrape,0,8*r_scrape],
 'hip.L':[9*kick,0,5*kick],'foot.L':[-10*kick,0,0],
 'hip.R':[11*kick,0,-5*kick],'foot.R':[-12*kick,0,0],
 'head':[-9*kick,8*shake,-8*shake],
 'ear.L':[15*kick-12*shake,0,11*shake],
 'ear.R':[12*kick+10*shake,0,-11*shake],
 'whisker.L':[7*shake,0,7*shake],'whisker.R':[-7*shake,0,-7*shake],
 'tail_base':[12*kick,0,8*shake],'tail_middle':[14*kick,0,9*shake],
 'tail_curl':[15*kick,0,-8*shake],'tail_tip':[13*kick,0,-10*shake]}
 for nm,angles in moves.items():
  i=names.index(nm);q[i]=q[i]@Rotation.from_euler('xyz',np.array(angles)*gain,degrees=True).as_matrix()
 return q
def check(q,t):
 pp=skin(matrices(q,t));rat=np.linalg.norm(pp[edges[:,0]]-pp[edges[:,1]],axis=1)/L
 return pp,rat
g=[]
for f in range(nframe):
 for gain in [1.,.8,.6,.4,.25,.1,0.]:
  _,r=check(pose(f,gain),T[0])
  if r.max()<=1.585:break
 g.append(gain)
g=[min(g[max(0,f-1):min(nframe,f+2)]) for f in range(nframe)]
dom=ids[np.arange(len(v)),w.argmax(1)]
group={name:np.flatnonzero(dom==names.index(name)) for name in ['claw.L','claw.R','head','ear.L','ear.R','body']}
rows=[];severe=0;peak=0
for f in range(nframe):
 t=f/(nframe-1);q=pose(f,g[f]);pp,r=check(q,T[0])
 # During the initial scoops, fit the visible highest paw to the actual snow
 # surface. Then smoothly transition into full-body lift and fitted landing.
 early=interp(t,[(0,-.18),(.075,.10),(.15,.18),(.21,.075),(.28,.18),(.36,.11),(.43,.25),(.52,.84),(.62,1.34),(1,1.34)])
 top=max(pp[group['claw.L'],1].max(),pp[group['claw.R'],1].max()) if t<=.43 else pp[:,1].max()
 y_early=float(early-top)
 floor=interp(t,[(0,0),(.54,0),(.66,.14),(.71,.035),(.78,0),(.83,.018),(.89,0),(1,0)])
 y_ground=float(floor-pp[:,1].min())
 blend=ease((t-.48)/.16)
 rt=T[0].copy();rt[1]+=y_early*(1-blend)+y_ground*blend
 trans[f]=rt;Q[f]=q
 posed=skin(matrices(q,rt))
 ratio=float(r.max());severe+=int(np.count_nonzero(r>1.6));peak=max(peak,ratio)
 row={'frame':f,'time':t*1.35,'min_y':float(posed[:,1].min()),'max_y':float(posed[:,1].max()),'gain':g[f],'peak_ratio':ratio}
 for nm,sel in group.items():
  row[nm+'_top']=float(posed[sel,1].max())
  row[nm+'_center']=posed[sel].mean(0).tolist()
 rows.append(row)
for j,q in enumerate(outrots):q[:]=Rotation.from_matrix(Q[:,j]).as_quat()
ts[:,0]=np.linspace(0.,1.35,nframe)
for sample in an['samplers']:
 acc=d['accessors'][sample['input']]
 acc['max']=[1.35]
 # All channels reference the same authored time accessor.
assert all(s['input']==an['samplers'][0]['input'] for s in an['samplers'])
assert severe==0 and rows[0]['max_y']<-.08 and abs(rows[-1]['min_y'])<1e-5
claw_only=[r for r in rows if max(r['claw.L_top'],r['claw.R_top'])>.015 and max(r['head_top'],r['ear.L_top'],r['ear.R_top'])<-.018]
assert len(claw_only)>=3,claw_only
(root/d['buffers'][-1]['uri']).write_bytes(raw[-1])
d['extras']['emerge_revision']='claw-first-snow-excavation-v7'
d['extras']['emerge_duration']=1.35
p.write_text(json.dumps(d,separators=(',',':')))
(root/'pom_eye_emerge_metrics.json').write_text(json.dumps(dict(peak_ratio=peak,severe=severe,frames=nframe,claw_only_frames=len(claw_only),samples=rows),indent=2))
print('POM_EYE_EMERGE',peak,severe,'claw_only',len(claw_only),'gain',min(g),max(g),flush=True)
for r in rows:
 print(round(r['time'],3),'left',round(r['claw.L_top'],3),'right',round(r['claw.R_top'],3),'head',round(r['head_top'],3),'ear',round(max(r['ear.L_top'],r['ear.R_top']),3),'floor',round(r['min_y'],3),'max',round(r['max_y'],3))
