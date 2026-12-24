import bpy,math,sys,numpy as np,os,json
from mathutils import Vector
name=sys.argv[-1]
label={"moldfang":"tarot_01_spore_rot_moldfang","serpent":"tarot_02_venom_coil_serpent_queen"}[name]
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(name+"_lod0.blend"))
obj=next(o for o in bpy.context.scene.objects if o.type=="MESH")
obj.name=label+'_Mesh';obj.data.name=label+'_Surface'
print('MESH_VALIDATION',len(obj.data.vertices),len(obj.data.polygons),obj.data.validate(verbose=False,clean_customdata=False),len(obj.data.vertices),len(obj.data.polygons),flush=True)
obj.data.update()
# Deliberately fit the native asymmetrical source, not a generic mirrored T-pose.
# Units are actual Blender-space source metres after floor centering.
B=[]
def add(n,h,t,p=None,area="body",radius=.11):
 B.append((n,tuple(h),tuple(t),p,area,radius))
if name=="moldfang":
 add("Root",(0.10,0.0,.02),(0.10,0.0,.23),None,"base",.2)
 add("Pelvis",(0.13,.05,.47),(.16,-.05,.75),"Root","body",.19)
 add("Spine",(.16,-.05,.75),(.20,-.08,.99),"Pelvis","body",.20)
 add("Chest",(.20,-.08,.99),(.23,-.17,1.20),"Spine","body",.18)
 add("Neck",(.23,-.17,1.20),(.26,-.23,1.30),"Chest","head",.14)
 add("Head",(.26,-.23,1.30),(.24,-.30,1.55),"Neck","head",.22)
 add("Jaw",(.24,-.33,1.31),(.24,-.61,1.20),"Head","jaw",.085)
 add("Ear.R",(.02,-.25,1.52),(-.02,-.20,1.67),"Head","head",.063)
 add("Ear.L",(.46,-.27,1.52),(.54,-.21,1.66),"Head","head",.066)
 add("Shoulder.L",(.38,-.05,1.13),(.48,-.10,1.05),"Chest","arm",.14)
 add("UpperArm.L",(.48,-.10,1.05),(.59,-.28,.83),"Shoulder.L","arm",.14)
 add("Forearm.L",(.59,-.28,.83),(.73,-.59,.73),"UpperArm.L","arm",.13)
 add("Hand.L",(.73,-.59,.73),(.85,-.78,.68),"Forearm.L","arm",.11)
 add("Claws.L",(.85,-.78,.68),(.88,-.85,.64),"Hand.L","arm",.065)
 add("Shoulder.R",(.03,.02,1.17),(-.14,-.05,1.08),"Chest","arm",.15)
 add("UpperArm.R",(-.14,-.05,1.08),(-.31,-.20,.89),"Shoulder.R","arm",.13)
 add("Forearm.R",(-.31,-.20,.89),(-.20,-.48,.74),"UpperArm.R","arm",.12)
 add("Hand.R",(-.20,-.48,.74),(-.10,-.60,.72),"Forearm.R","arm",.105)
 add("Hip.L",(.26,.05,.56),(.40,-.02,.46),"Pelvis","leg",.14)
 add("Thigh.L",(.40,-.02,.46),(.43,-.18,.27),"Hip.L","leg",.15)
 add("Shin.L",(.43,-.18,.27),(.44,-.13,.10),"Thigh.L","leg",.12)
 add("Foot.L",(.44,-.13,.10),(.55,-.32,.06),"Shin.L","leg",.11)
 add("Hip.R",(.02,.05,.55),(-.18,.05,.44),"Pelvis","leg",.14)
 add("Thigh.R",(-.18,.05,.44),(-.29,-.13,.25),"Hip.R","leg",.15)
 add("Shin.R",(-.29,-.13,.25),(-.31,-.06,.11),"Thigh.R","leg",.12)
 add("Foot.R",(-.31,-.06,.11),(-.35,-.22,.06),"Shin.R","leg",.11)
 add("TailBase",(-.05,.21,.56),(-.30,.40,.47),"Pelvis","tail",.18)
 add("TailMid1",(-.30,.40,.47),(-.61,.56,.40),"TailBase","tail",.19)
 add("TailMid2",(-.61,.56,.40),(-.75,.69,.57),"TailMid1","tail",.17)
 add("TailMid3",(-.75,.69,.57),(-.75,.72,.82),"TailMid2","tail",.17)
 add("TailTip",(-.75,.72,.82),(-.72,.67,1.08),"TailMid3","tail",.17)
 add("SporePack",(-.10,.13,1.03),(-.26,.21,1.48),"Chest","pack",.16)
