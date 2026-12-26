extends SceneTree
class TerrainProbe extends "res://scripts/land/baked_stream_runtime.gd":
	var events:=0
	func publish(_key:String)->bool:
		events+=1
		return true
class ScatterProbe extends "res://scripts/land/scatter_batch_stream.gd":
	var physical:=0
	var visual:=0
	func _deps_ready(_row:Dictionary,_detached:=false)->bool:return true
	func _publish(_key:String,_detached:=false)->void:physical+=1
	func _make_proxy(_key:String)->void:visual+=1
class ExactProbe extends Node3D:
	var scatter_stream:Node3D
	var exact:=0
	var wide:=0
	func interested(_at:Vector3,_reach:float)->PackedStringArray:return PackedStringArray(["one"])
	func bounds(_key:String)->AABB:return AABB(Vector3(-5,-5,-5),Vector3(10,10,10))
	func state(_key:String)->int:return 0
	func request_cell_keys(keys:PackedStringArray)->void:exact+=keys.size()
	func request_points(_p:Array,_c:Array=[])->void:wide+=1
var count:=0
var failures:=0
func check(b:bool,label:String):
	count+=1;failures+=int(not b);print("PASS " if b else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var terrain:=TerrainProbe.new()
	root.add_child(terrain)
	terrain.set_physics_process(false)
	terrain._manifest_ok=true
	terrain._requested.assign(["a","b","c"])
	terrain._physics_process(.016);terrain._physics_process(.016);terrain._physics_process(.016)
	check(terrain.events==1 and terrain._requested.size()==2,"three catchup ticks publish one terrain cell")
	while Engine.get_process_frames()==terrain._last_publication_frame:await process_frame
	terrain._physics_process(.016)
	check(terrain.events==2 and terrain._requested.size()==1,"next process frame publishes next terrain cell")
	var scatter:=ScatterProbe.new()
	root.add_child(scatter);scatter.set_physics_process(false);scatter._things=Node3D.new();scatter.add_child(scatter._things)
	for k in ["p","q","r"]:scatter._rows[k]={};scatter._wanted[k]=1.
	for k in ["v","w","x"]:scatter._proxy_wanted[k]=1.
	scatter._physics_process(.016);scatter._physics_process(.016);scatter._physics_process(.016)
	check(scatter.physical==1 and scatter.visual==1,"one physical batch and one far proxy per process frame")
	while Engine.get_process_frames()==scatter._last_publication_frame:await process_frame
	scatter._physics_process(.016)
	check(scatter.physical==2 and scatter.visual==2,"next frame continues both queues")
	var host:Node=load("res://scripts/world/world_stream_host_candidate.gd").new()
	root.add_child(host);host.set_physics_process(false);host.admitted=true
	var exact:=ExactProbe.new();root.add_child(exact);host.runtimes.assign([exact])
	for i in 30:
		check(not host.sweep(Vector3.ZERO,Vector3(.1,0,0),.55,1.7),"cold native sweep retains denial "+str(i))
	check(exact.exact==30 and exact.wide==0,"cold sweeps preserve exact prefetch without broad scenery requests")
	var body:=CharacterBody3D.new();root.add_child(body)
	var points:Dictionary={}
	host._interest_points(points,body);host._interest_points(points,body)
	check(points.size()==1,"stationary duplicate player/companion points collapse")
	body.velocity=Vector3(1,0,0);host._interest_points(points,body)
	check(points.size()==4 and points.has(Vector3(4,0,0)),"all real velocity leads preserved")
	print("STREAM Q/A ",count-failures,"/",count)
	quit(int(failures>0))
