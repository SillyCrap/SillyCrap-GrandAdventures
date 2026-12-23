"""Build a source-preserving skinned Mine Bee variant from the original GLB.
Usage: python build_mine_bee_rig.py input.glb output.glb
The insect has four tool-bearing arms, two feet, articulated wings and antennae.
The original scanned UVs, triangles, texture maps and exact rest vertices are untouched.
"""
import json, struct, sys
from pathlib import Path
import numpy as np

src=Path(sys.argv[1]); out=Path(sys.argv[2])
raw=src.read_bytes(); jl=struct.unpack_from('<I',raw,12)[0]; doc=json.loads(raw[20:20+jl]); data=bytearray(raw[28+jl:])
def read(i):
 a=doc['accessors'][i]; bv=doc['bufferViews'][a['bufferView']]
 return np.frombuffer(data,dtype={5126:'<f4',5123:'<u2'}[a['componentType']],count=a['count']*{'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']],offset=bv.get('byteOffset',0)+a.get('byteOffset',0)).copy().reshape(a['count'],-1)
p=read(0); x,y,z=p.T
bones=[]; names={}
def bone(name,parent,at):
 names[name]=len(bones); bones.append((name,parent,np.array(at,dtype=np.float32)))
bone('Thorax',None,(.0,.48,.0))
bone('Abdomen','Thorax',(.015,.39,-.035))
bone('Head','Thorax',(.0,.64,.07))
bone('Jaw','Head',(.005,.675,.14))
bone('Antenna_L','Head',(-.078,.89,.165))
bone('AntennaTip_L','Antenna_L',(-.15,.95,.16))
bone('Antenna_R','Head',(.067,.89,.176))
bone('AntennaTip_R','Antenna_R',(.15,.97,.18))
bone('Wing_L','Thorax',(-.115,.642,-.121))
bone('WingTip_L','Wing_L',(-.245,.715,-.187))
bone('Wing_R','Thorax',(.145,.652,-.068))
bone('WingTip_R','Wing_R',(.275,.740,-.055))
limbs={
 'Pick': [(-.139,.59,.047),(-.214,.508,.076),(-.283,.54,.145),(-.302,.55,.155)],
 'Lantern': [(-.143,.454,.012),(-.220,.373,.015),(-.282,.313,.043),(-.302,.292,.04)],
 'Front': [(.142,.588,.037),(.235,.512,.073),(.178,.465,.185),(.169,.455,.23)],
 'Jade': [(.147,.446,.015),(.239,.41,.023),(.279,.312,.058),(.288,.275,.075)],
}
for tag,pts in limbs.items():
 parent='Thorax'
 for name,at in zip(['Shoulder','Elbow','Hand'],pts):
  n=tag+name; bone(n,parent,at); parent=n
legs={
 'L':[(-.111,.236,-.016),(-.142,.15,.015),(-.104,.078,.039),(-.115,.012,.062)],
 'R':[(.124,.235,-.011),(.165,.146,.009),(.139,.077,.047),(.163,.012,.072)]}
for tag,pts in legs.items():
 parent='Abdomen'
 for name,at in zip(['Hip','Knee','Foot'],pts):
  n=name+'_'+tag; bone(n,parent,at); parent=n

N=len(bones); w=np.zeros((len(p),N),dtype=np.float64)
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def blend(name,amount):
 a=np.clip(amount,0,1)
 w[:]*=(1-a)[:,None]
 w[:,names[name]]+=a
def jointchain(bns,pts,amount):
 # Continuous anatomical chain weights from actual segment projection.
 # Use distance to adjacent segment as a controlled elbow/ankle blend.
 distances=[]; ts=[]
 for a,b in zip(pts[:-1],pts[1:]):
  a=np.array(a); b=np.array(b); d=b-a
  t=np.clip(((p-a)*d).sum(1)/(d*d).sum(),0,1)
  distances.append(np.linalg.norm(p-(a+t[:,None]*d),axis=1));ts.append(t)
 distances=np.array(distances).T
 nearest=np.argmin(distances,axis=1)
 weights=np.zeros((len(p),len(bns)))
 for i in range(len(bns)):
  m=nearest==i; t=ts[i]
  # Slow transitions around the anatomical joint; segment interiors stay rigid.
  prev=(1-smooth(0,.28,t))*.5 if i>0 else np.zeros(len(p))
  nxt=smooth(.72,1,t)*.5 if i+1<len(bns) else np.zeros(len(p))
  weights[m,i]=1-prev[m]-nxt[m]
  if i>0: weights[m,i-1]=prev[m]
  if i+1<len(bns): weights[m,i+1]=nxt[m]
 a=np.clip(amount,0,1)
 w[:]*=(1-a)[:,None]
 for i,n in enumerate(bns): w[:,names[n]]+=a*weights[:,i]
 return distances.min(axis=1)
