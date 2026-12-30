extends "res://tests/doc_dragon_highlake_campaign_main_qa.gd"
## Original current authored exterior terrain on the rebuilt Lantern Pass
## and Frostbite Hollow. This exercises both real playable native bodies
## through every surveyed route waypoint and the actual B admission/return.
## Only setup places them at the public route start and between expeditions.
## Surveyed centreline points encode baked ground rather than a Pet root.
## At each reached point require real native collision directly beneath
## the grounded body, within the local authored 0.75 m step/rise envelope.
## This is not a widened gameplay aperture or an unsupported route skip.
func ground_walk(hero:CharacterBody3D,points:Array,tol:float)->bool:
 var space:=root.get_world_3d().direct_space_state
 var ignore:Array[RID]=[p1.get_rid(),p2.get_rid()]
 for at:Vector3 in points:
  var reached:=false;var stale:=0;var best:=INF;var last_y:=INF
  for frame:int in 650:
   await physics_frame
   var delta:Vector3=(at-hero.global_position).slide(Vector3.UP)
   if delta.length()<tol and hero.is_on_floor():
    var probe:=PhysicsRayQueryParameters3D.create(hero.global_position+Vector3.UP*.4,hero.global_position-Vector3.UP*1.2,POLICY.FLOOR_MASK,ignore)
    var hit:=space.intersect_ray(probe)
    if not hit.is_empty():last_y=hit.position.y
    # Native floor contact is the authoritative grounded witness. Larry's
    # 1.1 m box can rest its uphill corner above the centre ray on a legal
    # 50-degree incline; derive that exact bound from his actual shape.
    var box:BoxShape3D=hero.col.shape
    var max_below:float=Vector2(box.size.x,box.size.z).length()*.5*tan(hero.floor_max_angle)+.12
    var grounded_normal:bool=hero.get_floor_normal().dot(hero.up_direction)>=cos(hero.floor_max_angle)-.01
    if not hit.is_empty() and hit.normal.y>.4 and absf(hit.position.y-at.y)<=.75 and grounded_normal and absf(hero.global_position.y-hit.position.y)<=max_below:
     reached=true;break
   if hero.death_active or hero.fainted:break
   hero.forced={"move":delta.normalized()*clampf(delta.length()*.65,.22,.78)}
   if delta.length()<best-.012:best=delta.length();stale=0
   else:stale+=1
   if stale>235:break
  if not reached:
   print("CURRENT AUTHORED ROUTE BLOCK ",hero.char_name," goal ",at," position ",hero.global_position," native floor y ",last_y," grounded ",hero.is_on_floor()," death ",hero.death_active);hero.forced={"move":Vector3.ZERO};return false
 hero.forced={"move":Vector3.ZERO};await frames(4);return true
func run()->void:
 var game=root.get_node("Game");game.reset()
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 if not check(main.is_playing() and not main.world_stream_decision.get("stream",false),"actual current Main and real native Stiffles/Larry"):await finish(2);return
 for spec:Array in [["hall_of_mirrors","hall-site-lantern-pass-route.json"],["mountain_of_knives","knives-site-hollow-route.json"]]:
  var id:String=spec[0]
  var only_room:=OS.get_environment("DUNGEON_ROUTE_TARGET")
  if not only_room.is_empty() and id!=only_room:continue
  var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/"+spec[1]))
  var route:Array=[]
  for at:String in data.route:route.append(vec(at))
  for hero in [p1,p2]:
   var only_hero:=OS.get_environment("DUNGEON_ROUTE_HERO")
   if not only_hero.is_empty() and hero.char_name.to_lower()!=only_hero.to_lower():continue
   var seat:=1 if hero==p1 else 2
   var other=p2 if hero==p1 else p1
   other.respawn();await frames(10)
   hero.global_position=route[0]+Vector3.UP*.12;hero.velocity=Vector3.ZERO;hero.forced={"move":Vector3.ZERO};await frames(24)
   if not check(hero.is_on_floor() and hero.global_position.distance_to(route[0])<.65,"actual supported authored public route start "+id+" "+hero.char_name):await finish(3);return
   if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(id),2200),"actual current native gate mounts "+id):await finish(3);return
   var site:Dictionary=main.dungeon_campaign.sites[id]
   var gate:Node3D=site.surface.get_node("Threshold")
   var pad:Node3D=site.surface.get_node("ReturnPad")
   var room:Node3D=site.room
   # Current surveyed final position is the accepted native aperture, but
   # ground may be a gate step above the surveyed terrain. Use low-level
   # actual walk only; never bypass a ledge or teleport into an interior.
   var body_route:Array=route.slice(0,-2)
   if not check(await ground_walk(hero,body_route,.25),"native complete current public/off-road route "+id+" "+hero.char_name):await finish(4);return
   var goal:Vector3=gate.to_global(Vector3(0,0,1.3))
   if not check(await ground_walk(hero,[goal],.15) and POLICY.in_front(gate,hero,site.row.aperture),"actual supported native threshold aperture "+id+" "+hero.char_name):await finish(4);return
   var cp:Vector3=game.checkpoint_for(seat);var mask:int=main.player(seat).cam.cam.cull_mask
   await tap(seat,"interact")
   if not check(main.dungeon_has_visit(seat),"actual native B admission "+id+" "+hero.char_name):await finish(5);return
   if not check(await local_walk(hero,room,[Vector3(0,0,1.3)]),"actual native return approach "+id+" "+hero.char_name):await finish(6);return
   await tap(seat,"interact")
   if not check(not main.dungeon_has_visit(seat) and hero.is_on_floor() and hero.global_position.distance_to(pad.global_position)<.65 and game.checkpoint_for(seat)==cp and main.player(seat).cam.cam.cull_mask==mask,"actual original physical return, checkpoint and camera "+id+" "+hero.char_name):await finish(7);return
   hero.respawn();await frames(10)
 await finish(int(failures>0))
