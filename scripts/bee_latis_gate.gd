extends "res://scripts/grand_bee_latis_overlook.gd"
## Live gate at the back of the Queen's hall. The development scene keeps its own
## sealed threshold and never changes the campaign or substitutes a portal.
const ROUTE := preload("res://scripts/bee_latis_path.gd")
const GATEHOUSE := preload("res://scripts/world/royal_gate.gd")
var road: Node3D
var _test_lease: Node

var gatehouse := {}
var _apart := 0.0                     # how far the leaves have slid, 0..1

func _ready() -> void:
	# What's solid: the sill you walk over, the doors, and the way through behind them. All you see is world/royal_gate.gd.
	_solid_box("Sill",Vector3(0,-0.32,-2.35),Vector3(4.32,0.64,3.4))
	_gate_body = _solid_box("RoyalSeal", Vector3(0,2.8,GATEHOUSE.DOOR),Vector3(6.3,6.2,0.42))
	for side: float in [-1,1]:
		_solid_box("StoneJamb",Vector3(side*2.14,2.6,-3.45),Vector3(0.45,5.5,3.5))
	_solid_box("Lintel",Vector3(0,5.9,-3.2),Vector3(4.24,1.8,3.6))
	gatehouse = GATEHOUSE.build(self)
	preload("res://scripts/bee_latis_stone_inscription.gd").install(self,Vector3(0,6.74,1.14),6.4,0.68)
	# (No sign says how it opens: it's a secret, and it would give the ending away.)
	preload("res://scripts/world/queen_cave.gd").layers(self,true)
	# The inscription is nested masonry, but belongs to the cave layer.
	for visual:VisualInstance3D in get_node("BeeLantisStoneInscription").find_children("*","VisualInstance3D",true,false):
		visual.layers=2

## The leaves go off sideways into the rock. When it happens in front of somebody the seal bursts first, and it takes them a while: they're heavy.
func _open(dt: float, open: bool) -> void:
	var to := 1.0 if open else 0.0
	if _apart == to: return
	var seal: Node3D = gatehouse.seal
	if open and seal.visible:
		seal.hide(); var seen := false
		for p in get_tree().get_nodes_in_group("pet"): seen = seen or p.global_position.distance_to(global_position) < 40.0
		if not seen: _apart = 1.0
		else:
			var bits = load("res://scripts/effects/bits.gd").of(self); bits.burst(to_global(Vector3(0,2.55,-0.8)),"shard",Color("b8322a"),26)
			var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("ice_shatter",to_global(Vector3(0,2.5,0)),-4.0,0.6); sfx.play("boom",to_global(Vector3(0,2.5,0)),-8.0,0.7)
	if not open: _apart = 0.0; seal.show()
	else: _apart = move_toward(_apart, 1.0, dt / 4.5)
	var far := smoothstep(0.0, 1.0, _apart) * 3.05
	gatehouse.leaves.get_node("LeafWest").position.x = -far; gatehouse.leaves.get_node("LeafEast").position.x = far

## Only the actual DevSession's authenticated lease may request the city's
## original provider without ending the campaign. This never opens the seal.
func prepare_test_city(lease:Node)->bool:
	if not is_instance_valid(lease) or not lease.has_method("authorizes_gate") or not lease.authorizes_gate(self):return false
	if is_instance_valid(_test_lease) and _test_lease!=lease:return false
	_test_lease=lease
	_sync_road(_story_allowed())
	return is_instance_valid(road)

func release_test_city(lease:Node)->void:
	if _test_lease!=lease:return
	_test_lease=null
	_sync_road(_story_allowed())

func _story_allowed()->bool:
	var game:=get_tree().root.get_node_or_null("Main")
	return is_instance_valid(game) and game.get("story")!=null and game.story.honey_gate_unlocked()

func _sync_road(allowed:bool)->void:
	var testing:bool=is_instance_valid(_test_lease) and _test_lease.authorizes_gate(self)
	var wanted:bool=allowed or testing
	if wanted and not is_instance_valid(road):
		road = preload("res://scripts/bee_latis_road.gd").new()
		road.name = "RoyalAscent"
		add_child(road)
	elif not wanted and is_instance_valid(road):
		road.hide()
		# Keep children registered until end-of-frame destruction; liquid
		# registries must not query a detached but still-valid PhysicsBody.
		road.queue_free()
		road=null
	if is_instance_valid(road):
		var city:=road.get_node_or_null("GrandBeeLatis")
		if is_instance_valid(city):
			if testing and not allowed:city.set_meta("bee_lantis_test_lease",_test_lease.get_instance_id())
			elif city.has_meta("bee_lantis_test_lease"):city.remove_meta("bee_lantis_test_lease")

func _process(dt: float) -> void:
	var game := get_tree().root.get_node_or_null("Main")
	if not game or not game.get("story"):
		return
	var allowed: bool = game.story.honey_gate_unlocked()
	_open(dt, allowed)
	_sync_road(allowed)
	_gate_body.collision_layer = 0 if allowed else 1
