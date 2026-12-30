extends Node
## Rock and houses hide what's behind them (scripts/land_cover.gd; scripts/buildings/building_maker.gd, _hides), and the renderer doesn't ask who's looking. Somebody in a dungeon or
## in a beast's own world doesn't see the town they're standing in: their camera has the world's layer off. So for as long as that's so, nothing's hidden from them.
##   viewport.add_child(load("res://scripts/visual/hides_what_you_see.gd").new())
const WORLD := 1


func _init() -> void: name = "HidesWhatYouSee"; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 1000


func _process(_dt: float) -> void:
	var view := get_viewport(); var eye := view.get_camera_3d(); var on: bool = eye == null or eye.cull_mask & WORLD != 0
	if view.use_occlusion_culling != on: view.use_occlusion_culling = on
