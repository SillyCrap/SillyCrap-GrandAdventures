import numpy as np,json,pathlib
from scipy.interpolate import PchipInterpolator,RegularGridInterpolator
from scipy.ndimage import gaussian_filter
from PIL import Image
p=pathlib.Path('general_rig_structural/expressive_candidate');F=p/'general_pom_kai.gltf';d=json.load(open(F))
D=np.load('general_rig_structural/eye_projection.npz');X=D['x'];Y=D['y'];Z=D['z'];rgb=D['rgb']
# Curves trace the authentic almond-shaped black lid line from surface raster, not a generic ball or rectangle.
px=np.array([37,55,72,87,107,122,140,162,180,198,219,239,257,271,286,304,319])
top=np.array([161,149,131,109,88,82,91,98,100,95,87,78,91,113,137,150,159])
bot=np.array([161,179,190,206,221,233,233,230,227,227,230,235,227,208,188,175,159])
x0=np.linspace(px[0],px[-1],61);u=PchipInterpolator(px,top)(x0);l=PchipInterpolator(px,bot)(x0)
# Use an organic meeting seam, weighted 72% upper lid / 28% lower lid.
seam=.28*u+.72*l-2*np.sin(np.pi*(x0-px[0])/(px[-1]-px[0]))
# Original source eye z is measured frontmost; smoothed projection for shell while retaining enough clearance over actual surface.
zmap=RegularGridInterpolator((Y,X),Z,bounds_error=False,fill_value=None);smooth=RegularGridInterpolator((Y,X),gaussian_filter(Z,1.35),bounds_error=False,fill_value=None)
def surface(x,y):return np.maximum(zmap(np.stack([y,x],-1)),smooth(np.stack([y,x],-1)))
def positions(closure):
 out=[]
 for side in range(2):
  rim=u if side==0 else l
  # Outer anchor lies just beyond source opening. Tiny open sliver sits underneath source fur/eye.
  outside=rim+(-3.5 if side==0 else 3.5)
  edge=outside+(seam-outside)*closure + (0.7 if side==0 else -0.7)*closure**4
  yy=outside[None,:]+(edge-outside)[None,:]*np.linspace(0,1,15)[:,None]
  xx=np.broadcast_to(x0,yy.shape)
  wx=-.22+xx*.001;wy=1.47-yy*.001
  zz=surface(wx,wy)
  # At open the strip is fully hidden by the source. At closure it fits over the unmodified sculpted eyeball.
  lift=(.0075 if side==0 else .0065)*(.25+.75*np.sin(np.pi*(x0-px[0])/(px[-1]-px[0]))**.6)[None,:]
  zz+=lift*min(1.,closure*10)-.0065*max(0.,1-closure*10)
  # Tuck outer anchor and very corners in existing fur; only the closing lip is proud.
  rr=np.linspace(0,1,15)[:,None]
  zz-=.004*(1-rr)**3
  out.append(np.stack([wx,wy,zz],-1).reshape(-1,3))
 return np.concatenate(out).astype('f4')
# Source UV texture derivative samples actual pink eyelid/fur strips immediately adjacent to old aperture.
# Independent atlas halves prevent accidental cross-island interpolation of source UVs.
tex=np.zeros((256,512,3),np.uint8)
for side in range(2):
 for row in range(128):
  # Broad actual forehead fur: avoid the original nose/eye rim baked into lower source pixels.
  xs=np.linspace(78,277,512)
  yy=np.rint((18+row/127*60) if side==0 else (70-row/127*49)).astype(int)
  yy=np.broadcast_to(yy,(512,))
  xx=np.rint(xs).astype(int)
  tex[side*128+row]=rgb[300-yy,xx]
  # A soft lip seam from the darker existing pink rim coloration, no black pupils copied.
  dark=(.72+.20*min(1,(127-row)/11))*(.90+.10*np.sin(np.pi*np.linspace(0,1,512))**.5)
  tex[side*128+row]=np.round(tex[side*128+row]*dark[:,None]).astype(np.uint8)
Image.fromarray(tex).save(p/'general_pom_kai_eyelid_source_fur.png')
states=[positions(x) for x in [.007,.25,.5,.75,1.0]];states[0][:,2]-=.02;n=len(states[0]);uv=[];indices=[]
for side in range(2):
 for r in range(15):
  for c in range(61):uv.append([c/60,(side*128+2+r/14*123)/255])
 for r in range(14):
  for c in range(60):
   a=side*915+r*61+c;b=a+1;cc=a+61;dd=cc+1
   indices.extend([a,cc,b,b,cc,dd] if side==0 else [a,b,cc,b,dd,cc])
indices=np.array(indices,np.uint16)
def normals(v):
 tr=indices.reshape(-1,3);fn=np.cross(v[tr[:,1]]-v[tr[:,0]],v[tr[:,2]]-v[tr[:,0]]);out=np.zeros(v.shape,np.float32)
 for i in range(3):np.add.at(out,tr[:,i],fn)
 out/=np.maximum(np.linalg.norm(out,axis=1,keepdims=True),1e-6)
 if np.mean(out[:,2])<0:out*=-1
 return out
