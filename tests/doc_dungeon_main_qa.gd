extends SceneTree
## Actual Main/Pet/doc route and native authored Hall gateway; no fake
## actor, reward or checkpoint. Test-only placement at public road start.
const PLAN:=preload("res://scripts/rider_waite_guide_plan.gd")
var JUI
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
var main
var p1
var p2
var passed:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passed+=int(ok);failures+=int(not ok);print(("DOC MAIN PASS " if ok else "DOC MAIN FAIL ")+label)
func frames(n:int)->void:
 for i in n:await physics_frame
func wait(pred:Callable,n:=600)->bool:
 for i in n:
  if pred.call():return true
  await physics_frame
 return pred.call()
func walk(p,points:Array,tol:=.29)->bool:
 for dst:Vector3 in points:
  var best:=INF;var stale:=0
  for f in 550:
   await physics_frame
   var move:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if move.length()<tol and p.is_on_floor():p.forced={"move":Vector3.ZERO};break
   p.forced={"move":move.normalized()*clampf(move.length()*.65,.22,1.)}
   if move.length()<best-.015:best=move.length();stale=0
   else:stale+=1
   if stale>100 or f==549:
    print("BLOCK ",p.char_name," goal ",dst," actual ",p.global_position," floor=",p.is_on_floor()," vel=",p.velocity,". gone=",p.death_active," metadata=",p.get_meta_list());return false
 p.forced={"move":Vector3.ZERO}
 await frames(4)
 return true
func tap(slot:int,action:String)->void:
 main.player(slot).pet.forced={}
 var a:="p%d_%s"%[slot,action];Input.action_press(a)
 await physics_frame;await physics_frame;Input.action_release(a)
 await frames(6)
func world_points(room:Node3D,local:Array)->Array:
 var out:Array=[]
 for dst:Vector3 in local:out.append(room.to_global(dst))
 return out
