extends SceneTree
## godot --fixed-fps 60 --script tests/bridge_party_qa.gd
## Headless tests movement and grouping. A display also checks the rendered transforms.
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		push_error(reason)


func _run() -> void:
	var rendered := DisplayServer.get_name() != "headless"
	var bridge_script = load("res://scripts/props/rope_bridge.gd")
	for dressed in [false,true]:
		var bridge = bridge_script.new().build(Vector3.ZERO,Vector3(24,3,-18),1.2,dressed)
		root.add_child(bridge)
		bridge.set_process(false)
		var batches := bridge.find_children("*Planks","MultiMeshInstance3D",false,false) as Array
		var slots := 0
		for batch in batches:
			slots += batch.multimesh.instance_count
		_check(batches.size() == 2 and slots == bridge.planks.size(),"Expected two deck batches")
		var party: Array[Node3D] = []
		for i in 5:
			var actor := Node3D.new()
			root.add_child(actor)
			actor.position = bridge.point(.5)
			actor.add_to_group("pet")
			party.append(actor)
		var center = bridge.planks[bridge.planks.size()/2]
		var max_dip := 0.0
		for i in 8:
			bridge._process(1.0/60.0)
			if rendered:
				var draw: Transform3D = center.deck.get_instance_transform(center.slot)
				max_dip = maxf(max_dip,center.rest.origin.y-draw.origin.y)
		var loaded: float = bridge.bounce
		_check(loaded > 0.0,"No response to five players")
		for actor in party:
			actor.free()
		bridge._process(1.0/60.0)
		_check(bridge.bounce == loaded,"Phantom load after leaving")
		# The dummy rendering server returns identity for MultiMesh readback.
		if rendered:
			_check(max_dip > .26 and max_dip < .34,"Deck detached from collision under shared load")
			for plank in bridge.planks:
				var draw: Transform3D = plank.deck.get_instance_transform(plank.slot)
				_check(absf(draw.origin.y-plank.rest.origin.y) <= .016,"Board failed to return")
			print("Dip with five players ",max_dip)
		print("Deck boards ",slots," batches ",batches.size())
		bridge.free()
	print("BRIDGE PARTY ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
