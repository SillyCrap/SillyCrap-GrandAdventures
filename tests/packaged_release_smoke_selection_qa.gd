extends SceneTree
const PICK=preload("res://scripts/qa/packaged_release_smoke_selection.gd")
const OBSERVER=preload("res://scripts/qa/packaged_release_smoke.gd")
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func run():
	check(not PICK.requested() and not PICK.disposable_profile(),"ordinary source headless cannot activate native package selection")
	check(PICK._nonce_ok("a0".repeat(16)) and not PICK._nonce_ok("a".repeat(31)),"source parser exact nonce shape")
	check(not await PICK.new().select(null,null),"unverified source diagnostic fails before title or save creation")
	check(not FileAccess.file_exists(PICK.SELECT_LOG) and load("res://scripts/save_game.gd").list_slots().is_empty(),"no selection log or adventure written without disposable release guard")
	check(not PICK.guarded_selected_profile(),"no nonce-marked selected title slot means no late settings or owner request")
	var gate=load("res://scripts/land/cache/package_cache.gd").new()
	check(gate.smoke_building_reads().is_empty() and gate.building_payload("0".repeat(64),3,"0".repeat(64)).is_empty(),"normal source runtime has no successful packed-key census or unverified payload")
	check(OBSERVER.new()!=null,"actual updated late-owner observer native script compiles")
	print("PACKAGED_RELEASE_SMOKE_SELECTION_QA ",good,"/",good+bad)
	await process_frame
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.75).timeout
	quit(int(bad>0))