else:
 add("Root",(0,0,.02),(0,0,.14),None,"coil",.38)
 add("CoiledBody",(0,0,.13),(-.18,-.25,.29),"Root","coil",.28)
 add("RisingCoil",(-.18,-.25,.29),(-.21,-.35,.47),"CoiledBody","body",.20)
 add("Abdomen",(-.21,-.35,.47),(.03,-.20,.73),"RisingCoil","body",.19)
 add("Waist",(.03,-.20,.73),(.02,-.10,.91),"Abdomen","body",.16)
 add("Chest",(.02,-.10,.91),(0,-.13,1.15),"Waist","body",.19)
 add("Neck",(0,-.13,1.15),(0,-.19,1.31),"Chest","head",.15)
 add("Head",(0,-.19,1.31),(0,-.22,1.62),"Neck","head",.19)
 add("Jaw",(0,-.29,1.36),(0,-.44,1.24),"Head","jaw",.07)
 add("Tongue",(0,-.43,1.27),(0,-.48,1.19),"Jaw","jaw",.04)
 for n,s in [("L",1),("R",-1)]:
  add("Shoulder."+n,(.15*s,-.06,1.16),(.27*s,-.09,1.11),"Chest","arm",.12)
  add("UpperArm."+n,(.27*s,-.09,1.11),(.34*s,-.21,.92),"Shoulder."+n,"arm",.12)
  wrist=(.16*s,-.51,.90 if s==1 else 1.04)
  palm=(.035*s,-.63,.92 if s==1 else 1.08)
  tip=(-.025*s,-.68,.97 if s==1 else 1.12)
  add("Forearm."+n,(.34*s,-.21,.92),wrist,"UpperArm."+n,"arm",.11)
  add("Hand."+n,wrist,palm,"Forearm."+n,"arm",.10)
  add("Claws."+n,palm,tip,"Hand."+n,"arm",.06)
 # Six large lateral snakes: independent necks and heads. Top crown curls
 # also get separate controls. Tail-tip path follows the actual raised curl.
 for n,s in [("L",1),("R",-1)]:
  for i,(root_x,root_z,mid_x,mid_z,tip_x,tip_z) in enumerate([
   (.12,1.63,.29,1.69,.34,1.80),(.19,1.52,.33,1.60,.47,1.67),(.16,1.38,.30,1.43,.42,1.43),(.16,1.23,.28,1.23,.36,1.12)]):
   sn=f"Serpent{i+1}.{n}"
   add(sn,(root_x*s,-.01,root_z),(mid_x*s,-.11,mid_z),"Head","snake",.09)
   add(sn+"Head",(mid_x*s,-.11,mid_z),(tip_x*s,-.22,tip_z),sn,"snake",.075)
 add("CrownCurl.L",(.10,.01,1.68),(.10,.03,1.83),"Head","snake",.07)
 add("CrownHead.L",(.10,.03,1.83),(.17,.04,1.87),"CrownCurl.L","snake",.065)
 add("CrownCurl.R",(-.13,.02,1.65),(-.11,.04,1.84),"Head","snake",.07)
 add("CrownHead.R",(-.11,.04,1.84),(-.14,.07,1.85),"CrownCurl.R","snake",.065)
 add("TailCurl1",(-.49,.37,.16),(-.58,.56,.20),"CoiledBody","tail",.13)
 add("TailCurl2",(-.58,.56,.20),(-.64,.60,.36),"TailCurl1","tail",.105)
 add("TailTip",(-.64,.60,.36),(-.60,.68,.45),"TailCurl2","tail",.09)

armdata=bpy.data.armatures.new(label+"_Skeleton")
arm=bpy.data.objects.new(label+"_Rig",armdata)
bpy.context.collection.objects.link(arm)
bpy.ops.object.select_all(action="DESELECT"); arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode="EDIT")
for n,h,t,p,area,r in B:
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
 bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode="OBJECT")
N=len(obj.data.vertices)
v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get("co",v.ravel())
def smooth(a,b,x):
 q=np.clip((x-a)/(b-a),0,1);return q*q*(3-2*q)
x,y,z=v.T
# Region attenuations avoid weight leakage between close fingers, tails and torso.
if name=="moldfang":
 tail_region=smooth(.12,.40,y)*smooth(.18,.55,-x)*(1-smooth(1.06,1.25,z))
 pack_region=smooth(-.03,.18,y)*smooth(.02,.25,-x)*smooth(.75,1.05,z)
 head_region=smooth(1.10,1.31,z)
 jaw_region=smooth(.31,.43,-y)*(1-smooth(1.24,1.35,z))*smooth(1.14,1.21,z)*(1-smooth(.10,.23,abs(x-.24)))
 leg_region=1-smooth(.43,.67,z)
 arm_region=smooth(.17,.43,abs(x-.15))*(1-smooth(1.20,1.38,z))*smooth(.52,.70,z)
 base_region=0
