extends SceneTree
const AUTO=preload("res://scripts/story/child_ai_setup_auto.gd")
const PANEL=preload("res://scripts/story/child_ai_setup_panel.gd")
class ReadyAuto extends AUTO:
	func voice_files_ready()->bool:return true
var prefs:Dictionary={"child_ai_auto":true,"child_ai_consent":"unset","child_ai_experimental":false,"child_ai_provider":"","child_ai_port":11434,"child_ai_model":""}
var writes:Array[String]=[]
var checks:=0
var failed:=0
func get_pref(key:String)->Variant:return prefs.get(key)
func save_pref(key:String,value:Variant)->void:
	prefs[key]=value;writes.append(key)
	if key=="child_ai_experimental":prefs.child_ai_consent="allowed" if value else "disabled"
func _initialize()->void:_go.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",label)
func _go()->void:
	var port:=int(OS.get_cmdline_user_args()[0])
	var auto=ReadyAuto.new().setup(get_pref,save_pref);root.add_child(auto)
	auto.start(port,port,true)
	var end:=Time.get_ticks_msec()+12000
	while auto._running and Time.get_ticks_msec()<end:await process_frame
	check(auto.selection_ready_now(),"startup discovers and selects actual ready LM model")
	check(prefs.child_ai_provider=="lm_studio" and prefs.child_ai_model=="qwen/local@q4","loaded model preferred")
	check(not prefs.child_ai_experimental and not writes.has("child_ai_experimental"),"no opt-in at startup")
	check(auto.authorize_first_ask() and prefs.child_ai_consent=="allowed","fresh deliberate ask enables ready Auto")
	prefs.child_ai_consent="disabled";prefs.child_ai_experimental=false
	check(not auto.authorize_first_ask(),"explicit Off survives any Auto readiness")
	prefs.child_ai_auto=false;prefs.child_ai_model="manual"
	writes.clear();auto.start(port,port,true)
	check(not auto._running and writes.is_empty() and prefs.child_ai_model=="manual","manual override preserved")
	var panel=PANEL.new().setup(get_pref,save_pref,auto,func():pass)
	root.add_child(panel);panel.open()
	check(panel.find_child("LocalAIService",true,false)!=null,"actual UI service selector")
	check(panel.find_child("LocalAIPort",true,false)!=null,"actual UI loopback port")
	check(panel._enable.visible,"direct in-game opt-in available")
	panel._service_changed(2);panel._transport.cancel(false)
	panel._port.text=str(port);panel._detect()
	end=Time.get_ticks_msec()+12000
	while panel._transport.busy and Time.get_ticks_msec()<end:await process_frame
	check(panel._model_ids.has("qwen2.5:7b"),"UI displays actual verified model")
	check(panel._download.visible,"download explicit action available")
	panel._models.select(panel._model_ids.find("qwen2.5:7b"));panel._choose()
	end=Time.get_ticks_msec()+12000
	while panel._transport.busy and Time.get_ticks_msec()<end:await process_frame
	check(prefs.child_ai_provider=="ollama" and prefs.child_ai_model=="qwen2.5:7b" and not prefs.child_ai_auto,"UI selection persists manual override")
	panel.leave();check(not panel._transport.busy,"leaving panel cancels request")
	print("QA ",checks-failed,"/",checks)
	quit(failed)
