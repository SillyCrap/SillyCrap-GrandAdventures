import numpy as np,json
from scipy.sparse import coo_matrix
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
D=np.load('narrator_daughter_rig/source_data.npz');v=D['V'].astype(np.float64);e=D['edges'];C=D['C'];x,y,z=v.T;N=len(v)
B=[]
def add(n,h,t,p,kind):
 B.append(dict(name=n,h=list(h),t=list(t),parent=p,kind=kind))
add('root',(0,0,0),(0,.20,0),None,'root')
add('pelvis',(0,1.005,.015),(0,1.115,.012),'root','core')
add('spine',(0,1.115,.012),(0,1.235,.012),'pelvis','core')
add('chest',(0,1.235,.012),(0,1.365,.020),'spine','core')
add('upper_chest',(0,1.365,.020),(0,1.444,.020),'chest','core')
add('neck',(0,1.444,.020),(0,1.526,.034),'upper_chest','head')
add('head',(0,1.526,.034),(0,1.72,.034),'neck','head')
add('jaw',(0,1.552,.044),(0,1.494,.124),'head','face')
add('backpack',(0,1.26,-.150),(0,1.10,-.165),'chest','prop')
add('staff',(-.035,1.175,-.18),(-.31,1.64,-.16),'backpack','prop')
add('staff_bell',(-.355,1.625,-.12),(-.355,1.57,-.12),'staff','prop')
add('staff_tassel',(-.295,1.61,-.145),(-.30,1.49,-.15),'staff','prop')
add('hair_back',(0,1.62,-.10),(0,1.46,-.20),'upper_chest','hair')
add('hair_back_mid',(0,1.46,-.20),(0,1.31,-.23),'hair_back','hair')
add('hair_back_tip',(0,1.31,-.23),(0,1.21,-.19),'hair_back_mid','hair')
add('hair_top',(0,1.79,-.08),(0,1.875,-.10),'head','hair')
add('belt_bell',(-.06,1.0,.16),(-.06,.945,.17),'pelvis','prop')
add('belt_rope',(-.175,.91,.10),(-.19,.69,.13),'pelvis','prop')
add('belt_rope_tip',(-.19,.69,.13),(-.18,.59,.12),'thigh.R','prop')
# +X is character left, -X is right. Source hand planes are near horizontal; finger tips indexed by actual local z lanes.
for s,side in [(1,'L'),(-1,'R')]:
 def a(n,h,t,p,kind):add(n+'.'+side,(s*h[0],h[1],h[2]),(s*t[0],t[1],t[2]),p if p in ['upper_chest','pelvis','head'] else p+'.'+side,kind)
 a('clavicle',(.045,1.396,.017),(.19,1.391,.033),'upper_chest','arm')
 a('upper_arm',(.19,1.391,.033),(.414,1.387,.040),'clavicle','arm')
 a('forearm',(.414,1.387,.040),(.632,1.389,.055),'upper_arm','arm')
 a('hand',(.632,1.389,.055),(.707,1.389,.059),'forearm','arm')
 # Distal tips visibly separate in actual welded cut at x=.78; shared base across packed digits retained.
 for name,zz,yy,tx in [('index',.086,1.4,.786),('middle',.061,1.389,.796),('ring',.038,1.378,.788),('pinky',.017,1.367,.755)]:
  a('finger_'+name,(.704,yy,zz),(.746 if name!='pinky' else .731,yy,zz),'hand','digit')
  a('finger_'+name+'_tip',(.746 if name!='pinky' else .731,yy,zz),(tx,yy-.002,zz),'finger_'+name,'digit')
 a('thumb',(.652,1.388,.094),(.677,1.360,.108),'hand','digit')
 a('thumb_tip',(.677,1.360,.108),(.699,1.343,.118),'thumb','digit')
 a('thigh',(.115,.936,.029),(.155,.537,.055),'pelvis','leg')
 a('shin',(.155,.537,.055),(.185,.139,.012),'thigh','leg')
 a('foot',(.185,.139,.012),(.187,.053,.137),'shin','leg')
 a('toe',(.187,.053,.137),(.187,.050,.210),'foot','leg')
 a('hair_side',(.101,1.594,-.027),(.17,1.44,-.044),'upper_chest','hair')
 a('hair_side_tip',(.17,1.44,-.044),(.165,1.285,-.052),'hair_side','hair')
 a('hair_front',(.09,1.63,.039),(.105,1.465,.082),'upper_chest','hair')
 a('hair_front_tip',(.105,1.465,.082),(.138,1.365,.072),'hair_front','hair')
 a('horn',(.117,1.755,-.021),(.201,1.74,-.015),'head','head')
 a('hip_pouch',(.174,.94,.045),(.205,.84,.050),'pelvis','prop')
