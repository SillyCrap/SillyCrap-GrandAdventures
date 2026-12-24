extends SceneTree
## Real authored lookup and shared runtime shader identity; no quality changes.
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if ok:print("PASS ",what)
	else:failures+=1;push_error(what)
func run():
	var profile=load("res://scripts/startup_profile.gd").begin("material_cache_qa")
	var mats=load("res://scripts/mats.gd")
	var old_path="res://tests/_mats_before_profile.gd"
	var before=load(old_path) if ResourceLoader.exists(old_path) else null
	for name_ in ["planks","timber","cobbles","rock"]:
		var texture:Texture2D=mats.painted(name_)
		check(texture!=null and texture==mats.painted(name_) and texture.resource_path.ends_with(name_+".png"),"Exact authored path and persistent texture identity "+name_)
	check(mats.painted("qa_absent_material_20261224")==null and mats.painted("qa_absent_material_20261224")==null,"Missing authored texture preserves original null fallback")
	var first:ShaderMaterial=mats.wood()
	check(first==mats.wood() and first.get_shader_parameter("tex")==mats.painted("planks"),"Same authored shader and original texture reused")
	var before_quality=first.get_shader_parameter("handheld_materials")
	mats.set_handheld_materials(not bool(before_quality))
	check(first.get_shader_parameter("handheld_materials")==not bool(before_quality),"Cache snapshot retains graphics quality application")
	mats.set_handheld_materials(bool(before_quality))
	# Hot lookups on main and one background worker publish/return identical
	# immutable resources, with no renderer-generating miss or shared mutation.
	var authored:Texture2D=first.get_shader_parameter("tex")
	var worker:=Thread.new()
	var main_ok:=true
	var err:=worker.start(func():
		var all_same:=true
		for i in 10000:
			if mats.painted("planks")!=authored:all_same=false
		return all_same)
	check(err==OK,"Background texture reader started")
	for i in 10000:
		if mats.painted("planks")!=authored:main_ok=false
	check(main_ok and worker.wait_to_finish(),"Concurrent title and background reads retain exact authored texture")
	if before!=null:
		# Warm both implementations and measure the repeated path that
		# architecture and terrain builders use, not entire launch speed.
		before.wood_texture();mats.wood_texture()
		var values:Array=[]
		for script in [before,mats,before,mats,before,mats]:
			var start:=Time.get_ticks_usec()
			for i in 20000:
				script.wood_texture();script.plaster_texture();script.stone_texture()
			values.append(float(Time.get_ticks_usec()-start)/1000.)
		print("CACHE_PROFILE repeated lookup ms old/new/old/new/old/new ",values)
	profile.mark("finished material cache checks")
	print("MATERIAL CACHE ",checks-failures,"/",checks)
	quit(1 if failures else 0)
