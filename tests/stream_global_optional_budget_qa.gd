extends SceneTree
const BUDGET=preload("res://scripts/land/stream_publication_budget.gd")
class TerrainProbe extends "res://scripts/land/baked_stream_runtime.gd":
	var events:Array=[]
	func publish(key:String)->bool:events.append(key);return true
class ScatterProbe extends "res://scripts/land/scatter_batch_stream.gd":
	var physical:Array=[]
	var visual:Array=[]
	func _deps_ready(row:Dictionary,_detached:=false)->bool:return row.get("ready",true)
	func _publish(key:String,_detached:=false)->void:physical.append(key)
	func _make_proxy(key:String)->void:visual.append(key)
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print("GLOBAL STREAM ","PASS " if ok else "FAIL ",label)
func provider(prefix:String)->Node:
	var rt:=TerrainProbe.new();root.add_child(rt);rt.set_physics_process(false);rt._manifest_ok=true
	rt._requested.assign([prefix+"A",prefix+"B",prefix+"C",prefix+"D"])
	var scatter:=ScatterProbe.new();rt.add_child(scatter);scatter.set_physics_process(false)
	rt.scatter_stream=scatter;scatter._terrain=rt
	scatter._things=Node3D.new();scatter.add_child(scatter._things)
	for k in ["P","Q","R","S"]:scatter._rows[prefix+k]={};scatter._wanted[prefix+k]=float(scatter._wanted.size()+1)
	for k in ["V","W","X","Y"]:scatter._proxy_wanted[prefix+k]=float(scatter._proxy_wanted.size()+1)
	return rt
func sweep_frame(a,b)->void:
	for n in 4:
		a._physics_process(.016);a.scatter_stream._physics_process(.016)
		if is_instance_valid(b):b._physics_process(.016);b.scatter_stream._physics_process(.016)
func next_frame()->void:
	var prior:=Engine.get_process_frames()
	while Engine.get_process_frames()==prior:await process_frame
func run()->void:
	var a=provider("a");var b=provider("b")
	var budget:=BUDGET.new();budget.bind([a,b])
	sweep_frame(a,b)
	check(a.events.size()+b.events.size()==1,"two providers four physics ticks one aggregate optional terrain publication")
	check(a.scatter_stream.physical.size()+b.scatter_stream.physical.size()==1 and a.scatter_stream.visual.size()+b.scatter_stream.visual.size()==1,"one aggregate optional physical scatter and far visual proxy")
	await next_frame()
	sweep_frame(a,b)
	check(a.events.size()==1 and b.events.size()==1,"terrain round robin when both providers have optional work")
	check(a.scatter_stream.physical.size()==1 and b.scatter_stream.physical.size()==1 and a.scatter_stream.visual.size()==1 and b.scatter_stream.visual.size()==1,"scatter and visual round robin, no starvation")
	await next_frame()
	a._requested.push_front("aExact");a._exact_requested["aExact"]=true
	a.scatter_stream._rows["aExact"]={};a.scatter_stream._wanted["aExact"]=-1.;a.scatter_stream._exact_wanted["aExact"]=true
	sweep_frame(a,b)
	check(a.events[-1]=="aExact" and b.events.size()==2,"exact body terrain bypasses shared optional token; other provider continues")
	check(a.scatter_stream.physical[-1]=="aExact" and b.scatter_stream.physical.size()==2,"exact authored/scatter body support bypasses optional token")
	check(a.scatter_stream.visual.size()+b.scatter_stream.visual.size()==3,"visual remains strictly optional when exact work happens")
	await next_frame()
	a._requested.append("aPin");a._destination_pins["destination"]={"keys_":PackedStringArray(["aPin"])}
	sweep_frame(a,b)
	check(a.events[-1]=="aPin","real destination pin wins even if optional entry queued first")
	a._destination_pins.clear()
	await next_frame()
	b._requested.clear();b.scatter_stream._wanted={"blocked":0.};b.scatter_stream._rows["blocked"]={"ready":false};b.scatter_stream._exact_wanted["blocked"]=true
	a._requested.assign(["aFree"]);a.scatter_stream._wanted={"aFree":1.};a.scatter_stream._rows["aFree"]={}
	sweep_frame(a,b)
	check(a.events[-1]=="aFree" and a.scatter_stream.physical[-1]=="aFree","empty/blocked other provider never steals optional budget")
	await next_frame()
	b.queue_free();await next_frame()
	a._requested.assign(["aLast"]);a.scatter_stream._wanted={"aLast":1.};a.scatter_stream._rows["aLast"]={}
	sweep_frame(a,null)
	check(a.events[-1]=="aLast" and a.scatter_stream.physical[-1]=="aLast","retired provider weakref cannot block remaining world")
	a.queue_free();await process_frame
	print("GLOBAL STREAM ",good,"/",good+bad)
	quit(int(bad>0))
