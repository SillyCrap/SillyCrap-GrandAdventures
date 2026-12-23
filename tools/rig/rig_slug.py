"""Build an explicitly placed skeleton on the authentic normalized slug meshes.
Source geometry positions and UVs are not changed; only skin data, joint nodes and inverse bind matrices are appended.
"""
import argparse, struct, json, io
from pathlib import Path
import numpy as np
from PIL import Image

def read_glb(p):
 b=Path(p).read_bytes();magic,ver,total=struct.unpack_from('<4sII',b,0)
 assert magic==b'glTF' and ver==2
 n,t=struct.unpack_from('<II',b,12); d=json.loads(b[20:20+n]); ln,typ=struct.unpack_from('<II',b,20+n); binary=bytearray(b[28+n:28+n+ln]);return d,binary

def save_glb(path,d,b):
 d['buffers'][0]['byteLength']=len(b)
 js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);b+=b'\x00'*((-len(b))%4)
 content=struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(b),0x004e4942)+b
 Path(path).write_bytes(struct.pack('<4sII',b'glTF',2,len(content)+12)+content)

def read_accessor(d,b,i):
 a=d['accessors'][i];view=d['bufferViews'][a['bufferView']]
 types={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
 n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 typ=np.dtype(types[a['componentType']]);off=view.get('byteOffset',0)+a.get('byteOffset',0)
 return np.ndarray((a['count'],n),dtype=typ,buffer=b,offset=off,strides=(view.get('byteStride',n*typ.itemsize),typ.itemsize)).copy()

def add_accessor(d,b,array,component,typ,target=None):
 raw=array.tobytes(order='C');b.extend(b'\0'*((-len(b))%4));off=len(b);b.extend(raw)
 v={'buffer':0,'byteOffset':off,'byteLength':len(raw)}
 if target is not None:v['target']=target
 d['bufferViews'].append(v)
 a={'bufferView':len(d['bufferViews'])-1,'componentType':component,'count':len(array),'type':typ}
 d['accessors'].append(a);return len(d['accessors'])-1

def ss(lo,hi,v):
 t=np.clip((v-lo)/(hi-lo),0,1);return t*t*(3-2*t)

def blend(W,target,mask):
 W*=1-mask[:,None];W+=target*mask[:,None]

def t_joint(W,i,mask):
 W*=1-mask[:,None];W[:,i]+=mask

def weights_along(W,inds,points,P,width=.08):
 # Distances to the anatomically hand-placed joints, with normalized
 # Gaussian influence. Restrict via explicit body-region masks before mix.
 Q=np.array(points,dtype=float)
 d=np.linalg.norm(P[:,None,:]-Q[None,:,:],axis=2)
 v=np.exp(-.5*(d/width)**2)
 v/=np.maximum(v.sum(axis=1,keepdims=True),1e-25)
 T=np.zeros_like(W)
 T[:,inds]=v
 return T

def rgb_for_uv(d,b,uv):
 view=d['bufferViews'][d['images'][0]['bufferView']]
 img=np.asarray(Image.open(io.BytesIO(bytes(b[view['byteOffset']:view['byteOffset']+view['byteLength']]))).convert('RGB'))/255.
 yy=np.clip((uv[:,1]*(img.shape[0]-1)).astype(int),0,img.shape[0]-1)
 xx=np.clip((uv[:,0]*(img.shape[1]-1)).astype(int),0,img.shape[1]-1)
 # Blender/glTF stored texture coordinates in top-left convention.
 return img[yy,xx]

def profile_super():
 return [
 ("root",None,(-.07,.02,.03)),
 ("pelvis","root",(-.075,.32,.07)),
 ("spine","pelvis",(-.075,.42,.065)),
 ("chest","spine",(-.075,.55,.06)),
 ("neck","chest",(-.068,.665,.087)),
 ("head","neck",(-.06,.765,.12)),
 ("jaw","head",(-.06,.755,.15)),
 ("shell","chest",(.13,.68,-.13)),
 ("cape.L","chest",(-.21,.60,-.05)),
 ("capeHem.L","cape.L",(-.31,.29,-.095)),
 ("cape.R","chest",(.15,.60,-.055)),
 ("capeHem.R","cape.R",(.30,.30,-.095)),
 ("tailBase","pelvis",(-.03,.20,-.06)),
 ("tailMid","tailBase",(.07,.095,-.145)),
 ("tailTip","tailMid",(.22,.025,-.22)),
 ("stalk.L","head",(-.11,.84,.12)),
 ("stalkMid.L","stalk.L",(-.145,.90,.14)),
 ("eye.L","stalkMid.L",(-.16,.963,.15)),
 ("stalk.R","head",(-.005,.84,.13)),
 ("stalkMid.R","stalk.R",(.012,.905,.145)),
 ("eye.R","stalkMid.R",(.025,.972,.16)),
 ("shoulder.L","chest",(-.198,.587,.05)),
 ("upperarm.L","shoulder.L",(-.22,.574,.07)),
 ("forearm.L","upperarm.L",(-.337,.516,.115)),
 ("hand.L","forearm.L",(-.376,.632,.155)),
 ("thumb.L","hand.L",(-.285,.724,.206)),
 ("fingers.L","hand.L",(-.445,.745,.197)),
 ("bottle","hand.L",(-.36,.76,.19)),
 ("shoulder.R","chest",(.10,.586,.061)),
 ("upperarm.R","shoulder.R",(.126,.56,.095)),
 ("forearm.R","upperarm.R",(.205,.441,.14)),
 ("hand.R","forearm.R",(.095,.352,.245)),
 ("thumb.R","hand.R",(.08,.38,.25)),
 ("fingers.R","hand.R",(.048,.328,.27)),
 ("thigh.L","pelvis",(-.15,.275,.07)),
 ("shin.L","thigh.L",(-.197,.145,.09)),
 ("foot.L","shin.L",(-.205,.060,.105)),
 ("toe.L","foot.L",(-.246,.023,.18)),
 ("thigh.R","pelvis",(.025,.274,.07)),
 ("shin.R","thigh.R",(.065,.152,.08)),
 ("foot.R","shin.R",(.105,.052,.115)),
 ("toe.R","foot.R",(.14,.025,.19)),
 ]

def profile_small():
 # Small form has a real snail foot (not humanoid legs) and two hands,
 # two eye stalks, neck, jaw, shell and long muscular foot/tail.
 return [
 ("root",None,(0,.02,0)),
 ("footFront","root",(0,.12,.62)),("footMid","root",(0,.075,.10)),("footRear","footMid",(0,.067,-.43)),("footTip","footRear",(0,.03,-.82)),
 ("mantle","footFront",(0,.36,.58)),("neck","mantle",(0,.52,.69)),("head","neck",(0,.58,.76)),("jaw","head",(0,.405,.88)),
 ("shell","footMid",(0,.56,-.16)),
 ("stalk.L","head",(-.13,.64,.76)),("stalkMid.L","stalk.L",(-.18,.735,.82)),("eye.L","stalkMid.L",(-.21,.865,.91)),
 ("stalk.R","head",(.13,.64,.76)),("stalkMid.R","stalk.R",(.17,.72,.82)),("eye.R","stalkMid.R",(.20,.815,.90)),
 ("shoulder.L","mantle",(-.19,.315,.72)),("forearm.L","shoulder.L",(-.33,.12,.79)),("hand.L","forearm.L",(-.31,.044,.93)),("digits.L","hand.L",(-.34,.026,.98)),
 ("shoulder.R","mantle",(.20,.315,.70)),("forearm.R","shoulder.R",(.37,.12,.81)),("hand.R","forearm.R",(.34,.044,.91)),("digits.R","hand.R",(.38,.026,.97)),
 ]

def skin_weights(P,uv,d,b,form,bones):
 n=len(P);x,y,z=P.T;W=np.zeros((n,len(bones)),dtype=np.float32)
 ids={a:i for i,(a,_,_) in enumerate(bones)};pts={a:p for a,_,p in bones}
 def mix(names,mask,width):
  names=list(names);T=weights_along(W,[ids[a] for a in names],[pts[a] for a in names],P,width);blend(W,T,np.clip(mask,0,1))
 def single(name,mask): t_joint(W,ids[name],np.clip(mask,0,1))
 if form=='super':
  W[:,ids['pelvis']]=1.
  mix(['pelvis','spine','chest','neck','head'],np.ones(n),.095)
  front=ss(-.055,.055,z)
  back=1-front
  # stone shell: preserve rigid stone skin distinct from chest/cape
  single('shell',ss(.43,.56,y)*ss(.005,.12,-z)*ss(-.15,-.035,x))
  rgb=rgb_for_uv(d,b,uv);red=ss(.07,.20,rgb[:,0]-rgb[:,1])*ss(.05,.17,rgb[:,0]-rgb[:,2])
  cape=(1-ss(.045,.12,z))*ss(.12,.20,y)*(1-ss(.61,.71,y))*np.maximum(ss(.15,.26,np.abs(x+.07)),ss(.32,.46, -z))
  cape=np.maximum(cape*.9,red*ss(.13,.23,y)*(1-ss(.62,.70,y))*(1-ss(.10,.21,z)))
  mix(['cape.L','capeHem.L','cape.R','capeHem.R'],cape,.115)
  tail=ss(.025,.095,-z)*(1-ss(.17,.30,y))*(1-ss(.33,.44,np.abs(x+.07)))
  mix(['tailBase','tailMid','tailTip'],tail,.095)
  legs=ss(-.02,.09,z)*(1-ss(.25,.35,y))
  side=ss(-.105,-.035,x)
  mix(['thigh.L','shin.L','foot.L','toe.L'],legs*(1-side),.07)
  mix(['thigh.R','shin.R','foot.R','toe.R'],legs*side,.07)
  # Bottle and fused grip are preserved as one held article, not a
  # second prop. Underlying baked texture remains exactly as authored.
  armL=ss(.15,.27,-x)*ss(.42,.48,y)*front*(1-ss(.64,.73,y))
  mix(['shoulder.L','upperarm.L','forearm.L','hand.L'],armL,.065)
  bottle=ss(.185,.215,-x)*ss(.54,.62,y)*np.maximum(ss(-.04,.03,z),ss(.63,.69,y))
  single('bottle',bottle)
  grip=ss(.37,.415,-x)*ss(.64,.71,y)*(1-ss(.78,.83,y))*front
  mix(['hand.L','fingers.L','thumb.L'],grip,.035)
  thumb=ss(-.32,-.28,x)*(1-ss(-.25,-.22,x))*ss(.675,.70,y)*(1-ss(.73,.76,y))*front
  single('thumb.L',thumb*.8*bottle)
  # The cap is an unbroken rigid baked article. Never share its skin with
  # the adjacent head/stalk region merely due to proximity.
  top_article=(x<-.205)&(y>.78);single('bottle',top_article.astype(np.float32))
  armR=ss(.015,.10,x)*ss(.29,.38,y)*(1-ss(.60,.70,y))*ss(.025,.105,z)
  mix(['shoulder.R','upperarm.R','forearm.R','hand.R'],armR,.065)
  handR=ss(.115,.17,z)*ss(.25,.3,y)*(1-ss(.37,.42,y))*ss(-.012,.045,x)*(1-ss(.12,.19,x))
  mix(['hand.R','thumb.R','fingers.R'],handR,.044)
  # The embossed golden waist belt is rigid pelvic gear; preserve bright
  # belt surfaces where the modeled right knuckles overlap at the waist.
  yellow=ss(.23,.31,rgb[:,1]-rgb[:,2])*ss(.61,.72,rgb[:,0])
  belt=ss(.286,.306,y)*(1-ss(.355,.384,y))*(1-ss(.075,.115,x))*np.maximum(1-ss(-.04,.02,x),yellow)
  single('pelvis',belt)
  jaw=ss(.13,.20,z)*ss(.665,.71,y)*(1-ss(.755,.80,y))*(1-ss(.09,.15,np.abs(x+.06)))
  single('jaw',jaw*.95)
  for side,names in [('L',['stalk.L','stalkMid.L','eye.L']),('R',['stalk.R','stalkMid.R','eye.R'])]:
   m=ss(.81,.867,y)*ss(.025,.075,z)*(1-ss(.145,.18,np.abs(x+.06)))*(x>-.205)
   m*=1-ss(-.095,-.05,x) if side=='L' else ss(-.10,-.05,x)
   mix(names,m,.044)
  single('bottle',top_article.astype(np.float32))
 else:
  # A real muscular foot, arm joints and feelers instead of a humanoid
  # skeleton. Rigid shell stays parented to the mid-foot/base.
  W[:,ids['footMid']]=1.
  mix(['footFront','footMid','footRear','footTip'],np.ones(n),.28)
  body=ss(.29,.45,z)*ss(.06,.20,y)
  mix(['footFront','mantle','neck','head'],body,.10)
  single('shell',ss(.21,.40,y)*(1-ss(.35,.62,z)))
  jaw=ss(.67,.81,z)*ss(.29,.37,y)*(1-ss(.42,.48,y))*(1-ss(.13,.22,np.abs(x)))
  single('jaw',jaw)
  for side,sgn in [('L',-1.),('R',1.)]:
   arm=ss(.12,.23,x*sgn)*ss(.41,.65,z)*(1-ss(.34,.48,y))
   mix([f'shoulder.{side}',f'forearm.{side}',f'hand.{side}',f'digits.{side}'],arm,.105)
   eye=ss(.58,.72,y)*ss(.51,.71,z)*ss(.08,.155,x*sgn)
   mix([f'stalk.{side}',f'stalkMid.{side}',f'eye.{side}'],eye,.075)
 # Average UV-split vertices at the same exact position before truncation
 # so an embossed texture seam cannot open a geometric crack during motion.
 _,inv=np.unique(np.round(P,7),axis=0,return_inverse=True)
 count=np.bincount(inv); total=np.zeros((len(count),W.shape[1]),dtype=np.float32)
 np.add.at(total,inv,W);W=total[inv]/count[inv,None]
 # Limit skinning to 4 normalized influences per vertex.
 ix=np.argsort(W,axis=1)[:,-4:][:,::-1]
 val=np.take_along_axis(W,ix,axis=1)
 val/=np.maximum(val.sum(1,keepdims=True),1e-20)
 assert np.all(np.isfinite(val)) and np.max(np.abs(val.sum(1)-1))<1e-4
 return ix.astype('u1'),val.astype('<f4')

def rig(src,out,form):
 d,b=read_glb(src)
 assert not d.get('skins')
 bones=profile_super() if form=='super' else profile_small()
 joint_nodes=[];idx={};centers={};start=len(d['nodes'])
 for i,(name,parent,at) in enumerate(bones):
  at=np.array(at);centers[name]=at;ix=start+i;idx[name]=ix;joint_nodes.append(ix)
  p=at-centers[parent] if parent else at
  d['nodes'].append({'name':name,'translation':p.tolist()})
  if parent:d['nodes'][idx[parent]].setdefault('children',[]).append(ix)
 # Use a shared parent of visual and skeleton hierarchy, so Godot preserves
 # original mesh alignment and imports an actual Skeleton3D.
 mesh_idx=0
 d['nodes'].append({'name':'AuthenticSlugRig','children':[mesh_idx,start]});d['scenes'][0]['nodes']=[len(d['nodes'])-1]
 d['nodes'][mesh_idx]['skin']=0
 ib=[]
 for _,_,at in bones:
  m=np.eye(4,dtype='<f4');m[:3,3]=-np.array(at);ib.append(m.flatten(order='F'))
 ibidx=add_accessor(d,b,np.asarray(ib,dtype='<f4'),5126,'MAT4')
 d['skins']=[{'name':'OwnerOriginalSlugSkin','joints':joint_nodes,'inverseBindMatrices':ibidx,'skeleton':start}]
 hist=np.zeros(len(bones),dtype=int)
 for mesh in d['meshes']:
  for primitive in mesh['primitives']:
   A=primitive['attributes'];P=read_accessor(d,b,A['POSITION']);UV=read_accessor(d,b,A['TEXCOORD_0'])
   j,w=skin_weights(P,UV,d,b,form,bones)
   hist+=np.bincount(j[w>.02],minlength=len(bones))
   A['JOINTS_0']=add_accessor(d,b,j,5121,'VEC4',34962)
   A['WEIGHTS_0']=add_accessor(d,b,w,5126,'VEC4',34962)
 print(form,len(bones),'joints',dict(zip([x[0] for x in bones],hist.tolist())))
 save_glb(out,d,b)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('src');p.add_argument('out');p.add_argument('form',choices=['super','small']);a=p.parse_args();rig(a.src,a.out,a.form)
