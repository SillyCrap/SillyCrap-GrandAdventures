extends SceneTree
## Run headless with -s res://tests/world_rest_handover_qa.gd.
## Minimal host simulates an empty lease, replacement and a camera cut.
const REST = preload("res://scripts/far_rest.gd")

class Host extends Node3D:
	var players := []
	var folk
	func all_pets(): return [players[0].pet]

class Folk extends Node:
	var all := []

class Actor extends Node3D:
	var height := 1.8
	var stream_visual := true
	var extra := {}
	var puppet := false
	var hidden_for_player := false
	var riding = null
	var listening_to = null
	var power := ""
	var state := ""
	var routine := []
	var clock := 0.0
	var model_root := Node3D.new()
	var occupied := false
	func _init(): add_child(model_root)
	func _physics_process(_dt): pass
	func has_visual(): return occupied

var checked := 0
var failures := 0

func check(ok:bool, label:String) -> void:
	checked += 1
	if not ok:
		push_error(label)
		failures += 1

func _initialize(): run.call_deferred()

func run():
	var host := Host.new()
	root.add_child(host)
	var level := Node3D.new()
	host.add_child(level)
	for path:String in REST.PROPS:
		var prop = load(path).new()
		check(prop.is_in_group(&"far_rest_props"), path)
		prop.free()
	var bridge = load("res://scripts/props/rope_bridge.gd").new()
	bridge.a = Vector3(130,0,0)
	bridge.b = Vector3(150,0,0)
	level.add_child(bridge)
	var outside = load("res://scripts/water_fx.gd").new()
	host.add_child(outside)
	var vp := SubViewport.new()
	host.add_child(vp,false,Node.INTERNAL_MODE_FRONT)
	var nested := SubViewport.new()
	vp.add_child(nested,false,Node.INTERNAL_MODE_FRONT)
	var eye := Node3D.new()
	host.add_child(eye)
	host.players = [{"pet":eye,"cam":null}]
	host.folk = Folk.new()
	host.add_child(host.folk)
	var actor := Actor.new()
	host.folk.add_child(actor)
	host.folk.all.append(actor)
	actor.position.x = 700.
	var rest = REST.new()
	rest.gather(level)
	check(rest._props.size()==1 and rest._props[0][0]==bridge,"exclude other worlds")
	check(rest._props[0][1]==Vector3(140,0,0),"bridge midpoint")
	rest.tick(host,0,true)
	var inventory = rest.panel_runtime._views
	check(inventory.has(root.get_instance_id()) and inventory.has(nested.get_instance_id()),"internal viewport")
	var id := nested.get_instance_id()
	nested.free()
	check(not inventory.has(id),"removed viewport")
	var late := SubViewport.new()
	vp.add_child(late)
	check(inventory.has(late.get_instance_id()),"live viewport")
	check(not bridge.is_processing(),"distant bridge rests")
	for i in 4:
		rest.tick(host,.41)
		check(not actor.is_physics_processing() and not rest._visual.sleeping(actor),"empty actor rests without rig")
	actor.occupied = true
	var player := AnimationPlayer.new()
	actor.model_root.add_child(player)
	rest.tick(host,.41)
	check(not player.active and rest._visual.sleeping(actor),"new visual rests")
	player.free()
	player = AnimationPlayer.new()
	actor.model_root.add_child(player)
	actor.set_meta("npc_visual_range_refresh",true)
	rest.tick(host,.41)
	check(not player.active,"replacement between surveys")
	eye.position = actor.position
	rest.tick(host,.001)
	check(player.active and actor.is_physics_processing(),"immediate wake after cut")
	eye.position.x = 140.
	rest.tick(host,0,true)
	check(bridge.is_processing(),"near bridge wakes")
	actor.occupied = false
	rest.tick(host,.41)
	check(player.active and not rest._visual.sleeping(actor),"empty lease clears stale rig")
	rest.wake_all()
	host.free()
	var gfx=load("res://scripts/game_graphics.gd")
	gfx.apply_texture_detail(0)
	var start:int=gfx._detail_materials.size()
	var kept:=[]
	for i in 200:
		var mat:=StandardMaterial3D.new()
		gfx.register_texture_detail(mat,&"albedo_texture",null,[],0)
		gfx.register_texture_detail(mat,&"normal_texture",null,[],0)
		if i % 2 == 1:kept.append(mat)
	gfx.apply_texture_detail(0)
	check(gfx._detail_materials.size()==start+100,"prune expired handles without duplicate material registration")
	for i in kept.size():
		check(gfx._detail_materials[start+i].get_ref()==kept[i],"retain live material order")
	print("WORLD REST ",checked-failures,"/",checked)
	quit(int(failures>0))
