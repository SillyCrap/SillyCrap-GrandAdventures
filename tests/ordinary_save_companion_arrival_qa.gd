extends Node
## Actual selected named/legacy SaveGame.load_into, Game's native alias
## registry, native five-pad survey and actual Larry/Stiffles Pet collision.
## Scoped fixture deck at the authored Cliffworks elevation, not full map.
## Run only in a disposable profile.
const ARRIVAL := preload("res://scripts/world/ordinary_save_companion_arrival.gd")
const CHECKPOINTS := preload("res://scripts/upper_route_checkpoints.gd")
class FixtureLevel extends Node3D:
	var ice
class Fixture extends Node3D:
	var level:FixtureLevel
	var weather
	var quests
var n:=0
var bad:=0
func _ready()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	n+=1
	bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func coords(p:Vector3)->Array:
	return [p.x,p.y,p.z]
func deck(parent:Node3D,at:Vector3)->void:
	var b:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(20.,1.,20.)
	col.shape=shape
	b.position=at-Vector3.UP*.5
	b.add_child(col)
	parent.add_child(b)
func frames(count:int)->void:
	for i in count:await get_tree().physics_frame
func run()->void:
	var profile:=OS.get_environment("XDG_DATA_HOME")
	if not profile.begins_with("/tmp/") or not ProjectSettings.globalize_path("user://").begins_with(profile+"/") or not SaveGame.list_slots().is_empty():
		printerr("Fresh disposable profile required");get_tree().quit(2);return
	var game=get_tree().root.get_node("Game")
	game.reset()
	var host:=Fixture.new()
	host.level=FixtureLevel.new()
	host.add_child(host.level)
	get_tree().root.add_child(host)
	var source:Array=CHECKPOINTS.SITES.filter(func(r):return r[3]=="cliffworks")[0]
	var floor_at:Vector3=source[1]
	var pad_center:Vector3=source[4]
	# The native fixture registers surveyed pads on a clear deck at the
	# real newer elevation, and uses the actual historical center alias.
	deck(host.level,Vector3(pad_center.x,floor_at.y,pad_center.z))
	await frames(3)
	var survey:=CHECKPOINTS._seat_pads(host.level.get_world_3d().direct_space_state,Vector3(pad_center.x,floor_at.y,pad_center.z),{},CHECKPOINTS.PAD_LAYOUTS["cliffworks"])
	check(survey.size()==5,"production native five-pad floor/edge/body survey")
	if survey.size()!=5:get_tree().quit(1);return
	var settled_center:=floor_at+Vector3.UP*.515
	var historical:Vector3=game.RESTORED_CHECKPOINT_CENTERS["cliffworks"][0]
	game.register_checkpoint_pads(settled_center,survey)
	check(game.register_restored_checkpoint_alias("cliffworks",settled_center),"actual restored Cliffworks alias registered")
	var remote:=Vector3(-270.,-27.,-11.)
	var progress:Dictionary={"version":1,"checkpoint":coords(historical),"seat_checkpoints":{"3":coords(remote)},"gold":17,"honey":4}
	var slot:=SaveGame.create_slot("Historical Cliffworks QA")
	check(slot.has("id") and SaveGame._write_json(SaveGame._slot_path(slot.id),{"schema":1,"name":slot.name,"progress":progress}) and SaveGame.activate_slot(slot.id),"actual named old adventure selected")
	var path:String=SaveGame._slot_path(slot.id)
	var digest:=FileAccess.get_sha256(path)
	check(SaveGame.load_into(host),"actual SaveGame continue restoration")
	check(game.gold==17 and game.honey==4 and game.checkpoint==historical and game.checkpoint_for(3)==remote,"original wallet, old primary center, and independent saved P3 retained")
	var raw:Vector3=game.checkpoint+Vector3(-1.5,.5,1.98)
	var companion:=ARRIVAL.position(game)
	check(raw.distance_to(survey[2])>30.,"confirmed old raw companion path is over thirty meters from registered landing")
	check(companion==survey[2] and companion!=game.checkpoint_spawn_for(3),"ordinary companion uses primary's surveyed unused pad, not P3's saved checkpoint")
	check(game.checkpoint_spawn_for(1)==survey[0] and companion.distance_to(game.checkpoint_spawn_for(1))>1.2,"P1 exact arrival unchanged, companion distinct")
	# Actual native Pet rigs and CharacterBody3D floor motion on the deck.
	var pet_script=load("res://scripts/pet.gd")
	var larry:Pet=pet_script.new()
	larry.setup(Characters.of(2),"p2_")
	larry.position=companion
	larry.forced={"move":Vector3.ZERO}
	host.add_child(larry)
	var stiffles:Pet=pet_script.new()
	stiffles.setup(Characters.of(1),"p1_")
	stiffles.position=game.checkpoint_spawn_for(1)
	stiffles.forced={"move":Vector3.ZERO}
	host.add_child(stiffles)
	await frames(60)
	check(larry.is_on_floor() and stiffles.is_on_floor() and larry.global_position.distance_to(companion)<1.2,"real Larry and Stiffles settle on native fixture deck")
	check(FileAccess.get_sha256(path)==digest,"selected named save bytes unchanged after Continue placement")
	# Legacy same path, and ordinary unknown registry behavior unchanged.
	check(SaveGame._write_json(SaveGame.SAVE,progress) and SaveGame.activate_slot(SaveGame.LEGACY_SLOT) and SaveGame.load_into(host),"actual Legacy Continue restores the same alias")
	check(ARRIVAL.position(game)==survey[2],"legacy alias uses same companion survey")
	game.restore_checkpoints(coords(remote),{})
	check(ARRIVAL.position(game)==remote+Vector3(-1.5,.5,1.98),"unsurveyed legacy fallback untouched")
	check(FileAccess.get_sha256(path)==digest,"unrelated named adventure unchanged")
	check(load("res://scripts/main.gd").can_instantiate(),"actual Main compiles with ordinary Continue placement hookup")
	host.queue_free();await get_tree().process_frame
	print("ORDINARY SAVE COMPANION ARRIVAL ",n-bad,"/",n)
	get_tree().quit(int(bad>0))
