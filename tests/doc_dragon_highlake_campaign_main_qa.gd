extends SceneTree
## Genuine resident Main remote original HighLake public approach, actual hydraulic/guardian/pearl
## receipt, exact physical return and personal Doc wallet. Isolated QA only.
const PLAN:=preload("res://scripts/rider_waite_guide_plan.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const DRIVER:=preload("res://tests/dragon_native_fight_driver.gd")
const ID:="dragon_kings_vault"
const TOOL:="dragon_vault_pearl"
var main
var p1
var p2
var passed:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 passed+=int(ok);failures+=int(not ok);print("DOC DRAGON MAIN ","PASS " if ok else "FAIL ",label);return ok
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
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/doc-dragon-highlake-native-route.json"))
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
   print("DOC DRAGON native walk BLOCK ",p.char_name," actual ",p.global_position," goal ",target," death ",p.death_active);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
# The safe return marker is intentionally z2.4, outside the native
# 1.9m entry interaction. Take a real final short walk across the
# actual supported stone landing to its forward edge; no range change.
func approach_gate(p,gate:Node3D,pad:Node3D,aperture:Vector2)->bool:
 var at:=gate.to_global(Vector3(0,0,1.78))
 var h:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.75,at-Vector3.UP*.75,POLICY.FLOOR_MASK,[p.get_rid()]))
 var slab:=pad.get_parent().get_node_or_null("NativeWeatheredStoneReturnPad")
 if h.is_empty() or h.collider!=slab or h.normal.y<.99:return false
 if not await walk(p,[h.position],.065):return false
 print("DOC DRAGON actual deliberate approached native supported aperture ",p.char_name," floor ",h.position," local ",gate.to_local(p.global_position)," grounded ",p.is_on_floor())
 return POLICY.in_front(gate,p,aperture)
func local_walk(p,room:Node3D,points:Array,tol:=.17)->bool:
 var out:Array=[]
 for at:Vector3 in points:out.append(room.to_global(at))
 return await walk(p,out,tol)
func tap(slot:int,action:String)->void:
 main.player(slot).pet.forced={};var a:="p%d_%s"%[slot,action];Input.action_press(a);await frames(2);Input.action_release(a);await frames(6)
func actual_road_sight(high:Node3D,ground:Node3D,origin:Vector3)->Dictionary:
 var plan=load("res://scripts/high_lake_landform.gd");var mountain=load("res://scripts/high_mountain.gd");var trail:Array=[];var eyes:Array=[]
 for p:Vector3 in mountain.TRAIL:trail.append(Vector3(p.x,p.z,p.y))
 var ignore:Array[RID]=[p1.get_rid(),p2.get_rid()];var space:=root.get_world_3d().direct_space_state
 for line:Array in [trail,plan.PATH,plan.SHORE,plan.VISTA_SPUR,plan.SOUTH_PATH,plan.NORTH_PATH,plan.LAKE_DESCENT,plan.WATERFALL_VIEW_CORRIDOR,plan.VIEW_WEST]:
  for i in line.size()-1:
   var a:Vector3=line[i];var b:Vector3=line[i+1];var n:=maxi(1,ceili(a.distance_to(b)/1.4))
   for k in range(n+1):
    var p:=a.lerp(b,float(k)/n)
    if p.distance_to(origin)>65.:continue
    var y:float=high.land_face_y(p.x,p.z);var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+1.8,p.z),Vector3(p.x,y-1.2,p.z),1,ignore))
    if h.is_empty() or h.collider!=ground or h.normal.y<.76 or absf(h.position.y-p.y)>1.:continue
    eyes.append(h.position)
 var core:=0;var roof:=0
 for p:Vector3 in eyes:
  for h:float in [1.45,2.30]:
   var at:=p+Vector3.UP*h
   core+=int(space.intersect_ray(PhysicsRayQueryParameters3D.create(at,origin+Vector3.UP*1.65,POLICY.BODY_MASK,ignore)).is_empty())
   roof+=int(space.intersect_ray(PhysicsRayQueryParameters3D.create(at,origin+Vector3.UP*3.95,POLICY.BODY_MASK,ignore)).is_empty())
 return {"total":eyes.size()*2,"core":core,"roof":roof}
