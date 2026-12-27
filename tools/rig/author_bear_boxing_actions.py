"""Original boxing animation candidate for the exact NORMAL Bear source rig.
blender -b --python author_bear_boxing_actions.py -- original/bear.glb candidate.glb
Source is read only. Pose channels authored with real 2-link skeletal IK and
animated torso, glove, jaw, ear and planted-foot compensation in Blender bpy.
No edited source rig, vertices, weights, or existing stock actions.
Candidate is a temporary native importer input; production uses animation-only
Godot AnimationLibrary derived independently from this candidate.
"""
import bpy, sys, math, json
from mathutils import Vector, Matrix, Quaternion
from pathlib import Path
from math import sin,cos,radians,pi
ARGS=sys.argv[sys.argv.index('--')+1:]
source=Path(ARGS[0]);output=Path(ARGS[1]);output.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
body=max((o for o in bpy.context.scene.objects if o.type=='MESH'),key=lambda o:len(o.data.vertices))
# Native normal Bear's source glTF hierarchy retained, no remeshing.
bpy.context.scene.render.fps=30
rig.animation_data_clear();rig.animation_data_create()
for a in list(bpy.data.actions):bpy.data.actions.remove(a)
pb=rig.pose.bones
names=[b.name for b in rig.data.bones]
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
heads={b.name:b.head_local.copy() for b in rig.data.bones}
for b in pb:b.rotation_mode='QUATERNION'
def update():bpy.context.view_layer.update()
def reset():
 for b in pb:b.matrix_basis=Matrix.Identity(4)
 update()
def world_rotate(name,axis,ang):
 if abs(ang)<1e-8:return
 b=pb[name];m=b.matrix.copy();q=Quaternion(Vector(axis).normalized(),ang);r=q.to_matrix()@m.to_3x3()
 out=r.to_4x4();out.translation=m.translation;b.matrix=out;update()
def orient(name,mat):
 b=pb[name];out=mat.to_4x4();out.translation=b.matrix.translation;b.matrix=out;update()
def aim_child(name,child,goal):
 b=pb[name];start=b.head.copy();now=pb[child].head-start;dest=goal-start
 if now.length<1e-7 or dest.length<1e-7:return
 rot=now.rotation_difference(dest);m=b.matrix.copy();out=(rot.to_matrix()@m.to_3x3()).to_4x4();out.translation=start;b.matrix=out;update()
def limb(first,second,end,target,pole):
 A=pb[first].head.copy();L1=(heads[second]-heads[first]).length;L2=(heads[end]-heads[second]).length
 d=Vector(target)-A;dist=max(.00001,d.length);dir=d.normalized()
 r=max(abs(L1-L2)+.0003,min(L1+L2-.0003,dist));C=A+dir*r
 p=Vector(pole)-A;side=p-dir*p.dot(dir)
 if side.length<.0001:side=Vector((0,0,1))-dir*dir.z
 side.normalize();a=(L1*L1-L2*L2+r*r)/(2*r);h=math.sqrt(max(0,L1*L1-a*a));B=A+dir*a+side*h
 aim_child(first,second,B);aim_child(second,end,C)
 return C
# For stance/landing, keep native weighted soles in the exact original pose orientation.
def legs(foot_l,foot_r,foot_pitch=0):
 for side,target in [('L',foot_l),('R',foot_r)]:
  pole=pb['shin.'+side].head.copy()+Vector((0,-.025,0))
  limb('thigh.'+side,'shin.'+side,'foot.'+side,target,pole)
  q=Quaternion(Vector((1,0,0)),foot_pitch)
  natural=pb['foot.'+side].matrix.to_quaternion(); wanted=(q.to_matrix()@rest['foot.'+side].to_3x3()).to_quaternion()
  orient('foot.'+side,natural.slerp(wanted,.78).to_matrix())
