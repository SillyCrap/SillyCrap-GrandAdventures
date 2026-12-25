extends SceneTree
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func never_copy(_src:String,_stage:String,_rel:String,_manifest:Dictionary)->bool:
	push_error("uncertified terrain copy attempted");return false
func run():
	var h=load("res://tools/land/shipped_terrain_stream.gd").new()
	var prep=load("res://scripts/land/high_prepared_generation.gd")
	var lower=load("res://scripts/world/lower_slopes.gd")
	var low_draft=ResourceLoader.load(h.LOWER_DRAFT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var high_draft=ResourceLoader.load(h.HIGH_DRAFT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var low=ResourceLoader.load(lower.FILE,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var high=ResourceLoader.load(h.PREPARED,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var p=h.inspect_prepared(high)
	check(not p.is_empty(),"actual prepared high exact current source/scripts/engine/cut and native data components")
	var l=h.inspect_survey(low_draft,lower.FILE,low,false)
	var u=h.inspect_survey(high_draft,prep.SOURCE,high,true)
	print("TERRAIN_AUTHOR_LOWER ",l)
	print("TERRAIN_AUTHOR_HIGH ",u)
	check(not l.is_empty() and l.cells==low.cells.size(),"actual lower native survey row bounds/order/triangle/probe metadata exact")
	check(not u.is_empty() and u.cells==high.cells.size(),"actual high post-cut native survey row bounds/order/triangle/probe metadata exact")
	var corrupt=low_draft.duplicate()
	var s=low_draft.get_meta("survey").duplicate(true)
	s.rows[0].bounds=AABB(Vector3.ZERO,Vector3.ONE)
	corrupt.set_meta("survey",s)
	check(h.inspect_survey(corrupt,lower.FILE,low,false).is_empty(),"changed actual native bounds rejects source author")
	var plan=low_draft.get_meta("plan").duplicate(true);plan.native_route_certificate=true
	corrupt.set_meta("survey",low_draft.get_meta("survey"));corrupt.set_meta("plan",plan)
	check(h.inspect_survey(corrupt,lower.FILE,low,false).is_empty(),"draft authority flag must remain false")
	check(low_draft.get_meta("plan").native_route_certificate==false and high_draft.get_meta("plan").admission_owner_verified==false and high.get_meta(prep.META).native_route_certificate==false,"original draft resources still not approved")
	check(h.inspect_registry(null,"0".repeat(40)).is_empty(),"no captured registry fails closed")
	var diagnostic_registry=Resource.new()
	diagnostic_registry.set_meta("checkpoint_registry_v1",{"schema":1,"source_commit":"0".repeat(40),"engine_hash":Engine.get_version_info().hash,"actual_native_host_verified":true,"pads":{},"owners":{},"home_points":PackedVector3Array(),"home_owners":[],"companion_returns":{}})
	check(h.inspect_registry(diagnostic_registry,"0".repeat(40)).is_empty(),"invented positive draft flag cannot establish actual native checkpoint authority")
	check(not h._owner_ok("independent:../unsafe") and not h._owner_ok("independent:@Node3D@10") and not h._owner_ok("unknown"),"unstable/unknown independent owner identity rejected")
	var m={"profile":{"os":"Linux"},"artifacts":{}}
	check(not h.add_to_manifest(m,"user://rejected_terrain_stage",never_copy,false) and m.artifacts.is_empty(),"no explicit actual host approval cannot stage any terrain")
	check(not FileAccess.file_exists(h.CERT) and not h.add_to_manifest(m,"user://rejected_terrain_stage",never_copy,true) and m.artifacts.is_empty(),"even opt-in without independently certified actual host resource/report fails closed")
	var all=load("res://tools/land/shipped_physical_owners.gd").new()
	check(all.add_if_requested(false,m,"user://rejected_terrain_stage",never_copy) and m.artifacts.is_empty(),"ordinary package writer unchanged without all-owner option")
	check(not all.add_if_requested(true,m,"user://rejected_terrain_stage",never_copy) and m.artifacts.is_empty(),"common adapter cannot stage any owner without actual combined host certificate")
	print("SHIPPED_TERRAIN_STREAM_QA ",good,"/",good+bad)
	# This narrow process initialized the original Sfx autoload; drain the
	# two looping playback handles before destroying the headless engine.
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:
		sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.25).timeout
	quit(int(bad>0))
