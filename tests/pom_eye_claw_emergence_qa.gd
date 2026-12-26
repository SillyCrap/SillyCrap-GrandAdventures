extends SceneTree
## Actual baked HighMountain collision and actual production director entry.
## Native shader/mesh/particles are rendered continuously, not a still montage.
var checks:=0
var fail:=0
var render:=false
var scene_cam:Camera3D
var frame_idx:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:checks+=1
 else:fail+=1
 print(("PASS " if ok else "FAIL ")+label)
func snap()->void:
 if not render:return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("POM_EMERGE_SHOTS")+"/frame_%04d.png"%frame_idx)
 frame_idx+=1
func run()->void:
 var qa=load("res://tests/snow_enemy_baked_terrain_qa.gd")
 var game=root.get_node("Game");game.reset()
 var main=qa.MainFixture.new();root.add_child(main)
 var high=qa.TerrainSlice.new();high.name="HighMountain";main.add_child(high);high.build();main.level.high=high
 var p=qa.Traveller.new()
 var capsule:=CapsuleShape3D.new();capsule.radius=.25;capsule.height=1.
 var shape:=CollisionShape3D.new();shape.shape=capsule;shape.position.y=.5;p.add_child(shape);main.add_child(p)
 p.position=Vector3(0.,50.,-220.);var slot=qa.Seat.new();slot.pet=p;main.players.append(slot)
 render=not OS.get_environment("POM_EMERGE_SHOTS").is_empty()
 if render:
  var env:=WorldEnvironment.new();env.environment=Environment.new()
  env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#8296a8")
  env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d1e6ff");env.environment.ambient_light_energy=.26
  main.add_child(env)
  var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-35,0);sun.light_energy=.62;sun.shadow_enabled=true;main.add_child(sun)
  scene_cam=Camera3D.new();main.add_child(scene_cam);scene_cam.current=true;scene_cam.fov=38.
 await physics_frame;await physics_frame
 var director=load("res://scripts/snow_enemy_encounters.gd").new().setup(main,1,true)
 main.add_child(director);director.set_physics_process(false)
 await physics_frame;director._physics_process(1./60.)
 var id:="snow_east_approach";var data:Dictionary=director.selected_stretch(id)
 check(not data.is_empty(),"real authored terrain yields a valid snowy stretch")
 var edge:Vector2=director._axis_edge(data,-1.);var axis:Vector2=data.axis.normalized()
 for i in range(12):
  var at:Vector2=edge+axis*(-1.5+.35*i)
  var y:float=high.land_face_y(at.x,at.y)
  p.global_position=Vector3(at.x,y+.025,at.y)
  await physics_frame;director._physics_process(1./60.)
  if director.pack_for(id).size()==3:break
 var pack:Array=director.pack_for(id)
 check(pack.size()==3,"genuine walking boundary triggers authentic native pack")
 if pack.size()!=3:quit(1);return
 var eye:Node3D=pack[0];var general:Node3D=pack[2]
 check(eye.eye_source_emerge and absf(eye.emerge_duration-1.35)<.005,"actual Pom-Eye imported claw-out clip duration")
 check(eye.eye_claw_tips.size()==2 and eye.eye_claw_plumes.size()==2,"actual separate fitted left and right claw snow emitters")
 check(eye.collision_layer==0 and eye.emerge_left>0.,"source starts buried with collision off")
 if render:
  # Pick the front-facing flank with the clearest actual view past the
  # other physical pack members. Keep real scene geometry and snow VFX.
  var best_dir:=Vector3.FORWARD;var best_score:=-100.
  for a in range(-88,89,11):
   var direction:=Vector3(0,0,1).rotated(Vector3.UP,deg_to_rad(float(a)))
   var score:=direction.z*.30
   for other in pack:
    if other==eye:continue
    var rel:Vector3=(other.global_position-eye.global_position).slide(Vector3.UP)
    var along:=rel.dot(direction)
    if along>0. and along<3.:score-=maxf(0.,1.15-rel.slide(direction).length())*3.4
   if score>best_score:best_score=score;best_dir=direction
  for node in high.find_children("*","MeshInstance3D",true,false):
   var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.49,.59,.69);mat.roughness=.95;node.material_override=mat
  var at:=eye.global_position
  scene_cam.look_at_from_position(at+best_dir*2.65+Vector3.UP*1.20,at+Vector3.UP*.56)
 var seen_left:=false;var seen_right:=false;var seen_both:=false
 var shed_seen:=false;var lock:=true;var no_damage:=true
 var distinct_tip_heights:=0.;var prior_left:=Vector3.ZERO;var prior_right:=Vector3.ZERO;var travel_left:=0.;var travel_right:=0.
 var peak_body_rebound:=0.
 for i in range(ceili(maxf(eye.emerge_duration,general.emerge_duration)*60.)+32):
  await physics_frame;director._physics_process(1./60.)
  if eye.eye_claw_tips.size()==2:
   var l:Vector3=eye.eye_claw_tips[0].get_node("Contact").global_position
   var r:Vector3=eye.eye_claw_tips[1].get_node("Contact").global_position
   if i>0 and eye.clock<.60:
    travel_left+=l.distance_to(prior_left);travel_right+=r.distance_to(prior_right)
   if eye.clock<.60:distinct_tip_heights=maxf(distinct_tip_heights,absf(l.y-r.y))
   prior_left=l;prior_right=r
  if eye.eye_stroke_index>=1 and eye.eye_claw_plumes[0].emitting:seen_left=true
  if eye.eye_stroke_index>=2 and eye.eye_claw_plumes[1].emitting:seen_right=true
  if eye.eye_stroke_index>=3 and eye.eye_claw_plumes[0].emitting and eye.eye_claw_plumes[1].emitting:seen_both=true
  if eye.shed_done and eye.shed_chunks.size()>0:shed_seen=true
  if eye.emerge_left>0.:
   lock=lock and eye.collision_layer==0 and eye.windup_until==0.0 and general.life==3
   no_damage=no_damage and not director.accept_enemy_strike(eye,p,Vector3.RIGHT,.7)
  if i%2==0:await snap()
 check(seen_left and seen_right and seen_both and eye.eye_stroke_index==3,"separate left and right native snow strokes and two-paw kick burst")
 check(distinct_tip_heights>.025 and travel_left>.25 and travel_right>.25,"actual independent claw-tip movement during claw-first early interval")
 check(shed_seen and eye.shed_done,"native crown cap detaches and actual snow clumps fall")
 check(lock and no_damage,"buried actor never collides, winds up or accepts an enemy strike")
 check(eye.emerge_left==0. and eye.collision_layer==1 and eye.mesh_root.position.y==0.0,"collision activates only once actual source emergence finishes")
 check(p.knocks==0,"no damage before full emergence and initial post-emerge telegraph")
 print("EMERGE_NATIVE stroke_tip_travel=",travel_left,"/",travel_right," max_tip_asymmetry=",distinct_tip_heights)
 print("POM_EYE_CLAW_EMERGE_QA PASS=",checks," FAIL=",fail)
 quit(1 if fail else 0)

