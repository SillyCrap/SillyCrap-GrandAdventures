extends Node3D
## Private cinematic-only source art. No combat actor, pickup, wallet or checkpoint mutation.
const BEAT:="early_cave_theft"
const MASK:=1<<18
const BEAR:="res://assets/models/folk/bear.glb"
const QUEEN:="res://assets/models/folk/queenbee.glb"
const POT:="res://assets/models/props/honey_jar.glb"
const RUN_START:=1.85
const SPEED:=5.1
const HOME:=Vector3(-181.,-58.5,-204.)
const ROUTE_XZ:=[Vector2(-185.8,-210.6),Vector2(-185.7,-207.5),Vector2(-182.,-207.5),Vector2(-180.6,-206.2),Vector2(-179.8,-205.1),Vector2(-179.8,-185.8),Vector2(-179.8,-182.4),Vector2(-179.8,-180.),Vector2(-181.6,-176.5),Vector2(-181.9,-175.)]
var points:=PackedVector3Array()
var lengths:=PackedFloat32Array()
var total:=0.
var finish:=0.
var hero_at:=Vector3.ZERO
var throne_at:=Vector3.ZERO
var pot_at:=Vector3.ZERO
var bear:Node3D
var queen:Node3D
var pot:Node3D
var anim:AnimationPlayer
var queen_anim:AnimationPlayer
var skeleton:Skeleton3D
var hand:=-1
var fog:MeshInstance3D
var fog_mat:ShaderMaterial
var last_clip:=""
var camera_poses:Array[Transform3D]=[]
var fovs:=PackedFloat32Array()
var camera_blend:Array[bool]=[]
var last_sample:=0.
var concealed:=false

static func ground(space:PhysicsDirectSpaceState3D, p:Vector2, expected:float, exclude:Array[RID]=[])->Dictionary:
 return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,expected+2.3,p.y),Vector3(p.x,expected-3.,p.y),1,exclude))