ordered=[]
while B:
 ready=[b for b in B if b['parent'] is None or b['parent'] in {q['name'] for q in ordered}]
 assert ready
 ordered.extend(ready);B=[b for b in B if b not in ready]
B=ordered
names=[b['name'] for b in B];m=len(B);I={n:i for i,n in enumerate(names)}
def smooth(a,b,p):
 t=np.clip((p-a)/(b-a),0,1);return t*t*(3-2*t)
def norm(w):return w/np.maximum(w.sum(1,keepdims=True),1e-12)
W=np.zeros((N,m),np.float32)
ax=np.abs(x)
def put(n,w):W[:,I[n]]+=w.astype(np.float32)
# Body chain: source pelvis is belt-centered. Vertically distributed spine, soft neck and rigid facial region.
p0=1-smooth(1.015,1.170,y);p1=smooth(1.015,1.170,y)*(1-smooth(1.170,1.255,y));p2=smooth(1.170,1.255,y)*(1-smooth(1.285,1.405,y));p3=smooth(1.285,1.405,y)*(1-smooth(1.405,1.505,y));p4=smooth(1.405,1.505,y)*(1-smooth(1.493,1.550,y));p5=smooth(1.493,1.550,y)
core=np.array([p0,p1,p2,p3,p4,p5]).T;core=norm(core)
for n,w in zip(['pelvis','spine','chest','upper_chest','neck','head'],core.T):put(n,w)
# Distinct geometric regions blended as local chains. Source stays fused; no fabricated parts.
def mix(mask,target):
 global W
 W*=1-mask[:,None]
 W+=mask[:,None]*target
# actual hair texture is blonde, distinguish exposed arm/face skin, broad volume behind head.
r,g,b=C.T
blonde=smooth(.46,.66,r)*smooth(.62,.78,g/np.maximum(r,.06))*smooth(.37,.48,b/np.maximum(r,.06))*(1-smooth(.76,.89,b/np.maximum(r,.06)))
hair_region=smooth(1.20,1.30,y)*smooth(.065,.10,ax)*(1-smooth(.22,.255,ax))*(1-smooth(.06,.115,z))
hair_mask=hair_region*(.35+.65*blonde)*(1-smooth(1.61,1.70,y))
hair_back=smooth(1.18,1.28,y)*(1-smooth(1.62,1.72,y))*(1-smooth(-.125,-.045,z))*(1-smooth(.22,.255,ax))*(.4+.6*blonde)
hair_mask=np.maximum(hair_mask,hair_back)
W_h=np.zeros_like(W)
backmix=1-smooth(.09,.16,ax)
part=(1-smooth(1.32,1.46,y));partmid=smooth(1.32,1.46,y)*(1-smooth(1.46,1.58,y));partbase=smooth(1.46,1.58,y)
W_h[:,I['hair_back_tip']]=backmix*part;W_h[:,I['hair_back_mid']]=backmix*partmid;W_h[:,I['hair_back']]=backmix*partbase
for s,side in [(1,'L'),(-1,'R')]:
 sidegate=(s*x>0);front=smooth(-.025,.045,z);tip=1-smooth(1.385,1.49,y)
 W_h[:,I['hair_side.'+side]]=sidegate*(1-backmix)*(1-front)*(1-tip)
 W_h[:,I['hair_side_tip.'+side]]=sidegate*(1-backmix)*(1-front)*tip
 W_h[:,I['hair_front.'+side]]=sidegate*(1-backmix)*front*(1-tip)
 W_h[:,I['hair_front_tip.'+side]]=sidegate*(1-backmix)*front*tip
mix(hair_mask,norm(W_h))
# Head horns rigidly parented; separate control exists only on real horn surface.
for s,side in [(1,'L'),(-1,'R')]:
 mask=(s*x>0)*smooth(.098,.135,ax)*smooth(1.685,1.72,y)*(1-smooth(1.83,1.865,y))*(1-smooth(.085,.12,z))*(1-smooth(.55,.70,r))
 t=np.zeros_like(W);t[:,I['horn.'+side]]=1;mix(mask,t)
