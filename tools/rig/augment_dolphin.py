"""Add measured cetacean jaw/fin/fluke joints to the original flying mount.
The 10 original binds and all original fly channels are preserved verbatim;
new gentle joint tracks append to that same flight clip, keeping its timing.
"""
import struct,json,sys
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes();jl=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+jl]);data=bytearray(raw[28+jl:])
def read(i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
 n={'VEC3':3,'VEC2':2,'SCALAR':1,'VEC4':4,'MAT4':16}[a['type']]
 return np.frombuffer(data,dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']],count=a['count']*n,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).copy().reshape(-1,n)
def app(a,ctype,typ,target=None,limits=False):
 while len(data)%4:data.append(0)
 start=len(data);raw=a.tobytes();data.extend(raw);v={'buffer':0,'byteOffset':start,'byteLength':len(raw)}
 if target:v['target']=target
 doc['bufferViews'].append(v);d={'bufferView':len(doc['bufferViews'])-1,'componentType':ctype,'count':len(a),'type':typ}
 if limits:d.update({'min':[float(a.min())],'max':[float(a.max())]})
 doc['accessors'].append(d);return len(doc['accessors'])-1
skin=doc['skins'][0];nodes=doc['nodes'];attr=doc['meshes'][0]['primitives'][0]['attributes']
p=read(attr['POSITION']);x,y,z=p.T;oldj=read(attr['JOINTS_0']);oldw=read(attr['WEIGHTS_0'])
ib=read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
binds=list(ib);globals_=list(np.linalg.inv(ib));names={nodes[n]['name']:i for i,n in enumerate(skin['joints'])};angel='angel' in src.name
w=np.zeros((len(p),len(names)+(7 if angel else 5)));np.add.at(w,(np.arange(len(p))[:,None],oldj),oldw)
tracks=[]
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def attach(n,parent,at,axis,amp,phase=0.0):
 pi=names[parent];i=len(names);names[n]=i;g=np.eye(4);g[:3,3]=at;local=np.linalg.inv(globals_[pi])@g
 q=Rotation.from_matrix(local[:3,:3]);newnode=len(nodes);nodes.append({'name':n,'translation':[float(v) for v in local[:3,3]],'rotation':[float(v) for v in q.as_quat()]})
 nodes[skin['joints'][pi]].setdefault('children',[]).append(newnode);skin['joints'].append(newnode);binds.append(np.linalg.inv(g));globals_.append(g)
 tracks.append((newnode,q,np.asarray(axis),amp,phase))
def rigid(n,a):
 a=np.clip(a,0,1);w[:]*=(1-a)[:,None];w[:,names[n]]+=a
def transfer(n,pa,a):
 a=np.clip(a,0,1)*w[:,names[pa]];w[:,names[pa]]-=a;w[:,names[n]]+=a
# Both models have real lower bills; only the front lower rostrum is weighted,
# not the eye patches, forehead, halo or strap. Tight opening range.
attach('jaw','head',(0,.385,.435),(1,0,0),.035)
jaw=smooth(.407,.50,z)*(1-smooth(.385,.416,y))*smooth(.275,.322,y)*(1-smooth(.072,.125,np.abs(x)))
rigid('jaw',jaw)
for side,sign in [('L',-1),('R',1)]:
 n='pectoral.'+side
 attach(n,'chest',(sign*.128,.309,.235),(0,0,1),sign*.12)
 front=smooth(.115,.175,x*sign)*(1-smooth(.215,.31,y))*smooth(.025,.095,z)*(1-smooth(.29,.38,z))
 rigid(n,front)
 if angel:
  # The Angelwing has an actual second pair of smaller trailing fins. Unlike
  # the Seraphic's bare lower flank, each can scull with a separate hinge.
  n='rear_fin.'+side
  attach(n,'belly',(sign*.126,.275,-.045),(0,0,1),sign*.095,1.15)
  rear=smooth(.115,.18,x*sign)*(1-smooth(.185,.26,y))*smooth(-.24,-.16,z)*(1-smooth(-.02,.035,z))
  rigid(n,rear)
 n='fluke_tip.'+side
 attach(n,'tail2',(sign*.085,.088,-.642),(0,0,1),sign*.07,.55)
 tip=smooth(.065,.16,x*sign)*(1-smooth(.12,.20,y))*smooth(-.49,-.62,z)
 transfer(n,'tail2',tip)
idx=np.argsort(w,axis=1)[:,-4:][:,::-1];val=np.take_along_axis(w,idx,axis=1);val/=val.sum(1,keepdims=True)
for n,i in names.items():
 if i>=len(ib):print(n,int((w[:,i]>.05).sum()),round(w[:,i].max(),3))
attr['JOINTS_0']=app(idx.astype('<u2'),5123,'VEC4',34962);attr['WEIGHTS_0']=app(val.astype('<f4'),5126,'VEC4',34962)
skin['inverseBindMatrices']=app(np.asarray(binds,dtype='<f4').transpose(0,2,1).reshape(-1,16),5126,'MAT4')
fly=next(a for a in doc['animations'] if a['name']=='fly')
duration=max(float(read(s['input']).max()) for s in fly['samplers'])
t=np.linspace(0,duration,9,dtype='<f4');start=app(t,5126,'SCALAR',limits=True)
for node,q0,axis,amp,phase in tracks:
 # Slow, subordinate sculling; original wing/torso/tail track keys and time
 # curves are untouched. Phase offsets close smoothly at the cycle boundary.
 angles=np.sin(np.linspace(0,2*np.pi,len(t))+phase)*amp
 qs=(q0*Rotation.from_rotvec(angles[:,None]*axis[None,:])).as_quat().astype('<f4')
 o=app(qs,5126,'VEC4');si=len(fly['samplers']);fly['samplers'].append({'input':start,'output':o,'interpolation':'LINEAR'});fly['channels'].append({'sampler':si,'target':{'node':node,'path':'rotation'}})
doc['buffers'][0]['byteLength']=len(data);js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data+=b'\0'*((-len(data))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
print('DOLPHIN_READY',src.name,len(p),len(names),duration,out.stat().st_size)
