extends SceneTree
const MAP := preload("res://scripts/exploration_map.gd")
const SAVE := preload("res://scripts/save_game.gd")
const E := "snow_east_approach"
const W := "snow_west_approach"
class P:
	var slot := 1
	var pet: Pet
	var remote := false
	var leaving := false
class L extends Node3D:
	var ice
class M extends Node3D:
	var guest := false
	var playing := true
	var players := []
	var level := L.new()
	var exploration_map := MAP.new()
	var quests
	var weather
	var quest_compass
	var story
	var narrator
	func _ready():add_child(level)
	func is_playing()->bool:return playing
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
var ok:=0
var bad:=0
var game
var main:M
var map:MAP
var state
func check(condition:bool,name:String):
	if condition:ok+=1
	else:bad+=1;push_error(name)
func _initialize():call_deferred("run")
func sample(slot:int,at:Vector3,grounded:=true,actor:=1):
	state._clock+=1
	var origin:String=str(state._journeys.get(slot,{}).get("origin",""))
	state._record(slot,actor,at,map.snow_travel_town(at),map.snow_travel_town(at,origin,3.0),grounded,.05)
func dwell(slot:int,at:Vector3,actor:=1):
	for n in 48:sample(slot,at,true,actor)
func walk(slot:int,a:Vector3,b:Vector3,actor:=1):
	var n:=ceili(a.distance_to(b)/.5)
	for i in range(1,n+1):sample(slot,a.lerp(b,float(i)/n),true,actor)
	dwell(slot,b,actor)
func remaining(id:String)->int:return int(state.save_state().get(id,0))
func new_actor(slot:int,at:Vector3)->P:
	var pl:=P.new();pl.slot=slot;pl.pet=Pet.new();pl.pet.prefix="p%d_"%slot
	var cs:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.9,1.55,.9);cs.shape=box;cs.position.y=.775
	pl.pet.add_child(cs);pl.pet.position=at;main.add_child(pl.pet);main.players.append(pl);return pl
