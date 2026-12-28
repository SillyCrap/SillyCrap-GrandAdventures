extends SceneTree
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var detail=preload("res://scripts/two_spoons_surface_detail.gd")
	var old=(load("res://assets/scenery/two_spoons/station.glb") as PackedScene).instantiate()
	root.add_child(old)
	var result:int=detail.apply(old)
	print("PASS unchanged exact original fallback" if result==0 else "FAIL fallback", " nodes changed=",result)
	quit(0 if result==0 else 1)
