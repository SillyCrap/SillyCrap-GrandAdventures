extends SceneTree
## Synthetic sloped physics fixture at exact authored Valley.TRAIL endpoints.
## Never enrolls or spawns a real campaign actor.
const ROAD := preload("res://scripts/lowland_snow_road.gd")
const GRID := preload("res://scripts/land/ground.gd")
const LEDGER := preload("res://scripts/snow_encounter_state.gd")
class High extends Node3D:
	func land_face_y(_x:float,_z:float)->float:return 99.
class Level extends Node3D:
	var high := High.new()
	var campfires: Array = []
	func _ready():add_child(high)
class Host extends Node3D:
	var state:=1
	var guest:=false
	var net=null
	var exploration_map=null
	var players:Array=[]
	var level:=Level.new()
	func _ready():add_child(level)
class Land extends RefCounted:
	var g
class StoryFixture extends RefCounted:
	var now: String
	func stage():return now
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func spin(n:int)->void:
	for i in n:await physics_frame
func add_plane(parent:Node3D, named:String, y_offset:=0.0)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=named
	var x0:=-58.0
	var x1:=-37.0
	var z0:=-15.0
	var z1:=4.0
	var y0:=-7.0+(x0+42.0)*5.0/11.0+y_offset
	var y1:=-7.0+(x1+42.0)*5.0/11.0+y_offset
	var a:=Vector3(x0,y0,z0);var b:=Vector3(x1,y1,z0)
	var c:=Vector3(x0,y0,z1);var d:=Vector3(x1,y1,z1)
	var solid:=ConcavePolygonShape3D.new();solid.set_faces(PackedVector3Array([a,b,c,b,d,c]))
	var shape:=CollisionShape3D.new();shape.shape=solid;body.add_child(shape)
	parent.add_child(body)
	return body
func run():
	var source: Array=[Vector3(-30,-6,-3),Vector3(-42,-3.5,-7),Vector3(-53,-8,-12),Vector3(-61,-18,-17.6)]
	var candidates:=ROAD.windows(source)
	check(candidates.size()==1 and ROAD.authored_safe(candidates[0]),"one exact source-based West Pass window")
	check(ROAD.windows([source[0],source[1],Vector3(-53,-9,-12)]).is_empty(),"changed authored route withholds candidate")
	var data:Dictionary=candidates[0]
	check(not data.bounds.grow(2).intersects(ROAD.OPENING) and not data.bounds.grow(2).intersects(ROAD.JADE_TOWN),"disjoint opening and Jade town")
	var story:=StoryFixture.new();story.now="initial_ambush"
	check(not ROAD.story_allows(story),"opening ambush reserves ordinary lowland pack")
	story.now="dormant"
	check(ROAD.story_allows(story),"dormant opening doesn't grant story enrollment or prevent ordinary route")
	var game:=Host.new();root.add_child(game)
	check(not ROAD.actual_host(game),"fixture cannot enroll actual live lowland zone")
	var director = load("res://tests/lowland_scope_director.gd").new().setup(game,19)
	game.add_child(director);director.set_physics_process(false)
	check(not director.zones.has(ROAD.KEY),"normal setup never registers lowland on fixture")
	# Inject scope-only provider in subclass; production still requires real Main.
	var land:=Node3D.new();game.level.add_child(land);director.fixture_land=land
	var metadata:=Land.new();metadata.g=GRID.new(Vector2(-58,-15),Vector2(22,20),1.)
	metadata.g.layer("snow").fill(.72)
	land.set_meta("land",metadata)
	director.available_stretches[ROAD.KEY]=candidates
	check(not director._stretch_supported(data),"no real ground yet: fails closed")
	var ground:=add_plane(land,"Ground")
	await spin(3)
	check(director._stretch_supported(data),"actual native slope, both direction pack/escape lanes supported")
	check(director._surface_near(Vector3(-47.5,0.,-5.75)).collider==ground,"uses exact lower terrain body, not upper height")
	for safe in director.SAFE_EXCLUSIONS:
		check(not data.bounds.grow(director.EXIT_MARGIN).intersects(safe),"protected region disjoint")
	metadata.g.layer("snow").fill(0.)
	check(not director._stretch_supported(data),"green/bare surface withholds snow pack")
	metadata.g.layer("snow").fill(.72)
	metadata.g.layer("wet").fill(.95)
	check(not director._stretch_supported(data),"wet surface withholds snow pack")
	metadata.g.layer("wet").fill(0.)
	var roof:=add_plane(game.level,"Roof",.5)
	await spin(3)
	check(not director._stretch_supported(data),"wrong collision owner above route rejected")
	roof.queue_free();await spin(3)
	var fire:=Node3D.new();game.level.add_child(fire)
	fire.position=Vector3(-47.5,-9.5,-5.75);game.level.campfires.append(fire)
	check(not director._stretch_supported(data),"actual checkpoint buffer prevents spawn")
	fire.queue_free();game.level.campfires.clear();await spin(3)
	check(director._stretch_supported(data),"clear physical route requalifies")
	var ledger:=LEDGER.new()
	check(ledger.ready(ROAD.KEY),"new stable ordinary zone ID")
	ledger.cleared(ROAD.KEY)
	check(not ledger.ready(ROAD.KEY) and ledger.save_state().get(ROAD.KEY)==2,"clear uses same two-travel persistence")
	var restored:=LEDGER.new();restored.restore(ledger.save_state())
	check(not restored.ready(ROAD.KEY) and restored.ready("snow_east_approach"),"new region retains independent old-save ledger")
	check(director.pack_for(ROAD.KEY).is_empty(),"scope never spawns enemy actor or changes story")
	print("LOWLAND SUPPORT SCOPE ",checks-failed,"/",checks)
	game.queue_free();await process_frame;quit(1 if failed else 0)
