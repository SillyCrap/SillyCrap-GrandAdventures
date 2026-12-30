extends SceneTree
## What a house hides, it hides for whoever can see the house: not for a player whose camera has the world's layer off, and never by a copy only one player sees.
##   godot --headless --path . --script res://tests/hides_what_you_see_qa.gd
var bad := 0


func _initialize() -> void: _go.call_deferred()


func _ok(what: String, right: bool) -> void:
	print("%s %s" % ["ok  " if right else "BAD ", what]); bad += 0 if right else 1


func _go() -> void:
	var view := SubViewport.new(); view.size = Vector2i(64, 36); view.use_occlusion_culling = true; root.add_child(view); view.add_child(load("res://scripts/visual/hides_what_you_see.gd").new())
	var eye := Camera3D.new(); view.add_child(eye); eye.make_current()
	for q in [["the world and the caves", 3, true], ["only a dungeon", 1 << 7, false], ["the world again", 1, true], ["only a beast's world", 1 << 12, false]]:
		eye.cull_mask = q[1]
		for i in 3: await process_frame
		_ok("a camera that sees %s: hiding is %s" % [q[0], "on" if q[2] else "off"], view.use_occlusion_culling == q[2])
	var house: Node3D = load("res://scripts/buildings/building_maker.gd").make({"style": "shop", "seed": 3}); root.add_child(house)
	var it: OccluderInstance3D = house.get_node_or_null("Near/Hides"); _ok("a house has something to hide with", it != null and it.is_visible_in_tree())
	var near: Node3D = house.get_node("Near"); near.visible = false; _ok("and puts it away with itself", not it.is_visible_in_tree()); near.visible = true
	var site = load("res://scripts/story/niu_mirror_lantern_site.gd").new(); site.review_render_mask = 1 << 10; site._apply_review_layer(house)
	_ok("a copy only one player sees hides nothing", not it.visible); site.free()
	print("HIDES WHAT YOU SEE %s" % ("PASS" if bad == 0 else "FAIL")); quit(1 if bad else 0)
