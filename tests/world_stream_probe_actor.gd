extends Npc
## Timing fixture only. Exercise the real stream manager with controlled
## scene-mutation cost and small on-disk PackedScenes.
var fixture_path:=""
var delay_usec:=0
var allow_free:=true

func _physics_process(_dt:float)->void:pass
func visual_path()->String:return fixture_path
func authentic_visual_available()->bool:return not fixture_path.is_empty()
func can_release_visual()->bool:return has_visual() and allow_free
func chef_alt_wanted()->bool:return false

func mount_visual(bundle:PackedScene)->void:
	if delay_usec>0:OS.delay_usec(delay_usec)
	model=bundle.instantiate() if bundle!=null else Node3D.new()
	if not is_instance_valid(model_root):
		model_root=Node3D.new()
		add_child(model_root)
	model_root.add_child(model)
	set_meta("npc_visual_range_refresh",true)

func release_visual()->void:
	if delay_usec>0:OS.delay_usec(delay_usec)
	model.free()
	model=null