else:
 tail_region=smooth(.25,.47,y)*smooth(.28,.49,-x)*(1-smooth(.38,.57,z))
 head_region=smooth(1.08,1.33,z)
 jaw_region=smooth(.30,.41,-y)*(1-smooth(1.29,1.41,z))*smooth(1.17,1.25,z)*(1-smooth(.06,.15,abs(x)))
 snake_region=np.maximum(smooth(.18,.35,abs(x)),smooth(1.65,1.80,z))*smooth(1.14,1.33,z)
 arm_region=np.maximum(smooth(.16,.33,abs(x)),smooth(.24,.40,-y))*(1-smooth(1.14,1.30,z))*smooth(.68,.87,z)
 base_region=1-smooth(.20,.42,z)
weights=[]
for n,h,t,p,area,r in B:
 h=np.array(h);t=np.array(t);d=t-h
 q=np.clip(((v-h)@d)/(d@d),0,1)
 dist=np.sum((v-(h+q[:,None]*d))**2,axis=1)
 # nearest along anatomical fitted segments, softened at joint transitions.
 score=(dist+r*r*.12)**-2.6
 if name=="moldfang":
  gates={"tail":.015+.985*tail_region,"pack":.025+.975*pack_region,"head":(.08+.92*head_region)*(1-.82*jaw_region),"jaw":.001+.999*jaw_region,"leg":.08+.92*leg_region,"arm":.10+.90*arm_region,"base":0.001,"body":(1-.95*tail_region)*(1-.55*head_region)*(1-.60*arm_region)}
 else:
  gates={"tail":.015+.985*tail_region,"snake":.01+.99*snake_region,"head":(.05+.95*head_region)*(1-.72*snake_region)*(1-.8*jaw_region),"jaw":.001+.999*jaw_region,"arm":.06+.94*arm_region,"coil":(.04+.96*base_region)*(1-.94*tail_region),"body":(1-.90*base_region)*(1-.90*tail_region)*(1-.55*arm_region)*(1-.72*snake_region)}
 weights.append(score*gates[area])
w=np.array(weights,dtype=np.float32).T.copy();w/=w.sum(1,keepdims=True)
# Continuous welded adjacency smoothing: short edges get more weight, avoiding
# harsh per-edge changes caused by truncating influences of adjacent bones.
ee=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get("vertices",ee.ravel())
r=np.linalg.norm(v[ee[:,0]]-v[ee[:,1]],axis=1)
src=np.concatenate([ee[:,0],ee[:,1]]);dst=np.concatenate([ee[:,1],ee[:,0]])
ew=np.tile(1/np.maximum(.0025,r),2)
den=np.bincount(dst,weights=ew,minlength=N).astype(np.float32)
orig=w.copy()
for _ in range(8):
 new=np.empty_like(w)
 for j in range(w.shape[1]):
  sums=np.bincount(dst,weights=ew*w[src,j],minlength=N).astype(np.float32)
  new[:,j]=np.where(den>0,sums/np.maximum(den,1e-8),w[:,j])
 w=.20*orig+.65*new+.15*w;w/=w.sum(1,keepdims=True)
i=np.argpartition(w,-8,axis=1)[:,-8:]; a=np.take_along_axis(w,i,1);a/=a.sum(1,keepdims=True)
vgs=[obj.vertex_groups.new(name=b[0]) for b in B]
for vi in range(N):
 for j,s in zip(i[vi],a[vi]):
  if s>.0001: vgs[j].add([vi],float(s),"REPLACE")
obj.parent=arm
mod=obj.modifiers.new("Anatomical skin","ARMATURE");mod.object=arm;mod.use_deform_preserve_volume=True
obj["asset_id"]=label;obj["role"]="tarot_dimension_superboss"
arm.show_in_front=True
# Distinct native looping idle and character-specific motion trials. These are
# source-animation readiness previews, not combat hitboxes or scripted spells.
def clip(label_, frames, poses):
 action=bpy.data.actions.new(label_);arm.animation_data_create();arm.animation_data.action=action
 for f,rot in poses:
  for b in arm.pose.bones:
   b.rotation_mode="XYZ";b.rotation_euler=tuple(math.radians(x*.58) for x in rot.get(b.name,(0,0,0)))
   b.keyframe_insert(data_path="rotation_euler",frame=f,group=b.name)
 track=arm.animation_data.nla_tracks.new();track.name=label_;strip=track.strips.new(label_,1,action)
 strip.name=label_;track.mute=True
 arm.animation_data.action=None
 return action
