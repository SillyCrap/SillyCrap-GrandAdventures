extends SceneTree
const PANEL=preload("res://scripts/story/child_ai_setup_panel.gd")
const TRANSPORT=preload("res://scripts/story/child_ai_setup_transport.gd")
const BACKEND=preload("res://scripts/story/child_ai_desktop.gd")
const MODELS=preload("res://scripts/story/child_ai_local_models.gd")
const AUTO=preload("res://scripts/story/child_ai_setup_auto.gd")
var prefs:Dictionary={"child_ai_auto":false,"child_ai_consent":"allowed","child_ai_experimental":true,"child_ai_provider":"ollama","child_ai_port":11434,"child_ai_model":"qwen2.5:7b"}
var count:=0
var bad:=0
var log_path:=""
func _initialize()->void:_go.call_deferred()
func get_pref(k:String)->Variant:return prefs.get(k)
func set_pref(k:String,v:Variant)->void:prefs[k]=v
func check(ok:bool,msg:String)->void:
	count+=1
	if not ok:bad+=1;printerr("FAIL ",msg)
func done(t)->void:
	var end:=Time.get_ticks_msec()+12000
	while t.busy and Time.get_ticks_msec()<end:await process_frame
func logs()->Array:
	var out:Array=[]
	if FileAccess.file_exists(log_path):
		for line in FileAccess.get_file_as_string(log_path).split("\n",false):
			var parsed:Variant=JSON.parse_string(line)
			if parsed is Dictionary:out.append(parsed)
	return out
func deletes()->Array:return logs().filter(func(row):return row.method=="DELETE")
func row_for(t,id:String)->Dictionary:
	for row in t.candidates:
		if row.id==id:return row.duplicate()
	return {}
func _go()->void:
	var port:=int(OS.get_cmdline_user_args()[0]);log_path=OS.get_cmdline_user_args()[1]
	prefs.child_ai_port=port
	var auto=AUTO.new().setup(get_pref,set_pref);root.add_child(auto)
	var panel=PANEL.new().setup(get_pref,set_pref,auto,func():pass);root.add_child(panel)
	panel.open();var t=panel._transport
	await done(t)
	check(t.candidates.size()==3 and row_for(t,"relay").is_empty() and row_for(t,"bad-cloud").is_empty(),"only verified local tags appear")
	check(deletes().is_empty(),"discovery never deletes")
	check(not t.remove_confirmed({"id":"bad-cloud","digest":"c".repeat(64),"bytes":100}),"remote/cloud alias refusal")
	var target:=row_for(t,"qwen2.5:7b")
	var wrong:=target.duplicate();wrong.digest="0".repeat(64)
	check(not t.remove_confirmed(wrong),"reject stale/wrong digest snapshot")
	panel._models.select(panel._model_ids.find("qwen2.5:7b"))
	panel._offer_remove()
	check(panel._removal_prompt and panel._remove_note.text.contains("4700000000") and panel._remove_note.text.contains("Other apps"),"confirmation binds exact model and size with shared data warning")
	check(panel._remove_cancel.has_focus(),"Cancel is default focus")
	check(deletes().is_empty(),"opening confirmation has no destructive request")
	panel._remove_cancel.pressed.emit()
	check(not panel._removal_prompt and deletes().is_empty(),"Cancel never sends delete")
	var backend=BACKEND.new();root.add_child(backend)
	check(backend.configure("ollama",port,"qwen2.5:7b") and backend.request(1,"Be brief",[{"role":"user","content":"hi"}]),"real game backend request acquires use")
	check(MODELS.model_in_use(port,"qwen2.5:7b") and not t.remove_confirmed(target),"active game request blocks removal")
	backend.cancel()
	check(not MODELS.model_in_use(port,"qwen2.5:7b"),"cancel releases local use lease")
	check(t.remove_confirmed(row_for(t,"qwen2.5:3b")),"in-use external model preflight starts")
	await done(t)
	check(deletes().is_empty() and t.status.contains("loaded"),"Ollama loaded model blocked by ps")
	var stale:=row_for(t,"same-tag")
	var http:=HTTPRequest.new();root.add_child(http);http.request("http://127.0.0.1:%d/qa/change"%port);await http.request_completed;http.queue_free()
	check(t.remove_confirmed(stale),"stale model would begin preflight")
	await done(t)
	check(deletes().is_empty() and t.status.contains("changed"),"same-name changed model refused before DELETE")
	check(t.remove_confirmed(target),"start confirmed preflight before wire send")
	t.cancel()
	check(not t.busy and deletes().is_empty() and not MODELS.removal_in_progress(port,target.id),"preflight Cancel releases lease, no DELETE")
	# A genuine explicitly confirmed request locks against racing game uses.
	panel._models.select(panel._model_ids.find("qwen2.5:7b"))
	panel._offer_remove();panel._remove_confirm.pressed.emit()
	check(t.removing and MODELS.removal_in_progress(port,"qwen2.5:7b"),"confirm owns scoped removal lease")
	check(not backend.request(2,"Be brief",[{"role":"user","content":"race"}]),"new game generation cannot race removal")
	var end:=Time.get_ticks_msec()+12000
	while not t.removal_committed() and t.busy and Time.get_ticks_msec()<end:await process_frame
	check(t.removal_committed(),"destructive request reached wire")
	panel.leave()
	check(t.removal_committed(),"closing menu does not falsely cancel a sent deletion")
	await done(t)
	var events:=deletes()
	check(events.size()==1 and events[0].path=="/api/delete" and events[0].body=={"model":"qwen2.5:7b"},"one exact confirmed official DELETE")
	check(row_for(t,"qwen2.5:7b").is_empty() and t.status.contains("Removed qwen2.5:7b"),"post-delete tags verified and refreshed")
	check(prefs.child_ai_model=="" and prefs.child_ai_experimental,"selected model cleared only after verified removal; opt-in preserved")
	check(not MODELS.removal_in_progress(port,"qwen2.5:7b"),"removal lease cleared")
	check(logs().filter(func(v):return v.path=="/api/pull").is_empty(),"no implicit download")
	panel.open();panel._service_changed(1);panel._transport.cancel(false);panel._port.text=str(port);panel._detect();await done(t)
	panel._offer_remove()
	check(panel._status_label.text.contains("Unload only frees memory") and deletes().size()==1,"LM Studio guidance only, no delete endpoint")
	panel.free();backend.free();auto.free()
	print("DELETE QA ",count-bad,"/",count)
	quit(bad)
