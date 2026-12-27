extends SceneTree
## Real scoped authored lower world, real controllers and actual DevCheats;
## not a full streamed Main adventure. No terrain/model editing.
class Cam extends RefCounted:
 func follow(_p):pass
 func snap():pass
class Seat extends RefCounted:
 var slot:=1
 var pet
 var cam:=Cam.new()
 var remote:=false
 var leaving:=false
class MainScope extends Node3D:
 var players:Array=[]
 var guest:=false
 var net
 var state:=1
 var in_cutscene:=false
 var level
 var exploration_map
 var messages:Array=[]
 func player(slot:int):
  for p in players:
   if p.slot==slot:return p
  return null
 func all_pets():return players.map(func(s):return s.pet)
 func menu_for(_slot:int):return null
 func is_playing()->bool:return true
 func impact(_at:Vector3,_f:float):pass
 func _flash(msg:String):messages.append(msg)
var main:MainScope
var survey
var plan
var dev
var game
var good:=0
var bad:=0
var rendered:=false
func _initialize():
 create_timer(420.).timeout.connect(quit.bind(2));run.call_deferred()
func check(ok:bool,description:String)->bool:
 good+=int(ok);bad+=int(not ok)
 print("NIU RIFT ","PASS " if ok else "FAIL ",description)
 return ok
func make_pet(who:String,at:Vector3):
 var p=load("res://scripts/pet.gd").new()
 p.setup(who,"p1_");p.controlled=true;p.forced={"move":Vector3.ZERO}
 main.add_child(p);p.global_position=at;p.velocity=Vector3.ZERO
 var seat:=Seat.new();seat.pet=p;main.players=[seat]
 return p
func snapshot()->Dictionary:
 var cp=[]
 for slot in range(1,6):cp.append(game.checkpoint_for(slot))
 return {"wallet":game.wallet_save(),"tarot":game.tarot_save(),"checkpoint":cp,"pads":game._checkpoint_site_pads.duplicate(true)}
func await_floor(p)->bool:
 # External fixture starts/real dev travel must first publish new physics transform.
 for j in 12:await physics_frame
 for i in 120:
  if p.is_on_floor():return true
  await physics_frame
 return p.is_on_floor()
func go(p,at:Vector3,near:=.23)->bool:
 var stuck:=0
 var best:=INF
 for i in 1500:
  var gap:Vector3=(at-p.global_position).slide(Vector3.UP)
  if gap.length()<near:
   p.forced={"move":Vector3.ZERO}
   for j in 6:await physics_frame
   return p.global_position.distance_to(at)<1.1 or absf(at.y-p.global_position.y)<.9
  if gap.length()<best-.015:best=gap.length();stuck=0
  else:stuck+=1
  if stuck>100:
   print("NIU RIFT stuck ",p.global_position," → ",at)
   return false
  p.forced={"move":gap.normalized()*.55}
  await physics_frame
 return false
func press_b(p)->void:
 p.forced={"move":Vector3.ZERO,"interact":true}
 await physics_frame;await physics_frame;await process_frame
 p.forced={"move":Vector3.ZERO}
func settled(p)->void:
 p.forced={"move":Vector3.ZERO}
 for i in 18:await physics_frame