if name=="moldfang":
 breathe={"Chest":(2,0,0),"Neck":(-1,0,0),"TailMid2":(0,0,3),"TailMid3":(0,0,-3),"Ear.L":(3,0,0),"Ear.R":(-2,0,0)}
 idle=clip("Idle",48,[(1,{}),(25,breathe),(48,{})])
 brew={"Chest":(-4,0,-3),"UpperArm.R":(5,0,-6),"Forearm.R":(-8,0,4),"Head":(2,0,3),"Jaw":(2,0,0),"TailMid2":(0,0,-3)}
 toxic=clip("Toxic_Brew_Preview",44,[(1,{}),(14,brew),(27,{"Chest":(-2,3,-4),"Head":(-2,0,3),"Forearm.R":(-3,0,3)}),(44,{})])
 fum={"Chest":(5,0,0),"Head":(-5,3,0),"Jaw":(-3,0,0),"UpperArm.L":(0,0,7),"Forearm.L":(7,0,-5),"TailMid3":(0,0,5),"TailTip":(0,0,-4)}
 fury=clip("Caustic_Fumigation_Preview",52,[(1,{}),(18,fum),(33,{"Head":(4,-2,0),"Chest":(-2,0,0),"TailTip":(0,0,3)}),(52,{})])
else:
 breathe={"Chest":(2,0,0),"Neck":(-1,0,1),"TailCurl2":(0,0,3),"TailTip":(0,0,-4)}
 for k in range(1,5):
  breathe[f"Serpent{k}.L"]=(0,0,2);breathe[f"Serpent{k}.R"]=(0,0,-2)
 idle=clip("Idle",48,[(1,{}),(25,breathe),(48,{})])
 gaze={"Chest":(0,0,2),"Head":(-4,3,2),"Jaw":(-2,0,0),"Tongue":(2,0,0),"Neck":(2,0,-2)}
 strike={"Chest":(4,0,-2),"Neck":(-4,0,0),"UpperArm.L":(4,0,4),"UpperArm.R":(4,0,-4),"Forearm.R":(-5,0,0),"Forearm.L":(-5,0,0)}
 for k in range(1,5):
  gaze[f"Serpent{k}.LHead"]=(3,0,3);gaze[f"Serpent{k}.RHead"]=(-3,0,-3)
  strike[f"Serpent{k}.L"]=(0,0,-5);strike[f"Serpent{k}.R"]=(0,0,5)
 toxic=clip("Venomous_Gaze_Preview",44,[(1,{}),(17,gaze),(30,gaze),(44,{})])
 fury=clip("Toxic_Serpent_Strike_Preview",44,[(1,{}),(14,strike),(32,{"Chest":(-2,0,0),"Head":(4,0,0)}),(44,{})])
# Actual edge deformation metrics for named preview pose frames.
e=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get("vertices",e.ravel())
base=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1); good=base>.002
metrics=[]
scene=bpy.context.scene;scene.render.fps=24
for action in (idle,toxic,fury):
 arm.animation_data.action=action
 for f in [int(action.frame_range[1]/2),int(action.frame_range[1]/3)]:
  scene.frame_set(f);bpy.context.view_layer.update()
  deps=bpy.context.evaluated_depsgraph_get();ev=obj.evaluated_get(deps)
  out=ev.to_mesh();p=np.empty_like(v);out.vertices.foreach_get("co",p.ravel());ev.to_mesh_clear()
  q=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)[good]/base[good]
  metrics.append({"clip":action.name,"frame":f,"p99":float(np.quantile(q,.99)),"above_1_6":int((q>1.6).sum()),"max":float(np.max(q))})
arm.animation_data.action=None
for b in arm.pose.bones: b.rotation_euler=(0,0,0)
scene.frame_set(1)
bpy.context.view_layer.update()
# Save owner source derivative with editable rig and animation. Unmuted NLA strips
# export as distinct actions; GLTF animation_mode ACTIONS chooses separate clips.
for track in arm.animation_data.nla_tracks:track.mute=False
for track in arm.animation_data.nla_tracks:
 for strip in track.strips:strip.influence=1
bpy.ops.object.select_all(action="DESELECT");obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(label+"_editable.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(label+".glb"),export_format="GLB",use_selection=True,export_yup=True,export_extras=True,export_animation_mode="ACTIONS",export_animations=True,export_all_influences=True,export_materials="EXPORT",export_image_format="AUTO")
open(label+"_rig_metrics.json","w").write(json.dumps({"bone_count":len(B),"triangles":len(obj.data.polygons),"joints":[b[0] for b in B],"pose_metrics":metrics},indent=2))
print("RIG_METRICS",json.dumps(metrics),flush=True)
