extends SceneTree
const PROFILE:=preload("res://scripts/world_frame_profile.gd")
const ENTRY:=preload("res://scripts/startup_profile.gd")
var passed:=0
var failed:=0

func check(ok:bool,label:String)->void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	var profile=PROFILE.new()
	var stream={"mounted":20,"released":3,"requests":{"pending":true}}
	var hero:=Node3D.new()
	root.add_child(hero)
	hero.position=Vector3(800.25,0,1)
	var host={"players":[{"pet":hero}],"state":1}
	var entry=ENTRY.begin("profile test",PROFILE.enabled())
	entry.mark("first stage")
	check(entry.active==(PROFILE.enabled() or "--startup-profile" in OS.get_cmdline_user_args()),"entry flag")
	check(not profile._measure_views or DisplayServer.get_name()!="headless","skip unavailable renderer")
	profile.begin(host,stream)
	profile.before_stream()
	stream.mounted+=1
	stream.released+=2
	profile.before_rest()
	profile.after_rest()
	profile.finish(stream)
	# Synthetic monotonic timestamps verify arithmetic independent of CI speed.
	profile._start=1000
	profile._start_physics=10
	profile._stream_at=4000
	profile._rest_at=12000
	profile._rest_end=14000
	profile._end=16000
	profile._record(32000,11)
	check(profile._frames==1 and profile._worst.is_empty(),"ordinary interval")
	profile._record(71000,14)
	var row=profile._worst
	check(row.interval_ms==70 and row.physics_ticks==4,"wall and physics interval")
	check(row.stream_ms==8 and row.rest_ms==2 and row.main_other_ms==5,"non-overlapping callback durations")
	check(row.outside_main_process_ms==55,"unattributed gap")
	check(row.mounted==1 and row.released==2 and row.pending==1,"per-frame deltas")
	check(row.at==str(hero.position.round()),"location")
	profile._record(34000,12)
	check(profile._worst==row and profile._slow==2 and profile._over50==1,"retain worst")
	profile._record(125000,17)
	check(profile._over100==1 and profile._worst.physics_ticks==7,"large hitch")
	profile.close()
	check(profile._frames==0 and profile._worst.is_empty(),"flush")
	hero.free()
	print("WORLD FRAME PROFILE ",passed,"/",passed+failed)
	quit(int(failed>0))