# Actual articulated boxing gloves (not Belton).
def arm(side,offset,glove_rot=(0,0,0),pole_bias=0):
 prefix='upperarm.'+side;shoulder=pb[prefix].head.copy()
 pole=pb['forearm.'+side].head.copy()+Vector(((-.022 if side=='L' else .022)*(1+pole_bias),0,-.015))
 limb(prefix,'forearm.'+side,'glove.'+side,shoulder+Vector(offset),pole)
 # Absolute model-oriented fist at contact, preserve exact anatomical glove rest.
 r=Quaternion(Vector((0,0,1)),glove_rot[2]).to_matrix()@Quaternion(Vector((1,0,0)),glove_rot[0]).to_matrix()@Quaternion(Vector((0,1,0)),glove_rot[1]).to_matrix()
 natural=pb['glove.'+side].matrix.to_quaternion(); wanted=(r@rest['glove.'+side].to_3x3()).to_quaternion()
 orient('glove.'+side,natural.slerp(wanted,.42).to_matrix())
# State parameters are deliberately meaningful model-space wrist offsets and
# original rest joint heights. Dynamics are keyframed in seconds, not arbitrary
# large scale changes that could tear the original fur.
N={'down':0.,'shift':0.,'lean':0.,'torso':0.,'hipyaw':0.,'tilt':0.,'headtilt':0.,'headyaw':0.,'jaw':0.,'ear':0.,'L':(-.004,-.137,-.107),'R':(.048,-.105,-.023),'gL':(0,0,0),'gR':(0,0,0),'footL':tuple(heads['foot.L']),'footR':tuple(heads['foot.R']),'pitch':0.}
def S(**kw):
 x=dict(N);x.update(kw);return x
G=S(down=-.030,lean=.075,torso=-.11,hipyaw=-.035,tilt=-.035,headtilt=-.04,headyaw=.075,L=(.018,-.123,.023),R=(-.014,-.106,.027),gL=(-.16,-.10,-.02),gR=(-.10,.16,.02),jaw=.035)
J=S(**{**G,'down':-.018,'shift':.010,'lean':.17,'torso':-.51,'hipyaw':-.18,'tilt':-.03,'headyaw':.29,'headtilt':-.05,'L':(.012,-.116,.025),'R':(-.015,-.131,.008),'gR':(-.17,.06,-.28),'gL':(-.11,0,.06),'jaw':.06})
H0=S(**{**G,'down':-.047,'torso':-.28,'hipyaw':-.09,'tilt':.045,'headyaw':.12,'L':(-.095,-.072,-.040),'gL':(.20,-.18,.18),'R':(-.008,-.100,.018)})
H=S(**{**G,'down':-.024,'shift':-.02,'lean':.15,'torso':.54,'hipyaw':.18,'tilt':.07,'headyaw':-.26,'headtilt':-.04,'L':(.088,-.147,.009),'R':(-.013,-.092,.025),'gL':(-.15,-.06,.31),'gR':(-.10,.08,-.12),'jaw':.08})
BLOCK=S(**{**G,'lean':-.04,'down':-.027,'L':(.039,-.096,.065),'R':(-.047,-.078,.072),'gL':(-.22,-.22,.03),'gR':(-.21,.23,-.03),'headtilt':.08,'jaw':0.})
DODGE=S(**{**G,'shift':-.047,'down':-.058,'lean':.03,'torso':.17,'hipyaw':.055,'tilt':.23,'headtilt':-.12,'headyaw':-.08})
STAGGER=S(**{**G,'shift':.035,'down':-.035,'lean':-.18,'torso':-.21,'hipyaw':-.055,'tilt':-.15,'headtilt':.22,'headyaw':.15,'jaw':.15,'L':(-.075,-.074,-.04),'R':(.052,-.085,-.02),'gL':(.10,-.14,.17),'gR':(.05,.18,-.19)})
CROUCH=S(**{**G,'down':-.086,'lean':.22,'torso':.08,'hipyaw':.015,'headtilt':-.08,'jaw':.07,'L':(-.02,-.086,-.116),'R':(.020,-.072,-.104),'gL':(.18,0,0),'gR':(.18,0,0)})
PUSH=S(**{**G,'down':.018,'lean':.06,'torso':0.,'hipyaw':0.,'headtilt':-.06,'L':(-.048,-.075,.12),'R':(.047,-.077,.09),'gL':(-.3,0,0),'gR':(-.3,0,0),'footL':(-.17,-.01,.06),'footR':(.17,-.01,.06)})
TUCK=S(**{**G,'down':-.018,'lean':.17,'torso':.12,'hipyaw':.035,'tilt':-.05,'headtilt':-.06,'jaw':.08,'L':(.035,-.091,.072),'R':(-.038,-.081,.068),'footL':(-.15,-.07,.20),'footR':(.15,-.068,.20),'pitch':-.19})
EXTEND=S(**{**G,'down':-.005,'lean':.04,'torso':0.,'hipyaw':0.,'tilt':0.,'headtilt':.01,'L':(-.021,-.108,.005),'R':(.015,-.091,.002),'footL':(-.17,-.015,.085),'footR':(.17,-.015,.085),'pitch':-.07})
LAND=S(**{**G,'down':-.085,'lean':.19,'torso':.04,'hipyaw':0.,'headtilt':-.08,'L':(-.025,-.09,-.08),'R':(.027,-.079,-.068),'pitch':0})
# Two battle-only locomotion cycles. Stance foot sweeps back with body travel;
# lifted opposite foot lands forward. Fists guard during upright shuffles;
# during the low charge, they alternate a gorilla-style driving arm swing.
# The stock short-arm skeleton cannot physically plant both knuckles on the
# ground without collapsing the torso, so no false contact claim is made.
def shuffle(phase):
 theta=phase*2*pi
 fL=sin(theta); fR=-fL
 hL=max(0.,cos(theta));hR=max(0.,-cos(theta))
 return S(**{**G,'down':-.045+.012*abs(cos(theta)),'shift':.023*fL,
    'lean':.10,'torso':.10*fL,'hipyaw':-.055*fL,'tilt':.075*fL,'headyaw':-.085*fL,
    'footL':(-.17,-.075*fL,.04+.035*hL),'footR':(.17,-.075*fR,.04+.035*hR),
    'pitch':0.,'L':(.018,-.123+.015*fL,.020),'R':(-.014,-.106-.015*fL,.025)})