top=smooth(1.795,1.87,y)*(1-smooth(.115,.16,ax))*blonde
t=np.zeros_like(W);t[:,I['hair_top']]=1;mix(top,t)
# Actual jaw is closed sculpt: small lower cheeks/lip motion only, no false open cavity.
jaw=(1-smooth(1.503,1.552,y))*smooth(1.477,1.502,y)*(1-smooth(.063,.095,ax))*smooth(.08,.12,z)
t=np.zeros_like(W);t[:,I['jaw']]=1;mix(.42*jaw,t)
# Authentic arms and gloved hands, not broad nearby hair. Main arm is horizontal near y1.39 and z>=-.025.
for s,side in [(1,'L'),(-1,'R')]:
 arm_gate=(s*x>0)*smooth(.11,.32,ax)*smooth(1.23,1.335,y)*(1-smooth(1.435,1.505,y))*smooth(-.085,-.015,z)
 # pale bare arm seed/adjacent near shoulder is protected from hair when source z is behind shoulder
 arm_gate*=1-.78*hair_mask*(1-smooth(.25,.32,ax))
 strong=smooth(.28,.34,s*x)*smooth(1.18,1.24,y)*(1-smooth(1.46,1.50,y))*smooth(-.09,-.045,z)
 arm_gate=np.maximum(arm_gate,strong.astype(float));arm_gate=np.maximum(arm_gate,((s*x>.35)&(y>1.22)&(y<1.49)&(z>-.08)).astype(float))
 # shoulder source actual anatomy: long blends around shoulder, elbow, wrist
 a0=1-smooth(.135,.29,ax);a1=smooth(.135,.29,ax)*(1-smooth(.325,.505,ax));a2=smooth(.325,.505,ax)*(1-smooth(.581,.675,ax));a3=smooth(.581,.675,ax)
 target=np.zeros_like(W)
 for n,q in zip(['clavicle','upper_arm','forearm','hand'],[a0,a1,a2,a3]):target[:,I[n+'.'+side]]=q
 mix(arm_gate,norm(target))
 # real fingers separated only distally, use soft shared base and limited curl. Thumb its own actual foremost lower digit.
 finger_gate=(s*x>0)*smooth(.693,.735,ax)*smooth(1.345,1.362,y)*(1-smooth(.097,.112,z))
 dst=np.stack([((z-zz)/.0145)**2+((y-yy)/.0148)**2 for zz,yy in [(.086,1.4),(.061,1.389),(.038,1.378),(.017,1.367)]],1)
 fp=np.exp(-(dst-dst.min(1,keepdims=True))*1.1);fp=norm(fp)
 target=np.zeros_like(W)
 for j,n in enumerate(['index','middle','ring','pinky']):
  ft=smooth(.727,.775,ax) if n!='pinky' else smooth(.716,.748,ax)
  target[:,I['finger_'+n+'.'+side]]=fp[:,j]*(1-ft);target[:,I['finger_'+n+'_tip.'+side]]=fp[:,j]*ft
 mix(finger_gate,norm(target))
 thumb=(s*x>0)*smooth(.082,.102,z)*(1-smooth(1.366,1.397,y))*smooth(.641,.665,ax)*(1-smooth(.701,.719,ax))
 target=np.zeros_like(W);q=smooth(.663,.693,ax);target[:,I['thumb.'+side]]=1-q;target[:,I['thumb_tip.'+side]]=q;mix(thumb,target)
# legs; actual thigh separate below crotch. Pelvis remains strong near belt even if side pouches near legs.
for s,side in [(1,'L'),(-1,'R')]:
 gleg=smooth(-.040,.065,s*x)*(1-smooth(.84,.99,y))
 # foot source x center .185, +Z toe; shin boots should flex gently at ankle, knee pads mostly lower thigh.
 q0=smooth(.44,.64,y);q1=(1-q0)*smooth(.094,.205,y);q2=(1-smooth(.094,.205,y))*(1-smooth(.102,.181,z));q3=(1-smooth(.094,.205,y))*smooth(.102,.181,z)
 target=np.zeros_like(W)
 for n,q in zip(['thigh','shin','foot','toe'],[q0,q1,q2,q3]):target[:,I[n+'.'+side]]=q
 mix(gleg,norm(target))
 # outer pouch in source, attached to belt, mild independent sway only
 pouch=smooth(.135,.197,s*x)*smooth(.79,.85,y)*(1-smooth(.97,1.02,y))*smooth(.02,.075,z)*(1-smooth(.24,.29,ax))
 target=np.zeros_like(W);target[:,I['hip_pouch.'+side]]=1;mix(.42*pouch*smooth(.82,.94,y),target)
