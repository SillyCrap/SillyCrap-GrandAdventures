extends SceneTree
const FrogPlant=preload("res://scripts/visual/frog_dog_gait.gd")
const Cheeks=preload("res://scripts/visual/cheeks_air_motion.gd")
const QueenCloth=preload("res://scripts/queen_cape_cloth.gd")
const P="res://assets/models/folk/snow_enemies/general_pom_kai/"
func _initialize():call_deferred("run")
func pulse(t:float,a:float,b:float,c:float)->float:
 return smoothstep(a,b,t)*(1.0-smoothstep(b,c,t))
func v3(p:Vector3)->Array:return [p.x,p.y,p.z]
func quat(q:Quaternion)->Array:return [q.x,q.y,q.z,q.w]
func apply_global_rotation(sk:Skeleton3D,b:int,delta:Quaternion)->void:
 var parent=sk.get_bone_parent(b)
 var pb=sk.get_bone_global_pose(parent).basis.orthonormalized() if parent>=0 else Basis.IDENTITY
 var q=sk.get_bone_pose_rotation(b)
 var local_delta=(pb.inverse()*Basis(delta)*pb).get_rotation_quaternion()
 sk.set_bone_pose_rotation(b,(local_delta*q).normalized());sk.force_update_all_bone_transforms()
func aim_3d(sk:Skeleton3D,b:int,child:int,target:Vector3)->void:
 var old=(sk.get_bone_global_pose(child).origin-sk.get_bone_global_pose(b).origin).normalized()
 var want=target.normalized()
 if old.length_squared()<.001 or want.length_squared()<.001:return
 apply_global_rotation(sk,b,Quaternion(old,want))
# A 3-D extension of the actual frog_dog_gait two-link law of cosines.
# Keep the real source elbow bend plane and hand orientation while pelvis shifts.
func plant_3d(sk:Skeleton3D,chain:Vector3i,target:Vector3,pole:Vector3,orientation:Basis)->void:
 sk.force_update_all_bone_transforms()
 var th=sk.get_bone_global_pose(chain.x).origin
 var kn=sk.get_bone_global_pose(chain.y).origin
 var an=sk.get_bone_global_pose(chain.z).origin
 var a=th.distance_to(kn);var b=kn.distance_to(an)
 var axis=(target-th).normalized();var dist=clampf(th.distance_to(target),absf(a-b)+.006,a+b-.003)
 var bend=pole-axis*pole.dot(axis)
 if bend.length_squared()<.0001:bend=Vector3.FORWARD-axis*axis.z
 if bend.length_squared()<.0001:bend=Vector3.RIGHT-axis*axis.x
 bend=bend.normalized()
 var c=clampf((a*a+dist*dist-b*b)/(2.*a*dist),-1.,1.)
 var goal_knee=axis*(a*c)+bend*(a*sqrt(maxf(0.,1.-c*c)))
 aim_3d(sk,chain.x,chain.y,goal_knee)
 aim_3d(sk,chain.y,chain.z,th+axis*dist-sk.get_bone_global_pose(chain.y).origin)
 var par=sk.get_bone_global_pose(chain.y).basis.orthonormalized()
 sk.set_bone_pose_rotation(chain.z,(par.inverse()*orientation.orthonormalized()).get_rotation_quaternion());sk.force_update_all_bone_transforms()
