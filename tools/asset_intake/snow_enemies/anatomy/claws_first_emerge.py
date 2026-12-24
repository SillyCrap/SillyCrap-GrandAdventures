import numpy as np,json,pathlib
from scipy.spatial.transform import Rotation,Slerp
p=pathlib.Path('general_rig_structural/claws_first_candidate');d=json.load(open(p/'general_pom_kai.gltf'));D=np.load(p/'general_anatomy_data_final.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parent=D['parents'];rest=D['rest'];IB=np.linalg.inv(rest);N=len(names);idx={n:i for i,n in enumerate(names)};local=np.stack([rest[i] if par<0 else IB[par]@rest[i] for i,par in enumerate(parent)]);T=local[:,:3,3];R=local[:,:3,:3]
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
an=next(a for a in d['animations'] if a['name']=='emerge');times=a(an['samplers'][0]['input']).ravel();Q=np.tile(R,(len(times),1,1,1));tr=np.tile(T[0],(len(times),1));nodeids=d['skins'][0]['joints'];nmap={b:i for i,b in enumerate(nodeids)}
for ch in an['channels']:
 s=an['samplers'][ch['sampler']];values=a(s['output']);i=nmap[ch['target']['node']]
 if ch['target']['path']=='rotation':Q[:,i]=Rotation.from_quat(values).as_matrix()
 if ch['target']['path']=='translation':tr=values

dom=ids[np.arange(len(v)),w.argmax(1)];x,y,z=v.T;hand_n=[idx[k] for k in names if k=='hand.L' or k.startswith('finger_') or k.startswith('claw_')];hand=np.flatnonzero(np.isin(dom,hand_n)&(x>.38)&(y>.83)&(z>.27));helmet=np.flatnonzero((y>1.38)&(abs(x)<.48));blade=np.flatnonzero((np.sum(np.where(ids==idx['staff'],w,0),axis=1)>.50)&(y>1.5));weapon=np.flatnonzero(np.sum(np.where(ids==idx['staff'],w,0),axis=1)>.75)
other=np.ones(len(v),bool);other[hand]=False
def sm(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def interp(t,points):
 for i in range(len(points)-1):
  a0,y=points[i];b0,z=points[i+1]
  if t<=b0:return np.asarray(y)+(np.asarray(z)-np.asarray(y))*sm((t-a0)/(b0-a0))
 return np.asarray(points[-1][1])
# Actual previous authored local controls, resampled at 46 physical 30fps source keys; interpolate all rotations continuously.
phase_times=times/float(times[-1]);q_interp=[Slerp(phase_times,Rotation.from_matrix(Q[:,i])) for i in range(N)]
fixture=json.load(open(p/'general_pom_kai_motion_contact.json'));edge=D['edges'];L=np.linalg.norm(v[edge[:,0]]-v[edge[:,1]],axis=1)
free=np.array(fixture['free_claw_points']);from scipy.spatial import cKDTree
_,freeidx=cKDTree(v).query(free,k=1)
# Actual claws lead by measured pose; sideways-forward crouch, then righting and uncurl about the chest pivot.
# Anchor first contact in x/z, permit short forward rake and backward pull, then recenter as body reaches surface.
pivot=np.array([0.,.80,0.]);outq=[];outtr=[];metrics=[];anchor=None;lead_pts=set();head_pts=set();blade_pts=set();other_pts=set();peak=0.;severe=0
for f in range(46):
 t=f/45.
 phase=float(interp(t,[(0,0),(.12,.24),(.23,.42),(.33,.53),(.43,.64),(.60,.74),(.80,.86),(1,1)]))
 q=np.stack([q_interp[i](phase).as_matrix() for i in range(N)])
 angles=interp(t,[(0,[-43,15,50]),(.12,[-42,15,50]),(.25,[-40,15,50]),(.36,[-40,15,50]),(.42,[-38,12,47]),(.50,[-25,8,37]),(.62,[-12,4,19]),(.76,[-3,0,6]),(.87,[0,0,0]),(1,[0,0,0])])
 rot=Rotation.from_euler('xyz',angles,degrees=True).as_matrix();q[0]=rot@R[0]
 tr0=T[0]+pivot-rot@pivot
 # Horizontal body travel is compensated around torso pivot, rather than swinging the whole source far around its toes.
 tr0[2]+=float(interp(t,[(0,-.05),(.18,.015),(.40,.025),(.75,0),(1,0)]))
 pos=skin(mats(q,tr0));high=float(pos[hand,1].max());low=float(pos[:,1].min())
 target_claw=float(interp(t,[(0,-.18),(.08,-.12),(.13,-.035),(.18,.095),(.25,.205),(.34,.21),(.43,.205),(.55,.48),(.70,.85),(.85,1.04),(1,1.15)]))
 # Expose more of the actual pink digits, not only nail tips. Preserve measured clearance to every other source surface through claw hold.
 if .12<=t<=.42:
  allowed=high-float(pos[other,1].max())-.037
  target_claw=min(target_claw,allowed)
 y_claw=target_claw-high
 floor_target=float(interp(t,[(0,-1.2),(.45,-.85),(.60,-.42),(.73,-.17),(.86,-.045),(1,0)]))
 y_floor=floor_target-low
 mix=sm((t-.47)/.33);tr0[1]+=(1-mix)*y_claw+mix*y_floor
 pos=skin(mats(q,tr0));center=pos[freeidx].mean(0)
 if anchor is None and t>=.18:anchor=center.copy()
 if anchor is not None and t<.66:
  # Anchor actual claw contact, then a short scrape/pull along snow. This is a bounded source visual path while collision remains disabled.
  desired=anchor.copy();desired[2]+=float(interp(t,[(.18,0),(.25,.035),(.34,-.055),(.43,-.095),(.57,-.04),(.66,0)]));desired[0]+=float(interp(t,[(.18,0),(.30,.015),(.43,.028),(.66,0)]))
  off=desired[[0,2]]-center[[0,2]];off*=1-sm((t-.44)/.22);lim=np.linalg.norm(off)
  if lim>.45:off*=.45/lim
  tr0[[0,2]]+=off
 if f==45:
  q=Q[-1].copy();tr0=T[0].copy();pos=skin(mats(q,tr0));tr0[1]-=pos[:,1].min()
 pos=skin(mats(q,tr0));rat=np.linalg.norm(pos[edge[:,0]]-pos[edge[:,1]],axis=1)/L
 peak=max(peak,float(rat.max()));severe+=int(np.sum(rat>1.6))
 hh=float(pos[hand,1].max());he=float(pos[helmet,1].max());bl=float(pos[blade,1].max());o=float(pos[other,1].max());center=pos[freeidx].mean(0)
 for arr,st in [(hand,lead_pts),(helmet,head_pts),(blade,blade_pts)]:
  st.update(arr[np.argsort(pos[arr,1])[-30:]].tolist())
 idxo=np.flatnonzero(other);other_pts.update(idxo[np.argsort(pos[idxo,1])[-20:]].tolist())
 metrics.append({'frame':f,'seconds':1.5*t,'claw_peak':hh,'helmet_peak':he,'blade_peak':bl,'other_peak':o,'whole_high':float(pos[:,1].max()),'whole_floor':float(pos[:,1].min()),'claw_center':center.tolist(),'root_translation':tr0.tolist(),'root_angles':angles.tolist(),'peak_edge_ratio':float(rat.max()),'severe':int(np.sum(rat>1.6))})
 outq.append(q);outtr.append(tr0)
 if f%5==0:print(f,'claw/head/blade/other',np.round([hh,he,bl,o],3),'root',np.round(tr0,3),flush=True)
outq=np.array(outq);outtr=np.array(outtr);first=[m for m in metrics if m['claw_peak']>.02 and max(m['helmet_peak'],m['blade_peak'])<-.015];real_first=[m for m in first if m['other_peak']<-.015]
print('CLAWS_FIRST lead helmet/blade',len(first),'all other below',len(real_first),'first whole max',metrics[0]['whole_high'],'last floor',metrics[-1]['whole_floor'],'source peak',peak,'severe',severe,flush=True)
assert len(first)>=5 and len(real_first)>=3 and sum(m['claw_center'][1]>.015 for m in real_first)>=3 and metrics[0]['whole_high']<-.035 and abs(metrics[-1]['whole_floor'])<.001 and severe==0
assert outtr[0,1]<-.35
# Append standard animation-only buffer for this role; prior dynamic role data and all geometry skin unchanged.
buf=bytearray();bi=len(d['buffers'])
def acc(ar,kind):
 z=np.asarray(ar,dtype='<f4');off=len(buf);buf.extend(z.tobytes());vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':z.nbytes});ai=len(d['accessors']);rec={'bufferView':vi,'componentType':5126,'count':len(z),'type':kind}
 if kind=='SCALAR':rec.update(min=[float(z.min())],max=[float(z.max())])
 d['accessors'].append(rec);return ai
input_id=acc(np.linspace(0,1.5,46),'SCALAR');new={'name':'emerge','samplers':[],'channels':[]}
def track(b,path,vals):
 i=len(new['samplers']);new['samplers'].append({'input':input_id,'output':acc(vals,'VEC4' if path=='rotation' else 'VEC3'),'interpolation':'LINEAR'});new['channels'].append({'sampler':i,'target':{'node':int(b),'path':path}})
for i,b in enumerate(nodeids):track(b,'rotation',Rotation.from_matrix(outq[:,i]).as_quat())
track(nodeids[0],'translation',outtr);d['animations']=[new if a['name']=='emerge' else a for a in d['animations']];d['buffers'].append({'uri':'general_pom_kai_claws_first_emerge.bin','byteLength':len(buf)});d['extras']['motion_revision']='commander-claws-first-embedded-source-emergence-v2';d['extras']['embedded_source_emergence']=True
(p/'general_pom_kai_claws_first_emerge.bin').write_bytes(buf);(p/'general_pom_kai.gltf').write_text(json.dumps(d,separators=(',',':')))
for n,pts in [('claw_lead_points',lead_pts),('helmet_lead_points',head_pts),('blade_lead_points',blade_pts),('other_lead_points',other_pts)]:fixture[n]=v[sorted(pts)].tolist()
(p/'general_pom_kai_motion_contact.json').write_text(json.dumps(fixture))
m=json.load(open(p/'general_pom_kai_dynamic_metrics.json'));m['emerge']={'frames':46,'duration_seconds':1.5,'embedded_source_root':True,'claw_leads_helmet_blade_frames':len(first),'claw_leads_all_geometry_frames':len(real_first),'readable_hand_center_above_frames':sum(m['claw_center'][1]>.015 for m in real_first),'first_whole_high':metrics[0]['whole_high'],'last_floor':metrics[-1]['whole_floor'],'peak':peak,'severe':severe,'samples':metrics};(p/'general_pom_kai_dynamic_metrics.json').write_text(json.dumps(m,indent=2))