## Survey exactly the existing bridge/turtle/tunnel, with sampled support and body/roof clearance.
func survey(world:Node3D,hero:Node3D,throne:Node3D)->bool:
 hero_at=hero.global_position
 throne_at=throne.global_position
 pot_at=throne.global_transform*Vector3(.0,1.02,.20)
 var space:=world.get_world_3d().direct_space_state
 var excludes:Array[RID]=[]
 if hero is CollisionObject3D:excludes.append(hero.get_rid())
 for n in world.get_tree().get_nodes_in_group("pet"):
  if n is CollisionObject3D and not excludes.has(n.get_rid()):excludes.append(n.get_rid())
 var h:=-50.2
 var route:Array=ROUTE_XZ.slice(0,6)
 # Actual arriving hero may stand a little left or right. Keep the Bear
 # on the surveyed opposite shoulder, not through the player's silhouette.
 var pass_x:=clampf(hero_at.x+(2.2 if hero_at.x<=-181. else -2.2),-184.,-177.9)
 var pass_start:=clampf(hero_at.z-2.0,-184.4,-177.5)
 var pass_end:=clampf(hero_at.z+1.3,pass_start+.55,-175.5)
 route.append(Vector2(pass_x,pass_start));route.append(Vector2(pass_x,pass_end));route.append(ROUTE_XZ[-1])
 for i in route.size()-1:
  var a:Vector2=route[i];var b:Vector2=route[i+1]
  var count:=ceili(a.distance_to(b)/.42)
  for j in range(count+(1 if i==route.size()-2 else 0)):
   var xz:=a.lerp(b,float(j)/count)
   var hit:=ground(space,xz,h,excludes)
   if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y<.72 or absf(hit.position.y-h)>.75:
    print("EARLY CAVE unsafe path ",xz," prior=",h," hit=",hit);return false
   var at:Vector3=hit.position+Vector3.UP*.035
   h=hit.position.y
   # Clear tall torso and head, not the soles or intentionally narrow bridge rails.
   var shape:=CapsuleShape3D.new();shape.radius=.43;shape.height=2.1
   var check:=PhysicsShapeQueryParameters3D.new();check.shape=shape;check.collision_mask=1;check.exclude=excludes
   check.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*1.65)
   if not space.intersect_shape(check,1).is_empty():
    print("EARLY CAVE torso blocked ",at," by ",space.intersect_shape(check,1));return false
   if not points.is_empty():total+=points[-1].distance_to(at)
   points.append(at);lengths.append(total)
 if total<30. or total>65.:return false
 finish=RUN_START+total/SPEED+1.05
 # Every shot is preflighted against exact collision; sampling all positions
 # avoids a sprint lens being pushed into the roof. Never force a blocked shot.
 var steps:=ceili(finish*15.)
 for i in steps+1:
  var t:=minf(finish,float(i)/15.)
  var info:=camera_candidate(space,t,excludes)
  if info.is_empty():print("EARLY CAVE lens blocked t=",t," at=",path_at(t));return false
  var safe_blend:=false
  if not camera_poses.is_empty() and t>RUN_START+.07:
   var prior:Transform3D=camera_poses[-1]
   var next:Transform3D=info.pose
   if prior.origin.distance_to(next.origin)<1.05 and prior.basis.get_rotation_quaternion().angle_to(next.basis.get_rotation_quaternion())<.30:
    var sphere:=SphereShape3D.new();sphere.radius=.26
    var sweep:=PhysicsShapeQueryParameters3D.new();sweep.shape=sphere;sweep.collision_mask=1;sweep.exclude=excludes;sweep.transform=Transform3D(Basis.IDENTITY,prior.origin);sweep.motion=next.origin-prior.origin
    var hit:=space.cast_motion(sweep)
    var mid:=prior.origin.lerp(next.origin,.5)
    var ray:=PhysicsRayQueryParameters3D.create(mid,path_at(t-1./30.)+Vector3.UP*1.55,1,excludes)
    safe_blend=hit.size()==2 and hit[0]>.999 and space.intersect_ray(ray).is_empty()
  camera_poses.append(info.pose);fovs.append(info.fov);camera_blend.append(safe_blend)
 return true

func path_at(t:float)->Vector3:
 var dist:=clampf((t-RUN_START)*SPEED,0.,total)
 for i in range(1,lengths.size()):
  if lengths[i]>=dist:
   return points[i-1].lerp(points[i],(dist-lengths[i-1])/maxf(.001,lengths[i]-lengths[i-1]))
 return points[-1]

func camera_candidate(space:PhysicsDirectSpaceState3D,t:float,exclude:Array[RID])->Dictionary:
 var at:=path_at(t)
 var focus:=at+Vector3.UP*1.6
 var bases:Array[Vector3]=[]
 var fov:=55.
 if t<RUN_START:
  focus=(at+Vector3.UP*1.35).lerp(pot_at,.45)
  bases=[Vector3(-2.5,1.2,3.),Vector3(2.,1.4,3.2),Vector3(-3.,1.5,1.2),Vector3(2.8,1.,-1.2)]
 else:
  var toward:Vector3=(path_at(t+.18)-path_at(t-.18)).slide(Vector3.UP).normalized()
  if toward.length_squared()<.2:toward=Vector3.BACK
  var side:=toward.cross(Vector3.UP)
  if absf(at.z-hero_at.z)<2.5:
   # Establish both the escaping Bear and the real player's viewpoint.
   focus=focus.lerp(hero_at+Vector3.UP*.8,.40);fov=68.
  bases=[side*3.+toward*2.2+Vector3.UP*1.4,-side*3.+toward*2.2+Vector3.UP*1.4,side*2.1-toward*2.7+Vector3.UP*1.2,-side*2.1-toward*2.7+Vector3.UP*1.2,toward*4.+Vector3.UP*1.1,-toward*4.+Vector3.UP*1.1]
 if t>RUN_START+.1 and not camera_poses.is_empty():
  var prior_eye:Vector3=camera_poses[-1].origin
  bases.sort_custom(func(a,b):return (focus+a).distance_squared_to(prior_eye)<(focus+b).distance_squared_to(prior_eye))
 var sphere:=SphereShape3D.new();sphere.radius=.26
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=sphere;q.collision_mask=1;q.exclude=exclude
 for offset in bases:
  var eye:=focus+offset
  q.transform=Transform3D(Basis.IDENTITY,eye)
  if not space.intersect_shape(q,1).is_empty():continue
  var ray:=PhysicsRayQueryParameters3D.create(eye,at+Vector3.UP*1.55,1,exclude);ray.hit_from_inside=true
  if not space.intersect_ray(ray).is_empty():continue
  ray.to=focus
  if not space.intersect_ray(ray).is_empty():continue
  if t>=RUN_START and absf(at.z-hero_at.z)<2.5:
   var h:=hero_at+Vector3.UP*.8
   ray.to=h
   if not space.intersect_ray(ray).is_empty():continue
   if (h-eye).normalized().dot((focus-eye).normalized())<cos(deg_to_rad(fov*.42)):continue
  if t<RUN_START:
   ray.to=pot_at+Vector3.UP*.18
   if not space.intersect_ray(ray).is_empty():continue
  return {"pose":Transform3D(Basis.looking_at(focus-eye),eye),"fov":fov}
 return {}