func run():
 var node=(load(P+"general_pom_kai.gltf") as PackedScene).instantiate();root.add_child(node)
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var hips=sk.find_bone("hips");var chest=sk.find_bone("chest");var head=sk.find_bone("head");var root_b=sk.find_bone("root")
 var legs:Array[Vector3i]=[];var hand_chain=Vector3i(sk.find_bone("upper_arm.R"),sk.find_bone("forearm.R"),sk.find_bone("hand.R"))
 for side in ["L","R"]:legs.append(Vector3i(sk.find_bone("thigh."+side),sk.find_bone("shin."+side),sk.find_bone("foot."+side)))
 var anchor:Array[Vector3]=[]
 ap.play("attack");ap.seek(0,true);ap.pause();sk.force_update_all_bone_transforms()
 for chain in legs:anchor.append(sk.get_bone_global_pose(chain.z).origin)
 var frames:Array=[]
 var fit=JSON.parse_string(FileAccess.get_file_as_string("res://general_cape_fit.json"))
 var cloth=QueenCloth.new();cloth.BODY_GRID=PackedFloat32Array(fit.body_grid);cloth.CLOTH_SAMPLES=PackedFloat32Array(fit.cloth_samples)
 cloth._body=node.find_children("*","MeshInstance3D",true,false)[0]
 var scale:float=fit.scale;var off=Vector3(fit.offset[0],fit.offset[1],fit.offset[2]);var capes:Array[int]=[]
 for nm in fit.cape_bones:capes.append(sk.find_bone(nm))
 var chest_prev:=Vector3.ZERO;var vel_prev:=Vector3.ZERO;var max_cloth:=0.0
 for f in range(61):
  var t=float(f)/60.;sk.reset_bone_poses();ap.play("attack");ap.seek(t,true);ap.pause();sk.force_update_all_bone_transforms()
  var old_q:Array=[];var old_t:Array=[]
  for j in sk.get_bone_count():old_q.append(quat(sk.get_bone_pose_rotation(j)));old_t.append(v3(sk.get_bone_pose_position(j)))
  var old_foot:Array[Vector3]=[];var old_foot_basis:Array[Basis]=[]
  for chain in legs:
   old_foot.append(sk.get_bone_global_pose(chain.z).origin);old_foot_basis.append(sk.get_bone_global_pose(chain.z).basis)
  var hand=sk.get_bone_global_pose(hand_chain.z);var elbow=sk.get_bone_global_pose(hand_chain.y).origin;var shoulder=sk.get_bone_global_pose(hand_chain.x).origin
  # Cheeks' real beat pulses and frog planted hip-load envelope adapted to this heavy, 1.8m armored biped.
  var load0=pulse(t,.06,.29,.405);var impact=pulse(t,.745,.82,.98)
  # Deliberately deeper load than old knee-only clip: 9.2cm pelvis dip before takeoff, 7.4cm landing spring.
  var sag=.072*load0+.057*impact
  var fore=.032*load0+.021*impact
  var parent_basis=sk.get_bone_global_pose(root_b).basis.orthonormalized()
  sk.set_bone_pose_position(hips,sk.get_bone_pose_position(hips)+parent_basis.inverse()*Vector3(0,-sag,fore))
  var cp=.19*load0+Cheeks.body_pitch(Cheeks.Beat.LAND,maxf(0.,t-.74))*.53*impact
  FrogPlant._rotate(sk,chest,Vector3.RIGHT,cp);FrogPlant._rotate(sk,head,Vector3.RIGHT,-cp*.62);sk.force_update_all_bone_transforms()
  for side in 2:
   var chain=legs[side]
   var tgt=old_foot[side]
   # Plant on original source ankle through the long coil, then release as the original hop takes over.
   var plant_weight=load0 if t<.40 else impact
   if t<.40:tgt=tgt.lerp(anchor[side],plant_weight)
   var pole=Vector3(0,0,1)
   # Direct existing repo frog/dog planted IK call, then 3-D correction only for this non-planar asymmetric source skeleton.
   if sag>.001:
    FrogPlant._plant(sk,chain,tgt)
    sk.force_update_all_bone_transforms()
    plant_3d(sk,chain,tgt,pole,old_foot_basis[side])
   # Actual toe roll follows the thrust, not a root-only bounce.
   if t>.32 and t<.50:
    var push=pulse(t,.32,.395,.50)
    FrogPlant._rotate(sk,chain.z,Vector3.RIGHT,-.23*push)
    for k in range(1,5):
     var toe=sk.find_bone("toe_%d.%s"%[k,"L" if side==0 else "R"])
     FrogPlant._rotate(sk,toe,Vector3.RIGHT,-.10*push)
  # Keep heavy original pole and actual grip at the measured source hand pose during the new pelvis movement.
  if sag>.001:
   var v=hand.origin-shoulder;var pole=elbow-shoulder-v.normalized()*(elbow-shoulder).dot(v.normalized())
   plant_3d(sk,hand_chain,hand.origin,pole,hand.basis)
  sk.force_update_all_bone_transforms()
  # Direct existing Queen position-based pinned 3x3 lattice and actual dorsal collision solver,
  # fitted to General's nine already-weighted cape controls and 1,623 sampled source cloth vertices.
  var chest_pose=sk.get_bone_global_pose(chest);var base_cape:Array[Vector3]=[]
  cloth.rest=PackedVector3Array()
  for bone in capes:
   var pos0=sk.get_bone_global_pose(bone).origin;base_cape.append(pos0)
   cloth.rest.append(chest_pose.affine_inverse()*pos0*scale+off)
  if f==0:
   cloth.pos=cloth.rest.duplicate();cloth.old=cloth.rest.duplicate()
   for row in 3:
    for col in 3:
     var j=row*3+col
     if col<2:cloth._link(j,j+1)
     if row<2:
      cloth._link(j,j+3)
      if col>0:cloth._link(j,j+2)
      if col<2:cloth._link(j,j+4)
   chest_prev=chest_pose.origin
  else:
   var worldv=(chest_pose.origin-chest_prev)*60.;var accel=(worldv-vel_prev)*60.
   var invb=chest_pose.basis.orthonormalized().inverse()
   var localv=invb*worldv*scale;var inertia=(invb*accel*scale).limit_length(4.)
   chest_prev=chest_pose.origin;vel_prev=worldv
   for j in 3:
    cloth.pos[j]=cloth.rest[j];cloth.old[j]=cloth.rest[j]
   for sub in 2:
    cloth.clock+=1./120.;cloth._integrate(1./120.,localv,inertia,1.)
   cloth._solve_dorsal_contacts()
   var envelope=1.-smoothstep(.91,1.,t)
   for j in [4,3,5,7,6,8]:
    var d=(cloth.pos[j]-cloth.rest[j])/scale*envelope*.78
    max_cloth=maxf(max_cloth,d.length())
    var bone=capes[j];var par=sk.get_bone_parent(bone);var want=base_cape[j]+chest_pose.basis*d
    sk.set_bone_pose_position(bone,sk.get_bone_global_pose(par).affine_inverse()*want);sk.force_update_all_bone_transforms()
  var q:Array=[];var tr:Array=[]
  for j in sk.get_bone_count():q.append(quat(sk.get_bone_pose_rotation(j)));tr.append(v3(sk.get_bone_pose_position(j)))
  var knee0:Array=[]
  for chain in legs:
   var x=sk.get_bone_global_pose(chain.x).origin;var y=sk.get_bone_global_pose(chain.y).origin;var z=sk.get_bone_global_pose(chain.z).origin;knee0.append(rad_to_deg((y-x).angle_to(z-y)))
  frames.append({"time":t,"q":q,"tr":tr,"old_q":old_q,"old_tr":old_t,"knee":knee0,"pelvis_dip":sag,"grip_error":sk.get_bone_global_pose(hand_chain.z).origin.distance_to(hand.origin)})
  if f%6==0:print(t," actual native knees ",knee0," dip ",sag," grip ",frames[-1].grip_error)
 var names:Array=[];for j in sk.get_bone_count():names.append(sk.get_bone_name(j))
 var file=FileAccess.open("res://heavy_bake_cloth_supported.json",FileAccess.WRITE);file.store_string(JSON.stringify({"names":names,"frames":frames}));file.close();print("heavy native template baked ",frames.size()," frames; actual pinned cloth max displacement ",max_cloth);quit()
