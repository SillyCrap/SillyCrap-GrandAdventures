extends SceneTree
const CAP=preload("res://tests/building_stream_host_capture.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
var passed:=0
var failed:=0
func check(value:bool,label:String)->void:
 passed+=int(value);failed+=int(not value);print(("PASS " if value else "FAIL ")+label)
func _initialize():run.call_deferred()
func run():
 check(not OS.get_environment("XDG_DATA_HOME").is_empty(),"isolated source-only data")
 var ver:=Engine.get_version_info();var profile:={"engine_hash":ver.hash,"engine_string":ver.string,"game_version":str(ProjectSettings.get_setting("application/config/version","")),"os":OS.get_name(),"arch":"x86_64","features":[],"lite":FINE.lite,"plain":FINE.plain_materials(),"handheld":FINE.handheld}
 var flags:={"LanternTown":true,"JadeValley":true,"HoneyBog":true}
 var main:=Node3D.new();root.add_child(main);var host:=Node.new();main.add_child(host)
 var wrong:=profile.duplicate(true);wrong.os="invalid platform"
 check(CAP.capture(main,host,"0".repeat(40),wrong,flags).reason=="source_or_native_profile_mismatch","wrong native profile rejected")
 check(CAP.capture(main,host,"not-a-commit",profile,flags).reason=="source_or_native_profile_mismatch","invalid source commit rejected")
 check(CAP.capture(main,host,"0".repeat(40),profile,flags).reason=="not_actual_main","synthetic scene cannot capture actual host evidence")
 check(CAP.write_draft(main,host,"0".repeat(40),profile,flags).reason=="not_actual_main","synthetic scene cannot write even draft")
 check(not FileAccess.file_exists(CAP.DRAFT) and not FileAccess.file_exists("user://building_stream_host_certified.res"),"no evidence or certified file fabricated")
 check(CAP.EXPECTED.LanternTown.size()==15 and CAP.EXPECTED.JadeValley.size()==5 and CAP.EXPECTED.HoneyBog.size()==1,"exact three regional owner sets")
 print("BUILDING_HOST_CAPTURE_NEGATIVE_QA ",passed,"/",passed+failed);quit(int(failed>0))
