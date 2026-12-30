extends SceneTree
## Genuine resident Main public Summit approach, actual thread/guardian/shuttle
## receipt, exact physical return and personal Doc wallet. Isolated QA only.
const PLAN:=preload("res://scripts/rider_waite_guide_plan.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const DRIVER:=preload("res://tests/weaver_native_fight_driver.gd")
const ID:="weaver_maidens_loom"
const TOOL:="weaver_jade_shuttle"
var main
var p1
var p2
var passed:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 passed+=int(ok);failures+=int(not ok);print("DOC WEAVER MAIN ","PASS " if ok else "FAIL ",label);return ok
func frames(n:int)->void:
 for i in n:await physics_frame
func wait_for(pred:Callable,n:=600)->bool:
 for i in n:
  if pred.call():return true
  await physics_frame
 return pred.call()
func vec(s:String)->Vector3:
 var q:=s.trim_prefix("(").trim_suffix(")").split(",");return Vector3(float(q[0]),float(q[1]),float(q[2]))
func native_points()->Array:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/doc-weaver-summit-native-route.json"))
 var a:Array=[]
 for v:Variant in data.route:a.append(vec(str(v)))
 return a
func walk(p,points:Array,tol:=.15)->bool:
 for target:Vector3 in points:
  var reached:=false
  for f in 650:
   await physics_frame
   var d:Vector3=(target-p.global_position).slide(Vector3.UP)
   if d.length()<tol and p.is_on_floor() and absf(p.global_position.y-target.y)<.48:reached=true;break
   p.forced={"move":d.normalized()*clampf(d.length()*.63,.20,.60)}
   if p.death_active or p.fainted:break
  if not reached:
   print("DOC WEAVER native walk BLOCK ",p.char_name," actual ",p.global_position," goal ",target," death ",p.death_active);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
# The actual route's last coordinate names the gate sill reference,
# not the standing floor. The taller authentic stone return slab
# supports the final native body from its southern foot edge. Resolve
# the actual existing pad collider under the body footprint, never
# raise a player or broaden the route height acceptance arbitrarily.
func exact_native_gate_foot(p,route:Array,gate:Node3D,pad:Node3D)->Dictionary:
 var original:Vector3=route[-1];var floor_body:StaticBody3D=pad.get_parent().get_node_or_null("NativeWeatheredStoneReturnPad")
 if floor_body==null:return {}
 var col:=floor_body.get_child(1) as CollisionShape3D
 if col==null or not col.shape is BoxShape3D:return {}
 var ext:Vector3=col.shape.size*.5;var local:=pad.to_local(original)
 var contact:=pad.to_global(Vector3(clampf(local.x,-ext.x+.10,ext.x-.10),0.,clampf(local.z,-ext.z+.10,ext.z-.10)))
 var gap:float=(contact-original).slide(Vector3.UP).length()
 var own:Vector3=p.col.shape.size
 if gap>minf(own.x,own.z)*.5-.06:return {}
 var hit:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(contact+Vector3.UP*.3,contact-Vector3.UP*.5,POLICY.FLOOR_MASK,[p.get_rid()]))
 if hit.is_empty() or hit.collider!=floor_body or hit.normal.y<.99 or absf(hit.position.y-pad.global_position.y)>.035:return {}
 print("WEAVER ACTUAL exact native standing pad support ",hit.position," gate sill reference ",original," actual body support xz gap ",gap)
 route[-1]=Vector3(original.x,hit.position.y,original.z)
 return {"floor":hit.position,"body":floor_body}
func local_walk(p,room:Node3D,points:Array,tol:=.17)->bool:
 var out:Array=[]
 for at:Vector3 in points:out.append(room.to_global(at))
 return await walk(p,out,tol)
func tap(slot:int,action:String)->void:
 main.player(slot).pet.forced={};var a:="p%d_%s"%[slot,action];Input.action_press(a);await frames(2);Input.action_release(a);await frames(6)
