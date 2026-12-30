extends Node
## Real final-detail construction operations only, with their native assets
## and a detached fixture's existing prerequisites. Not a full-world or APK test.
## Run with a fresh temporary XDG_DATA_HOME and -- --mobile-main-thread-build.
const GUARD:=preload("res://scripts/mobile_startup_guard.gd")
const AFTER:=preload("res://scripts/after_build.gd")
const WALLS:=preload("res://scripts/camera_walls.gd")
const FINALS:=["plaza details and paths","authored honey pots","trail markets",
 "distant mountain ranges","eastern valley scenery","eastern outlook cards and range detail",
 "distant volcano","Bear Peak backdrop","valley backdrop floor","water contact setup","camera collision walls"]
class FinalOnly extends MountainLevel:
	func _construction_steps(streamed:Dictionary) -> Array:
		# Invoke the real ordered tail of production's shared phase list.
		return super._construction_steps(streamed).slice(-FINALS.size())
var n:=0
var bad:=0
func _ready()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	n+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func fixture()->FinalOnly:
	var level:=FinalOnly.new()
	level.wood_mat=StandardMaterial3D.new()
	level.snow_mat=StandardMaterial3D.new()
	level.snow_ground=SnowGround.new()
	level.add_child(level.snow_ground)
	# An actual camera-only collision candidate present before its final scan.
	var stone:=MeshInstance3D.new()
	stone.name="BeddedStoneAndSnow"
	var shell:=BoxMesh.new()
	shell.size=Vector3(3.,2.,1.)
	stone.mesh=shell
	level.add_child(stone)
	return level
func census(level:MountainLevel)->Dictionary:
	var meshes:int=0
	var surfaces:int=0
	var verts:int=0
	var indices:int=0
	for node in level.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=node.mesh
		if not mesh:continue
		meshes+=1
		surfaces+=mesh.get_surface_count()
		if mesh is ArrayMesh:
			for j in mesh.get_surface_count():
				verts+=mesh.surface_get_array_len(j)
				indices+=mesh.surface_get_array_index_len(j)
	var added_pots:Array=[]
	for node in level.find_children("*","StaticBody3D",true,false):
		if node is HoneyPot and node.collectible_id.begins_with("pot:trail:"):
			added_pots.append(node.collectible_id)
	added_pots.sort()
	var camera:StaticBody3D=level.get_node_or_null("BeddedStoneAndSnow/CameraWall")
	var faces:=PackedVector3Array()
	if camera:
		faces=camera.get_child(0).shape.get_faces()
	var cards:Node3D=level.get_node_or_null("AlfEastSkylineParallax")
	var eastern:Node3D=level.get_node_or_null("EasternValeVista")
	return {"meshes":meshes,"surfaces":surfaces,"vertices":verts,"indices":indices,
		"honey_ids":added_pots,"camera_faces":faces,
		"camera_layer":camera.collision_layer if camera else 0,
		"cards":cards.get_child_count() if cards else 0,
		"folds":eastern.fold_cards.get_child_count() if eastern and eastern.fold_cards else 0,
		"cold_photo":is_instance_valid(cards) and not cards.visible,
		"markets":level.has_node("GrannyRamCharmLane") and level.has_node("GomezWarmingStop"),
		"ranges":level.has_node("Mountains") and is_instance_valid(eastern),
		"floor":level.has_node("ValleyBackdropFloor")}
func run()->void:
	var profile:=OS.get_environment("XDG_DATA_HOME")
	if not profile.begins_with("/tmp/") or not ProjectSettings.globalize_path("user://").begins_with(profile+"/") or not GUARD.enabled():
		printerr("Use a fresh temporary XDG_DATA_HOME and --mobile-main-thread-build");get_tree().quit(2);return
	var base:=MountainLevel.new()
	var order:Array=base._construction_steps({})
	check(order.size()==26 and order.slice(-FINALS.size()).map(func(row):return row[0])==FINALS,"production phase list keeps the original prefix and granular ordered tail")
	base.free()
	var game=get_tree().root.get_node("Game")
	game.reset()
	AFTER.hold_main_during_construction(true)
	var ordinary:=fixture()
	seed(72)
	ordinary.build()
	var before:=census(ordinary)
	check(before.honey_ids.size()==5 and before.markets,"desktop synchronous final operations install the original authored pots and both markets")
	check(before.ranges and before.floor and before.cards==2 and before.folds==4 and before.cold_photo,"desktop final vista geometry plus cold original photo leases")
	check(before.camera_layer==WALLS.LAYER and before.camera_faces.size()==36,"desktop original camera-only collision")
	# Both detached runs schedule water setup once for post-registration.
	check(AFTER._todo.size()==1,"desktop queues one water registration for assembled world")
	AFTER._todo.clear()
	ordinary.free()
	await get_tree().process_frame
	await get_tree().process_frame
	game.reset()
	var mobile:=fixture()
	seed(72)
	var seen:Array=[]
	var ticks:Array=[]
	var disk:Array=[]
	GUARD.begin()
	var built=await mobile.build_on_main({},get_tree(),func(label:String):
		seen.append(label)
		ticks.append(Engine.get_process_frames())
		disk.append(GUARD.previous_stage()))
	check(built==mobile and seen==FINALS,"actual mobile build_on_main executes all original final operations in order")
	check(disk==FINALS.map(func(label):return "Building "+label),"durable Android breadcrumb matches each precise constructor before it runs")
	var yielded:=true
	for i in range(1,ticks.size()):
		yielded=yielded and ticks[i]>ticks[i-1]
	check(yielded,"one real process frame between every final operation")
	var after:=census(mobile)
	check(after==before,"identical synchronous/mobile mesh, indices, pots, camera faces and vista census")
	check(AFTER._todo.size()==1,"mobile queues the same one post-registration water setup")
	check(GUARD.previous_stage()=="Building camera collision walls","interruption marks exact final operation before completion")
	AFTER._todo.clear()
	AFTER.hold_main_during_construction(false)
	mobile.free()
	GUARD.complete()
	check(GUARD.previous_stage().is_empty(),"complete clears prior-interruption report")
	print("FINAL DETAIL CENSUS ",before)
	print("ANDROID FINAL DETAIL STAGES ",n-bad,"/",n)
	get_tree().quit(int(bad>0))
