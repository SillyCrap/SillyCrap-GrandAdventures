import bpy,sys,math,numpy as np
from mathutils import Vector
from pathlib import Path
key=sys.argv[sys.argv.index('--')+1]
root=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/(key+'_runtime.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH')
bpy.context.view_layer.objects.active=o;o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
removed=o.data.validate(verbose=False,clean_customdata=False);o.data.update()
print('Validated',key,removed,'verts',len(o.data.vertices),'polys',len(o.data.polygons),flush=True)
general=key=='PomKai'
a=bpy.data.armatures.new(key+'_Anatomy');r=bpy.data.objects.new(key+'_Rig',a);bpy.context.collection.objects.link(r);bpy.context.view_layer.objects.active=r
o.select_set(False);r.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
spec={}
def bone(name,h,t,parent=None):
 b=a.edit_bones.new(name);b.head=h;b.tail=t;b.use_connect=False
 if parent:b.parent=a.edit_bones[parent]
 spec[name]=(np.array(h),np.array(t));return b
if general:
 bone('root',(0,0,0),(0,0,.17))
 bone('hips',(0,0,.40),(0,0,.72),'root')
 bone('chest',(0,0,.72),(0,0,1.10),'hips')
 bone('head',(0,-.03,1.10),(0,-.05,1.52),'chest')
 bone('plume',(0,.02,1.60),(0,.03,1.80),'head')
 for nm,k in [('L',1),('R',-1)]:
  bone('ear.'+nm,(k*.25,-.02,1.43),(k*.36,.01,1.76),'head')
  bone('thigh.'+nm,(k*.19,.02,.43),(k*.23,.00,.22),'hips')
  bone('shin.'+nm,(k*.23,.00,.22),(k*.26,-.03,.09),'thigh.'+nm)
  bone('foot.'+nm,(k*.26,-.03,.09),(k*.28,-.17,.045),'shin.'+nm)
  if k==1:sh=(.22,.01,1.05);el=(.40,-.13,.98);wr=(.50,-.30,1.05);hd=(.64,-.41,1.07)
  else:sh=(-.22,.01,1.05);el=(-.39,-.15,.81);wr=(-.53,-.24,.78);hd=(-.60,-.33,.80)
  bone('upper_arm.'+nm,sh,el,'chest');bone('forearm.'+nm,el,wr,'upper_arm.'+nm);bone('hand.'+nm,wr,hd,'forearm.'+nm)
 bone('staff',(-.60,-.33,.80),(-.72,-.31,1.58),'hand.R')
 bone('tail_base',(.22,.22,.22),(.45,.24,.12),'hips')
 bone('tail_mid',(.45,.24,.12),(.70,.25,.28),'tail_base')
 bone('tail_curl',(.70,.25,.28),(.76,.19,.54),'tail_mid')
 bone('tail_tip',(.76,.19,.54),(.65,.16,.71),'tail_curl')
 bone('cape_upper',(0,.19,1.10),(0,.24,.84),'chest')
 bone('cape_middle',(0,.24,.84),(0,.36,.45),'cape_upper')
 bone('cape_hem',(0,.36,.45),(0,.47,.12),'cape_middle')
else:
 bone('root',(0,-.15,0),(0,-.15,.13))
 bone('body',(0,-.12,.30),(0,-.16,.72),'root')
 bone('head',(0,-.16,.72),(0,-.29,1.06),'body')
 for nm,k in [('L',1),('R',-1)]:
  bone('ear.'+nm,(k*.29,-.29,.96),(k*.43,-.29,1.28),'head')
  bone('hip.'+nm,(k*.23,-.20,.23),(k*.27,-.24,.10),'body');bone('foot.'+nm,(k*.27,-.24,.10),(k*.29,-.38,.04),'hip.'+nm)
  bone('upper_paw.'+nm,(k*.28,-.42,.46),(k*.22,-.60,.32),'body')
  bone('claw.'+nm,(k*.22,-.60,.32),(k*.14,-.78,.25),'upper_paw.'+nm)
  bone('whisker.'+nm,(k*.25,-.59,.62),(k*.63,-.58,.57),'head')
 bone('tail_base',(0,.34,.31),(0,.53,.22),'body')
 bone('tail_middle',(0,.53,.22),(0,.73,.37),'tail_base')
 bone('tail_curl',(0,.73,.37),(0,.82,.81),'tail_middle')
 bone('tail_tip',(0,.82,.81),(0,.91,.98),'tail_curl')
bpy.ops.object.mode_set(mode='OBJECT')
for b in a.bones:b.use_deform=(b.name!='root')
# Geometry-local masks are fitted against front, back and side orthographic renders. Use only authored UV and topology.
def smooth(x,lo,hi):
 q=max(0.,min(1.,(x-lo)/(hi-lo)));return q*q*(3-2*q)
def dist(p,n):
 h,t=spec[n];d=t-h;u=np.clip(np.dot(p-h,d)/np.dot(d,d),0.,1.);return float(np.linalg.norm(p-(h+d*u)))