# source backpack dark leather rear plate: rigid chest-mounted, blend alongside stitched source seams.
pack=smooth(1.035,1.12,y)*(1-smooth(1.30,1.43,y))*(1-smooth(-.16,-.09,z))*(1-smooth(.19,.24,ax))*(1-.75*blonde)
target=np.zeros_like(W);target[:,I['backpack']]=1;mix(pack,target)
# Source staff line fitted from projected real protrusions: diagonal from upper-left to lower-right across rear. Isolate only actual shaft/head silhouette and avoid grabbing body/legs.
# lower shaft center coordinate follows source line and narrow negative z at outer hip. upper shaft extends behind hair.
sx=.434-.79*(y-.565);sz=-.055-.11*np.clip((y-.565)/1.08,0,1)
dist=np.sqrt((x-sx)**2+(z-sz)**2)
staffline=(1-smooth(.040,.091,dist))*smooth(.535,.58,y)*(1-smooth(1.62,1.7,y))
outside=np.maximum(smooth(.19,.29,ax),1-smooth(-.14,-.10,z))
staffline*=outside
staffhead=(1-smooth(-.225,-.185,x))*smooth(1.48,1.59,y)*smooth(-.27,-.22,z)*(1-smooth(-.025,.015,z))
staffmask=np.maximum(staffline,staffhead)
staffmask=np.maximum(staffmask,smooth(.25,.31,x)*(1-smooth(.80,.87,y))*smooth(.53,.56,y)*(1-smooth(-.02,.02,z)))
staffmask=np.maximum(staffmask,(1-smooth(-.245,-.20,x))*smooth(1.435,1.48,y)*(1-smooth(-.065,-.025,z)))
target=np.zeros_like(W);target[:,I['staff']]=1;mix(staffmask,target)
# Staff bell/tassel real dangling silhouette controls modest secondary poses.
bell=staffmask*(1-smooth(.027,.053,abs(x+.355)))*smooth(1.545,1.565,y)*(1-smooth(1.60,1.64,y))
tassel=staffmask*(1-smooth(.03,.055,abs(x+.29)))*smooth(1.48,1.51,y)*(1-smooth(1.57,1.62,y))
for n,q in [('staff_bell',bell),('staff_tassel',tassel)]:
 target=np.zeros_like(W);target[:,I[n]]=1;mix(q,target)
# Belt bell and rope fit exact front accents without separating fused leather.
bell=(1-smooth(.025,.05,abs(x+.06)))*smooth(.935,.96,y)*(1-smooth(1.00,1.035,y))*smooth(.13,.18,z)
rope=(1-smooth(.035,.075,abs(x+.185)))*smooth(.58,.66,y)*(1-smooth(.89,.96,y))*smooth(.11,.17,z)
target=np.zeros_like(W);target[:,I['belt_bell']]=1;mix(.8*bell,target)
target=np.zeros_like(W);q=1-smooth(.72,.86,y);target[:,I['belt_rope']]=1-q;target[:,I['belt_rope_tip']]=q;mix(.55*rope,target)
# Weighted source geodesic smoothing, preserves fused boundaries and UV seam parity. Distances enforce longer interpolation near deformations.
orig=norm(W);weights=orig.copy()
length=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);src=np.r_[e[:,0],e[:,1]];dst=np.r_[e[:,1],e[:,0]];ew=np.tile(1/np.maximum(length,.002),2)
M=coo_matrix((ew,(dst,src)),shape=(N,N)).tocsr();den=np.asarray(M.sum(1)).ravel();M=M.multiply(1/np.maximum(den,1e-12)[:,None]).tocsr()
for j in range(64):weights=.055*orig+.80*(M@weights)+.145*weights;weights=norm(weights)
W=weights.astype(np.float32)
# retain eight native weights; original exact positions/normals/UV/index remain untouched
ids=np.argpartition(W,-8,axis=1)[:,-8:];ww=np.take_along_axis(W,ids,axis=1);order=np.argsort(-ww,axis=1);ids=np.take_along_axis(ids,order,axis=1);ww=norm(np.take_along_axis(ww,order,axis=1))
# Source labels, actual influence counts only.
for i,n in enumerate(names):
 print(n,'weighted',int(np.count_nonzero(W[:,i]>.04)),'max',round(float(W[:,i].max()),3))
np.savez_compressed('narrator_daughter_rig/fitted_weights.npz',ids=ids.astype(np.uint16),w=ww.astype(np.float32),orig=orig.astype(np.float32));json.dump(B,open('narrator_daughter_rig/bones.json','w'),indent=2)