func packet()->Array:return [points,hero_at,throne_at,pot_at,total,finish]
func accept_packet(row:Array)->bool:
 if row.size()!=6 or not row[0] is PackedVector3Array:return false
 if row[0].size()<40 or row[0].size()>230:return false
 if not row[1] is Vector3 or not row[2] is Vector3 or not row[3] is Vector3:return false
 if not row[1].is_finite() or not row[2].is_finite() or not row[3].is_finite() or row[2].distance_to(HOME)>25.:return false
 points=row[0];hero_at=row[1];throne_at=row[2];pot_at=row[3]
 for i in points.size():
  if not points[i].is_finite() or points[i].distance_to(HOME)>50.:return false
  if i>0:total+=points[i-1].distance_to(points[i])
  lengths.append(total)
 finish=RUN_START+total/SPEED+1.05
 if total<30. or total>65. or absf(float(row[5])-finish)>.02:return false
 return true

func _private(n:Node)->void:
 for g in n.find_children("*","GeometryInstance3D",true,false):
  g.layers=MASK;g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mount()->bool:
 for path in [BEAR,QUEEN,POT]:
  if not ResourceLoader.exists(path):return false
 bear=(load(BEAR) as PackedScene).instantiate();bear.name="EarlyTheftBear";bear.scale=Vector3.ONE*3.;add_child(bear)
 queen=(load(QUEEN) as PackedScene).instantiate();queen.name="EarlyTheftQueen";queen.scale=Vector3.ONE*.38;add_child(queen)
 pot=(load(POT) as PackedScene).instantiate();pot.name="EarlyTheftStoryPot";pot.scale=Vector3.ONE*.62;add_child(pot)
 for n in [bear,queen,pot]:_private(n)
 anim=bear.find_children("*","AnimationPlayer",true,false)[0];queen_anim=queen.find_children("*","AnimationPlayer",true,false)[0]
 skeleton=bear.find_children("*","Skeleton3D",true,false)[0]
 if not is_instance_valid(anim) or not is_instance_valid(skeleton):return false
 if not preload("res://scripts/visual/bear_boxing_motion.gd").apply(anim,skeleton,"bear"):return false
 for key in ["hand.R","hand_R","wrist.R","wrist_R","forearm.R","forearm_R"]:
  var index:=skeleton.find_bone(key)
  if index>=0:hand=index;break
 if hand<0:return false
 queen.global_position=throne_at+Vector3(1.0,1.2,.4)
 if is_instance_valid(queen_anim) and queen_anim.has_animation("idle"):queen_anim.play("idle")
 var worry:Vector3=points[0]-queen.global_position;queen.rotation.y=atan2(worry.x,worry.z)
 for child in queen.find_children("*","Skeleton3D",true,false):
  if child.find_bone("QueenJaw")>=0:
   var expression=load("res://scripts/story/opening_queen_expression.gd").new();child.add_child(expression);expression.cue("[alarm buzz]",1.2,"plea");break
 var light:=OmniLight3D.new();light.light_cull_mask=MASK;light.light_color=Color(1.,.82,.56);light.light_energy=2.4;light.omni_range=8.;bear.add_child(light);light.position=Vector3(0,.7,.6)
 var qlight:=OmniLight3D.new();qlight.light_cull_mask=MASK;qlight.light_color=Color(1.,.83,.6);qlight.light_energy=1.8;qlight.omni_range=5.;queen.add_child(qlight);qlight.position=Vector3(0,3,3)
 fog=MeshInstance3D.new();fog.mesh=load("res://scripts/world/fun_clouds.gd")._plainer("heap_2",1500)
 if fog.mesh==null:return false
 fog_mat=load("res://scripts/sky_clouds.gd")._puff_material();fog_mat.set_shader_parameter("gloom",.38);fog_mat.set_shader_parameter("opacity",0.)
 fog.material_override=fog_mat;fog.layers=MASK;fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(fog)
 var bounds:=fog.mesh.get_aabb();fog.scale=Vector3(5.5,4.5,6.)/bounds.size.max(Vector3.ONE*.01);fog.global_position=points[-1]+Vector3.UP*1.7-bounds.get_center()*fog.scale
 sample(0.)
 return true