def mix(w, names,strength,p,power=5):
 if strength<.0001:return
 for n in list(w):w[n]*=1-strength
 # exponential nearest-segment blend; preserve seamless regions around joints
 ds=np.array([dist(p,n) for n in names]); vv=np.exp(-(ds-np.min(ds))*power*14);vv/=np.sum(vv)
 for n,v in zip(names,vv):w[n]=w.get(n,0)+float(v)*strength
# sample original texture color per vertex (averaging seam loops only for semantic masks)
mat=o.data.materials[0];im=next(n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image)
pix=np.empty(len(im.pixels),dtype=np.float32);im.pixels.foreach_get(pix);pix=pix.reshape(im.size[1],im.size[0],4)
uv=o.data.uv_layers.active.data
uvs=np.empty(len(uv)*2,dtype=np.float32);uv.foreach_get('uv',uvs);uvs=uvs.reshape(-1,2)
loopverts=np.empty(len(o.data.loops),dtype=np.int32);o.data.loops.foreach_get('vertex_index',loopverts)
colors=pix[np.clip((uvs[:,1]*(im.size[1]-1)).astype(int),0,im.size[1]-1),np.clip((uvs[:,0]*(im.size[0]-1)).astype(int),0,im.size[0]-1),:3]
rgb=np.zeros((len(o.data.vertices),3),np.float32);counts=np.zeros(len(o.data.vertices),np.float32)
np.add.at(rgb,loopverts,colors);np.add.at(counts,loopverts,1);rgb/=np.maximum(counts[:,None],1)
groups={n:o.vertex_groups.new(name=n) for n in spec if n!='root'}
totals={n:0. for n in groups}
for v in o.data.vertices:
 p=np.array(v.co);x,y,z=p; ax=abs(x);side='L' if x>=0 else 'R'
 rr,gg,bb=rgb[v.index];gold=smooth(float(gg-rr*.37),.015,.10)*smooth(float(gg-bb),.015,.10)
 if general:
  head=smooth(z,1.00,1.24)
  chest=(1-head)*smooth(z,.49,.85)
  w={'head':head,'chest':chest,'hips':(1-head-chest)}
  # Cape remains connected through shoulder, with separately controlled hem.
  cape=smooth(y,.11,.30)*(1-smooth(z,1.03,1.19))*(1-smooth(ax,.51,.68))
  mix(w,['cape_upper','cape_middle','cape_hem'],cape,p,3)
  leg=(1-smooth(z,.27,.46))*smooth(ax,.075,.16)*(1-smooth(y,.15,.30))
  mix(w,['thigh.'+side,'shin.'+side,'foot.'+side],leg,p,4)
  arm=smooth(ax,.24,.49)*smooth(z,.58,.72)*(1-smooth(z,1.10,1.28))*(1-smooth(y,.10,.25))
  mix(w,['upper_arm.'+side,'forearm.'+side,'hand.'+side],arm,p,5)
  # Polearm in grip is rigidly inherited from the actual hand; no motion of its blade relative to shaft.
  shaftx=-.5-.13*(z/1.9)
  staff=smooth(-x,.42,.54)*(1-smooth(abs(x-shaftx),.13,.24))*(1-smooth(y,.08,.22))
  if z<.57 or z>1.18:staff=max(staff,smooth(-x,.43,.55)*(1-smooth(y,.04,.18)))
  mix(w,['staff'],staff,p)
  tail=smooth(x,.32,.55)*(1-smooth(z,.76,.93))*max(gold,smooth(x,.54,.66))*smooth(y,-.08,.13)
  mix(w,['tail_base','tail_mid','tail_curl','tail_tip'],tail,p,4)
  ear=smooth(ax,.19,.30)*smooth(z,1.35,1.54)*max(gold,smooth(ax,.31,.38))
  mix(w,['ear.'+side],ear,p)
  plume=(1-smooth(ax,.12,.26))*smooth(z,1.58,1.75)
  mix(w,['plume'],plume,p)
 else:
  hd=smooth(z,.56,.90);w={'body':1-hd,'head':hd}
  hip=(1-smooth(z,.12,.30))*smooth(ax,.09,.20)*(1-smooth(y,.15,.29))
  mix(w,['hip.'+side,'foot.'+side],hip,p,5)
  paw=(1-smooth(z,.39,.50))*smooth(z,.13,.22)*smooth(-y,.39,.69)*(1-smooth(ax,.30,.46))
  mix(w,['upper_paw.'+side,'claw.'+side],paw,p,5)
  whisk=smooth(ax,.24,.43)*smooth(-y,.30,.55)*smooth(z,.36,.50)*(1-smooth(z,.70,.80))
  mix(w,['whisker.'+side],whisk,p,4)
  tail=smooth(y,.28,.46)*max(gold,smooth(y,.47,.64))
  mix(w,['tail_base','tail_middle','tail_curl','tail_tip'],tail,p,4)
  ear=smooth(ax,.18,.32)*smooth(z,.91,1.12)*max(gold,smooth(z,1.12,1.24))
  mix(w,['ear.'+side],ear,p)
 vals=sorted(w.items(),key=lambda kv:-kv[1])[:4];s=sum(max(0.,a) for _,a in vals)
 for n,wv in vals:
  wv=max(0.,wv)/s
  if wv>1e-6:groups[n].add([v.index],wv,'REPLACE');totals[n]+=wv