func run():
 seed(42);game=root.get_node("Game")
 survey=load("res://scripts/world/niu_hu_site_survey.gd")
 plan=load("res://scripts/dev_niu_hu_site_preview.gd")
 dev=load("res://scripts/dev_cheats.gd")
 main=MainScope.new();main.name="Main";root.add_child(main);current_scene=main
 var lv=load("res://scripts/level.gd").new();lv.name="SurveyLevel";main.level=lv;main.add_child(lv)
 main.exploration_map=load("res://scripts/exploration_map.gd").new()
 var started=Time.get_ticks_msec()
 lv._build_base_paths();lv._build_terrain({});lv._build_lantern({})
 print("NIU RIFT authored town ",Time.get_ticks_msec()-started)
 lv._build_river();lv._build_farm({});lv._build_lower_approaches({});lv._build_valley({});lv._build_hollow();lv._details();lv._trees()
 print("NIU RIFT authored lower world ",Time.get_ticks_msec()-started)
 for n in lv.find_children("*","Node",true,false):
  n.set_process(false);n.set_physics_process(false)
 for i in 6:await physics_frame
 await load("res://scripts/upper_route_checkpoints.gd").install(lv,["lantern_town"])
 var fit:Dictionary=plan.inspect_gate(lv,main.exploration_map)
 if not check(not fit.is_empty() and fit.prototype_entrance and not fit.portal_ready and not fit.capture_ready,"native site fits separately surveyed frame, two foundations and tall aperture"):
  finish();return
 print("NIU RIFT entrance fit ",fit)
 var ret:Dictionary=survey.inspect_return(lv,main.exploration_map)
 check(ret.return_ready,"existing five public pads physically clear (no new pads)")
 game.add_gold(5,1);game.add_honey(1,2);game.award_tarot(1,1)
 # Keep actual campaign checkpoint data in the fixture; any test write is isolated.
 var p=make_pet("stiffles",ret.pads[0])
 await await_floor(p)
 check(not dev.available(main,1) and dev.run_code(main,1,"NIUSITE").contains("opt-in"),"normal game creates no entrance or actor")
 check(dev.opt_in(main,1),"existing owner developer opt-in")
 check(dev.run_code(main,1,"NIUSITE").contains("Go to"),"old public spawn itself cannot open rift remotely")
 var s=main.get_node(dev.SESSION_NAME)
 check(not is_instance_valid(s.niu_gate) and not s.has_visitors(),"wrong-place request leaves no live practice")
 var site:Vector3=fit.at
 # Fixture start at actual resident approach; the remainder is the real
 # Pet's native input, collisions and gravity, not repositioning.
 var approach:Vector3=survey.floor_at(lv,Vector2(site.x+3.7,site.z),site.y).position
 p.global_position=approach+Vector3.UP*.45;p.velocity=Vector3.ZERO
 await await_floor(p)
 var before:=snapshot()
 if not await rehearse(p,fit,true):
  finish();return
 check(snapshot()==before,"Stiffles full visit leaves all campaign cards, wallets, exact pads and checkpoints identical")
 # Same owner changes hero in fixture only; each actual native player gets
 # their own uninterrupted rehearsal, no scene/rig alteration.
 p.queue_free();main.players.clear();await process_frame
 p=make_pet("larry",approach+Vector3.UP*.45);await await_floor(p)
 if not await rehearse(p,fit,false):
  finish();return
 check(snapshot()==before,"Larry visit also leaves all campaign state identical")
 check(not s.has_visitors() and not is_instance_valid(s.niu_gate) and not p.has_meta("dev_encounter_practice"),"no remaining gate, chamber, practice/save guard")
 check(main.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture actors survive either return")
 main.guest=true
 check(dev.run_code(main,1,"NIUSITE").contains("offline"),"guest cannot arm location rehearsal")
 main.guest=false
 # Explicitly arm and master-disable without entering.
 check(await go(p,approach), "walk back to clean staging approach before re-arming")
 check(dev.run_code(main,1,"NIUSITE").contains("ready"),"prepare same entrance for cleanup negative case")
 check(dev.disable_all(main,1).contains("disabled") and not s.has_visitors() and not is_instance_valid(s.niu_gate),"master disable destroys transient entrance and releases save guard")
 finish()

func rehearse(p,fit:Dictionary,full:bool)->bool:
 var s=main.get_node(dev.SESSION_NAME)
 var response:String=dev.run_code(main,1,"NIUSITE")
 if not check(response.contains("ready"),p.who+" explicit developer code builds only local entrance: "+response):return false
 var gate=s.niu_gate
 check(is_instance_valid(gate) and gate.mode=="entrance" and gate.global_position.is_equal_approx(fit.at),p.who+" real seated entrance at native nominated shoulder")
 check(gate.wall_nodes.size()==3 and gate.wall_nodes.all(func(n):return n.collision_layer==1),p.who+" actual two solid piers and lintel")
 check(not load("res://scripts/save_game.gd").save(main,"user://niu-site-guard-test.json") and not FileAccess.file_exists("user://niu-site-guard-test.json"),"actual SaveGame refuses armed rehearsal")
 var front:Vector3=fit.at+Vector3(1.15,0,0)
 var rear:Vector3=fit.at+Vector3(-.80,0,0)
 front.y=survey.floor_at(main.level,Vector2(front.x,front.z),fit.at.y).position.y
 rear.y=survey.floor_at(main.level,Vector2(rear.x,rear.z),fit.at.y).position.y
 if not check(await go(p,front),p.who+" walks to native aperture from the actual shoulder"):return false
 if full:
  check(await go(p,rear),p.who+" actual body passes between seated solid frame piers")
  await press_b(p)
  check(not dev.practice_active(main,1),"rear-facing B cannot transition")
  if not check(await go(p,front),p.who+" returns to entrance front through same frame"):return false
 if not check(gate.in_front() and p.is_on_floor(),p.who+" authentic standing front interaction reach"):return false
 var old_position:Vector3=p.global_position
 await press_b(p)
 for i in 45:
  if dev.practice_active(main,1):break
  await physics_frame
 if not check(dev.practice_active(main,1),p.who+" real B opens isolated rehearsal"):return false
 var row:Dictionary=s.practice_visits[1]
 var arena:Node3D=row.arena
 var actor=row.arena.actor
 var exit:Node3D=arena.get_node("DevNiuHuRiftExit")
 check(row.style=="niu_site" and row.identifier=="niu_hu_crushing_chasm" and actor.row.id==row.identifier and row.mode=="beast",p.who+" actual separate capture source, not Tarot")
 check(arena.global_position.distance_to(fit.at)>1000. and not is_instance_valid(s.niu_gate) and p.has_meta("dev_encounter_practice"),"private chamber stays completely outside original town; entrance removed")
 check(row.position.distance_to(old_position)<.18,"return stores exact original shoulder feet, not a new checkpoint")
 check(is_instance_valid(exit) and exit.mode=="exit" and arena.has_node("NiuHuDimensionalRehearsal"),"physical rear exit and actual jadeite/rock art")
 check(not load("res://scripts/save_game.gd").save(main,"user://niu-site-guard-test.json"),"actual SaveGame refuses active private encounter")
 if full:
  # B at entrance must not replay as exit while arriving; actual new input needed.
  for i in 15:await physics_frame
  check(dev.practice_active(main,1),"same B edge does not bounce player out")
  var old_arena=arena
  var anchor:Vector3=row.position
  check(dev.restart_test(main,1).is_empty(),"existing dev restart preserves site-specific rehearsal style")
  row=s.practice_visits[1];arena=row.arena;actor=arena.actor;exit=arena.get_node("DevNiuHuRiftExit")
  check(arena!=old_arena and not old_arena.is_inside_tree() and row.style=="niu_site" and row.position==anchor,"restart destroys previous room and retains original shoulder exit")
 await await_floor(p)
 if full:
  var sweep:Dictionary=audit_sweep(actor,arena)
  check(sweep.ok,"native 60Hz all original source animation influence envelopes have reserved swept clearance")
  print("NIU RIFT sweep ",sweep)
  if "render" in OS.get_cmdline_user_args():await render_snapshot(arena,actor)
 # Use the actual forced controller input against the real fitted collider.
 var hits:=3 if full else 1
 for turn in hits:
  if not check(await attack_once(p,actor,arena),p.who+" real deliberate control contact "+str(turn+1)):return false
 if full:
  check(actor.life==0 and actor.snapshot().capturable,"three actual private training contacts; existing dev preview only")
  check(dev.demo_capture(main,1).contains("demonstrated") and actor.snapshot().captured,"existing demo can hide this test actor; no creature awarded")
 # Walk all the way back to the physical exit aperture, not teleport.
 var exit_front:Vector3=arena.global_position+Vector3(0,0,9.4)
 if not check(await go(p,exit_front,.30),p.who+" moves on chamber floor to rear rift"):return false
 if not check(exit.in_front() and p.is_on_floor(),p.who+" rear exit aperture is within real interaction reach"):return false
 await press_b(p)
 for i in 30:
  if not dev.practice_active(main,1):break
  await physics_frame
 if not check(not dev.practice_active(main,1) and not p.has_meta("dev_encounter_practice") and p.global_position.distance_to(row.position)<.55,p.who+" real B exits to exact original shoulder"):return false
 for i in 24:await physics_frame
 check(p.is_on_floor() and not arena.is_inside_tree() if is_instance_valid(arena) else p.is_on_floor(),"return remains on native terrain; room freed")
 return true

func attack_once(p,actor,arena)->bool:
 var old:int=actor.life
 for attempt in 3:
  if actor.life<old:return true
  p.forced={"move":Vector3.ZERO}
  # Retreat in a straight open lane, then turn back toward the actual
  # physical creature. No synthetic hit epoch or direct get_hit.
  var start:Vector3=arena.global_position+Vector3(0,0,2.7)
  if not await go(p,start,.30):return false
  await settled(p)
  var aim:Vector3=(actor.global_position-p.global_position).slide(Vector3.UP).normalized()
  p.forced={"move":aim,"action":true,"action_held":true}
  for i in (24 if p.who=="stiffles" else 70):
   await physics_frame
   if actor.life<old:break
  p.forced={"move":aim,"action_held":false}
  for i in 95:
   await physics_frame
   if actor.life<old:
    p.forced={"move":Vector3.ZERO};await settled(p);return true
  await settled(p)
 print("NIU RIFT attack no contact ",p.global_position," ",p.snow_ram_kind," life ",actor.life)
 return false

## Conservative swept skin envelope: each positive-weight influence's
## bind-local box contains every contributing source vertex. At each source
## clip's 60Hz sample, transform these boxes by the actual native bone
## poses; normalized weighted combinations remain inside the union box.
## This is an intentionally over-conservative sampled envelope, not an
## invented attack hitbox or guarantee for arbitrary future animation.
func audit_sweep(actor,arena:Node3D)->Dictionary:
 var mesh:MeshInstance3D=actor.model.find_children("*","MeshInstance3D",true,false)[0]
 var sk:Skeleton3D=actor.skeleton
 var skin:Skin=mesh.skin
 var boxes:Array[AABB]=[];var filled:Array[bool]=[]
 var bind_bones:Array[int]=[];var bind_poses:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  boxes.append(AABB());filled.append(false)
  var bone:int=skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
  if bone<0:return {"ok":false,"reason":"missing native bind"}
  bind_bones.append(bone);bind_poses.append(skin.get_bind_pose(i))
 var vertices:=0;var max_sum_error:=0.;var stride:=0
 for sf in mesh.mesh.get_surface_count():
  var arr:Array=mesh.mesh.surface_get_arrays(sf);var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
  var w:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=arr[Mesh.ARRAY_BONES]
  stride=w.size()/v.size()
  for n in v.size():
   var sum:=0.
   for a in stride:
    var weight:float=w[n*stride+a];sum+=weight
    if weight<=.0000001:continue
    var id:=j[n*stride+a];var pt:=bind_poses[id]*v[n]
    if filled[id]:boxes[id]=boxes[id].expand(pt)
    else:boxes[id]=AABB(pt,Vector3.ZERO);filled[id]=true
   max_sum_error=maxf(max_sum_error,absf(sum-1.))
  vertices+=v.size()
 var count:=0;var sweep:=AABB();var first:=true
 var clips:Dictionary={}
 for role in ["idle","action","walk","ready"]:
  var clip:String=actor.row[role];var key:String=actor._clip_key(clip)
  if key.is_empty():return {"ok":false,"reason":"native clip absent "+role}
  var duration:float=actor.anim.get_animation(key).length
  var n:=ceili(duration*60.)
  var role_box:=AABB();var role_first:=true
  for frame in range(n+1):
   actor.anim.play(key);actor.anim.seek(minf(float(frame)/60.,duration),true);actor.anim.advance(0.);sk.force_update_all_bone_transforms()
   var to_actor:Transform3D=actor.global_transform.affine_inverse()*sk.global_transform
   for id in boxes.size():
    if not filled[id]:continue
    var transformed:AABB=(to_actor*sk.get_bone_global_pose(bind_bones[id]))*boxes[id]
    role_box=transformed if role_first else role_box.merge(transformed);role_first=false
   count+=1
  clips[role]={"samples":n+1,"envelope":str(role_box)}
  sweep=role_box if first else sweep.merge(role_box);first=false
 actor.play_preview("idle")
 var extent:=Vector2(maxf(absf(sweep.position.x),absf(sweep.end.x)),maxf(absf(sweep.position.z),absf(sweep.end.z)))
 var radius:=extent.length()+.25
 var height:=maxf(sweep.end.y+.25,2.)
 var shape:=CylinderShape3D.new();shape.radius=radius;shape.height=height
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1
 q.transform=Transform3D(Basis.IDENTITY,actor.global_position+Vector3.UP*(height*.5+.08));q.exclude=[actor.get_rid(),actor.player.get_rid()]
 var clear:=arena.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
 # The physical arena has 12.5m internal half-width. Its rock art is
 # outside the 6m training circle; no unmeasured combat surface implied.
 return {"ok":vertices>50000 and stride==8 and max_sum_error<.002 and count>100 and clear and radius<5.0,
 "vertices":vertices,"weights":stride,"max_weight_error":max_sum_error,"samples":count,
 "clips":clips,"envelope":str(sweep),"reserve_radius":radius,"reserve_height":height,"physical_clear":clear}

func render_snapshot(arena,actor)->void:
 if DisplayServer.get_name()=="headless":return
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#161a29")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#c8d6e5");env.environment.ambient_light_energy=.75
 main.add_child(env)
 var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-40,-35,0);light.light_energy=1.8;main.add_child(light)
 var cam:=Camera3D.new();main.add_child(cam)
 cam.global_position=arena.global_position+Vector3(3.4,2.15,4.65);cam.look_at(actor.global_position+Vector3.UP*.92);cam.fov=44.;cam.current=true
 for i in 12:await process_frame
 await RenderingServer.frame_post_draw
 var path:=OS.get_environment("NIU_RIFT_PREVIEW")
 if not path.is_empty():root.get_texture().get_image().save_png(path);print("NIU RIFT rendered ",path);rendered=true
 cam.queue_free();env.queue_free();light.queue_free();await process_frame
func finish():
 print("NIU RIFT SUMMARY ",good,"/",good+bad)
 main.queue_free();await process_frame
 quit(1 if bad else 0)
