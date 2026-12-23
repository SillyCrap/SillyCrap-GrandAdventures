extends SceneTree
## The mine hall's worn timber and rails: one shared finish each, with their own grain.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var hub=load("res://scripts/jade_mine_hub.gd").new()
	var finish=load("res://scripts/jade_worked_finishes.gd")
	assert(finish.get_finish("mortar").roughness_texture!=null)
	assert(hub._tread()==finish.get_finish("sleepers") and hub._tread().normal_enabled and hub._tread().vertex_color_use_as_albedo)
	assert(hub._rails_mat()==finish.get_finish("rail") and hub._rails_mat().normal_enabled)
	hub.free()
	print("JADE WORKED FINISH PASS: two mine slots")
	quit()