func sample(t:float)->void:
 last_sample=t
 var at:=path_at(t)
 var toward:Vector3=(path_at(t+.25)-path_at(maxf(RUN_START,t-.25))).slide(Vector3.UP)
 if t<RUN_START:
  var grab_dir:Vector3=(pot_at-at).slide(Vector3.UP)
  var run_dir:Vector3=(path_at(RUN_START+.25)-at).slide(Vector3.UP)
  bear.rotation.y=lerp_angle(atan2(grab_dir.x,grab_dir.z),atan2(run_dir.x,run_dir.z),smoothstep(1.10,RUN_START,t))
 elif toward.length_squared()>.01:bear.rotation.y=atan2(toward.x,toward.z)
 bear.global_position=at
 var clip:="bear_boxing_guard" if t<.45 else ("bear_boxing_jab" if t<1.1 else ("bear_boxing_guard" if t<RUN_START else "bear_boxing_shuffle"))
 if clip!=last_clip:
  last_clip=clip;anim.play(clip,.08);anim.speed_scale=1.65 if t>=RUN_START else 1.
 # Real anatomical grip target, continuous pickup rather than reparent pop.
 var grip:Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(hand)).origin
 var held:=grip+Vector3.DOWN*.20
 pot.global_position=pot_at.lerp(held,smoothstep(.62,1.1,t))
 var run_end:=RUN_START+total/SPEED
 var fog_alpha:=smoothstep(run_end-1.25,run_end-.25,t)*(1.-smoothstep(run_end+.4,finish,t))
 fog_mat.set_shader_parameter("opacity",fog_alpha)
 if t>=run_end-.12:
  concealed=true;bear.hide();pot.hide()
 else:bear.show();pot.show()

func pose_at(t:float)->Transform3D:
 # Follow with subframe interpolation only when the actual camera sphere
 # sweep and midpoint sightline passed; otherwise make a deliberate cut.
 var base:=clampi(floori(t*15.),0,camera_poses.size()-1)
 var next:=mini(base+1,camera_poses.size()-1)
 if base!=next and camera_blend[next]:return camera_poses[base].interpolate_with(camera_poses[next],clampf(t*15.-base,0.,1.))
 return camera_poses[base]
func fov_at(t:float)->float:
 var base:=clampi(floori(t*15.),0,fovs.size()-1);var next:=mini(base+1,fovs.size()-1)
 return lerpf(fovs[base],fovs[next],clampf(t*15.-base,0.,1.)) if base!=next and camera_blend[next] else fovs[base]
