extends SceneTree
## Actual Main/Pet/doc route and native authored Mountain of Knives gateway; no fake
## actor, reward or checkpoint. Test-only placement at public road start.
const PLAN:=preload("res://scripts/rider_waite_guide_plan.gd")
var JUI
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const BEE_VIEW:=preload("res://scripts/bee_latis_view_access.gd")
const BOWL_SOURCE:="res://scripts/world/bee_bowl.gd"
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
func walk(p,points:Array,tol:=.13)->bool:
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
func phase(room:Node3D,name:String,wanted:String,n:=720)->bool:
 for i in n:
  if not main.dungeon_has_visit(1):return false
  if str(room.call(name))==wanted:return true
  await physics_frame
 return false
func next_safe(room:Node3D,name:String)->bool:
 if room.call(name)=="safe":
  if not await phase(room,name,"warning"):return false
 return await phase(room,name,"safe")
func fight_guard(room:Node3D,encounter:Node,index:int)->bool:
 if not await wait(func():return encounter.actors.has(index),300):return false
 for f in 1800:
  if not main.dungeon_has_visit(1):return false
  if encounter.defeated.has(index):p1.forced={"move":Vector3.ZERO};return true
  var target=encounter.actors.get(index)
  if not is_instance_valid(target) or target.emerge_left>0.:
   p1.forced={"move":Vector3.ZERO}
  else:
   var delta:Vector3=(target.global_position-p1.global_position).slide(Vector3.UP)
   var aim:=delta.normalized()
   var move:=aim*clampf(delta.length()*.7,.2,1.)
   var near:=delta.length()<2.45
   if target.windup_until>target.clock and delta.length()<2.0 and not p1.winding and p1.butt<=0.:
    var tangent:=Vector3(aim.z,0,-aim.x)
    var local:Vector3=room.to_local(p1.global_position+tangent*1.2)
    var lo:float=16.8 if index==0 else 38.2
    var hi:float=22.7 if index==0 else 44.
    move=tangent if absf(local.x)<4.1 and local.z>lo+.4 and local.z<hi-.4 else -tangent
   p1.forced={"move":move,"action":f%32==0 and near,"action_held":f%32<4 and near}
  await physics_frame
  if f%120==0:print("KNIVES GUARD ",index," ",f," ",encounter.status()," pos ",room.to_local(p1.global_position))
 p1.forced={"move":Vector3.ZERO};return false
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
 # Existing authentic Bee-lantis cliff light constructor. This is a
 # fixture-only instance in the actual Main World3D to reproduce the
 # cross-seat mask collision without granting 85 honey pots or unlocking
 # the city. No public world placement or reward is changed.
 var bowl:=Node3D.new();bowl.name="NativeBowlLightReview";main.add_child(bowl)
 load(BOWL_SOURCE).light(bowl)
 var bowl_sun:=bowl.get_node("BowlSun") as DirectionalLight3D
 var bowl_up:=bowl.get_node("OffTheClouds") as DirectionalLight3D
 check(bowl_sun.light_cull_mask==BEE_VIEW.CLIFFS and bowl_up.light_cull_mask==BEE_VIEW.CLIFFS,"genuine original Bee-lantis directional masks")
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
 check(JUI.request(main,game,1,"knives_jade_fan","deliver")=="unavailable","no fake delivery")
 check(game.jui_conversions.row(1).tools.is_empty() and game.jui_conversions.row(1).parts.is_empty(),"acceptance grants no tech or recipe")
 var state=JSON.parse_string(JSON.stringify(game.wallet_save()))
 game.restore_wallets(state)
 check(game.jui_conversions.row(1).doc_quest and not game.jui_conversions.row(2).doc_quest,"real Game wallet restore preserves quest")
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/knives-site-native-mounted-route.json"))
 var route:Array=[]
 for strp:String in data.route:
  var tmp:=strp.trim_prefix("(").trim_suffix(")").split(",")
  route.append(Vector3(float(tmp[0]),float(tmp[1]),float(tmp[2])))
 # Complete real authored public-to-hidden route on native terrain.
 p1.global_position=route[0]+Vector3.UP*.1;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO}
 await frames(12)
 var mounted:bool=await wait(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("mountain_of_knives"),900)
 check(mounted,"Knives approved actual native terrain gate and room mounted")
 if not mounted:quit(2);return
 var site:Dictionary=main.dungeon_campaign.sites.mountain_of_knives
 var gate:Node3D=site.surface.get_node("Threshold")
 var pad:Node3D=site.surface.get_node("ReturnPad")
 var room:Node3D=site.room
 # Exact gate-included native route already contains all three stairs.
 # Stop at the actual legal aperture, not against its visual portal plane.
 var new_corner_start:int=route.size()-data.corner.size()-5
 route=route.slice(0,-2)
 route.append(gate.to_global(Vector3(0,0,1.3)))
 check(await walk(p1,route.slice(0,new_corner_start),.32),"actual full public-road native hillside approach to last original route point")
 check(await walk(p1,route.slice(new_corner_start),.14),"actual native gate-clear front detour and genuine stone stairs")
 check(POLICY.in_front(gate,p1,site.row.aperture),"native grounded player at true aperture")
 var camera_mask:int=main.player(1).cam.cam.cull_mask
 # A deliberate mapped edge at a good threshold must NOT admit if the
 # physically committed native return pad is obstructed before entry.
 var obstruct:=StaticBody3D.new();obstruct.collision_layer=1;main.add_child(obstruct)
 var obstruct_col:=CollisionShape3D.new();var obstruct_shape:=BoxShape3D.new()
 obstruct_shape.size=Vector3(.40,2.2,.40);obstruct_col.shape=obstruct_shape
 obstruct.add_child(obstruct_col);obstruct.global_position=pad.global_position+Vector3.UP*1.1
 await frames(3);await tap(1,"interact")
 check(not main.dungeon_has_visit(1),"blocked surface return preflight rejects entry")
 obstruct.queue_free();await frames(4)
 await tap(1,"interact")
 check(main.dungeon_has_visit(1),"mapped B enters real dungeon")
 check(bowl_sun.light_cull_mask==BEE_VIEW.CLIFFS and bowl_up.light_cull_mask==BEE_VIEW.CLIFFS,"actual Knives visit does not strip genuine Bee-lantis cliff directional masks")
 check((main.player(1).cam.cam.cull_mask&BEE_VIEW.CLIFFS)==0,"actual native Knives camera excludes Bee-lantis cliffs")
 # Actual production Bee-lantis view policy with a test-only native
 # city origin (not an unlocked/constructed city). P2 remains ordinary
 # controlled and is not granted honey or a city/checkpoint unlock.
 var city:=Node3D.new();city.name="BeeLantisViewPolicyReview";main.add_child(city);city.global_position=p2.global_position;city.add_to_group(BEE_VIEW.GROUP)
 var other_camera:Camera3D=main.player(2).cam.cam
 var before_cam:int=other_camera.cull_mask
 BEE_VIEW.apply_view(other_camera,p2)
 check((other_camera.cull_mask&BEE_VIEW.CLIFFS)!=0 and (main.player(1).cam.cam.cull_mask&BEE_VIEW.CLIFFS)==0,"other real seat policy can view authentic cliff-light layer independently")
 other_camera.cull_mask=before_cam
 p2.remove_meta(BEE_VIEW.CAME_IN);city.remove_from_group(BEE_VIEW.GROUP);city.queue_free()

 if not main.dungeon_has_visit(1):print("failed portal coords ",gate.to_local(p1.global_position));quit(3);return
 check(room.to_local(p1.global_position).distance_to(Vector3(0,.065,1.6))<.35,"authentic native interior arrival")
 check(main.player(1).cam.cam.environment!=null and p1.has_meta("dungeon_visual_lease"),"dark interior isolated camera and actual actor mask")
 check(not main.dungeon_has_visit(2) and not p2.has_meta("dungeon_visual_lease"),"other local seat remains outside")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"no dungeon checkpoint")
 # Independent local camera/room leases: P1 remains actual Knives entrant,
 # P2 starts at original Hall surveyed public road and physically walks in.
 var hall_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-native-candidate.json"))
 var hall_route:Array=[]
 for strp:String in hall_data.route:
  var xyz:=strp.trim_prefix("(").trim_suffix(")").split(",")
  hall_route.append(Vector3(float(xyz[0]),float(xyz[1]),float(xyz[2])))
 p2.global_position=hall_route[0]+Vector3.UP*.1;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO}
 check(await wait(func():return main.dungeon_campaign.sites.has("hall_of_mirrors"),900),"same resident Main still mounts genuine Hall while first hero visits Knives")
 if not main.dungeon_campaign.sites.has("hall_of_mirrors"):quit(11);return
 var hall_site:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors
 var hg:Node3D=hall_site.surface.get_node("Threshold")
 var hp:Node3D=hall_site.surface.get_node("ReturnPad")
 var hr:Node3D=hall_site.room
 hall_route.append(hp.global_position);hall_route.append(hg.to_global(Vector3(0,0,2.1)));hall_route.append(hg.to_global(Vector3(0,0,1.3)))
 check(await walk(p2,hall_route,.32),"actual Larry walks full native opposite Hall route")
 await tap(2,"interact")
 check(main.dungeon_has_visit(1) and main.dungeon_has_visit(2),"both actual local seats in different native rooms")
 if not main.dungeon_has_visit(1) or not main.dungeon_has_visit(2):quit(12);return
 check(main.player(1).cam.cam.cull_mask==(1<<7) and main.player(2).cam.cam.cull_mask==(1<<8),"distinct private room camera masks")
 check(bowl_sun.light_cull_mask==BEE_VIEW.CLIFFS and bowl_up.light_cull_mask==BEE_VIEW.CLIFFS,"actual simultaneous Hall and Knives retain original Bee-lantis cliff directional masks")
 var room_owner=main.get_node("DungeonSurfaceOwner")
 var kv:Dictionary=room_owner._view_data(1,room,"mountain_of_knives")
 var hv:Dictionary=room_owner._view_data(2,hr,"hall_of_mirrors")
 check(kv.complete and hv.complete and kv.actor_bounds.size()==1 and hv.actor_bounds.size()==1,"each room independent actor census and actual directional isolation")
 check(await walk(p2,world_points(hr,[Vector3(0,0,1.3)])),"actual Larry approaches real Hall exit")
 await tap(2,"interact")
 check(main.dungeon_has_visit(1) and not main.dungeon_has_visit(2) and p2.global_position.distance_to(hp.global_position+Vector3.UP*.065)<.5,"Hall remains functional independently while other room retains actor lease")
 if main.dungeon_has_visit(2):quit(13);return
 check(game.checkpoint_for(2)==cp2 and not p2.has_meta("dungeon_visual_lease"),"Hall exit preserves other seat original kettle and releases its visual lease")
 # Traverse physical timed crossings, fight each separate actual arena guardian.
 var encounter=main.dungeon_campaign.session._encounters.mountain_of_knives
 check(await walk(p1,world_points(room,[Vector3(0,0,8.)]),.12),"native approach first timed bridge")
 check(await next_safe(room,"blade_phase"),"native blade cycle reaches new safe window")
 check(await walk(p1,world_points(room,[Vector3(0,0,17.5)]),.12),"actual safe blade bridge crossing")
 check(room._group_members[1].first_cleared,"host observed genuine first crossing")
 check(await walk(p1,world_points(room,[Vector3(0,0,19.7)]),.12),"actual first refuge")
 check(await fight_guard(room,encounter,0),"actual first refuge guardian defeated by native player attacks")
 if not main.dungeon_has_visit(1) or not encounter.defeated.has(0):quit(8);return
 check(await walk(p1,world_points(room,[Vector3(0,0,23.8)]),.12),"actual approach to wind bridge")
 check(await next_safe(room,"wind_phase"),"native wind cycle reaches new safe window")
 check(await walk(p1,world_points(room,[Vector3(0,0,36.)]),.12),"actual wind crossing")
 check(room._group_members[1].second_cleared,"host observed genuine second crossing")
 await frames(120)
 check(room._door.position.y>4.,"physical gate opened after both crossings")
 check(await walk(p1,world_points(room,[Vector3(0,0,39.4)]),.12),"native shrine arena approach")
 check(await fight_guard(room,encounter,1),"actual shrine guardian defeated by native player attacks")
 check(main.dungeon_has_visit(1) and encounter.complete,"both guarded arenas cleared")
 if not main.dungeon_has_visit(1) or not encounter.complete:quit(8);return
 check(await walk(p1,world_points(room,[Vector3(0,0,39.4)]),.12),"native jade fan pickup range")
 await tap(1,"interact")
 print("WALLET AFTER PICKUP ",game.jui_conversions.row(1))
 var tool:String="knives_jade_fan"
 check(game.jui_conversions.row(1).tools.get(tool)=="carried","actual original jade fan technology collected")
 check(main.player(1).map_notice.text.contains("Recovered Jade Fan"),"native visible pickup notice names the actual technology")
 check(not game.jui_conversions.row(2).tools.has(tool),"other seat no unearned tool")
 await tap(1,"interact")
 check(game.jui_conversions.row(1).tools.get(tool)=="carried","repeat pickup no duplicate")
 check(await walk(p1,world_points(room,[Vector3(0,0,35.9)]),.12),"native return to shrine bridge edge")
 check(await next_safe(room,"wind_phase"),"native return wind safe window")
 check(await walk(p1,world_points(room,[Vector3(0,0,23.),Vector3(0,0,19.7)]),.12),"physical westward wind bridge and refuge return")
 check(await walk(p1,world_points(room,[Vector3(0,0,17.0)]),.12),"native return blade edge")
 check(await next_safe(room,"blade_phase"),"native blade return safe window")
 check(await walk(p1,world_points(room,[Vector3(0,0,7.0),Vector3(0,0,1.3)]),.12),"physical blade return and interior exit")

 var expected_return:Vector3=pad.global_position+Vector3.UP*.065
 print("COMPLETED NATIVE EXIT ",room.to_local(p1.global_position)," in_front ",POLICY.in_front(room.get_node("ExitGate"),p1,site.row.aperture)," actor ",POLICY.local_actor(main,1)==p1," encounter ",encounter.status())
 await tap(1,"interact")

 check(not main.dungeon_has_visit(1),"actual native surface return after completed challenge")
 print("KNIVES P1 completed exit expected=",expected_return," actual=",p1.global_position," camera=",main.player(1).cam.cam.cull_mask," lease=",p1.has_meta("dungeon_visual_lease"))
 check(p1.global_position.distance_to(expected_return)<.5 and p1.is_on_floor(),"completed native Knives exit returns to exact physical surface pad (not old kettle)")
 check(main.player(1).cam.cam.cull_mask==camera_mask and not p1.has_meta("dungeon_visual_lease"),"completed native P1 exit restores original camera and actor visual lease")
 if main.dungeon_has_visit(1) or p1.global_position.distance_to(expected_return)>=.5:quit(14);return
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"no dungeon checkpoint")
 check(JUI.request(main,game,1,tool,"deliver")=="too_far","distant delivery cannot grant")
 # Test-only start at public mansion courtyard (travel between remote areas
 # was not the subject of this check), then native approach to authentic Doc.
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO
 await frames(20)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"physical approach carrying authentic tool")
 main.open_menu(1)
 await process_frame
 var inventory=main.menu_for(1)
 check(is_instance_valid(inventory),"actual player inventory menu opens beside Doc")
 if not is_instance_valid(inventory):quit(9);return
 inventory._show("inventory")
 await process_frame
 var give:Button=inventory._jui_tool_buttons[tool]
 check(is_instance_valid(give) and give.visible and not give.disabled,"actual Give Doc inventory button available only near authentic guide")
 if not is_instance_valid(give) or not give.visible or give.disabled:quit(10);return
 give.pressed.emit()
 await process_frame
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and inventory._jui_local_result=="ok","real Give Doc inventory button delivers actual earned tool")
 check(not give.visible and game.jui_conversions.row(1).parts.is_empty(),"delivered tool no unapproved recipe and button no longer available")
 var saved=JSON.parse_string(JSON.stringify(game.wallet_save()))
 game.restore_wallets(saved)
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and not game.jui_conversions.row(2).tools.has(tool),"actual Game wallet restore keeps delivered tool only for earning seat")
 # Real P2 Larry Knives entry and exact exit follows separate complete
 # actual P1 challenge, no Doc quest for this seat. Enter again to prove
 # post-entry return obstruction is handled via its original ordinary kettle.
 inventory.close();await frames(8)
 p2.global_position=route[0]+Vector3.UP*.10;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO}
 check(await wait(func():return main.dungeon_campaign.sites.has("mountain_of_knives"),900),"real Knives gate remains/remounts for second local hero")
 if not main.dungeon_campaign.sites.has("mountain_of_knives"):quit(15);return
 var k2site:Dictionary=main.dungeon_campaign.sites.mountain_of_knives
 var k2gate:Node3D=k2site.surface.get_node("Threshold")
 var k2pad:Node3D=k2site.surface.get_node("ReturnPad")
 var k2room:Node3D=k2site.room
 check(await walk(p2,route.slice(0,new_corner_start),.32),"actual Larry original public road approach to Knives")
 check(await walk(p2,route.slice(new_corner_start),.14),"actual Larry walks authentic gate-aware corner/stairs")
 check(POLICY.in_front(k2gate,p2,k2site.row.aperture),"actual Larry native gate aperture")
 var cm2:int=main.player(2).cam.cam.cull_mask
 var p2_expected:Vector3=k2pad.global_position+Vector3.UP*.065
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"actual second local Larry enters Knives without borrowing Doc quest")
 if not main.dungeon_has_visit(2):quit(16);return
 check(await walk(p2,world_points(k2room,[Vector3(0,0,1.3)])),"Larry approaches actual native Knives exit")
 await tap(2,"interact")
 print("KNIVES P2 exit expected=",p2_expected," actual=",p2.global_position," camera=",main.player(2).cam.cam.cull_mask)
 check(not main.dungeon_has_visit(2) and p2.global_position.distance_to(p2_expected)<.5,"Larry exact physical Knives surface return")
 check(main.player(2).cam.cam.cull_mask==cm2 and not p2.has_meta("dungeon_visual_lease"),"Larry original camera/actor layers restored")
 if main.dungeon_has_visit(2) or p2.global_position.distance_to(p2_expected)>=.5:quit(17);return
 check(await walk(p2,[k2gate.to_global(Vector3(0,0,1.3))],.14),"physical Larry re-entry to true Knives threshold")
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"Larry revisits actual Knives room")
 if not main.dungeon_has_visit(2):quit(18);return
 var post_block:=StaticBody3D.new();post_block.collision_layer=1;main.add_child(post_block)
 var post_shape:=BoxShape3D.new();post_shape.size=Vector3(1.7,2.7,1.7)
 var post_col:=CollisionShape3D.new();post_col.shape=post_shape;post_block.add_child(post_col)
 post_block.global_position=k2pad.global_position+Vector3.UP*1.35
 await frames(4)
 check(await walk(p2,world_points(k2room,[Vector3(0,0,1.3)])),"actual deliberate Larry exit after pad obstruction")
 await tap(2,"interact")
 check(await wait(func():return not main.dungeon_has_visit(2),300),"blocked post-entry Knives return safely recovers")
 var cp2_pad:Vector3=game.checkpoint_spawn_for(2)
 print("KNIVES P2 blocked exit ordinary pad=",cp2_pad," actual=",p2.global_position)
 check(Vector2(p2.global_position.x-cp2_pad.x,p2.global_position.z-cp2_pad.z).length()<1.0 and absf(p2.global_position.y-cp2_pad.y)<1.5,"actual original registered Larry kettle recovery, not new checkpoint")
 check(game.checkpoint_for(2)==cp2 and main.player(2).cam.cam.cull_mask==cm2 and not p2.has_meta("dungeon_visual_lease") and not game.jui_conversions.row(2).tools.has(tool),"blocked exit preserves personal checkpoint, camera and no unearned fan")
 post_block.queue_free();await frames(4)
 print("DOC KNIVES CHALLENGE ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(1 if failures else 0)
