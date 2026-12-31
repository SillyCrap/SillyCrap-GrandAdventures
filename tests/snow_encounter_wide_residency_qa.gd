extends SceneTree
## Actual production directors/real imported actors and complete authored
## Jade town on baked source ground. The compact scope enrolls a test-only
## pack, not a real chapter completion token; all combat residency and real
## attack/steering calls are production functions.
const TOWN=preload("res://scripts/world/jade_town.gd")
const ROUTE=preload("res://scripts/opening_chapter_route.gd")
var OPEN:Script
var ENEMY:Script
class Level extends RefCounted:
 var high:Node3D
 var campfires:Array=[]
class Seat extends RefCounted:
 var slot:int
 var pet:Node3D
 var remote:=false
 var leaving:=false
class Hero extends CharacterBody3D:
 signal respawned
 var controlled:=true
 var puppet:=false
 var roster_dormant:=false
 var menu_input_blocked:=false
 var death_active:=false
 var fainted:=false
 var bubble_visit:=false
 var damage:=3
 var knocks:=0
 func can_return_to_checkpoint()->bool:return not death_active
 func set_injury_health(left:int,_source:StringName):damage=left
 func clear_injury_health(_source:StringName):damage=3
 func knocked(_direction:Vector3,_punch:bool):knocks+=1
class Board extends Node3D:
 var players:Array=[]
 var state:=1
 var guest:=false
 var net
 var level:=Level.new()
 var exploration_map
 var in_cutscene:=false
 var menus:Array=[]
 func is_playing()->bool:return state==1
 func player(slot):
  for row in players:
   if row.slot==slot:return row
  return null
 func menu_for(slot):return self if menus.has(slot) else null
class Cinema extends Node:
 var beat:="precombat"
 var token:=901
var grid:Dictionary
var board:Board
var ground:StaticBody3D
var d:Node3D
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func ck(ok:bool,what:String):
 checks+=1
 if not ok:fails+=1
 print("WIDE RESIDENCY ","PASS " if ok else "FAIL ",what)
func ground_y(x:float,z:float)->float:
 var fx:=clampf((x-float(grid.x))/float(grid.step),0.,float(grid.w)-1.001);var fz:=clampf((z-float(grid.z))/float(grid.step),0.,float(grid.d)-1.001)
 var i:=int(fx);var j:=int(fz);var u:=fx-i;var v:=fz-j;var w:=int(grid.w);var k:=j*w+i;var h:Array=grid.h
 return h[k]+(h[k+1]-h[k])*u+(h[k+w]-h[k])*v if u+v<=1. else h[k+w+1]+(h[k+w]-h[k+w+1])*(1.-u)+(h[k+1]-h[k+w+1])*(1.-v)
func floor_at(uv:Vector2)->Vector3:
 return Vector3(uv.x,ground_y(uv.x,uv.y)+.045,uv.y)
func add_hero(slot:int,at:Vector3)->Hero:
 var p:=Hero.new()
 var col:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.3;shape.height=1.0;col.shape=shape;col.position.y=.5;p.add_child(col)
 board.add_child(p);p.global_position=at
 var s:=Seat.new();s.slot=slot;s.pet=p;board.players.append(s)
 return p
func tick(dt:=1./60.):
 await physics_frame;d._physics_process(dt)
func pose(p:Hero,uv:Vector2):
 p.global_position=floor_at(uv);await tick()
func read_pack()->Array:
 return d.pack_for(ROUTE.AMBUSH_ID)