def distance_chain(pts):
 ds=[]
 for a,b in zip(pts[:-1],pts[1:]):
  a=np.asarray(a);d=np.asarray(b)-a
  t=np.clip(((p-a)*d).sum(1)/(d*d).sum(),0,1)
  ds.append(np.linalg.norm(p-(a+t[:,None]*d),axis=1))
 return np.min(ds,axis=0)
w[:,names['Thorax']]=1
blend('Abdomen',1-smooth(.34,.44,y))
blend('Head',smooth(.59,.68,y))
# Keep backpack and straps with thorax rather than borrowing right arm weights.
pack=smooth(-.065,-.18,z)*smooth(.32,.43,y)*(1-smooth(.62,.69,y))
blend('Thorax',pack)
# The lower lip and visible tongue retain the head seam; the small central
# mouth section alone has a jaw hinge. No motion is assigned to goggles or hat.
jaw=smooth(.143,.207,z)*(1-smooth(.66,.70,y))*smooth(.61,.638,y)*(1-smooth(.050,.100,np.abs(x)))
blend('Jaw',jaw*.75)

# Wings: rear wing membranes rise diagonally from the thorax behind the head.
# Constrain by depth and distance to the membrane centerline. The vest, face,
# basket, and axe are explicitly outside this narrow anatomical envelope.
for tag,sign,pts in [('L',-1,[(-.115,.642,-.121),(-.245,.715,-.187),(-.348,.786,-.204)]),('R',1,[(.145,.652,-.068),(.275,.740,-.055),(.415,.852,-.054)])]:
 axis=distance_chain(pts)
 depth=smooth(-.04,-.115,z) if tag=='L' else smooth(.018,-.024,z)
 lower=.62+.38*np.maximum(0,x*sign-.16)
 a=(1-smooth(.065,.115,axis))*depth*smooth(lower-.025,lower+.025,y)*smooth(.105,.17,x*sign)
 jointchain(['Wing_'+tag,'WingTip_'+tag],pts,a)

# Four distinct arms. Keep the hand-held objects weighted rigidly to their
# own wrists; smooth only around actual elbows and shoulders.
for tag,pts in limbs.items():
 d=distance_chain(pts)
 if tag=='Pick': gate=smooth(.115,.18,-x)*smooth(.028,.082,z)*smooth(.455,.50,y)*(1-smooth(.59,.63,y))
 elif tag=='Lantern': gate=smooth(.125,.18,-x)*(1-smooth(.48,.51,y))*smooth(-.05,.0,z)
 elif tag=='Front': gate=smooth(.12,.19,x)*smooth(.015,.06,z)*smooth(.43,.48,y)*(1-smooth(.59,.64,y))
 else: gate=smooth(.13,.19,x)*smooth(-.06,.005,z)*(1-smooth(.45,.48,y))*smooth(.22,.27,y)
 jointchain([tag+'Shoulder',tag+'Elbow',tag+'Hand'],pts,(1-smooth(.032,.075,d))*gate)
# Pickaxe is a rigid scanned prop, along the original tilted handle and head.
pick=smooth(.235,.285,-x)*smooth(.04,.10,z)*smooth(.408,.44,y)
blend('PickHand',pick)
# The hand and lantern below the other left wrist are kept together.
lantern=smooth(.215,.26,-x)*(1-smooth(.30,.35,y))
blend('LanternHand',lantern)
# Jade chunk in the lower right hand (front of, not behind, the basket).
jade=smooth(.22,.27,x)*smooth(-.015,.045,z)*(1-smooth(.305,.35,y))*smooth(.21,.24,y)
blend('JadeHand',jade)
# Right front hand and twig held in front of chest; protect chest center.
front_obj=smooth(.12,.17,x)*smooth(.13,.20,z)*smooth(.42,.45,y)*(1-smooth(.50,.56,y))
blend('FrontHand',front_obj)

