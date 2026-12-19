extends SceneTree
## Compare the same grid before and after a terrain change on the same Godot build.
## godot --headless --script tools/qa/terrain_samples.gd
## Timings measure path queries, not whole scene load time or device frame rate.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var paths = load("res://scripts/paths.gd")
	var high = load("res://scripts/high_mountain.gd")
	var paint := PackedFloat32Array()
	var grade := PackedFloat32Array()
	var clear := PackedByteArray()
	var baseline: Array = []
	for trial in 3:
		paint.clear()
		grade.clear()
		clear.clear()
		var start := Time.get_ticks_usec()
		for j in 281:
			for i in 305:
				paint.append(paths.weight(-220.0+i*1.25,-240.0+j*1.25))
		for j in 191:
			for i in 131:
				paint.append(paths.weight(-260.0+i*4,-1000.0+j*4))
		var split := Time.get_ticks_usec()
		for j in 191:
			for i in 131:
				grade.append(high.shape(-260.0+i*4,-1000.0+j*4,32.5))
				clear.append(int(high.clear(-260.0+i*4,-1000.0+j*4)))
		var end := Time.get_ticks_usec()
		var samples := [hash(paint),hash(grade),hash(clear)]
		print("Run ",trial+1,"  paint ms ",(split-start)/1e3,"  grade + clearance ms ",(end-split)/1e3,
			"  hashes ",samples,"  counts ",[paint.size(),grade.size(),clear.size()])
		if trial and samples != baseline:
			push_error("Grid results changed between runs")
			quit(1)
			return
		baseline = samples
	quit()