func ids()->Array:return read_pack().map(func(a):return a.get_instance_id())
func run():
 OPEN=load("res://scripts/opening_story_ambush.gd");ENEMY=load("res://scripts/snow_enemy.gd")
 var game=root.get_node("Game");game.reset();game.opening_chapter.restore({"version":1,"stage":"initial_ambush","route_leg":0})
 grid=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/opening_jade_ground/jade-latest-height.json"))
 board=Board.new();root.add_child(board);board.level.high=Node3D.new();board.add_child(board.level.high)
 ground=StaticBody3D.new();ground.name="JadeGround";board.add_child(ground)
 for path in DirAccess.get_files_at("res://tests/fixtures/opening_jade_ground"):
  if path.ends_with(".res"):
   var col:=CollisionShape3D.new();col.shape=load("res://tests/fixtures/opening_jade_ground/"+path);ground.add_child(col)
 var town:=Node3D.new();town.name="ActualJadeTown";board.add_child(town)
 var made:=TOWN.build(town,ground_y)
 ck(made.has("Streets") and made.has("Bakery") and made.has("GoldenHall"),"actual source full Jade roofs, walls, market and street")
 var fire:=Node3D.new();board.add_child(fire);fire.position=floor_at(Vector2(-119.6,-95.8));board.level.campfires.append(fire)
 d=OPEN.new().configure(board);board.add_child(d);d.current_ground=ground;d.surveyed=true;d.set_physics_process(false)
 await physics_frame;await physics_frame
 var p:=add_hero(1,floor_at(Vector2(-133.,-56.8)))
 await physics_frame
 var group:Dictionary=d.zones[ROUTE.AMBUSH_ID]
 ck(d._physically_present(p,ROUTE.AMBUSH_ID,false),"actual narrow source entry still qualifies")
 p.global_position=floor_at(Vector2(-119.5,-82.))
 await physics_frame
 ck(not d._physically_present(p,ROUTE.AMBUSH_ID,false),"no fresh spawn in market")
 p.global_position=floor_at(Vector2(-133.,-56.8));await physics_frame
 var picked:Array[Vector3]=[]
 for center in d._ordered_fixed_anchors(d.site,Vector2(p.global_position.x,p.global_position.z)):
  picked=d._formation(d.site,p.global_position,center,0.,false)
  if picked.size()==3:break
 ck(picked.size()==3,"real source formation on exact Jade terrain")
 if picked.size()!=3:quit(1);return
 group.active=true;group.occupants[1]=p;group.health[1]=3;group.max_players=1;d.story_token=901
 for i in 3:
  var a=ENEMY.new().build(d,ROUTE.AMBUSH_ID,picked[i],i==2,1,true);d.add_child(a);a.set_physics_process(false);group.pack.append(a)
 var original:=ids()
 # Actual cinematic uses its token and pauses enemies. Simulate a brief
 # support loss/camera move while that token is still held.
 var cinema:=Cinema.new();cinema.name="OpeningCinematics";board.add_child(cinema)
 var saved_ground=ground;d.current_ground=null
 await tick(.5)
 ck(ids()==original and group.active and d.story_token==901,"same three actors and story token through precombat support/camera lease")
 d.current_ground=saved_ground;cinema.beat="";cinema.token=0
 await tick()
 # Actual production injury method; enemy hits and health recorded rather
 # than synthesizing a replacement damage system.
 var e:Node3D=read_pack()[0]
 e.emerge_left=0.;e.collision_layer=1
 # Real accepted hit at point-blank range on the source street.
 p.global_position=e.global_position+Vector3(0.,.025,1.35);await tick()
 ck(d.accept_enemy_strike(e,p,Vector3.BACK,1.),"real authoritative hit outside cinematic")
 ck(group.health[1]==2 and p.damage==2,"personal health decreases once")
 # Damage enemy with its actual native accepted ram (bypass no damage API).
 await tick()
 var dir:Vector3=(e.global_position-p.global_position).slide(Vector3.UP).normalized()
 ck(d.accept_player_ram(e,p,dir,1.4,51),"real accepted ram on original enemy")
 var enemy_life:int=e.life
 ck(enemy_life<e.maximum_life,"enemy damage recorded on original native actor")
 # Step out of the old 4.8m encounter across real gate road, market and
 # north-town street; preserve body IDs even when heading beats are blocked.
 for uv in [Vector2(-119.,-58.3),Vector2(-119.4,-64.),Vector2(-118.8,-70.),Vector2(-119.6,-80.),Vector2(-126.,-92.),Vector2(-135.5,-120.)]:
  await pose(p,uv);await tick(.25)
  ck(ids()==original and group.health[1]==2 and e.life==enemy_life,"same IDs/health at actual town coordinate "+str(uv))
 ck(d._lifetime_near(ROUTE.AMBUSH_ID,p.global_position),"opposite town side retains active pack")
 ck(d._target_radius(ROUTE.AMBUSH_ID)>=100.,"town-sized real target radius")
 # Actual route around bakery: a direct diagonal is blocked; route aid
 # must choose a collision-tested public street heading toward market.
 e.global_position=floor_at(Vector2(-131.,-57.8));await pose(p,Vector2(-119.4,-75.))
 var straight:Vector3=(p.global_position-e.global_position).slide(Vector3.UP)
 var vis:bool=d._street_clear(e.global_position,p.global_position)
 var heading:Vector3=d.pursuit_direction(e,p,straight)
 ck(not vis and d._street_graph!=null and d._street_graph.get_point_count()>=8,"actual source wall/storefront obstructs straight line; bounded graph built")
 ck(heading.length()>.1 and heading.normalized().dot(straight.normalized())<.985,"real steering takes a street waypoint rather than clipping through storefront")
 ck(d.closest_target(ROUTE.AMBUSH_ID,e.global_position)==p,"opposite market street is actual target, not standby")
 # Native enemy physics must actually advance from gate toward market.
 var first:Vector3=e.global_position;print("CHASE start ",first," others ",read_pack().map(func(a):return a.global_position));e.set_physics_process(true)
 for i in 360:
  await tick()
  if i%60==0:print("CHASE ",i," pos=",e.global_position," target=",e.target," floor=",e.is_on_floor()," vel=",e.velocity," heading=",d._street_heading.get(e.get_instance_id(),{}))
 e.set_physics_process(false)
 print("CHASE END ",e.global_position," moved=",e.global_position.distance_to(first))
 ck(e.global_position.distance_to(first)>8. and e.global_position.z<-62.,"same actor actually pursues through source Gate Street into Market Street")
 ck(ids()==original,"pursuit does not destroy or spawn actors")
 # Menu and brief absent support are residency only, not healing.
 board.menus=[1];await tick(.3);board.menus=[]
 var keep=d.current_ground;d.current_ground=null;await tick(.2);d.current_ground=keep
 ck(ids()==original and group.health.has(1),"temporary menu/support doesn't reset encounter")
 var p2:=add_hero(2,floor_at(Vector2(-119.,-58.3)));await tick()
 ck(group.occupants.has(2) and group.health[2]==3 and group.health.has(1),"second local seat joins independent health")
 var prior_hits:int=e.hits_taken
 var p3:=add_hero(3,floor_at(Vector2(-117.,-58.3)))
 var p4:=add_hero(4,floor_at(Vector2(-121.,-58.3)))
 var p5:=add_hero(5,floor_at(Vector2(-128.,-57.8)))
 await tick()
 ck(group.max_players==5 and group.health.has(3) and group.health.has(4) and group.health.has(5) and ids()==original and e.hits_taken==prior_hits,"five local seats join same three actors, retain damage, independent health")
 # Checkpoint reset legitimately restores one seat, not the other seat.
 p.global_position=fire.global_position;p.respawned.emit();await tick()
 ck(group.active and ids()==original and d.remaining_hits(ROUTE.AMBUSH_ID,1)==3,"actual checkpoint-return signal clears only one seat's injury")
 p.global_position=Vector3(400.,40.,400.);p2.global_position=Vector3(402.,40.,400.);p3.global_position=Vector3(404.,40.,400.);p4.global_position=Vector3(406.,40.,400.);p5.global_position=Vector3(408.,40.,400.)
 await tick(.5)
 ck(group.active and ids()==original,"genuine long exit starts grace, no frame-edge destruction")
 await tick(1.4);await process_frame
 ck(not group.active and read_pack().is_empty(),"true far departure retires once, no completion reward")
 ck(game.opening_chapter.stage()=="initial_ambush","retreat cannot grant real story progress")
 board.queue_free();await process_frame;await physics_frame
 print("WIDE RESIDENCY TOTAL ",checks-fails,"/",checks)
 quit(1 if fails else 0)