norm=normals(states[-1]);buf=bytearray();bi=len(d['buffers'])
def acc(a,kind,component=5126,target=None,bounds=False):
 a=np.array(a,dtype={5126:'<f4',5123:'<u2'}[component]);off=len(buf);buf.extend(a.tobytes());rec={'buffer':bi,'byteOffset':off,'byteLength':a.nbytes}
 if target:rec['target']=target
 vi=len(d['bufferViews']);d['bufferViews'].append(rec);ai=len(d['accessors']);ar={'bufferView':vi,'componentType':component,'count':len(a),'type':kind}
 if bounds:ar.update(min=a.min(0).reshape(-1).astype(float).tolist(),max=a.max(0).reshape(-1).astype(float).tolist())
 d['accessors'].append(ar);return ai
head=d['skins'][0]['joints'].index(3);j=np.zeros((n,4),np.uint16);j[:,0]=head;w=np.zeros((n,4),np.float32);w[:,0]=1
attrs={'POSITION':acc(states[0],'VEC3',target=34962,bounds=True),'NORMAL':acc(norm,'VEC3',target=34962),'TEXCOORD_0':acc(uv,'VEC2',target=34962),'JOINTS_0':acc(j,'VEC4',5123,target=34962),'WEIGHTS_0':acc(w,'VEC4',target=34962)}
targets=[{'POSITION':acc(s-states[0],'VEC3',target=34962,bounds=True)} for s in states[1:]]
image_id=len(d['images']);d['images'].append({'name':'PomKai_ActualLidFur','uri':'general_pom_kai_eyelid_source_fur.png'})
texture_id=len(d['textures']);d['textures'].append({'source':image_id,'sampler':0})
mat=len(d['materials']);d['materials'].append({'name':'PomKai_LidFromOriginalFur','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':texture_id},'metallicFactor':0,'roughnessFactor':.66}})
mesh=len(d['meshes']);d['meshes'].append({'name':'PomKai_FittedCyclopsLids','weights':[0]*4,'extras':{'targetNames':['blink_quarter','blink_half','blink_three_quarter','blink_closed']},'primitives':[{'attributes':attrs,'indices':acc(indices,'SCALAR',5123,target=34963),'material':mat,'targets':targets}]})
node=len(d['nodes']);d['nodes'].append({'name':'PomKai_CyclopsEyelids','mesh':mesh,'skin':0,'extras':{'anatomical_role':'upper and lower fitted source-surface blink lids; original eyeball untouched'}});d['nodes'][28]['children'].append(node)
# Acted blink cadence: sharp reaction, watchful double blink, marching one, eyes squeeze during recoil. No early emergence changes.
cues={'attack':[(.82,.16)],'hit':[(.12,.22)],'defeated':[(.48,.22)],'emerge':[(1.24,.18)],'blink':[(.12,.19)]}
raw=[(p/b['uri']).read_bytes() for b in d['buffers']]
def tsdata(i):
 ac=d['accessors'][i];b=d['bufferViews'][ac['bufferView']];return np.frombuffer(raw[b['buffer']],dtype='<f4',count=ac['count'],offset=b.get('byteOffset',0)+ac.get('byteOffset',0))
d['animations'].append({'name':'blink','samplers':[],'channels':[]})
for an in d['animations']:
 name=an['name']
 if name not in cues:continue
 duration=.24 if name=='blink' else float(tsdata(an['samplers'][0]['input'])[-1]);tt=np.linspace(0,duration,round(duration*60)+1);weights=np.zeros((len(tt),4))
 for t0,width in cues[name]:
  dd=np.abs(tt-t0);close=np.clip((width/2-dd)/(.032 if name!='hit' else .04),0,1)
  # Smooth closure, brief hold, release. Defeat stays shut at the terminal pose.
  if name=='defeated':close=np.maximum(close,np.clip((tt-.52)/.14,0,1))
  for i,v in enumerate(close):
   level=v*4;l=int(np.floor(level+1e-10));frac=level-l
   if l>0:weights[i,l-1]=max(weights[i,l-1],1-frac)
   if l<4:weights[i,l]=max(weights[i,l],frac)
 i=len(an['samplers']);an['samplers'].append({'input':acc(tt,'SCALAR',bounds=True),'output':acc(weights.ravel(),'SCALAR'),'interpolation':'LINEAR'});an['channels'].append({'sampler':i,'target':{'node':node,'path':'weights'}})
d['buffers'].append({'uri':'general_pom_kai_fitted_blink.bin','byteLength':len(buf)});d['extras']['motion_revision']='commander-expressive-arms-and-fitted-blink-v5';d['extras']['source_eye_unchanged']=True
(p/'general_pom_kai_fitted_blink.bin').write_bytes(buf);F.write_text(json.dumps(d,separators=(',',':')))
print('fitted blink',len(states[0]),len(indices)//3,'source head',head,'mesh',mesh,'original eye untouched')
