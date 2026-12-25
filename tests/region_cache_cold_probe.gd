extends SceneTree
const CACHE=preload("res://tools/land/region_bake_cache.gd")
const SHA="082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151"
func _initialize():call_deferred("_run")
func _run():
	var args=OS.get_cmdline_user_args()
	var c=CACHE.new()
	var p=load(c.REGIONS[args[0]])
	OS.set_environment("GAD_REGION_CACHE_PROOF",args[1])
	var t=Time.get_ticks_usec()
	var land=c.fresh_live_plan(args[0],SHA)
	var plan=Time.get_ticks_usec()-t
	t=Time.get_ticks_usec()
	var work=land.build()
	print("COLD_REGION_TIMING ",args[0]," mode=",args[1]," plan_us=",plan," works_us=",Time.get_ticks_usec()-t," terrain=",work.has_meta("region_cache_geometry")," scatter=",work.has_meta("region_cache_scatter"))
	work.free();p._land=null;land=null
	quit(0)

