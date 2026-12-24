import numpy as np,json,pathlib,sys,hashlib
from scipy.spatial.transform import Rotation as R
root=pathlib.Path(sys.argv[1]); out=pathlib.Path(sys.argv[2]);out.mkdir(exist_ok=True,parents=True)
asset='thunderhorn_bellwraith'; src=root/'external_multi' if (root/'external_multi').is_dir() else root; doc=json.loads((src/(asset+'.gltf')).read_text())
raw=[(src/b['uri']).read_bytes() for b in doc['buffers']]
def arr(i):
 a=doc['accessors'][i];b=doc['bufferViews'][a['bufferView']]; k={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']];dt={5126:'<f4',5125:'<u4'}[a['componentType']]
 return np.frombuffer(raw[b['buffer']],dtype=dt,count=a['count']*k,offset=b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
v0=arr(0).copy(); v=v0.copy();v[:,1:]*=-1
tri=arr(3).reshape(-1,3);edges=np.unique(np.sort(np.vstack([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0)
N=len(v); B=[]
def add(n,h,t,p,area,r):B.append((n,np.array(h),np.array(t),p,area,r))
add('root',(.19,.07,-.15),(.19,.07,.02),None,'root',.18)
add('pelvis',(.40,.46,-.17),(.22,.23,-.08),'root','body',.20)
add('spine',(.22,.23,-.08),(.03,-.04,.00),'pelvis','body',.20)
add('chest',(.03,-.04,0),(-.12,-.23,.13),'spine','body',.21)
add('neck',(-.12,-.23,.13),(-.16,-.52,.42),'chest','neck',.16)
add('head',(-.16,-.52,.42),(-.02,-.81,.32),'neck','head',.18)
# Native ram is diagonally posed. Each joint traces a distinct actual hoof.
for name,points,parent,area in [
 ('fore_near',[(.10,-.13,-.12),(.05,-.20,-.39),(.015,-.22,-.62),(.015,-.26,-.75),(.01,-.30,-.84)],'chest','fore'),
 ('fore_far',[(-.25,.02,-.10),(-.24,.04,-.35),(-.23,.065,-.59),(-.28,.07,-.75),(-.29,.015,-.84)],'chest','fore'),
 ('hind_near',[(.40,.38,-.08),(.51,.34,-.39),(.59,.43,-.59),(.68,.52,-.79),(.70,.46,-.89)],'pelvis','hind'),
 ('hind_far',[(.22,.50,-.09),(.23,.58,-.4),(.29,.75,-.60),(.27,.83,-.78),(.27,.77,-.89)],'pelvis','hind')]:
 for i,n in enumerate(['upper','lower','pastern','hoof']):
  bn=name+'_'+n;add(bn,points[i],points[i+1],parent,area,[.12,.088,.067,.057][i]);parent=bn
# The small tail is a fused tuft, with only this tapered region available.
add('tail_base',(.52,.60,-.03),(.62,.69,-.14),'pelvis','tail',.11)
add('tail_tip',(.62,.69,-.14),(.69,.82,-.30),'tail_base','tail',.075)
# Bell plate, rope, horn and outer ear surfaces are fused into the native scan.
# Horns/outer ears remain entirely rigid with head; no misleading independent jaws/bells.
x,y,z=v.T
def smooth(a,b,c):
 t=np.clip((c-a)/(b-a),0,1);return t*t*(3-2*t)
ax=.52*x+.85*y
head=smooth(.16,.37,z)*(1-smooth(-.25,.03,ax))
horn_lock=smooth(.32,.43,z)*(1-smooth(-.14,.11,ax))
neck=smooth(-.22,.20,z)*(1-smooth(-.08,.20,ax))*(1-.93*head)
leg=(1-smooth(-.32,-.08,z))
front=1-smooth(-.03,.22,ax)
back=smooth(.10,.34,ax)
tail=smooth(.49,.7,ax)*smooth(-.53,-.34,z)*(1-smooth(.01,.17,z))
gates={'root':np.full(N,.000001),'body':(.04+.96*(1-head))*(1-.92*leg)*(1-.88*tail),'neck':.002+.998*neck,'head':.00001+.99999*head,
'fore':(.00001+.99999*leg)*(.003+.997*front),'hind':(.00001+.99999*leg)*(.003+.997*back),'tail':.00001+.99999*tail}
scores=[]
for n,h,t,p,area,r in B:
 d=t-h;q=np.clip(((v-h)@d)/(d@d),0,1);dist=np.sum((v-(h+q[:,None]*d))**2,axis=1)
 scores.append((dist+r*r*.20+.0003)**-2.2*gates[area])
w=np.array(scores,dtype=np.float32).T.copy();w/=w.sum(1,keepdims=True)
keys=np.round(v*1e6).astype(np.int32);uniq,inv=np.unique(keys,axis=0,return_inverse=True);V=len(uniq)
cnt=np.bincount(inv,minlength=V).astype(np.float32);ww=np.empty((V,len(B)),np.float32)
for j in range(len(B)):ww[:,j]=np.bincount(inv,weights=w[:,j],minlength=V)/cnt
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]]
p=uniq.astype(np.float32)/1e6;r=np.linalg.norm(p[we[:,0]]-p[we[:,1]],axis=1)
srcid=np.concatenate([we[:,0],we[:,1]]);dstid=np.concatenate([we[:,1],we[:,0]])
ew=np.tile(1/np.maximum(.0025,r),2);den=np.bincount(dstid,weights=ew,minlength=V).astype(np.float32);orig=ww.copy()
for it in range(12):
 new=np.empty_like(ww)
 for j in range(ww.shape[1]):
  sums=np.bincount(dstid,weights=ew*ww[srcid,j],minlength=V);new[:,j]=np.where(den>0,sums/np.maximum(den,1e-8),ww[:,j])
 ww=.16*orig+.70*new+.14*ww;ww/=ww.sum(1,keepdims=True)
# Rigid head is the most important quality guarantee: no rubbery bells/horns.
hh=np.bincount(inv,weights=horn_lock,minlength=V)/cnt
ww*=1-hh[:,None];ww[:,5]+=hh
# Actual bone frame, y points down local bone.
mats=[];local=[];by={b[0]:i for i,b in enumerate(B)}
for name,h,t,parent,area,r in B:
 h=h*np.array([1,-1,-1]);t=t*np.array([1,-1,-1]);d=t-h;u=d/np.linalg.norm(d)
 z0=np.array([0,0,1.]);z0=z0 if abs(z0@u)<.94 else np.array([1.,0,0]);cross=np.cross(u,z0);cross/=np.linalg.norm(cross);zaxis=np.cross(cross,u)
 M=np.eye(4);M[:3,:3]=np.column_stack([cross,u,zaxis]);M[:3,3]=h;mats.append(M)
 local.append(M if parent is None else np.linalg.inv(mats[by[parent]])@M)
invbind=np.array([np.linalg.inv(M) for M in mats])
# two subtle, distinct authored rests, actual motion; no battle or capture behavior.
idle={'chest':(.40,0,.32),'neck':(-.95,0,.4),'head':(.8,0,-.4),'tail_base':(.7,.4,1.1),'tail_tip':(.4,0,1.3)}
alert={'neck':(-1.2,0,.40),'head':(1.3,0,.45),'tail_base':(.4,0,1.0),'tail_tip':(.2,0,1.8),
'fore_near_upper':(.3,0,.15),'fore_near_lower':(-.45,0,0),'fore_near_pastern':(.4,0,0)}
clips=[('Thunderhorn — Idle Vigil',[(0,{}),(.75,idle),(1.5,{k:tuple(-.6*x for x in a) for k,a in idle.items()}),(2.25,{})]),('Thunderhorn — Listening Preview',[(0,{}),(.6,alert),(1.2,{})])]
rest=v0.copy();lens=np.linalg.norm(rest[edges[:,0]]-rest[edges[:,1]],axis=1);good=lens>.002
def top():
 w=ww[inv];ids=np.argpartition(w,-8,axis=1)[:,-8:];vals=np.take_along_axis(w,ids,1);vals/=vals.sum(1,keepdims=True);return ids,vals
def evaluate():
 ids,vals=top();metrics=[];badv=set()
 for name,key in clips:
  for time,pose in key[1:-1]:
   transforms=[]
   for j,b in enumerate(B):
    M=local[j].copy();M[:3,:3]=M[:3,:3]@R.from_euler('xyz',pose.get(b[0],(0,0,0)),degrees=True).as_matrix()
    transforms.append(M if b[3] is None else transforms[by[b[3]]]@M)
   deformations=np.array(transforms)@invbind;pos=np.zeros_like(rest)
   for j in range(8):
    m=deformations[ids[:,j]];pos+=(np.einsum('nij,nj->ni',m[:,:3,:3],rest)+m[:,:3,3])*vals[:,j,None]
   ratio=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)[good]/lens[good]
   badv.update(inv[edges[good][ratio>1.44]].ravel().tolist())
   metrics.append({'clip':name,'t':time,'max':float(ratio.max()),'p99':float(np.quantile(ratio,.99)),'severe':int((ratio>1.6).sum()),'motion':float(np.linalg.norm(pos-rest,axis=1).max())})
 return metrics,badv
metrics,bad=evaluate()
for _ in range(4):
 if not any(m['severe'] for m in metrics):break
 ix=np.zeros(V,bool);ix[list(bad)]=True
 for hop in range(3):ix[we[ix[we].any(1)].ravel()]=True
 for step in range(12):
  upd=np.empty_like(ww)
  for j in range(len(B)):
   sums=np.bincount(dstid,weights=ew*ww[srcid,j],minlength=V)
   upd[:,j]=np.where(den>0,sums/np.maximum(den,1e-8),ww[:,j])
  ww[ix]=.15*ww[ix]+.85*upd[ix];ww/=ww.sum(1,keepdims=True)
 metrics,bad=evaluate()
print('METRICS',metrics,flush=True)
assert not any(m['severe'] for m in metrics);assert min(m['motion'] for m in metrics)>.004
ids,vals=top()
# Geometry, original UVs, material and image are referenced byte-for-byte, not repacked.
for b in doc['buffers']:b['uri']='../'+b['uri']
for img in doc['images']:img['uri']='../'+img['uri']
bufs=[]
def acc(a,type,ctype,kind,mins=False):
 a=np.ascontiguousarray(a); bi=len(doc['buffers']);data=a.tobytes();uri=asset+'_rig_'+kind+'.bin';(out/uri).write_bytes(data);doc['buffers'].append({'uri':uri,'byteLength':len(data)})
 bv=len(doc['bufferViews']);doc['bufferViews'].append({'buffer':bi,'byteOffset':0,'byteLength':len(data)})
 idx=len(doc['accessors']);v={'bufferView':bv,'componentType':ctype,'count':len(a),'type':type}
 if mins:v.update(min=a.min(axis=0).reshape(-1).tolist(),max=a.max(axis=0).reshape(-1).tolist())
 doc['accessors'].append(v);return idx
attrs=doc['meshes'][0]['primitives'][0]['attributes']
for k in range(2):
 attrs['JOINTS_'+str(k)]=acc(ids[:,k*4:k*4+4].astype('u1'),'VEC4',5121,'joints'+str(k))
 attrs['WEIGHTS_'+str(k)]=acc(vals[:,k*4:k*4+4].astype('<f4'),'VEC4',5126,'weights'+str(k))
ib=acc(invbind.transpose(0,2,1).astype('<f4'),'MAT4',5126,'binds')
node0=doc['nodes'][0];node0.pop('mesh');node0['children']=[1,2];node0['extras']['rig_status']='first_pass_rigged';node0['name']='Thunderhorn Bellwraith Rig Root'
doc['nodes'].append({'name':'Thunderhorn Bellwraith — Rigged Surface','mesh':0,'skin':0})
for j,(name,h,t,parent,area,r) in enumerate(B):
 M=local[j];node={'name':name,'translation':M[:3,3].tolist(),'rotation':R.from_matrix(M[:3,:3]).as_quat().tolist()}
 children=[i+2 for i,b in enumerate(B) if b[3]==name]
 if children:node['children']=children
 doc['nodes'].append(node)
doc['skins']=[{'name':'Thunderhorn Anatomical Skin','inverseBindMatrices':ib,'skeleton':2,'joints':list(range(2,2+len(B)))}]
doc['animations']=[]
for ci,(name,key) in enumerate(clips):
 times=acc(np.array([a for a,_ in key],'<f4'),'SCALAR',5126,'clip'+str(ci)+'_time',True)
 data={'name':name,'samplers':[],'channels':[]}
 for j,b in enumerate(B):
  if not any(b[0] in pose for _,pose in key):continue
  rot=np.array([(R.from_matrix(local[j][:3,:3])*R.from_euler('xyz',pose.get(b[0],(0,0,0)),degrees=True)).as_quat() for _,pose in key],'<f4')
  output=acc(rot,'VEC4',5126,f'clip{ci}_{j}')
  data['channels'].append({'sampler':len(data['samplers']),'target':{'node':j+2,'path':'rotation'}});data['samplers'].append({'input':times,'output':output,'interpolation':'LINEAR'})
 doc['animations'].append(data)
# keep identical original geometry accessors 0-3 and original material unchanged
(out/(asset+'_rig.gltf')).write_text(json.dumps(doc,indent=2))
(out/'metrics.json').write_text(json.dumps({'bones':len(B),'triangles':len(tri),'vertices':N,'welded_positions':V,'clips':metrics,'rigid_head_vertices':int((hh>.999).sum()),'bones_named':[b[0] for b in B]},indent=2))
print('DONE',len(B),N,len(tri),'rigid_horn_rows',int((hh>.999).sum()),flush=True)