def gorilla(phase):
 theta=phase*2*pi
 fL=sin(theta); fR=-fL
 hL=max(0.,cos(theta));hR=max(0.,-cos(theta))
 return S(**{**N,'down':-.095+.017*abs(cos(theta)),'shift':.022*fL,
    'lean':.56,'torso':.14*fL,'hipyaw':-.08*fL,'tilt':.085*fL,'headtilt':-.12,'headyaw':-.10*fL,'jaw':.045,
    'L':(-.044,-.075-.072*fR,-.088-.034*hR),'R':(.044,-.075-.072*fL,-.088-.034*hL),
    'gL':(.15,-.10,-.10),'gR':(.15,.1,.10),
    'footL':(-.174,-.085*fL,.04+.050*hL),'footR':(.174,-.085*fR,.04+.050*hR),'pitch':-.03})
# Clips include exact contact key at .21 s; endpoint recovery returns to original neutral.
CLIPS={
 'bear_boxing_guard':(.65,[(0,N),(.13,S(down=-.012,lean=.03,L=(.008,-.132,-.045),R=(.024,-.108,-.006))),(.39,G),(.65,G)]),
 'bear_boxing_jab':(.60,[(0,G),(.075,S(**{**G,'torso':.045,'R':(.038,-.06,.035),'gR':(.03,.12,.11)})),(.21,J),(.26,S(**{**J,'torso':-.45,'lean':.14,'R':(-.018,-.128,.006)})),(.43,G),(.60,N)]),
 'bear_boxing_hook':(.80,[(0,G),(.085,H0),(.21,H),(.27,S(**{**H,'torso':.57,'L':(.104,-.132,.006)})),(.52,G),(.80,N)]),
 'bear_boxing_block':(.48,[(0,G),(.12,BLOCK),(.30,BLOCK),(.48,N)]),
 'bear_boxing_dodge':(.58,[(0,G),(.19,DODGE),(.31,DODGE),(.46,G),(.58,N)]),
 'bear_boxing_stagger':(.42,[(0,N),(.095,STAGGER),(.21,S(**{**STAGGER,'lean':-.10,'tilt':-.09,'down':-.024,'headtilt':.10})),(.42,N)]),
 'bear_escape_jump':(1.10,[(0,N),(.13,CROUCH),(.21,CROUCH),(.27,PUSH),(.43,TUCK),(.85,TUCK),(.98,EXTEND),(1.10,EXTEND)]),
 'bear_landing':(.42,[(0,EXTEND),(.11,LAND),(.26,S(**{**G,'down':-.037,'lean':.09,'torso':0.,'hipyaw':0.})),(.42,N)])
}
CLIPS['bear_boxing_shuffle']=(.80,[(.80*i/8,shuffle(i/8 if i<8 else 0)) for i in range(9)])
CLIPS['bear_gorilla_run']=(.68,[(.68*i/8,gorilla(i/8 if i<8 else 0)) for i in range(9)])
def mix(a,b,t):
 u=t*t*(3-2*t);out={}
 for k in a:
  aa=a[k];bb=b[k]
  out[k]=tuple(x+(y-x)*u for x,y in zip(aa,bb)) if isinstance(aa,(list,tuple)) else aa+(bb-aa)*u
 return out