# Two true segmented legs separate from the rounded abdomen. Feet and toes
# remain stable contacts; thigh roots fade into the abdomen, not the apron.
for tag,sign in [('L',-1),('R',1)]:
 pts=legs[tag];d=distance_chain(pts)
 a=(1-smooth(.034,.072,d))*smooth(.045,.075,x*sign)*(1-smooth(.16,.24,y))
 # The low feet need no soft abdominal weighting.
 a=np.maximum(a,smooth(.035,.065,x*sign)*(1-smooth(.09,.13,y)))
 jointchain(['Hip_'+tag,'Knee_'+tag,'Foot_'+tag],pts,a)

# Antennae are behind the lamp and brim; only their narrow raised shafts are
# weighted (not the conical hat). A tip hinge gives a little spring motion.
for tag,sign,pts in [('L',-1,[(-.078,.89,.165),(-.15,.95,.16),(-.207,.915,.163)]),('R',1,[(.067,.89,.176),(.15,.97,.18),(.207,.975,.188)])]:
 d=distance_chain(pts)
 gate=smooth(.875,.905,y)*smooth(.065,.10,x*sign)*smooth(.105,.15,z)
 jointchain(['Antenna_'+tag,'AntennaTip_'+tag],pts,(1-smooth(.017,.039,d))*gate)

# Keep every UV-seamed vertex's weights identical for coincident positions.
# Select four highest influences and renormalize exactly.
idx=np.argsort(w,axis=1)[:,-4:][:,::-1]
val=np.take_along_axis(w,idx,axis=1)
val/=val.sum(axis=1,keepdims=True)
assert np.isfinite(val).all() and np.max(np.abs(val.sum(1)-1))<1e-6
for i,(name,parent,at) in enumerate(bones):
 print(name,tuple(np.round(at,3)),int((w[:,i]>.05).sum()),round(w[:,i].max(),2))

def accessor(arr,component,typ,target=None):
 while len(data)%4:data.append(0)
 start=len(data); buf=arr.tobytes(); data.extend(buf)
 view={'buffer':0,'byteOffset':start,'byteLength':len(buf)}
 if target:view['target']=target
 doc['bufferViews'].append(view)
 doc['accessors'].append({'bufferView':len(doc['bufferViews'])-1,'componentType':component,'count':len(arr),'type':typ})
 return len(doc['accessors'])-1
prim=doc['meshes'][0]['primitives'][0]['attributes']
prim['JOINTS_0']=accessor(idx.astype('<u2'),5123,'VEC4',34962)
prim['WEIGHTS_0']=accessor(val.astype('<f4'),5126,'VEC4',34962)
mat=[]
for name,parent,at in bones:
 m=np.eye(4,dtype='<f4');m[:3,3]=-at;mat.append(m.T.flatten())
ib=accessor(np.asarray(mat,dtype='<f4'),5126,'MAT4')
nodes=doc['nodes']; base=len(nodes)
for name,parent,at in bones:
 tr=at if parent is None else at-bones[names[parent]][2]
 node={'name':name,'translation':[float(v) for v in tr]}
 kids=[base+i for i,(_,par,_) in enumerate(bones) if par==name]
 if kids:node['children']=kids
 nodes.append(node)
nodes[0]['skin']=0
nodes[0]['name']='MineBeeOriginalSkin'
doc['skins']=[{'name':'MineBeeAnatomy','inverseBindMatrices':ib,'joints':[base+i for i in range(N)],'skeleton':base}]
doc['scenes'][doc.get('scene',0)]['nodes']=[0,base]
doc['buffers'][0]['byteLength']=len(data)
js=json.dumps(doc,separators=(',',':')).encode()
js+=b' '*((-len(js))%4); data+=b'\0'*((-len(data))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
print('SKIN COMPLETE',len(p),N,len(out.read_bytes()))