func finish(code:int)->void:
 print("DOC WEAVER ACTUAL MAIN SUMMARY ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(code)
func run()->void:
 var jui=load("res://scripts/jui_conversion_runtime.gd")
 var save=load("res://scripts/save_game.gd")
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet;var game=root.get_node("Game")
 var manor:Node3D=main.level.get_node("ScaryMansion");var doc=main.folk.by_name.get(PLAN.SPECS[0].name)
 check(is_instance_valid(doc),"authentic Doc loaded in real resident Main")
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(20)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual native entry to authentic Doc courtyard")
 check(jui.request(main,game,1,"","accept_doc")=="ok" and game.jui_conversions.row(1).doc_quest and not game.jui_conversions.row(2).doc_quest,"personal Doc quest accepted only P1")
 var route:=native_points();var high:Node3D=main.level.high;var source_land:Node3D=main.level.falls.get_node("FallsLand");var original_land:Node3D=source_land.get_node("Ground");var source_things=source_land.get_node("Things");var original_rock=high.rock;var old_record_count:int=source_things.list.size()
 # QA only initial placement on actual public farm source road proven
 # by prior native both-body scope; never move the actor during traversal.
 p1.global_position=route[0]+Vector3.UP*.10;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(24)
 var cp1:Vector3=game.checkpoint_for(1);var cp2:Vector3=game.checkpoint_for(2)
 var owner=main.get_node_or_null("DungeonSurfaceOwner")
 print("WEAVER LIVE SOURCE actor ",p1.global_position," floor ",p1.is_on_floor()," source path ",original_rock.resource_path," actual owner ",owner)
 # Two Falls Camp has its own ground round this gate since Dec 30 (falls_land.gd, DOOR): the mountain's old heights, bare of drifts.
 var kept:=true
 for at:Vector3 in route.slice(0,30):kept=kept and absf(high.land_face_y(at.x,at.z)-at.y)<.06
 if not check(kept,"Two Falls Camp kept the approach's ground exactly as high as it was"):await finish(2);return
 if is_instance_valid(owner):
  var row=load("res://scripts/dungeons/dungeon_catalog.gd").approved_site(ID);var pose:Transform3D=row.surface_world_transform
  print("WEAVER LIVE SOURCE actual terrain identity ",owner._weaver_source()," diagnostic RAW floor guard after any already-mounted native shell ",owner._weaver_floor_ready(owner._weaver_source(),row))
  var lp:=Vector3(.487499,.913019,2.024994)
  for local:Vector3 in [Vector3.ZERO,lp,lp+Vector3(.62,0,.55),lp+Vector3(-.62,0,.55),lp+Vector3(.62,0,-.55),lp+Vector3(-.62,0,-.55)]:
   var at:=pose*local;var y:float=high.land_face_y(at.x,at.z);var hit:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+2.,at.z),Vector3(at.x,y-1.2,at.z),POLICY.FLOOR_MASK));print("WEAVER LIVE SOURCE actual point ",at," original expected ",y," native hit ",hit," actual collider path ",hit.collider.get_path() if not hit.is_empty() else "none")
 var cam1:int=main.player(1).cam.cam.cull_mask;var cam2:int=main.player(2).cam.cam.cull_mask
 if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(ID),1200),"actual real source owner mounts native Weaver recess"):await finish(2);return
 check(high.rock==original_rock and main.level.falls.get_node("FallsLand/Ground")==original_land and source_land.get_node("Things")==source_things and source_things.list.size()==old_record_count,"real original Summit native Ground/Things and source scatter roster unchanged")
 var site:Dictionary=main.dungeon_campaign.sites[ID];var room:Node3D=site.room;var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad")
 var foot:=exact_native_gate_foot(p1,route,gate,pad)
 if not check(not foot.is_empty(),"actual gate final waypoint resolves true native stone foot support, not sill height"):await finish(3);return
 if not check(await walk(p1,route),"real Stiffles full native public off-road approach climbs authentic native source shoulder and stone landing") or not check(POLICY.in_front(gate,p1,site.row.aperture) and absf(p1.global_position.y-foot.floor.y)<.08,"actual native grounded aperture before mapped B"):await finish(3);return
 await tap(1,"interact")
 if not check(main.dungeon_has_visit(1),"actual P1 enters original Weaver source room via B"):await finish(4);return
 check(main.player(1).cam.cam.cull_mask==(1<<5) and p1.has_meta("dungeon_visual_lease") and main.player(2).cam.cam.cull_mask==cam2 and not p2.has_meta("dungeon_visual_lease"),"actual isolated native Weaver room camera and ordinary P2 unaffected")
 var enc=main.dungeon_campaign.session._encounters[ID]
 if not check(await local_walk(p1,room,[Vector3(-2,0,16.3)]),"actual first thread lever native approach"):await finish(5);return
 await tap(1,"interact");await frames(150);check(room._amount[0]>.99,"actual mapped first strand and native detent")
 if not check(await local_walk(p1,room,[Vector3(-3.85,0,15.13),Vector3(-10.1,0,9.9),Vector3(-12.2,0,9.0)]),"actual native gold bridge to first workshop"):await finish(6);return
 if not check(await DRIVER.run(room,p1,enc,0,func():return main.dungeon_has_visit(1)),"actual native first guardian mapped attacks"):await finish(7);return
 if not check(await local_walk(p1,room,[Vector3(-11.7,0,6.2)]),"actual second thread selector approach"):await finish(8);return
 await tap(1,"interact");await frames(150);check(room._amount[1]>.99,"actual mapped second strand and native detent")
 if not check(await local_walk(p1,room,[Vector3(-9.7,0,5.6),Vector3(-4.15,1,-2.05),Vector3(-4.25,1,1.9),Vector3(-2.6,1,1.7)]),"actual rising bridge and central workshop native crossing"):await finish(9);return
 if not check(await DRIVER.run(room,p1,enc,1,func():return main.dungeon_has_visit(1)),"actual native second guardian mapped attacks"):await finish(10);return
 if not check(await local_walk(p1,room,[Vector3(-4.25,1,1.9),Vector3(3.8,1,1.9),Vector3(3.8,1,-.2)]),"actual third thread selector approach"):await finish(11);return
 await tap(1,"interact");await frames(150);check(room._amount[2]>.99,"actual mapped third strand and native detent")
 if not check(await local_walk(p1,room,[Vector3(5.1,1,-3),Vector3(11.9,2,-3),Vector3(13.4,2,-2.)]),"actual violet bridge and gallery"):await finish(12);return
 if not check(await DRIVER.run(room,p1,enc,2,func():return main.dungeon_has_visit(1)),"actual native third guardian mapped attacks"):await finish(13);return
 if not check(await local_walk(p1,room,[Vector3(12.8,2,-5.)]),"actual fourth gallery thread selector"):await finish(14);return
 await tap(1,"interact");await frames(150);check(room._amount[3]>.99,"actual mapped fourth strand and native detent")
 if not check(await local_walk(p1,room,[Vector3(11.9,2,-6.4),Vector3(5.15,3,-14.6),Vector3(0,3,-15.65)]),"actual final physical bridge to original Jade Shuttle"):await finish(15);return
 check(enc.status().complete,"three actual original native guardians defeated")
 await tap(1,"interact")
 check(game.jui_conversions.row(1).tools.get(TOOL)=="carried" and not game.jui_conversions.row(2).tools.has(TOOL),"actual guarded Jade Shuttle carried only by earning actor")
 await tap(1,"interact");check(game.jui_conversions.row(1).tools.get(TOOL)=="carried","repeat pickup cannot mint another Shuttle")
 check(save.save(main,"user://doc-weaver-actual-earned-pre-exit.json"),"actual earned native Shuttle save before attempted exit (ordinary checkpoint only)")
 var exit_route:Array=[Vector3(5.15,3,-14.6),Vector3(11.9,2,-6.4),Vector3(12.8,2,-5.),Vector3(11.9,2,-3),Vector3(5.1,1,-3),Vector3(3.8,1,-.2),Vector3(3.8,1,1.9),Vector3(-4.25,1,1.9),Vector3(-4.15,1,-2.05),Vector3(-9.7,0,5.6),Vector3(-11.7,0,6.2),Vector3(-10.1,0,9.9),Vector3(-3.85,0,15.13),Vector3(-2,0,16.3),room.to_local(room.entry_position())]
 if not check(await local_walk(p1,room,exit_route),"same native hero physically returns across all four actual raised bridges"):await finish(16);return
 var ret:Vector3=pad.global_position+Vector3.UP*.065
 var exit_gate:Node3D=room.get_node("ExitGate")
 var close:=room.to_local(exit_gate.to_global(Vector3(0.,0.,1.3)))
 if not check(await local_walk(p1,room,[close],.13) and POLICY.in_front(exit_gate,p1,site.row.aperture),"actual deliberate close native physical exit aperture before B"):await finish(17);return
 await tap(1,"interact");check(not main.dungeon_has_visit(1) and p1.global_position.distance_to(ret)<.5,"real P1 mapped B exact native return pad")
 check(main.player(1).cam.cam.cull_mask==cam1 and not p1.has_meta("dungeon_visual_lease") and game.checkpoint_for(1)==cp1,"original camera and ordinary checkpoint unchanged")
 # Native physical reverse route clears the single original pad for Larry.
 var reverse:=route.duplicate();reverse.reverse()
 if not check(await walk(p1,reverse),"actual P1 native reverse off-road route"):await finish(11);return
 # Park P1 at real original Doc courtyard for eventual actual delivery;
 # this fixture transition crosses previously separated campaign regions.
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(20)
 p2.global_position=route[0]+Vector3.UP*.10;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(24)
 if not check(await wait_for(func():return main.dungeon_campaign.sites.has(ID),1200),"actual source retained or safely remounted for Larry"):await finish(12);return
 site=main.dungeon_campaign.sites[ID];room=site.room;gate=site.surface.get_node("Threshold");pad=site.surface.get_node("ReturnPad");ret=pad.global_position+Vector3.UP*.065
 cp2=game.checkpoint_for(2);var spawn2:Vector3=game.checkpoint_spawn_for(2)
 if not check(await walk(p2,route),"actual Larry complete native off-road approach and stone landing"):await finish(12);return
 await tap(2,"interact")
 if not check(main.dungeon_has_visit(2),"native Larry independently enters without borrowing Doc quest"):await finish(13);return
 exit_gate=room.get_node("ExitGate");close=room.to_local(exit_gate.to_global(Vector3(0.,0.,1.3)))
 check(await local_walk(p2,room,[close]) and POLICY.in_front(exit_gate,p2,site.row.aperture),"actual Larry physical chamber exit threshold")
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2) and p2.global_position.distance_to(ret)<.5 and game.checkpoint_for(2)==cp2 and not game.jui_conversions.row(2).tools.has(TOOL),"actual Larry exact native return without Shuttle or checkpoint")
 if not check(await walk(p2,[route[-1]],.13),"actual Larry reapproach original vortex from returned pad"):await finish(14);return
 await tap(2,"interact")
 if not check(main.dungeon_has_visit(2),"actual Larry independent repeat entry"):await finish(15);return
 var obstacle:=StaticBody3D.new();obstacle.collision_layer=1;main.add_child(obstacle);var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.4,2.2,.4);col.shape=box;obstacle.add_child(col);obstacle.global_position=pad.global_position+Vector3.UP*1.1;await frames(3)
 exit_gate=room.get_node("ExitGate");close=room.to_local(exit_gate.to_global(Vector3(0.,0.,1.3)))
 check(await local_walk(p2,room,[close]) and POLICY.in_front(exit_gate,p2,site.row.aperture),"actual Larry reaches original exit when surface obstructed")
 var recovery_events:Array=[];p2.respawned.connect(func():recovery_events.append({"actual":p2.global_position,"registered":game.checkpoint_spawn_for(2)}))
 await tap(2,"interact");await frames(30)
 check(not main.dungeon_has_visit(2) and recovery_events.size()==1 and recovery_events[0].actual.distance_to(spawn2)<.05 and recovery_events[0].registered.distance_to(spawn2)<.05,"actual blocked return invokes exact ordinary seat checkpoint recovery signal")
 check(game.checkpoint_for(2)==cp2 and not p2.has_meta("dungeon_visual_lease") and not game.jui_conversions.row(2).tools.has(TOOL) and p2.is_on_floor(),"blocked native recovery settles and no checkpoint/tool/lease change")
 obstacle.queue_free();await frames(4)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual carrying owner physical Doc approach")
 main.open_menu(1);await process_frame;var inventory=main.menu_for(1)
 if not is_instance_valid(inventory):await finish(16);return
 inventory._show("inventory");await process_frame;var give:Button=inventory._jui_tool_buttons.get(TOOL)
 if not check(is_instance_valid(give) and give.visible and not give.disabled,"actual inventory Give Doc button for owned Shuttle"):await finish(17);return
 give.pressed.emit();await process_frame
 check(game.jui_conversions.row(1).tools.get(TOOL)=="delivered" and game.jui_conversions.row(1).parts.is_empty(),"actual Doc receives Shuttle; no owner-unapproved power recipe")
 var path:="user://doc-weaver-summit-native-qa-save.json"
 check(save.save(main,path),"actual native SaveGame writes earned Shuttle wallet")
 check(save.load_into(main,path) and game.jui_conversions.row(1).tools.get(TOOL)=="delivered" and not game.jui_conversions.row(2).tools.has(TOOL),"actual native SaveGame reload restores only earning seat")
 await finish(int(failures>0))
