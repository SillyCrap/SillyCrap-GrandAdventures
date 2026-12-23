"""Rig the actual upside-down cave turtle while preserving its load-bearing shell."""
import struct,json,sys
from pathlib import Path
import numpy as np
src,out=map(Path,sys.argv[1:3]); b=src.read_bytes();jl=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+jl]);data=bytearray(b[28+jl:])
a=j['accessors'][0];v=j['bufferViews'][a['bufferView']]
p=np.frombuffer(data,dtype='<f4',count=a['count']*3,offset=v.get('byteOffset',0)).copy().reshape(-1,3);x,y,z=p.T
bones=[];names={}
def bone(n,pa,at):names[n]=len(bones);bones.append((n,pa,np.asarray(at,dtype=np.float32)))
bone('Shell',None,(0,.41,-.22))
bone('NeckBase','Shell',(0,.32,.44));bone('NeckMid','NeckBase',(0,.31,.665));bone('Head','NeckMid',(0,.355,.83));bone('Jaw','Head',(0,.305,.92))
limbs={
 'Fore_L':[(-.34,.49,.27),(-.53,.64,.32),(-.67,.79,.36),(-.77,.93,.39)],
 'Fore_R':[(.34,.49,.29),(.53,.64,.36),(.68,.79,.44),(.77,.91,.49)],
 'Hind_L':[(-.34,.52,-.64),(-.49,.65,-.76),(-.57,.78,-.85),(-.64,.91,-.91)],
 'Hind_R':[(.34,.52,-.64),(.49,.65,-.76),(.57,.78,-.85),(.64,.91,-.91)]}
for tag,pts in limbs.items():
 pa='Shell'
 for label,at in zip(['Upper','Lower','Claw'],pts):
  n=tag+label;bone(n,pa,at);pa=n
w=np.zeros((len(p),len(bones)));w[:,0]=1
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def rigid(n,a):
 a=np.clip(a,0,1);w[:]*=(1-a)[:,None];w[:,names[n]]+=a
def chain(names_,pts,amount):
 distances=[];ts=[]
 for a,b in zip(pts[:-1],pts[1:]):
  a=np.array(a);d=np.array(b)-a
  t=np.clip(((p-a)*d).sum(1)/(d*d).sum(),0,1);ts.append(t)
  distances.append(np.linalg.norm(p-a-t[:,None]*d,axis=1))
 ds=np.array(distances).T;nearest=np.argmin(ds,axis=1)
 a=np.clip(amount(ds.min(1)),0,1);w[:]*=(1-a)[:,None]
 for i,n in enumerate(names_):
  m=nearest==i;t=ts[i]
  prev=(1-smooth(0,.28,t))*.5 if i>0 else np.zeros(len(p))
  nxt=smooth(.72,1,t)*.5 if i+1<len(names_) else np.zeros(len(p))
  w[m,names[n]]+=a[m]*(1-prev[m]-nxt[m])
  if i>0:w[m,names[names_[i-1]]]+=a[m]*prev[m]
  if i+1<len(names_):w[m,names[names_[i+1]]]+=a[m]*nxt[m]
# Keep the broad central belly/court and lower shell completely rigid. Neck
# begins in the opening at the front rim, and head extends clear of shell.
neck=smooth(.45,.56,z)*(1-smooth(.24,.36,np.abs(x)))*(1-smooth(.52,.61,y))
rigid('NeckBase',neck)
rigid('NeckMid',neck*smooth(.57,.73,z))
rigid('Head',neck*smooth(.73,.84,z))
jaw=smooth(.82,.96,z)*(1-smooth(.27,.33,y))*(1-smooth(.11,.18,np.abs(x)))
rigid('Jaw',jaw)
# Four separate reptilian flippers/feet. Their roots fade into the body while
# the belly, structural harness, and hanging bells remain on the shell.
for tag,pts in limbs.items():
 sign=-1 if tag.endswith('L') else 1
 front=tag.startswith('Fore')
 def envelope(d):
  zone=smooth(.32,.45,x*sign)*smooth(.43,.60,y)
  zone*=smooth(.04,.20,z) if front else smooth(-.47,-.66,z)
  return zone*(1-smooth(.14,.29,d))
 chain([tag+'Upper',tag+'Lower',tag+'Claw'],pts,envelope)
# Protect the flat court's top and lower shell in the final weights.
central=(np.abs(x)<.30)&(z<.45)&(z>-.65)
w[central]=0;w[central,0]=1
idx=np.argsort(w,axis=1)[:,-4:][:,::-1];val=np.take_along_axis(w,idx,axis=1);val/=val.sum(1,keepdims=True)
for n,i in names.items():print(n,int((w[:,i]>.05).sum()),round(w[:,i].max(),3))
def app(a,ctype,typ,target=None):
 while len(data)%4:data.append(0)
 start=len(data);raw=a.tobytes();data.extend(raw);v={'buffer':0,'byteOffset':start,'byteLength':len(raw)}
 if target:v['target']=target
 j['bufferViews'].append(v);j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':ctype,'count':len(a),'type':typ})
 return len(j['accessors'])-1
attr=j['meshes'][0]['primitives'][0]['attributes'];attr['JOINTS_0']=app(idx.astype('<u2'),5123,'VEC4',34962);attr['WEIGHTS_0']=app(val.astype('<f4'),5126,'VEC4',34962)
mat=[]
for n,pa,at in bones:
 m=np.eye(4,dtype='<f4');m[:3,3]=-at;mat.append(m.T.flatten())
ib=app(np.asarray(mat,dtype='<f4'),5126,'MAT4');base=len(j['nodes'])
for n,pa,at in bones:
 t=at if pa is None else at-bones[names[pa]][2]
 node={'name':n,'translation':[float(i) for i in t]}
 kids=[base+i for i,(_,parent,_) in enumerate(bones) if parent==n]
 if kids:node['children']=kids
 j['nodes'].append(node)
j['nodes'][0]['skin']=0;j['skins']=[{'name':'SleepingTurtleAnatomy','inverseBindMatrices':ib,'joints':[base+i for i in range(len(bones))],'skeleton':base}]
j['scenes'][j.get('scene',0)]['nodes']=[0,base];j['buffers'][0]['byteLength']=len(data)
js=json.dumps(j,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data+=b'\0'*((-len(data))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
print('TURTLE_RIG_READY',len(p),len(bones),out.stat().st_size,'rigid central court vertices',int(central.sum()))