func run():
	main=M.new();root.add_child(main);game=root.get_node("Game");game.reset();state=game.snow_encounters;map=main.exploration_map
	var a:=Vector3(0,0,3);var b:=Vector3(-120,-31.5,-82);var c:=Vector3(-177,-32,-90);var d:=Vector3(-82,69,-418)
	check(game.snow_zone_ready(E) and game.snow_zone_ready(W),"new adventure both ready")
	check(not game.snow_zone_ready("unknown"),"unknown zone denied")
	game.snow_zone_cleared("bogus")
	check(state.save_state().is_empty(),"unknown clear ignored")
	game.snow_zone_cleared(E);game.snow_zone_cleared(E)
	check(remaining(E)==2 and game.snow_zone_ready(W),"full clear only one zone, repeated completion harmless")
	check(map.snow_travel_town(a)=="lantern_town" and map.snow_travel_town(b)=="jade_valley","actual fixed atlas town entries")
	check(map.snow_travel_town(c)=="honey_bog" and map.snow_travel_town(d)=="lantern_pass","actual bog and pass")
	check(map.snow_travel_town(Vector3(55,32,-58))=="","dock excluded")
	check(map.snow_travel_town(a+Vector3(0,30,0))=="","airborne over town excluded")
	check(map.register_atlas_site("three_lantern_city",Vector3(80,100,-400)),"real city registration")
	check(map.snow_travel_town(Vector3(80,100,-400))=="three_lantern_city","new registered city qualifies")
	check(map.register_atlas_site("haunted_mansion",Vector3(10,100,-500)) and map.snow_travel_town(Vector3(10,100,-500))=="","estate not town")
	dwell(1,a);dwell(2,a,2)
	check(remaining(E)==2,"spawn arrivals not travel")
	walk(1,a,a+Vector3(25,0,0));walk(1,a+Vector3(25,0,0),a)
	check(remaining(E)==2,"same town exit and reentry no credit")
	# Joined cohort leaves both seats' origin before one gets there.
	var steps:=ceili(a.distance_to(b)/.5)
	for i in range(1,steps+1):
		var pos:=a.lerp(b,float(i)/steps)
		sample(1,pos);sample(2,pos,true,2)
	dwell(1,b);dwell(2,b,2)
	check(remaining(E)==1,"split-seat same directed travel counts once")
	check(game.snow_zone_ready(W),"unattempted/partial W unchanged after travel")
	game.snow_zone_cleared(W)
	check(remaining(W)==2,"W cleared later tracks independent remaining")
	walk(1,b,c)
	check(game.snow_zone_ready(E) and remaining(W)==1,"second actual travel rearms only E")
	walk(2,b,c,2)
	check(game.snow_zone_ready(W),"separate genuinely later trip same edge can count")
	game.snow_zone_cleared(E)
	dwell(1,a);dwell(1,c)
	check(remaining(E)==2,"instant teleport never earns credit")
	dwell(1,a);var far:=a+Vector3(40,0,0);walk(1,a,far)
	state._invalidate(1,1);dwell(1,b)
	check(remaining(E)==2,"actual respawn invalidation does not complete pending journey")
	# Save exact production SaveGame, JSON reload, preserve seat inventory.
	game.add_gold(4,2);game.award_tarot(2,1)
	var file:="user://snow-state-fixture.json"
	check(SAVE.save(main,file),"native production save")
	game.reset()
	check(game.snow_zone_ready(E) and game.gold_for(2)==0,"new session resets all shared state")
	check(SAVE.load_into(main,file),"native production load")
	check(remaining(E)==2 and game.gold_for(2)==4 and game.tarot_for(2)==[1],"save/reload restores cooldown and unrelated seat inventories")
	check(state._journeys.is_empty(),"in-flight travel not persisted")
	state.restore({"snow_east_approach":1.0,"snow_west_approach":2.5,"bad":2})
	check(remaining(E)==1 and game.snow_zone_ready(W),"validated saved state")
	state.restore({"snow_east_approach":true,"snow_west_approach":"2"})
	check(state.save_state().is_empty(),"reject invalid types")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file))
	raw.erase("snow_encounters");var f:=FileAccess.open(file,FileAccess.WRITE);f.store_string(JSON.stringify(raw));f.close()
	game.snow_zone_cleared(E)
	check(SAVE.load_into(main,file) and game.snow_zone_ready(E),"old saves missing state remain supported")
	# Reverse edge is distinct only when it physically reaches the other town.
	game.reset();game.snow_zone_cleared(E);dwell(1,a);walk(1,a,b)
	check(remaining(E)==1,"A to B first actual journey")
	walk(1,b,b+Vector3(0,0,40));walk(1,b+Vector3(0,0,40),b)
	check(remaining(E)==1,"B-side boundary bounce never reuses reverse direction")
	walk(1,b,a)
	check(game.snow_zone_ready(E),"B to A genuine later reverse completion counts")
	game.reset();game.snow_zone_cleared(E);dwell(1,a);dwell(2,b,2)
	for i in range(1,steps+1):
		sample(1,a.lerp(b,float(i)/steps))
		if i <= int(steps*.70):sample(2,b.lerp(a,float(i)/steps),true,2)
	dwell(1,b)
	check(remaining(E)==1,"opposite journeys: P1 arrived first, P2 incomplete")
	for i in range(int(steps*.70)+1,steps+1):sample(2,b.lerp(a,float(i)/steps),true,2)
	dwell(2,a,2)
	check(game.snow_zone_ready(E),"opposite journeys: P2 completes distinct reverse trip")
	dwell(1,b);dwell(2,a,2)
	game.snow_zone_cleared(E)
	dwell(1,b);dwell(2,a,2)
	check(remaining(E)==2,"already completed opposite journeys cannot count twice after next clear")
	# Actual observer and Pet signal wiring. Geometry is a flat native fixture;
	# atlas anchors are registered through the actual public anchor API.
	game.reset();game.snow_zone_cleared(E)
	var floor:=StaticBody3D.new();var fc:=CollisionShape3D.new();var fb:=BoxShape3D.new();fb.size=Vector3(300,1,200);fc.shape=fb;floor.add_child(fc);floor.position=Vector3(0,-.5,0);main.add_child(floor)
	map.set_anchor("lantern_town",Vector3(0,0,0));map.set_anchor("jade_valley",Vector3(75,0,0))
	var pl:=new_actor(1,Vector3(0,.02,0))
	for i in 20:
		await physics_frame
		pl.pet.velocity=Vector3(0,-2,0);pl.pet.move_and_slide();game.snow_observe_travel(main,.05)
	check(state._journeys.has(1) and state._journeys[1].origin=="lantern_town","authoritative actual observer accepted grounded seat")
	pl.pet.respawned.emit()
	check(not state._journeys.has(1),"actual Pet respawn signal bound")
	for i in 20:game.snow_observe_travel(main,.05)
	pl.pet.set_meta("dolphin_ride",true);game.snow_observe_travel(main,.05)
	check(not state._journeys.has(1),"transport invalidates journey")
	pl.pet.remove_meta("dolphin_ride");pl.remote=true;game.snow_observe_travel(main,.05)
	check(not state._journeys.has(1),"remote seat excluded")
	pl.remote=false;game.snow_observe_travel(main,.05)
	check(state._journeys.has(1),"local controlled roster accepted")
	main.guest=true;game.snow_observe_travel(main,.05)
	check(state._journeys.is_empty() and remaining(E)==2,"guest cannot advance shared state")
	main.guest=false;main.playing=false;game.snow_observe_travel(main,.05)
	check(state._journeys.is_empty(),"title not travel")
	main.playing=true
	# Continuous real movement with native move_and_slide on flat fixture.
	for i in 20:
		await physics_frame
		pl.pet.velocity=Vector3(0,-2,0);pl.pet.move_and_slide();game.snow_observe_travel(main,.05)
	for i in 150:
		await physics_frame
		pl.pet.velocity=Vector3(30,-2,0);pl.pet.move_and_slide();game.snow_observe_travel(main,.05)
	for i in 20:
		await physics_frame
		pl.pet.velocity=Vector3(0,-2,0);pl.pet.move_and_slide();game.snow_observe_travel(main,.05)
	check(remaining(E)==1,"actual native grounded walking observer completes physical distinct-town trip")
	game.reset();check(game.snow_zone_ready(E) and state._journeys.is_empty(),"reset clears travel and saved cooldown")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("SNOW TRAVEL: ",ok," PASS / ",bad," FAIL")
	quit(0 if bad==0 else 1)
