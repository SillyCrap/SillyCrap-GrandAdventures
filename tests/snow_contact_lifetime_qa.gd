extends SceneTree
const HEAP=preload("res://scripts/snow/snow_heap.gd")
var checks:=0
var bad:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:bad+=1;printerr("FAIL ",msg)
func _initialize()->void:_go.call_deferred()
func _go()->void:
	var heap=HEAP.new()
	root.add_child(heap)
	heap.wide=8;heap.long=8
	heap.h.resize(64);heap.packed.resize(64);heap.ground.resize(64);heap.first.resize(64)
	var actor:=CharacterBody3D.new()
	root.add_child(actor);actor.add_to_group("pet")
	var peak:=0
	for i in 400:
		actor.position=Vector3(0,1,0)
		heap._wade(actor,0.0)
		peak=maxi(peak,actor.tree_exited.get_connections().size())
		actor.position=Vector3(50,1,0)
		heap._physics_process(0.0)
	print("400 snow bank crossings: maximum tree-exit callbacks=",peak)
	check(peak==1,"one callback at most")
	check(actor.tree_exited.get_connections().size()==0,"out of snow releases callback")
	actor.position=Vector3(0,1,0)
	heap._wade(actor,0.0)
	check(heap._in.has(actor),"inside state recorded")
	actor.free()
	check(heap._in.is_empty(),"free while inside cleans state")
	print("QA ",checks-bad,"/",checks)
	quit(bad)