func finish(code:int)->void:
 print("DOC DRAGON ACTUAL MAIN SUMMARY ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(code)
func run()->void:
 var jui=load("res://scripts/jui_conversion_runtime.gd")
 var save=load("res://scripts/save_game.gd")
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet;var game=root.get_node("Game")
 var manor:Node3D=main.level.get_node("ScaryMansion");var doc=main.folk.by_name.get(PLAN.SPECS[0].name)
 check(is_instance_valid(doc),"authentic Doc loaded in real resident Main")
 # Keep passive original Larry on a genuine ordinary safe courtyard
 # while P1 fights, not exposed to unrelated ordinary checkpoint bears.
 p2.global_position=manor.to_global(Vector3(4.,0.,-8.))+Vector3.UP*.12;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(20)
 if not check(p2==main.player(2).pet and p2.controlled and p2.is_on_floor() and not p2.death_active,"passive real Larry occupies genuinely supported ordinary mansion courtyard"):await finish(2);return
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(20)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual native entry to authentic Doc courtyard")
 check(jui.request(main,game,1,"","accept_doc")=="ok" and game.jui_conversions.row(1).doc_quest and not game.jui_conversions.row(2).doc_quest,"personal Doc quest accepted only P1")
 var route:=native_points();var high:Node3D=main.level.high;var source:Node3D=high.get_node("HighLakeAdventure");var original_land:Node3D=high.get_node("Land/Ground");var land:Node3D=high.get_node("Land");var source_things=land.get_node("Things");var source_count:int=source_things.list.size();var source_children:=source.get_child_count()
 if not check(land.get_meta("dragon_highlake_tread_exact",false) and land.get_meta("weaver_summit_treads_exact",false),"actual full native original source independent Dragon4 and Weaver3 exact render row publication"):await finish(2);return
 # QA only initial placement on actual original secluded HighLake public trail proven
 # by prior native both-body scope; never move the actor during traversal.
 p1.global_position=route[0]+Vector3.UP*.10;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(24)
 var cp1:Vector3=game.checkpoint_for(1);var cp2:Vector3=game.checkpoint_for(2)
 var cam1:int=main.player(1).cam.cam.cull_mask;var cam2:int=main.player(2).cam.cam.cull_mask;var cam1_env:Environment=main.player(1).cam.cam.environment;var cam2_env:Environment=main.player(2).cam.cam.environment
 var owner=main.get_node_or_null("DungeonSurfaceOwner")
 print("DRAGON SOURCE diagnostic actual owner ",owner," source actor ",p1.global_position," grounded ",p1.is_on_floor()," controlled ",p1.controlled," fallback ",p1.death_active," expected start ",route[0])
 print("DRAGON SOURCE actual original lake path ",source.get_path()," original source ",high.rock.resource_path," native ground ",original_land.get_path()," real source owner ",owner)
 if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(ID),1200),"actual real source owner mounts native Dragon recess"):
  print("DRAGON SOURCE diagnostic failed gate owner ",owner," P1 actual ",p1.global_position," on_floor ",p1.is_on_floor()," tried ",owner._attempted_near if is_instance_valid(owner) else {}," mounted ",owner.gates.keys() if is_instance_valid(owner) else []);await finish(2);return
 check(high.get_node("HighLakeAdventure")==source and source.get_child_count()==source_children and high.get_node("Land/Ground")==original_land and source_things.list.size()==source_count,"real original HighLake home/shore scene and native terrain/scatter roster unchanged")
 var site:Dictionary=main.dungeon_campaign.sites[ID];var room:Node3D=site.room;var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad")
 var sight:=actual_road_sight(high,original_land,site.surface.global_position)
 print("DOC DRAGON full actual Main ordinary native road eye witnesses ",sight)
 if not check(int(sight.total)>=100 and int(sight.core)==0,"actual full native ordinary HighLake roads cannot see core of genuine rooted rock recess"):await finish(3);return
 if not check(await walk(p1,route),"real Stiffles full native public off-road approach climbs visible original stone steps") or not check(await approach_gate(p1,gate,pad,site.row.aperture),"actual deliberate final supported physical native aperture before mapped B"):await finish(3);return
 await tap(1,"interact")
 if not check(main.dungeon_has_visit(1),"actual P1 enters original Dragon source room via B"):await finish(4);return
 check(main.player(1).cam.cam.cull_mask==(1<<4) and p1.has_meta("dungeon_visual_lease") and main.player(2).cam.cam.cull_mask==cam2 and not p2.has_meta("dungeon_visual_lease"),"actual isolated native Dragon room camera and ordinary P2 unaffected")
 var dark:Environment=main.player(1).cam.cam.environment
 check(is_instance_valid(dark) and dark.ambient_light_source==Environment.AMBIENT_SOURCE_DISABLED and is_zero_approx(dark.ambient_light_energy) and room.under_honey_lights.size()==9 and main.player(2).cam.cam.environment==cam2_env,"actual owner-only dark Dragon practical lights/honey illumination and ordinary P2 environment unchanged")
 var enc=main.dungeon_campaign.session._encounters[ID]
 if not check(await local_walk(p1,room,[Vector3(4.2,0,3.4)]),"actual hydraulic intake approach"):await finish(5);return
 await tap(1,"interact");check(room.intake,"actual mapped B hydraulic intake opens")
 await frames(275);check(absf(room.float_deck.position.y)<.025,"actual moving bamboo raft aligned to native floor")
 if not check(await local_walk(p1,room,[Vector3(0,0,4.8),Vector3(0,0,10.4),Vector3(0,0,15.1),Vector3(2.5,0,16.3)]),"actual native raft crossing to original guarded island"):await finish(6);return
 for i:int in [0,1]:
  if not check(await DRIVER.run(room,p1,enc,i,func():return main.dungeon_has_visit(1)),"actual real native mapped supported attacks defeat guardian "+str(i)):await finish(7);return
 if not check(await local_walk(p1,room,[Vector3(0,0,15.1),Vector3(-3.65,0,15.2)]),"actual spillway selector physical approach"):await finish(8);return
 await tap(1,"interact");check(room.spillway,"real mapped B releases physical hydraulic bridge")
 await frames(320);check(absf(room.bridge.position.y)<.025,"real lowered bridge aligns to native floor")
 if not check(await local_walk(p1,room,[Vector3(0,0,17.5),Vector3(0,0,22.16),Vector3(0,0,31.8),Vector3(0,0,32.9)]),"actual bridge crossing to guarded original Pearl"):await finish(9);return
 check(enc.status().complete,"two real original guardians defeated")
 await tap(1,"interact")
 check(game.jui_conversions.row(1).tools.get(TOOL)=="carried" and not game.jui_conversions.row(2).tools.has(TOOL),"actual guarded Dragon Pearl carried only by earning actor")
 await tap(1,"interact");check(game.jui_conversions.row(1).tools.get(TOOL)=="carried","repeat pickup cannot mint another Pearl")
 if not check(await local_walk(p1,room,[Vector3(0,0,31.8),Vector3(0,0,22.16),Vector3(0,0,17.5),Vector3(0,0,15.1),Vector3(0,0,10.4),Vector3(0,0,4.8),Vector3(0,0,1.3)]),"same actual native hero returns from Pearl across real bridge and raft"):await finish(10);return
 var ret:Vector3=pad.global_position+Vector3.UP*.065
 await tap(1,"interact");check(not main.dungeon_has_visit(1) and p1.global_position.distance_to(ret)<.5,"real P1 mapped B exact native return pad")
 check(main.player(1).cam.cam.cull_mask==cam1 and main.player(1).cam.cam.environment==cam1_env and not p1.has_meta("dungeon_visual_lease") and game.checkpoint_for(1)==cp1,"original camera and ordinary checkpoint unchanged")
 # Native physical reverse route clears the single original pad for Larry.
 var reverse:=route.duplicate();reverse.reverse()
 if not check(await walk(p1,reverse),"actual P1 native reverse off-road route"):await finish(11);return
 # The actual earning actor is now outside the dungeon and has
 # physically reverse-walked the native surface path. Finish real Doc
 # handoff and persist genuine earned wallet before testing another seat.
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(20)
 if not check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual carrying owner physical Doc approach"):await finish(16);return
 main.open_menu(1);await process_frame;var inventory=main.menu_for(1)
 if not is_instance_valid(inventory):await finish(16);return
 inventory._show("inventory");await process_frame;var give:Button=inventory._jui_tool_buttons.get(TOOL)
 if not check(is_instance_valid(give) and give.visible and not give.disabled,"actual inventory Give Doc button for owned Pearl"):await finish(17);return
 give.pressed.emit();await process_frame
 if not check(game.jui_conversions.row(1).tools.get(TOOL)=="delivered" and game.jui_conversions.row(1).parts.is_empty(),"actual Doc receives Pearl; no owner-unapproved power recipe"):await finish(17);return
 var path:="user://doc-dragon-highlake-native-qa-save.json"
 if not check(save.save(main,path),"actual native SaveGame writes genuine completed earned Pearl wallet before independent seat test"):await finish(17);return
 inventory.close();await frames(12)
 if not check(p2==main.player(2).pet and p2.controlled and p2.is_on_floor() and not p2.death_active,"passive ordinary Larry remains native eligible after long genuine P1 encounter"):await finish(12);return
 if not check(await wait_for(func():return not main.dungeon_campaign.sites.has(ID) and not owner.gates.has(ID),1200),"actual original source naturally unmounts with no active visitor and both seats genuinely away"):
  print("DOC DRAGON actual source unmount diagnostic gates ",owner.gates.keys()," sites ",main.dungeon_campaign.sites.keys()," attempted ",owner._attempted_near," P1 ",p1.global_position," P2 ",p2.global_position," visits ",main.dungeon_campaign.has_visitors());await finish(12);return
 p2.global_position=route[0]+Vector3.UP*.10;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(24)
 if not check(await wait_for(func():return main.dungeon_campaign.sites.has(ID),1200),"actual source naturally safely remounted for Larry"):
  print("DOC DRAGON actual Larry remount diagnostic gates ",owner.gates.keys()," sites ",main.dungeon_campaign.sites.keys()," attempted ",owner._attempted_near," P2 ",p2.global_position," original actor ",p2==main.player(2).pet," controlled ",p2.controlled," floor ",p2.is_on_floor()," dead ",p2.death_active," fainted ",p2.fainted," puppet ",p2.puppet," roster dormant ",p2.roster_dormant," no source ",owner._dragon_source()==null)
  if not owner.gates.has(ID):print("DOC DRAGON current actual original native source floor ready ",owner._dragon_floor_ready(owner._dragon_source(),load("res://scripts/dungeons/dungeon_catalog.gd").approved_site(ID)))
  await finish(12);return
 site=main.dungeon_campaign.sites[ID];room=site.room;gate=site.surface.get_node("Threshold");pad=site.surface.get_node("ReturnPad");ret=pad.global_position+Vector3.UP*.065
 cp2=game.checkpoint_for(2);var spawn2:Vector3=game.checkpoint_spawn_for(2)
 if not check(await walk(p2,route),"actual Larry complete native off-road approach and stairs") or not check(await approach_gate(p2,gate,pad,site.row.aperture),"actual Larry deliberate final supported native aperture"):await finish(12);return
 await tap(2,"interact")
 if not check(main.dungeon_has_visit(2),"native Larry independently enters without borrowing Doc quest"):await finish(13);return
 check(await local_walk(p2,room,[Vector3(0,0,1.3)]),"actual Larry physical chamber exit threshold")
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2) and p2.global_position.distance_to(ret)<.5 and game.checkpoint_for(2)==cp2 and not game.jui_conversions.row(2).tools.has(TOOL),"actual Larry exact native return without Pearl or checkpoint")
 if not check(await approach_gate(p2,gate,pad,site.row.aperture),"actual Larry walks from exact supported returned pad to native vortex aperture"):await finish(14);return
 await tap(2,"interact")
 if not check(main.dungeon_has_visit(2),"actual Larry independent repeat entry"):await finish(15);return
 var obstacle:=StaticBody3D.new();obstacle.collision_layer=1;main.add_child(obstacle);var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.4,2.2,.4);col.shape=box;obstacle.add_child(col);obstacle.global_position=pad.global_position+Vector3.UP*1.1;await frames(3)
 check(await local_walk(p2,room,[Vector3(0,0,1.3)]),"actual Larry reaches original exit when surface obstructed")
 var recovery_events:Array=[];p2.respawned.connect(func():recovery_events.append({"actual":p2.global_position,"registered":game.checkpoint_spawn_for(2)}))
 await tap(2,"interact");await frames(30)
 check(not main.dungeon_has_visit(2) and recovery_events.size()==1 and recovery_events[0].actual.distance_to(spawn2)<.05 and recovery_events[0].registered.distance_to(spawn2)<.05,"actual blocked return invokes exact ordinary seat checkpoint recovery signal")
 check(game.checkpoint_for(2)==cp2 and not p2.has_meta("dungeon_visual_lease") and not game.jui_conversions.row(2).tools.has(TOOL) and p2.is_on_floor(),"blocked native recovery settles and no checkpoint/tool/lease change")
 obstacle.queue_free();await frames(4)
 check(save.load_into(main,path) and game.jui_conversions.row(1).tools.get(TOOL)=="delivered" and not game.jui_conversions.row(2).tools.has(TOOL),"actual native SaveGame reload restores only earning seat")
 await finish(int(failures>0))
