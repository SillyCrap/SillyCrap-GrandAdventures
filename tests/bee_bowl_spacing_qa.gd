extends SceneTree
var failed:=0
func _initialize()->void: call_deferred("_run")
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;push_error(label)
func _run()->void:
	var bowl=load("res://scripts/world/bee_bowl.gd")
	var reference=load("res://tests/bee_bowl_spacing_reference.gd")
	var baked=load("res://scripts/land/baked_land.gd")
	var fine=load("res://scripts/visual/how_fine.gd")
	var prep=load("res://scripts/land/high_prepared_generation.gd")
	var candidate=load("res://scripts/world/high_stream_candidate.gd")
	for lite in [true,false]:
		fine.lite=lite
		var a=baked.new();var b=baked.new(); var t:=Time.get_ticks_usec();reference.trees(a);var slow:=Time.get_ticks_usec()-t
		t=Time.get_ticks_usec();bowl.trees(b);var fast:=Time.get_ticks_usec()-t
		var x:Dictionary=prep.appended({},a.strewn);var y:Dictionary=prep.appended({},b.strewn)
		check(x.ok and y.ok and a.strewn==b.strewn,"exact original batch dictionary")
		check(x.digest==y.digest and y.digest==candidate.expected_bowl_digest(lite),"platform digest")
		var count:=0
		for rows in b.strewn.values():
			for q in rows:count+=q[2].size()
		check(count==(327 if lite else 818),"original present instances")
		print("BOWL lite=",lite," original_us=",slow," improved_us=",fast," rows=",count," digest=",y.digest)
	print("BOWL QA failed=",failed);quit(failed)
