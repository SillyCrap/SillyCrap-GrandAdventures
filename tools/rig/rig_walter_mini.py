"""Rig the exact distance proxy without increasing its geometry density."""
import sys,json,struct
from pathlib import Path
import numpy as np
src,out=map(Path,sys.argv[1:3]);b=src.read_bytes();jl=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+jl]);data=bytearray(b[28+jl:])
a=j['accessors'][0];v=j['bufferViews'][a['bufferView']]
p=np.frombuffer(data,dtype='<f4',count=a['count']*3,offset=v.get('byteOffset',0)).copy().reshape(-1,3);x,y,z=p.T
bones=[];names={}
def bone(n,pa,at):names[n]=len(bones);bones.append((n,pa,np.asarray(at,dtype=np.float32)))
bone('Body',None,(0,.40,.0));bone('Head','Body',(0,.66,.03));bone('Jaw','Head',(0,.724,.245))
bone('Flipper_L','Body',(-.205,.565,-.018));bone('FlipperTip_L','Flipper_L',(-.35,.432,-.04))
bone('Flipper_R','Body',(.205,.565,-.018));bone('FlipperTip_R','Flipper_R',(.35,.415,-.04))
bone('Foot_L','Body',(-.151,.106,.026));bone('WebToes_L','Foot_L',(-.203,.045,.028))
bone('Foot_R','Body',(.151,.106,.026));bone('WebToes_R','Foot_R',(.188,.065,.045))
bone('ScarfTail','Head',(-.18,.632,.025));bone('ScarfTip','ScarfTail',(-.28,.653,.01))
w=np.zeros((len(p),len(bones)));w[:,0]=1
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def set_w(n,a):
 a=np.clip(a,0,1);w[:]*=(1-a)[:,None];w[:,names[n]]+=a
def transfer(n,pa,a):
 a=np.clip(a,0,1);a=w[:,names[pa]]*a;w[:,names[pa]]-=a;w[:,names[n]]+=a
set_w('Head',smooth(.58,.68,y))
set_w('Jaw',smooth(.21,.26,z)*(1-smooth(.71,.735,y))*smooth(.615,.65,y)*(1-smooth(.07,.105,np.abs(x))))
for side,sign in [('L',-1),('R',1)]:
 wing=smooth(.19,.26,x*sign)*smooth(.27,.335,y)*(1-smooth(.54,.60,y))
 set_w('Flipper_'+side,wing)
 transfer('FlipperTip_'+side,'Flipper_'+side,smooth(.33,.42,x*sign))
 foot=smooth(.055,.10,x*sign)*(1-smooth(.10,.145,y))
 set_w('Foot_'+side,foot)
 projection=.70*(x*sign-.18)+.70*(z-.035)
 transfer('WebToes_'+side,'Foot_'+side,smooth(-.01,.045,projection)*(1-smooth(.06,.10,y)))
scarf=smooth(.18,.25,-x)*smooth(.565,.60,y)*(1-smooth(.70,.74,y))
set_w('ScarfTail',scarf);transfer('ScarfTip','ScarfTail',smooth(.24,.31,-x))
idx=np.argsort(w,axis=1)[:,-4:][:,::-1];val=np.take_along_axis(w,idx,axis=1);val/=val.sum(1,keepdims=True)
for n,i in names.items():print(n,int((w[:,i]>.05).sum()),round(w[:,i].max(),3))
def append(a,ctype,typ,target=None):
 while len(data)%4:data.append(0)
 start=len(data);bb=a.tobytes();data.extend(bb);v={'buffer':0,'byteOffset':start,'byteLength':len(bb)}
 if target:v['target']=target
 j['bufferViews'].append(v);j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':ctype,'count':len(a),'type':typ})
 return len(j['accessors'])-1
attr=j['meshes'][0]['primitives'][0]['attributes'];attr['JOINTS_0']=append(idx.astype('<u2'),5123,'VEC4',34962);attr['WEIGHTS_0']=append(val.astype('<f4'),5126,'VEC4',34962)
mat=[]
for n,pa,at in bones:
 m=np.eye(4,dtype='<f4');m[:3,3]=-at;mat.append(m.T.flatten())
ib=append(np.asarray(mat,dtype='<f4'),5126,'MAT4')
base=len(j['nodes'])
for n,pa,at in bones:
 t=at if pa is None else at-bones[names[pa]][2]
 node={'name':n,'translation':[float(i) for i in t]}
 child=[base+i for i,(_,parent,_) in enumerate(bones) if parent==n]
 if child:node['children']=child
 j['nodes'].append(node)
j['nodes'][0]['skin']=0;j['skins']=[{'name':'WalterFlightProxyAnatomy','inverseBindMatrices':ib,'joints':[base+i for i in range(len(bones))],'skeleton':base}]
j['scenes'][j.get('scene',0)]['nodes']=[0,base];j['buffers'][0]['byteLength']=len(data)
js=json.dumps(j,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data+=b'\0'*((-len(data))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
print('MINI_RIG_READY',len(p),len(bones),out.stat().st_size)
