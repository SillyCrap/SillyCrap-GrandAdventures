extends SceneTree
## Real regional floor/collision from authored high-mountain bake,
## original Monk Forest land and original High Lake bridge builder.
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const LAND=preload("res://scripts/high_lake_landform.gd")
const BOUNDS=Rect2(-135,-895,260,155)
const PUBLIC=["monk_forest","high_lake_bridge","great_wall_lakeshore","great_wall_play_shore"]
var good:=0
var bad:=0
func _initialize()->void:
	call_deferred("run")
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok)
	print("PUBLIC ATLAS ",("PASS " if ok else "FAIL ")+label)
func run()->void:
	var level=load("res://scripts/level.gd").new()
	root.add_child(level)
	var high=load("res://scripts/high_mountain.gd").new()
	high.name="HighMountain"
	level.high=high;level.add_child(high)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h
	high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step)
	high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
	var ground:=Node3D.new();ground.name="Land";high.add_child(ground)
	var body:=StaticBody3D.new();body.name="Ground";body.add_to_group("land");ground.add_child(body)
	var it=high.rock.land()
	for q in high.rock.cells:
		var a:AABB=q[0].get_aabb()
		if Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(BOUNDS):
			SKIN.show(ground,body,q,it.skin(),SKIN.CELL*high.rock.step)
	# Actual Monk Forest terrain owns its own heightfield and collider.
	high.add_child(load("res://scripts/world/monk_place.gd").new().build(level,true,high))
	var lake=load("res://scripts/high_lake_adventure.gd").new().build(high)
	high.add_child(lake)
	for i in 5:await physics_frame
	await load("res://scripts/upper_route_checkpoints.gd").install(level,["monk_forest","great_wall_lakeshore","great_wall_play_shore"])
	var model=load("res://scripts/exploration_map.gd").new()
	model.restore(["lantern_town","bears_peak"])
	var before=model.to_save()
	model._register_new_public_sites(level)
	check(model.to_save()==before,"registration does not alter old save")
	var count:int=model._active.size()
	model._register_new_public_sites(level)
	check(model._active.size()==count,"repeat registration is idempotent")
	for id:String in PUBLIC:
		check(model._built.has(id),"registered actual public floor "+id)
		if not model._built.has(id):continue
		var at:Vector3=model._built[id].at
		var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.4,at-Vector3.UP*.5,1)
		var hit:Dictionary=level.get_world_3d().direct_space_state.intersect_ray(q)
		check(not hit.is_empty() and hit.normal.y>.75 and absf(hit.position.y-at.y)<.20,"native floor contact "+id)
		check(not model.to_save().has(id) and not model.observe(2,at,false),"fly-by does not discover "+id)
		check(model.observe(2,at,true) and model.to_save().has(id),"actual standing discovery "+id)
		check(model.snapshot(2).marker_id==id,"active seat marker "+id)
		var snap:Dictionary=model.snapshot(2)
		for site in snap.entries:
			if site.id==id:
				check((site.at as Vector3).is_equal_approx(at),"exact registered anchor "+id)
				check((not site.plate.is_empty())==(id in ["monk_forest","high_lake_bridge"]),"matching photo only when available "+id)
	var saved=model.to_save();model.restore(saved)
	check(model.to_save()==saved,"new and old IDs round trip")
	for id:String in ["three_lantern_city","haunted_mansion","boots_club","pit_coliseum","monk_forest","high_lake_bridge"]:
		var plate:Dictionary=load("res://scripts/concept_atlas.gd").plate(id)
		check(not plate.is_empty() and load(plate.image) is Texture2D,"authentic imported photo "+id)
	print("PUBLIC ATLAS RESULT ",good,"/",good+bad)
	model=null
	level.queue_free()
	await process_frame
	await physics_frame
	quit(1 if bad else 0)
