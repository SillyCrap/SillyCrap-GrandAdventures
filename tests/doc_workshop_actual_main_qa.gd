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
func real_turn(room:Node3D,index:int,times:int,approach:Vector3)->bool:
 if not await walk(p1,world_points(room,[approach]),.10):return false
 var mirror:Vector3=room.MIRROR_POS[index]
 var pos:Vector3=room.to_local(p1.global_position)
 print("MIRROR NATIVE PRE ",index," local ",pos," distance ",Vector2(pos.x-mirror.x,pos.z-mirror.z).length()," floor ",p1.is_on_floor()," LOS ",room._clear_actor_to(p1,room.to_global(mirror))," angles ",room._angles)
 for turn in times:
  var old:int=room._angles[index]
  await tap(1,"interact")
  print("MIRROR NATIVE POST ",index," turn ",turn," angles ",room._angles," lit ",room._lit)
  if room._angles[index]!=(old+1)%4:return false
 return true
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
 var display=manor.get_node("MansionEntry/DimensionalWorkbenches/DocPermanentDungeonTechnology")
 var cabinet:StaticBody3D=display.get_node("AuthenticWorkshopCabinet")
 var space:=manor.get_world_3d().direct_space_state
 var clear=true
 for col:CollisionShape3D in cabinet.get_children().filter(func(n):return n is CollisionShape3D):
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=col.shape;q.transform=col.global_transform;q.exclude=[cabinet.get_rid()];q.collision_mask=1|8
  if not space.intersect_shape(q,1).is_empty():
   clear=false;print("DOC ORIGINAL CABINET BLOCKER ",space.intersect_shape(q,1)[0].collider.get_path())
 var supported=0
 for x in [-2.2,0.,2.2]:
  for z in [-.42,0.,.42]:
   var at:Vector3=display.to_global(Vector3(x,0,z))
   var ray=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.50,at-Vector3.UP*.55,1,[cabinet.get_rid()]))
   if not ray.is_empty() and ray.normal.y>.80 and absf(ray.position.y-at.y)<.08:supported+=1
 check(clear and supported==9,"actual native cabinet on original Mansion floor; all nine supports, no original architecture collision")
 check(display.displays.is_empty() and game.jui_conversions.installed_tools().is_empty(),"new actual adventure workshop displays no unearned item")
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
 check(JUI.request(main,game,1,"","inspect_machine")=="locked","accepted but not personally completed cannot use Doc machines")
 check(doc.speech.text==JUI.DOC_DENIED,"actual authentic Doc asks why unqualified player thinks machine access allowed")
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
 # The prior exact 37/37 full Main proof walked the entire road in both
 # heroes. This independent combat trial starts from last surveyed segment.
 route=route.slice(-10)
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
 check(await walk(p1,route,.32),"actual final approach to hidden gateway (full route in separate 37/37 test)")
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
 if not main.dungeon_has_visit(1):print("failed portal coords ",gate.to_local(p1.global_position));quit(3);return
 check(room.to_local(p1.global_position).distance_to(Vector3(0,.065,1.6))<.35,"authentic native interior arrival")
 check(main.player(1).cam.cam.environment!=null and p1.has_meta("dungeon_visual_lease"),"dark interior isolated camera and actual actor mask")
 check(not main.dungeon_has_visit(2) and not p2.has_meta("dungeon_visual_lease"),"other local seat remains outside")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"no dungeon checkpoint")
 if not await walk(p1,world_points(room,[Vector3(3,0,1.6)])):quit(6);return
 p2.global_position=route[0]+Vector3.UP*.12;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO}
 await frames(12)
 check(await walk(p2,route,.30) and POLICY.in_front(gate,p2,site.row.aperture),"actual Larry independently walks original source route")
 await tap(2,"interact")
 if not main.dungeon_has_visit(2):check(false,"actual Larry enters shared room");quit(6);return
 check(main.dungeon_campaign.session.controller.shared_group_key_for(1,p1)==main.dungeon_campaign.session.controller.shared_group_key_for(2,p2),"actual two seats same genuine room")
 check(await walk(p2,world_points(room,[Vector3(0,0,9.95)]),.10),"actual Larry physical central mirror approach")
 var old:int=room._angles[0]
 await tap(2,"interact")
 check(room._angles[0]==(old+1)%4,"actual Larry performs real central mirror contribution")
 check(await walk(p2,world_points(room,[Vector3(0,0,9.8),Vector3(0,0,1.6),Vector3(-3,0,1.6)])),"Larry actual safe entry shoulder")
 check(await walk(p1,world_points(room,[Vector3(0,0,1.6),Vector3(0,0,9.8)])),"Stiffles actual central bridge")
 check(await real_turn(room,0,1,Vector3(0,0,9.95)),"actual Stiffles finishes central authored optic after Larry contribution")
 check(not room._open,"first optic alone not enough")
 check(await walk(p1,world_points(room,[Vector3(2.3,0,9.8),Vector3(2.3,0,12),Vector3(6,0,12)])),"eastern bridge")
 check(await real_turn(room,2,2,Vector3(6.05,0,12)),"actual violet optic makes both authored turns")
 check(await walk(p1,world_points(room,[Vector3(6,0,14.1),Vector3(8,0,14.1),Vector3(8,0,20.8)])),"north bridge")
 check(await real_turn(room,3,1,Vector3(8,0,20.95)),"actual northern violet optic turns")
 check(room._lit==[false,true] and not room._open,"one complete circuit does not unlock")
 check(await walk(p1,world_points(room,[Vector3(0,0,20.8)])),"north gold mirror")
 check(await real_turn(room,1,1,Vector3(0,0,20.95)),"actual northern gold optic turns")
 check(room._lit==[true,true] and room._open,"two genuine reflected ray circuits solved")
 await frames(20)
 var encounter=main.dungeon_campaign.session._encounters.hall_of_mirrors
 check(encounter.started and encounter.actors.size()>0,"actual room-native guards emerged")
 # Fight only through native forced-move/attack input. No direct damage
 # methods, health override, teleport or reward calls.
 var flank_steps:Array[Vector3]=[]
 var last_guard_id:int=0
 for f in 2200:
  if not main.dungeon_has_visit(1) or encounter.complete:break
  var target
  var dist:=INF
  for actor in encounter.actors.values():
   if not is_instance_valid(actor) or actor.life<=0 or actor.emerge_left>0.:continue
   var d:float=actor.global_position.distance_to(p1.global_position)
   if d<dist:dist=d;target=actor
  if not is_instance_valid(target):
   p1.forced={"move":Vector3.ZERO}
  else:
   var local:Vector3=room.to_local(p1.global_position)
   var enemy_local:Vector3=room.to_local(target.global_position)
   # The real north mirror plinth is solid. Change flank via the
   # surveyed clear south passage rather than ramming through it.
   if target.get_instance_id()!=last_guard_id:
    last_guard_id=target.get_instance_id()
    flank_steps.clear()
    if local.x*enemy_local.x<0. and absf(local.x)>.8:
     var side:=signf(local.x)
     flank_steps=[Vector3(side*2.3,0,local.z),Vector3(side*2.3,0,20.7),Vector3(-side*3.0,0,20.7)]
   if not flank_steps.is_empty():
    var step:Vector3=room.to_global(flank_steps[0])
    var course:Vector3=(step-p1.global_position).slide(Vector3.UP)
    if course.length()<.24:flank_steps.pop_front()
    else:
     p1.forced={"move":course.normalized()*clampf(course.length()*.7,.22,1.)}
     await physics_frame
     continue
   var delta:Vector3=(target.global_position-p1.global_position).slide(Vector3.UP)
   var aim:Vector3=delta.normalized()
   var phase:int=f%32
   # Approach first and only start a short butt when close. Let the
   # ordinary push settle; avoid overshooting the physical arena edge.
   var near:bool=delta.length()<2.45
   var move:=aim
   if target.windup_until>target.clock and delta.length()<2.0 and not p1.winding and p1.butt<=0.:
    # Lateral footwork on actual arena floor, preserving player health.
    var tangent:=Vector3(aim.z,0,-aim.x)
    var try_local:=room.to_local(p1.global_position+tangent*1.2)
    if absf(try_local.x)<9.0 and try_local.z>20.1 and try_local.z<27.8:move=tangent
    else:move=-tangent
   p1.forced={"move":move,"action":phase==0 and near,"action_held":phase<4 and near}
  await physics_frame
  if f%120==0:print("LIVE GUARD TRIAL ",f," ",encounter.status()," position ",room.to_local(p1.global_position))
 p1.forced={"move":Vector3.ZERO}
 check(main.dungeon_has_visit(1) and encounter.complete,"real player attack inputs defeat both guardians")
 if not main.dungeon_has_visit(1) or not encounter.complete:quit(8);return
 check(await walk(p1,world_points(room,[Vector3(2,0,20.8),Vector3(2,0,26.8),Vector3(0,0,26.8),Vector3(0,0,30)])),"walk through raised real portcullis")
 await tap(1,"interact")
 print("WALLET AFTER PICKUP ",game.jui_conversions.row(1))
 var tool:String="hall_optical_tool"
 check(game.jui_conversions.row(1).tools.get(tool)=="carried","actual original optical technology collected")
 check(main.player(1).map_notice.text.contains("Recovered Mirror Optical Tool"),"native visible pickup notice names the actual technology")
 check(not game.jui_conversions.row(2).tools.has(tool),"actual first pickup does not award second contributor automatically")
 await tap(1,"interact")
 check(game.jui_conversions.row(1).tools.get(tool)=="carried","repeat pickup no duplicate")
 check(await walk(p1,world_points(room,[Vector3(0,0,26.8),Vector3(-2,0,26.8),Vector3(-2,0,20.8),Vector3(0,0,20.8),Vector3(0,0,14.4),Vector3(-2,0,14.4),Vector3(-2,0,9.8),Vector3(0,0,9.8),Vector3(0,0,1.3)])),"native complete room return walk")
 print("COMPLETED NATIVE EXIT ",room.to_local(p1.global_position)," in_front ",POLICY.in_front(room.get_node("ExitGate"),p1,site.row.aperture)," actor ",POLICY.local_actor(main,1)==p1," encounter ",encounter.status())
 await tap(1,"interact")

 check(not main.dungeon_has_visit(1) and main.dungeon_has_visit(2),"actual first owner return leaves second contributor in genuine room")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"no dungeon checkpoint")
 check(JUI.request(main,game,1,tool,"deliver")=="too_far","distant delivery cannot grant")
 # P1 clears actual shared source pad before Larry's later return.
 check(await walk(p1,[gate.to_global(Vector3(0,-.19,3.55)),route[-4]],.32),"first owner physically clears source landing")
 # Larry independently reaches genuine recovered tool and uses mapped B.
 if not check_walk(await walk(p2,world_points(room,[Vector3(0,0,1.6),Vector3(0,0,9.8),Vector3(-2,0,9.8),Vector3(-2,0,14.4),Vector3(0,0,14.4),Vector3(0,0,20.8),Vector3(2,0,20.8),Vector3(2,0,26.8),Vector3(0,0,26.8),Vector3(0,0,30)])),"Larry genuine physical solved altar approach"):quit(11);return
 await tap(2,"interact")
 if not check_walk(game.jui_conversions.row(2).tools.get(tool)=="carried","actual Larry own physical tool pickup after real contribution"):quit(11);return
 check(game.jui_conversions.installed_tools().is_empty() and display.displays.is_empty(),"both actual carried tools not yet world-installed")
 if not check_walk(await walk(p2,world_points(room,[Vector3(0,0,26.8),Vector3(-2,0,26.8),Vector3(-2,0,20.8),Vector3(0,0,20.8),Vector3(0,0,14.4),Vector3(-2,0,14.4),Vector3(-2,0,9.8),Vector3(0,0,9.8),Vector3(0,0,1.3)])),"Larry actual native reverse"):quit(11);return
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2),"actual second personal source exit")
 # Test-only starting position on prior verified public courtyard, then
 # each actual hero physically approaches real Doc and genuine menu.
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO
 p2.global_position=manor.to_global(Vector3(1,0,-5))+Vector3.UP*.12;p2.velocity=Vector3.ZERO
 await frames(18)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual first owner reaches authentic Doc beside new physical shelf")
 main.open_menu(1);await process_frame;var inv=main.menu_for(1);inv._show("inventory");await process_frame
 var give:Button=inv._jui_tool_buttons[tool]
 if not check_walk(is_instance_valid(give) and give.visible and not give.disabled,"first genuine Give Doc inventory button"):quit(12);return
 give.pressed.emit();await process_frame
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and inv._jui_local_result=="ok","actual first delivery commits personal and shared ownership")
 check(doc.speech.text==JUI.delivery_dialogue(tool,true),"authentic actual Doc first-install dialogue")
 inv.close();await frames(30)
 check(game.jui_conversions.installed_tools()==[tool] and display.displays.size()==1 and is_instance_valid(display.displays[tool]),"exact one original recovered optical tool appears physically in Mansion")
 var installed=display.displays[tool];var native_id:int=installed.get_instance_id()
 check(game.jui_conversions.personal_machine_access(1,tool) and not game.jui_conversions.personal_machine_access(2,tool),"first delivery confers only first owner's machine permission")
 check(await walk(p1,[manor.to_global(Vector3(-1,0,-5))]),"first owner clears actual Doc approach")
 check(await walk(p2,[manor.to_global(Vector3(-4,0,-8))]),"actual second owner reaches Doc")
 main.open_menu(2);await process_frame;inv=main.menu_for(2);inv._show("inventory");await process_frame
 var use:Button=inv._doc_machine_button
 check(is_instance_valid(use) and use.visible and not use.disabled,"actual second player can ask Doc for machine")
 use.pressed.emit();await process_frame
 check(inv._jui_local_result=="locked" and doc.speech.text==JUI.DOC_DENIED,"actual second player sees authentic Doc denial despite already installed world tool")
 give=inv._jui_tool_buttons[tool]
 check(is_instance_valid(give) and give.visible and not give.disabled,"second actual carried tool is personally deliverable")
 give.pressed.emit();await process_frame
 check(game.jui_conversions.row(2).tools.get(tool)=="delivered" and inv._jui_local_result=="ok" and doc.speech.text==JUI.delivery_dialogue(tool,false),"authentic Doc snarks at actual duplicate tool but grants own access")
 inv.close();await frames(30)
 check(game.jui_conversions.installed_tools()==[tool] and display.displays.size()==1 and display.displays[tool].get_instance_id()==native_id,"duplicate second delivery preserves exactly same physical Mansion item")
 check(game.jui_conversions.personal_machine_access(1,tool) and game.jui_conversions.personal_machine_access(2,tool),"both actual qualified owner seats now individually permitted")
 check(game.jui_conversions.row(1).parts.is_empty() and game.jui_conversions.row(2).parts.is_empty(),"no unapproved recipe despite both machine entitlements")
 check(JUI.request(main,game,2,"","inspect_machine")=="ok" and doc.speech.text==JUI.DOC_ACCESS,"actual personally qualified second player allowed")
 var save=load("res://scripts/save_game.gd");var path:="user://doc-workshop-actual-native-save.json"
 check(save.save(main,path),"actual SaveGame writes world installed separate from personal wallets")
 var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 check(raw.doc_installed_tools==[tool] and raw.wallets["1"].jui.tools[tool]=="delivered" and raw.wallets["2"].jui.tools[tool]=="delivered","actual serialized one shared install two individual deliveries")
 game.restore_wallets({})
 await frames(30)
 check(game.jui_conversions.installed_tools()==[tool] and not game.jui_conversions.personal_machine_access(1) and display.displays[tool].get_instance_id()==native_id,"physical item permanent even while personal wallet rows absent")
 check(save.load_into(main,path) and game.jui_conversions.personal_machine_access(1,tool) and game.jui_conversions.personal_machine_access(2,tool),"actual native save restores both personal entitlements and shared install")
 await frames(30)
 check(display.displays.size()==1 and display.displays[tool].get_instance_id()==native_id and game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"native reload preserves one actual Mansion item and both genuine ordinary checkpoints")
 print("DOC WORKSHOP ACTUAL MAIN ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(int(failures>0))
func check_walk(ok:bool,label:String)->bool:check(ok,label);return ok