func run()->void:
 JUI=load("res://scripts/jui_conversion_runtime.gd")
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);await process_frame
 main.start(true)
 await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 var game=root.get_node("Game")
 check(is_instance_valid(p1) and is_instance_valid(p2),"actual local Stiffles/Larry")
 var owner=main.get_node_or_null("DungeonSurfaceOwner")
 check(is_instance_valid(owner),"production dungeon site owner")
 if not is_instance_valid(owner):quit(2);return
 check(not is_instance_valid(main.dungeon_campaign),"room not eagerly mounted during startup")
 var cp:Vector3=game.checkpoint_for(1)
 var cp2:Vector3=game.checkpoint_for(2)
 var gold:int=game.gold_for(1)
 var manor:Node3D=main.level.get_node("ScaryMansion")
 var doc=main.folk.by_name.get(PLAN.SPECS[0].name)
 check(is_instance_valid(doc) and doc.get_script().resource_path=="res://scripts/rider_waite_guides_actor.gd","actual authentic Doc")
 # Position initially on established physical courtyard, then native route
 # beside guide (same route previously tested).
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO
 p1.forced={"move":Vector3.ZERO};p2.forced={"move":Vector3.ZERO}
 await frames(20)
 check(JUI.request(main,game,1,"","accept_doc")=="too_far","reject distant quest acceptance")
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual controlled hero walks beside Doc")
 check(JUI.at_doc(main,p1),"native same-floor and LOS Doc reach")
 check(JUI.request(main,game,1,"","accept_doc")=="ok","explicit workshop request accepts quest")
 check(game.jui_conversions.row(1).doc_quest and not game.jui_conversions.row(2).doc_quest,"seat-specific authority")
 check(JUI.request(main,game,1,"","accept_doc")=="unavailable","repeat acceptance no award")
 check(JUI.request(main,game,1,"hall_optical_tool","deliver")=="unavailable","no fake delivery")
 check(game.jui_conversions.row(1).tools.is_empty() and game.jui_conversions.row(1).parts.is_empty(),"acceptance grants no tech or recipe")
 var state=JSON.parse_string(JSON.stringify(game.wallet_save()))
 game.restore_wallets(state)
 check(game.jui_conversions.row(1).doc_quest and not game.jui_conversions.row(2).doc_quest,"real Game wallet restore preserves quest")
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-lantern-pass-route.json"))
 var route:Array=[]
 for strp:String in data.route:
  var tmp:=strp.trim_prefix("(").trim_suffix(")").split(",")
  route.append(Vector3(float(tmp[0]),float(tmp[1]),float(tmp[2])))
 p1.global_position=route[0]+Vector3.UP*.1;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO}
 await frames(12)
 var mounted:bool=await wait(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("hall_of_mirrors"),900)
 check(mounted,"Hall approved actual native terrain gate and room mounted")
 if not mounted:quit(2);return
 var site:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors
 var gate:Node3D=site.surface.get_node("Threshold")
 var pad:Node3D=site.surface.get_node("ReturnPad")
 var room:Node3D=site.room
 route.append(pad.global_position)
 route.append(gate.to_global(Vector3(0,0,2.1)))
 route.append(gate.to_global(Vector3(0,0,1.3)))
 check(await walk(p1,route,.32),"actual full Main controlled road-to-hidden gateway walk")
 check(POLICY.in_front(gate,p1,site.row.aperture),"native grounded player at true aperture")
 var camera_mask:int=main.player(1).cam.cam.cull_mask
 await tap(1,"interact")
 check(main.dungeon_has_visit(1),"mapped B enters real dungeon")
 if not main.dungeon_has_visit(1):print("failed portal coords ",gate.to_local(p1.global_position));quit(3);return
 check(room.to_local(p1.global_position).distance_to(Vector3(0,.065,1.6))<.35,"authentic native interior arrival")
 check(main.player(1).cam.cam.environment!=null and p1.has_meta("dungeon_visual_lease"),"dark interior isolated camera and actual actor mask")
 check(not main.dungeon_has_visit(2) and not p2.has_meta("dungeon_visual_lease"),"other local seat remains outside")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"no dungeon checkpoint")
 # First basic exit before guarded challenge. Real puzzle/guardian tests follow.
 await frames(10)
 check(await walk(p1,world_points(room,[Vector3(0,0,1.3)])),"native interior exit approach")
 print("EXIT native before press ",POLICY.in_front(room.get_node("ExitGate"),p1,site.row.aperture)," actor ",POLICY.local_actor(main,1)==p1," return ",POLICY.inspect_landing(pad,[p1.get_rid()])," exact shape ",main.dungeon_campaign.session._actual_body_fits(p1,pad.global_position))
 await tap(1,"interact")
 check(not main.dungeon_has_visit(1),"mapped B exits dungeon")
 check(p1.global_position.distance_to(pad.global_position+Vector3.UP*.065)<.5,"returns exact previously surveyed pad")
 check(main.player(1).cam.cam.cull_mask==camera_mask and not p1.has_meta("dungeon_visual_lease"),"actual camera/actor layers restored")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2 and game.gold_for(1)==gold,"both ordinary checkpoints and gold unchanged")
 if main.dungeon_has_visit(1):quit(4);return
 # Make space for the actual second local player without altering saves.
 p1.global_position=manor.to_global(Vector3(-4,0,-8))+Vector3.UP*.12;p1.velocity=Vector3.ZERO
 p2.global_position=route[0]+Vector3(0,0,1);p2.velocity=Vector3.ZERO
 await frames(10)
 check(await walk(p2,route,.32),"actual Larry traverses same native hidden route")
 check(POLICY.in_front(gate,p2,site.row.aperture),"Larry grounded at real entrance")
 var cm2:int=main.player(2).cam.cam.cull_mask
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"actual Larry independently enters")
 if not main.dungeon_has_visit(2):quit(5);return
 check(await walk(p2,world_points(room,[Vector3(0,0,1.3)])),"Larry walks to real exit")
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2) and p2.global_position.distance_to(pad.global_position+Vector3.UP*.065)<.5,"Larry exact physical surface return")
 check(main.player(2).cam.cam.cull_mask==cm2 and not p2.has_meta("dungeon_visual_lease"),"Larry camera lease released")
 if main.dungeon_has_visit(2):quit(6);return
 # Test-only collision obstruction AFTER the second deliberate admission,
 # not a modified production map. The old ordinary kettle is immutable.
 check(await walk(p2,[gate.to_global(Vector3(0,0,1.3))]),"Larry physical re-entry")
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"Larry revisits")
 if not main.dungeon_has_visit(2):quit(7);return
 var block:=StaticBody3D.new();block.collision_layer=1;main.add_child(block)
 var shape:=BoxShape3D.new();shape.size=Vector3(1.7,2.7,1.7)
 var col:=CollisionShape3D.new();col.shape=shape;block.add_child(col)
 block.global_position=pad.global_position+Vector3.UP*1.35
 await frames(4)
 check(await walk(p2,world_points(room,[Vector3(0,0,1.3)])),"Larry deliberately approaches blocked exit")
 await tap(2,"interact")
 check(await wait(func():return not main.dungeon_has_visit(2),300),"blocked physical return recovers via old kettle")
 check(p2.global_position.distance_to(cp2)<18.0 and game.checkpoint_for(2)==cp2 and not p2.has_meta("dungeon_visual_lease"),"normal old kettle fallback preserves save and clears lease")
 block.queue_free();await frames(4)
 print("DOC DUNGEON MAIN ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(1 if failures else 0)
