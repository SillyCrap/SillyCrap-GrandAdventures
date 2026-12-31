extends SceneTree
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
 passed+=int(ok);failed+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func run():
 var MAIN=load("res://scripts/main.gd")
 var DEV=load("res://scripts/dev_cheats.gd")
 var PROOF=load("res://scripts/story/wonderland_door_proof.gd")
 var game=root.get_node("Game");game.reset()
 var main:=Node3D.new();main.name="Main";root.add_child(main);main.set_script(MAIN)
 main.set_process(false);main.set_physics_process(false);main.state=MAIN.State.PLAYING
 # Actual current high terrain .res and native mesh collision, only cell(s)
 # supporting the original source site. No fabricated entrance or room.
 var land=load("res://assets/land/high_mountain.res")
 var ground:=StaticBody3D.new();root.add_child(ground)
 for pair in land.cells:
  var box:AABB=pair[0].get_aabb()
  if box.position.x>-65 or box.end.x<-125 or box.position.z>-615 or box.end.z<-665:continue
  var c:=CollisionShape3D.new();var s:=ConcavePolygonShape3D.new()
  s.set_faces(load("res://scripts/land/collision_faces.gd").extract(pair[0]));c.shape=s;ground.add_child(c)
 var pets=[]
 for i in [1,2]:
  var p=load("res://scripts/pet.gd").new()
  var def=load("res://scripts/characters.gd").named("Larry" if i==1 else "Stiffles")
  p.setup(def,"p%d_"%i);p.position=Vector3(-100+float(i-1)*3,110,-641);root.add_child(p)
  var player=MAIN.Player.new();player.slot=i;player.pet=p;player.def=def
  var camera=load("res://scripts/pet_camera.gd").new().setup(p,p.prefix)
  root.add_child(camera);camera.set_process(false);camera.set_physics_process(false)
  player.cam=camera
  main.players.append(player);pets.append(p)
 for i in 100: await physics_frame
 var p=pets[0];var q=pets[1]
 check(p.is_on_floor() and q.is_on_floor(),"actual Larry and Stiffles settled on current mountain terrain")
 var before:Vector3=p.global_position;var other:Vector3=q.global_position
 var key_before:=JSON.stringify(game.wallet_save())
 var cp_before:Vector3=game.checkpoint
 var mask_before:int=main.player(1).cam.cam.cull_mask
 var other_mask:int=main.player(2).cam.cam.cull_mask
 check(not DEV.run_code(main,1,"WONDERLAND").is_empty(),"visit cannot bypass developer opt-in")
 check(DEV.opt_in(main,1),"existing local primary opt-in")
 check(DEV.run_code(main,1,"WONDERKEYS").contains("All five"),"actual test key code")
 var result:String=DEV.run_code(main,1,"WONDERLAND")
 check(result.is_empty(),"actual dev WORNDERLAND entry result "+result)
 if not result.is_empty():
  print("EARLY FAIL");quit(1);return
 var session=main.get_node("DevelopmentSession");var visit=session.wonderland_visit;var w=visit.realm
 check(w.global_position==Vector3(-100,0,-641) and w.doors.doors.keys()==["red","chess","gate","cage"],"actual exact realm and four built doors")
 check(visit.owns(p) and not visit.owns(q) and session.has_visitors(),"one owner-only active test lease")
 check(q.global_position.distance_to(other)<.3 and main.player(2).cam.cam.cull_mask==other_mask,"other local seat untouched")
 check(main.player(1).cam.cam.cull_mask==12 and main.player(1).cam.cam.environment==w.air(),"only visitor sees original Wonderland environment")
 for i in 100:await physics_frame
 check(p.is_on_floor() and p.global_position.distance_to(visit.landing)<1.3 and not p.death_active,"real Larry supported by authentic slab")
 check(PROOF.has_door_proof(main,p,"red") and not PROOF.has_door_proof(main,q,"red"),"test keys authorize only visitor")
 check(not main.play_as(main.player(1),"Stiffles"),"normal character swap cannot leak private visit")
 # Actual authored door controller and actual room meshes. Scoped approach
 # tests deliberately place the actor at each door; not a route playthrough.
 for id in ["red","chess","gate","cage"]:
  var d=w.doors.doors[id]
  p.global_position=d.at();p.velocity=Vector3.ZERO
  w.doors._answered(d,p)
  check(d.unlocked and d.test_open,"actual "+id+" door admits visitor's key")
  var room=w.doors.room(id)
  check(is_instance_valid(room) and room.door==id and room.get_child_count()>1,"authentic "+id+" room constructed")
  w.doors.set_process(false);d.set_process(false)
  room.process_mode=Node.PROCESS_MODE_DISABLED
 # Force an isolated fall outside authored bounds: lease recovers on slab.
 # (0,0,0) is inside the court now, and the court is below the ravine floor.
 check(not w.lost(w.global_position+Vector3(0,-12,0)) and not w.lost(w.global_position+Vector3(-4.5,-2,0)),"the court and the cage's well are not a fall")
 p.global_position=w.global_position+Vector3(40,-3,30)
 for i in 3:await physics_frame
 check(not p.death_active and p.global_position.distance_to(visit.landing)<2.0,"nonlethal scoped recover uses slab, not checkpoint")
 check(game.checkpoint==cp_before and JSON.stringify(game.wallet_save())==key_before,"no checkpoint, key or wallet mutation")
 check(DEV.run_code(main,1,"WONDERLAND").is_empty(),"same code returns the exact owner")
 check(not visit.active() and p.global_position.distance_to(before)<.2 and main.player(1).cam.cam.cull_mask==mask_before,"original support position and camera restored")
 DEV.run_code(main,1,"WONDERKEYS")
 check(not session.has_visitors(),"test keys cleared and no save/LAN lease")
 print("WONDERLAND VISIT ",passed,"/",passed+failed)
 for pl in main.players:pl.cam.queue_free();pl.pet.queue_free()
 main.players.clear();main.queue_free();ground.queue_free()
 for i in 10:await process_frame
 quit(1 if failed else 0)
