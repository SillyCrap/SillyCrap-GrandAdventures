extends SceneTree
const ACTOR=preload("res://scripts/snow_enemy.gd")
const ROOT="res://assets/models/folk/snow_enemies/general_pom_kai/"
var passes:=0
var failures:=0
var shot:=0
var show:=false
class DirectorFixture:
 extends Node3D
 var target:Node3D
 var strikes:=0
 func _playing():return true
 func closest_target(_zone,_at):return target
 func safe_movement(_member,_motion):return true
 func accept_enemy_strike(_member,_target,_direction,_force):strikes+=1
func check(ok:bool,label:String)->void:
 if ok:passes+=1
 else:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize():run.call_deferred()
func mats(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
 var out:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  out.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 return out
func key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func find_pt(p:Vector3,grid:Dictionary,v:PackedVector3Array)->int:
 var k=key(p);var best=-1;var dist=1.0
 for x in range(-1,2):
  for y in range(-1,2):
   for z in range(-1,2):
    var q=k+Vector3i(x,y,z)
    if grid.has(q):
     for i in grid[q]:
      var d=v[i].distance_squared_to(p)
      if d<dist:dist=d;best=i
 return best if dist<.0000000025 else -1
func vert(i:int,v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,mm:Array[Transform3D],stride:int)->Vector3:
 var p=Vector3.ZERO
 for k in stride:
  if w[i*stride+k]>.0000001:p+=(mm[j[i*stride+k]]*v[i])*w[i*stride+k]
 return p
func capture()->void:
 if not show:return
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://emergence_frames/frame_%04d.png"%shot)
 shot+=1
func run():
 show="render" in OS.get_cmdline_user_args()
 if show:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#283f58");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.55;root.add_child(env)
  var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-35,0);sun.light_energy=1.10;sun.shadow_enabled=true;root.add_child(sun)
  var floor_node:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(10,10);floor_node.mesh=plane
  var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.84,.91,.96);mat.roughness=.92;floor_node.material_override=mat;root.add_child(floor_node)
  var camera:=Camera3D.new();root.add_child(camera);camera.position=Vector3(2.25,1.30,4.3);camera.look_at(Vector3(0,.8,0));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.65;camera.current=true
 # Production CharacterBody3D needs real floor collision when manually stepped.
 var ground:=StaticBody3D.new();ground.collision_layer=1;ground.collision_mask=0;root.add_child(ground)
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(10,1,10);shape.shape=box;shape.position.y=-.5;ground.add_child(shape)
 var c=DirectorFixture.new();root.add_child(c)
 var target=Node3D.new();root.add_child(target);target.position=Vector3(0,0,.66);c.target=target
 var e=ACTOR.new().build(c,"test",Vector3.ZERO,true,1);c.add_child(e);e.set_physics_process(false)
 var ap=e.anim;ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var sk=e.mesh_root.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var mi=e.mesh_root.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var v:PackedVector3Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES];var stride=w.size()/v.size()
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"general_pom_kai_motion_contact.json")) as Dictionary
 var grid:Dictionary={}
 for i in v.size():
  var k=key(v[i]);if not grid.has(k):grid[k]=[]
  grid[k].append(i)
 var claw:=PackedInt32Array()
 for point in fix.free_claw_points:
  var i=find_pt(Vector3(point[0],point[1],point[2]),grid,v)
  if i>=0:claw.append(i)
 check(claw.size()==fix.free_claw_points.size() and sk.get_bone_count()==67,"actual native 67-control claw marker mapping")
 check(ap.current_animation=="emerge" and absf(e.emerge_left-1.5)<.002 and e.collision_layer==0,"actual Commander starts imported 1.50 s emergence dormant collision")
 var early_collision=false;var early_attack=false;var claw_peek=false;var claw_above_frames=0;var max_claw_forward=-100.0;var min_claw_forward=100.0;var shed_time=-1.0
 var prev_shed=false
 for f in range(46):
  var t=float(f)/30.
  if f>0:e._physics_process(1./30.);ap.advance(1./30.)
  sk.force_update_all_bone_transforms();var mm=mats(sk,mi.skin);var center=Vector3.ZERO;var highest=-100.0
  for i in claw:
   var point=mi.global_transform*vert(i,v,w,j,mm,stride);center+=point;highest=maxf(highest,point.y)
  center/=claw.size()
  if f<45:
   early_collision=early_collision or e.collision_layer!=0
   early_attack=early_attack or c.strikes!=0
   if highest>.035 and e.mesh_root.position.y<-.25:
    claw_peek=true;claw_above_frames+=1;max_claw_forward=maxf(max_claw_forward,center.z);min_claw_forward=minf(min_claw_forward,center.z)
  if e.shed_done and not prev_shed:shed_time=t
  prev_shed=e.shed_done
  print("RISE ",f," root=",e.mesh_root.position.y," claw_high=",highest," claw=",center," cap_shed=",e.shed_done)
  await capture()
 if e.emerge_left>0:e._physics_process(.016);ap.advance(.016)
 check(not early_collision and not early_attack,"no early collision or strike throughout actual rise")
 check(claw_peek and claw_above_frames>=3,"actual free claw visibly reaches above snow while model still buried "+str(claw_above_frames)+" frames")
 check(max_claw_forward-min_claw_forward>.025,"actual claw above snow reaches and pulls forward/back "+str(max_claw_forward-min_claw_forward))
 check(shed_time>1.21 and shed_time<1.30,"existing crown shed at remaining .25s "+str(shed_time))
 check(e.emerge_left==0 and e.collision_layer==1 and absf(e.mesh_root.position.y)<.002 and ap.current_animation=="idle","actual collision/idle only activate at import-duration completion")
 # Actual existing attack and life behavior; source root is visual only.
 await physics_frame;await physics_frame
 e.clock=maxf(e.ready_at+0.01,2.1);e._physics_process(.016);ap.advance(.016)
 check(ap.current_animation=="attack" and absf(e.windup_until-e.clock-.74)<.002,"existing .74 Commander strike marker, no added attack authority")
 for f in range(1,31):
  await physics_frame;e._physics_process(1./30.);ap.advance(1./30.);await capture()
 check(c.strikes==1,"single actual strike, unchanged damage timing "+str(c.strikes)+" actor height "+str(e.position.y))
 var source=Node3D.new();root.add_child(source)
 check(e.take_ram(source,Vector3.FORWARD,1) and e.life==2 and ap.current_animation=="hit","existing hit with unchanged life")
 for f in range(18):ap.advance(1./30.);await capture()
 check(e.take_ram(source,Vector3.FORWARD,2) and e.take_ram(source,Vector3.FORWARD,3) and e.life==0 and ap.current_animation=="defeated","existing three-ram defeat")
 for f in range(24):ap.advance(1./30.);await capture()
 print("GENERAL_ACTUAL_EMERGENCE_QA PASS=",passes," FAIL=",failures," rendered=",shot)
 quit(1 if failures else 0)
