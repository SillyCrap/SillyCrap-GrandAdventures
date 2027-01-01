extends SceneTree
func _initialize():run.call_deferred()
func run():
	var package=load("res://scripts/world/verified_world_stream_package.gd").new()
	var data=load("res://scripts/land/bound_slope_data.gd")
	var reader=load("res://scripts/land/slope_split_reader.gd").new()
	var scatter=load("res://scripts/land/slope_scatter_index.gd").new()
	if not package.bound_split_owner_binding("lower").is_empty() or package.split_data("lower")!=null:quit(1);return
	if reader.open_certified(package,"lower") or data.open_certified("lower",package)!=null or scatter.open_certified(reader,package,"lower"):quit(1);return
	var fake:=RefCounted.new()
	var runtime=load("res://scripts/land/bound_baked_runtime.gd")
	var batch=load("res://scripts/land/bound_scatter_runtime.gd").new()
	if reader.open_certified(fake,"lower") or data.open_certified("lower",fake)!=null or scatter.open_certified(reader,fake,"lower"):quit(1);return
	if package.open(false,false,-1) or package.valid_split_runtime("lower",{}):quit(1);return
	if not package.bound_split_construction("lower").is_empty() or runtime.create_certified(package,"lower")!=null or runtime.create_certified(fake,"lower")!=null or batch.configure_certified(null,null,package,"lower"):batch.free();quit(1);return
	batch.free()
	print("SEALED SPLIT SOURCE REFUSAL 13/13; compiled positive not exercised")
	quit(0)
