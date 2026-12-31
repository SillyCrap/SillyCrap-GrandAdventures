extends SceneTree
const TRANSPORT=preload("res://scripts/story/child_ai_setup_transport.gd")
const BACKEND=preload("res://scripts/story/child_ai_desktop.gd")
var checks:=0
var bad:=0
var selected:=PackedStringArray()
var checked:=[]
var response:=[]
func _initialize()->void:_go.call_deferred()
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:bad+=1;printerr("FAIL ",msg)
func wait_done(node)->void:
	var end:=Time.get_ticks_msec()+12000
	while node.busy and Time.get_ticks_msec()<end:
		await process_frame
func wait_check()->void:
	var end:=Time.get_ticks_msec()+12000
	while checked.is_empty() and Time.get_ticks_msec()<end:await process_frame
func wait_reply()->void:
	var end:=Time.get_ticks_msec()+12000
	while response.is_empty() and Time.get_ticks_msec()<end:await process_frame
func _go()->void:
	var port:=int(OS.get_cmdline_user_args()[0])
	var t=TRANSPORT.new();root.add_child(t)
	t.selection_ready.connect(func(provider,port_,model):selected=PackedStringArray([provider,str(port_),model]))
	check(not t.detect("ollama",80),"reject invalid port")
	check(not t.download("qwen2.5:7b"),"no pull without verified service")
	check(t.detect("ollama",port),"detect")
	await wait_done(t)
	print("tags ",t.status," ",t.candidates)
	check(t.connected and t.candidates.size()==1 and t.candidates[0].id=="qwen2.5:7b","filter wrong models / aliases")
	check(not t.download("malicious/remote"),"only allowlisted models")
	check(not t.download("qwen2.5:7b"),"do not silently overwrite installed")
	check(t.choose("qwen2.5:7b"),"verified one-click selection")
	await wait_done(t)
	check(selected.size()==3 and selected[2]=="qwen2.5:7b","selected exact local model")
	selected.clear()
	check(t.download("qwen2.5:1.5b"),"explicit pull")
	var end:=Time.get_ticks_msec()+3000
	while not t.progress_known and Time.get_ticks_msec()<end:await process_frame
	check(t.progress_known and t.progress>0.0 and t.pulling,"stream progress")
	t.cancel()
	check(not t.busy and not t.pulling and selected.is_empty(),"cancel closes locally, no selection")
	check(t.download("qwen2.5:3b"),"another explicit pull")
	await wait_done(t)
	check(selected.size()==3 and selected[2]=="qwen2.5:3b","model selected only after success + tags/show")
	selected.clear()
	check(t.detect("lm_studio",port),"LM Studio discovery")
	await wait_done(t)
	print("LM ",t.status," ",t.candidates)
	check(t.candidates.size()==2 and t.candidates.any(func(row):return row.id=="qwen/local@q4" and row.loaded),"local LM metadata intersect visible list")
	check(not t.download("qwen2.5:7b"),"LM Studio never pulls via Ollama API")
	check(not t.choose("bad/embed"),"embedding not selectable")
	check(t.choose("qwen/local@q4"),"loaded LM instance selected")
	await wait_done(t)
	check(selected.size()==3 and selected[2]=="qwen/local@q4","exact LM instance verified")
	var backend=BACKEND.new();root.add_child(backend)
	backend.checked.connect(func(ok,why):checked=[ok,why])
	backend.result.connect(func(serial,msg,why):response=[serial,msg,why])
	check(not backend.configure("lm_studio",port,"bad/remote"),"reject remote alias")
	check(backend.configure("lm_studio",port,"qwen/local@q4"),"configure LM instance")
	backend.check();await wait_check()
	check(not checked.is_empty() and checked[0]==true,"runtime validates local and visible metadata")
	check(backend.request(4,"Be friendly",[{"role":"user","content":"Hello"}]),"explicit actual question")
	await wait_reply()
	check(response.size()==3 and response[1]=="Hi there!","exact model response accepted")
	response.clear()
	check(backend.configure("lm_studio",port,"private/model"),"other known local model")
	backend.request(5,"Be friendly",[{"role":"user","content":"Hello"}]);await wait_reply()
	check(response.size()==3 and response[1]=="" and response[2]=="wrong_or_invalid_local_model_reply","wrong model response rejected")
	print("QA ",checks-bad,"/",checks)
	quit(bad)
