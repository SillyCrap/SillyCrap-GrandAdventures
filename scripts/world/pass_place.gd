extends Node3D
## What stands on the pass between Lantern Town and Jade Valley (pass_land.gd has the ground; docs/west-pass.md). The lantern posts along the road are
## west_pass_guides.gd's, the camp dressing.gd's, the empty hut in the hollow old_hollow.gd's.

const PASS := preload("res://scripts/world/pass_land.gd")


func build(_level: Node, live := true) -> Node3D:
	name = "WestPass"; var ground: Node3D = PASS.land().build() if live else null
	if ground: ground.name = "PassLand"; add_child(ground)
	add_child(load("res://scripts/world/old_hollow.gd").new().build()); return self
