extends SceneTree
## Native direct source A/B skin and real production Pet/NPC. Tests source and isolated roles, not full world.
## Run: godot --headless --fixed-fps 60 --path . --script tests/belton_pelvis_qa.gd -- /path/to/preimage-35d4342.glb /path/to/refined.glb [source root for slug preloads]
## The exact original GLB preimage is necessary to compare deformations.
var checks:=0
var failed:=0
var keep:Array[Resource]=[]
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->void:
 checks+=1
 if ok: print("BELTON_PASS ",msg)
 else: failed+=1;push_error(msg)
func ticks(n:int)->void:
 for i in n: await physics_frame
func load_raw(path:String)->Node3D:
 var gltf:=GLTFDocument.new()
 var state:=GLTFState.new()
 if gltf.append_from_file(path,state)!=OK:return null
 return gltf.generate_scene(state) as Node3D
func mesh_of(n:Node)->MeshInstance3D:
 return n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
func sk_of(n:Node)->Skeleton3D:
 return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func actor_data(n:Node)->Dictionary:
 var mesh:=mesh_of(n)
 var sk:=sk_of(n)
 var ar:=mesh.mesh.surface_get_arrays(0)
 var vert:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
 var bones:PackedInt32Array=ar[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
 var ids:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
 var edges:Dictionary={}
 for i in range(0,ids.size(),3):
  for k in 3:
   var a:=ids[i+k];var b:=ids[i+(k+1)%3]
   var pair:=Vector2i(mini(a,b),maxi(a,b))
   if vert[a].distance_to(vert[b])>.008:edges[pair]=vert[a].distance_to(vert[b])
 return {"sk":sk,"mesh":mesh,"verts":vert,"bones":bones,"weights":weights,"width":bones.size()/vert.size(),"edges":edges}

func pose_verts(d:Dictionary)->PackedVector3Array:
 var sk:Skeleton3D=d.sk
 var skin:Skin=d.mesh.skin
 sk.force_update_all_bone_transforms()
 var tr:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b:=sk.find_bone(skin.get_bind_name(i))
  if b<0:b=skin.get_bind_bone(i)
  tr.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 var result:=PackedVector3Array();result.resize(d.verts.size())
 for i in result.size():
  var pp:=Vector3.ZERO
  for k in d.width:
   var wi:int=i*d.width+k;var w:float=d.weights[wi]
   if w>0:pp+=(tr[d.bones[wi]]*d.verts[i])*w
  result[i]=pp
 return result
func metric(d:Dictionary)->Vector2:
 var pv:=pose_verts(d)
 var peak:=0.;var count:=0.
 for e:Vector2i in d.edges:
  var rat:float=pv[e.x].distance_to(pv[e.y])/d.edges[e]
  peak=maxf(peak,rat)
  if rat>1.6:count+=1
 return Vector2(peak,count)
func validate(d:Dictionary)->void:
 var sk:Skeleton3D=d.sk
 sk.reset_bone_poses()
 var pv:=pose_verts(d)
 var err:=0.;var worst:=0.
 for i in pv.size():
  err=maxf(err,pv[i].distance_to(d.verts[i]))
  var sum:=0.
  for k in d.width:sum+=d.weights[i*d.width+k]
  worst=maxf(worst,absf(sum-1.))
 check(sk.get_bone_count()==26 and d.mesh.skin.get_bind_count()==26,"26 original native bind references")
 check(d.width==8,"eight-weight source imported")
 check(err<.00012 and worst<.001,"normalized native rest bind error %.7f weights %.8f"%[err,worst])
class Driver extends CharacterBody3D:
 var desire:=Vector3.ZERO
 var launch:=false
 func _physics_process(dt):
  if not is_on_floor():velocity.y-=30.*dt
  elif launch:velocity.y=7.;launch=false
  else:velocity.y=0.
  velocity.x=desire.x;velocity.z=desire.z
  move_and_slide()
func make_actor(path:String,z:float)->Array:
 var body=Driver.new();var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(.4,1.,.4);shape.shape=box;shape.position.y=.5;body.add_child(shape);root.add_child(body);body.position=Vector3(0,2,z)
 var m=load_raw(path);body.add_child(m)
 preload("res://scripts/visual/belton_secondary_spring.gd").attach(m,body)
 var sk:Skeleton3D=sk_of(m);var spring:SkeletonModifier3D=sk.get_node("BeltonSecondarySpring")
 spring.active=false
 return [body,m,spring,actor_data(m)]
func sample_actor(actor:Array,clip:String,f:float):
 var model:Node=actor[1];var sk:Skeleton3D=actor[3].sk
 var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0];sk.reset_bone_poses();ap.stop();ap.play(clip,0.0);ap.seek(ap.get_animation(clip).length*f,true);ap.pause();ap.advance(0.);sk.force_update_all_bone_transforms()
 actor[2]._process_modification_with_delta(1.0/60.0)
 sk.force_update_all_bone_transforms()
func run():
 var args:=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,1,100);c.shape=box;floor.add_child(c);root.add_child(floor)
 var a=make_actor(args[0],-2.);var b=make_actor(args[1],2.);var idle=make_actor(args[1],6.)
 check(a[2]!=b[2] and b[2]!=idle[2],"actual original production secondary spring instances independent")
 for i in 70:await physics_frame
 check(a[0].is_on_floor() and b[0].is_on_floor() and idle[0].is_on_floor(),"real native collision floor support")
 var peak=Vector2.ZERO;var total=Vector2.ZERO;var spring_peak:=0.;var idle_peak:=0.;var offdiff:=0.;var landed=false;var launched=false
 for i in 160:
  var speed=0. if i<12 or i>130 else 1.8 if i<48 else 5.2
  for actor in [a,b]:
   actor[0].desire=Vector3.RIGHT*speed
   if i==77:actor[0].launch=true
  await physics_frame
  var clip="air" if not a[0].is_on_floor() else "idle" if speed<.1 else "walk" if speed<3. else "run"
  if i>77 and not a[0].is_on_floor():launched=true
  if launched and a[0].is_on_floor():landed=true
  for actor in [a,b]:sample_actor(actor,clip,float(i%30)/30.)
  sample_actor(idle,"idle",float(i%30)/30.)
  spring_peak=maxf(spring_peak,b[2].offset.length());idle_peak=maxf(idle_peak,idle[2].offset.length());offdiff=maxf(offdiff,a[2].offset.distance_to(b[2].offset))
  if i%4==0:
   var aa=metric(a[3]);var bb=metric(b[3])
   peak.x=maxf(peak.x,aa.x);peak.y=maxf(peak.y,bb.x);total+=Vector2(aa.y,bb.y)
 print("ACTUAL SPRING MOVEMENT peak ",spring_peak," idle ",idle_peak," delta ",offdiff," edge peaks ",peak," summed ",total," launched ",launched," landed ",landed)
 check(spring_peak>.0001 and spring_peak<=.0351 and idle_peak<.003,"actual native spring follows movement without moving idle independent actor")
 check(offdiff<.00001,"source and candidate actual production spring trajectory identical")
 check(launched and landed and b[0].is_on_floor(),"native CharacterBody jump/landing with original actual spring")
 check(peak.y<=peak.x+.025 and total.y<=total.x,"actual combined clip/spring poses no increased severe deformation")
 print("BELTON SPRING SCOPED FINISH ",checks-failed,"/",checks," failures=",failed)
 quit(int(failed>0))