o.parent=r;mod=o.modifiers.new('OwnerAnatomySkin','ARMATURE');mod.object=r;mod.use_deform_preserve_volume=True
print('WEIGHTS',totals,flush=True)
r.animation_data_create()
scene=bpy.context.scene;scene.render.fps=30
# Use fitted, character-specific body-language cycles, not unrelated stock clips.
def do_action(name, frames, sampler):
 action=bpy.data.actions.new(name);r.animation_data.action=action
 for frame in frames:
  t=(frame-frames[0])/max(1,frames[-1]-frames[0]); poses=sampler(t)
  for pb in r.pose.bones:
   pb.rotation_mode='XYZ';rot,loc=poses.get(pb.name,((0,0,0),(0,0,0)))
   pb.rotation_euler=tuple(math.radians(x) for x in rot);pb.location=loc
   pb.keyframe_insert(data_path='rotation_euler',frame=frame)
   pb.keyframe_insert(data_path='location',frame=frame)
 tr=r.animation_data.nla_tracks.new();tr.name=name;strip=tr.strips.new(name,0,action);strip.name=name
 r.animation_data.action=None
 # Mute tracks in Blender rest; glTF NLA export reads the animations individually.
 tr.mute=True
def poses(mode,t):
 a=math.sin(t*2*math.pi);b=math.sin(t*4*math.pi);p={}
 def setp(n,rot=(0,0,0),loc=(0,0,0)):p[n]=(rot,loc)
 def bounce(n,amount):setp(n,(a*amount,0,b*amount*.25))
 if mode=='idle':
  setp('chest' if general else 'body',(a*1.5,0,b*.5))
  bounce('head',1.6)
  for n in ['ear.L','ear.R']:bounce(n,3.5)
  for n in [('tail_mid' if general else 'tail_middle'),'tail_curl','tail_tip']:setp(n,(a*3,0,b*4))
  if general:bounce('cape_hem',3)
 else:
  power={'walk':6,'run':10,'attack':9,'hit':5,'defeated':5}.get(mode,5)
  setp('chest' if general else 'body',(b*power*.25,0,a*power*.16),(0,0,0))
  bounce('head',power*.25)
  for i,side in enumerate(['L','R']):
   swing=a*(1 if i==0 else -1)
   if general:
    setp('thigh.'+side,(swing*power,0,0));setp('shin.'+side,(-max(0,swing)*power*.8,0,0));setp('foot.'+side,(swing*power*.3,0,0))
    setp('upper_arm.'+side,(swing*power*.6,0,swing*power*.2));setp('forearm.'+side,(swing*power*.4,0,0))
   else:
    setp('hip.'+side,(swing*power,0,0));setp('foot.'+side,(-swing*power*.5,0,0));setp('upper_paw.'+side,(swing*power*.65,0,0));setp('claw.'+side,(swing*power*.5,0,0))
   setp('ear.'+side,(b*power*.25,0,a*power*.15))
  for n in [('tail_mid' if general else 'tail_middle'),'tail_curl','tail_tip']:setp(n,(b*power*.4,0,a*power*.45))
  if general:setp('cape_middle',(b*power*.3,0,a*power*.2));setp('cape_hem',(b*power*.45,0,a*power*.2))
  if mode=='attack':
   strike=math.sin(math.pi*t);swing=math.sin(2*math.pi*t)
   if general:
    setp('upper_arm.R',(-strike*18,0,swing*9));setp('forearm.R',(strike*10,0,swing*8));setp('chest',(-strike*5,0,swing*3))
    setp('upper_arm.L',(strike*8,0,-strike*8))
   else:
    for side in ['L','R']:setp('upper_paw.'+side,(-strike*15,0,0));setp('claw.'+side,(-strike*9,0,0))
    setp('body',(-strike*6,0,swing*2))
  if mode=='hit':setp('head',(a*5,0,b*4))
  if mode=='defeated':setp('root',(0,0,math.sin(math.pi*t)*8))
 return p
for name,duration in [('idle',48),('walk',30),('run',20),('attack',30),('hit',18),('defeated',24)]:
 do_action(name,[0,duration//4,duration//2,3*duration//4,duration],lambda t,m=name:poses(m,t))
# unmute for NLA tracks export and reset rest pose.
for tr in r.animation_data.nla_tracks:tr.mute=False
scene.frame_set(0)
bpy.ops.object.select_all(action='DESELECT');r.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=r
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(root/(key+'_rigged.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/(key+'_rigged.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animation_mode='NLA_TRACKS',export_all_influences=False)
print('DONE',key,flush=True)