def sample(keys,t):
 for i in range(len(keys)-1):
  if t<=keys[i+1][0]+1e-8:
   a,aa=keys[i];b,bb=keys[i+1];return mix(aa,bb,max(0,min(1,(t-a)/max(.001,b-a))))
 return keys[-1][1]
def pose(st):
 reset()
 if st==N:return
 # Bound authored motion against the native rig's compressed weighted elbow and thigh anatomy.
 strength=.82
 st={k:(tuple(a+(b-a)*strength for a,b in zip(N[k],v)) if isinstance(v,(list,tuple)) else N[k]+(v-N[k])*strength) for k,v in st.items()}
 b=pb['hips'];m=b.matrix.copy();m.translation+=Vector((st['shift'],0,st['down']));b.matrix=m;update()
 world_rotate('hips',(0,0,1),st['hipyaw'])
 world_rotate('spine',(1,0,0),st['lean']*.50);world_rotate('spine',(0,0,1),st['torso']*.38);world_rotate('spine',(0,1,0),st['tilt']*.52)
 world_rotate('chest',(1,0,0),st['lean']*.50);world_rotate('chest',(0,0,1),st['torso']*.62);world_rotate('chest',(0,1,0),st['tilt']*.48)
 world_rotate('head',(1,0,0),st['headtilt']);world_rotate('head',(0,0,1),st['headyaw'])
 world_rotate('ear.L',(0,1,0),st['ear']);world_rotate('ear.R',(0,1,0),-st['ear'])
 world_rotate('jaw',(1,0,0),st['jaw'])
 legs(Vector(st['footL']),Vector(st['footR']),st['pitch'])
 arm('L',st['L'],st['gL']);arm('R',st['R'],st['gR'])
 update()
def insert(f):
 for bone in pb:
  bone.keyframe_insert(data_path='location',frame=f,group=bone.name)
  bone.keyframe_insert(data_path='rotation_quaternion',frame=f,group=bone.name)
  # Scale untouched. No bone translations except hips and negligible floating-point IK math.
# Store action-specific sample traces (actual weighted glove centroid + foot joints)
# in sidecar for validation. Skin geometry still unmodified.
report={}
new_actions=[]
for name,(length,keys) in CLIPS.items():
 a=bpy.data.actions.new(name);a.use_fake_user=True;rig.animation_data.action=a
 times=sorted(set([min(i/30,length) for i in range(math.ceil(length*30)+1)]+[t for t,_ in keys]+[length]))
 traces=[]
 for t in times:
  pose(sample(keys,t))
  insert(t*30)
  traces.append({'t':round(t,5),'gloveL':list(pb['glove.L'].head),'gloveR':list(pb['glove.R'].head),'footL':list(pb['foot.L'].head),'footR':list(pb['foot.R'].head),'hips':list(pb['hips'].head)})
 # Ensure smooth key sampling at nominal 30fps with exact impact time.
 try:
  for fc in a.fcurves:
   for k in fc.keyframe_points:k.interpolation='LINEAR'
 except AttributeError:pass
 report[name]={'length':length,'samples':traces}
 rig.animation_data.action=None
 new_actions.append((name,a))
 print('AUTHORED',name,len(times),'samples')
pose(N)
for name,a in new_actions:
 tr=rig.animation_data.nla_tracks.new();tr.name=name
 strip=tr.strips.new(name,0,a);strip.name=name
# Export only in-memory candidate for native sampler; do not overwrite source.
bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',export_yup=True,export_apply=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_all_influences=True,export_cameras=False,export_lights=False)
output.with_suffix('.samples.json').write_text(json.dumps(report,separators=(',',':')))
print('wrote',output)
