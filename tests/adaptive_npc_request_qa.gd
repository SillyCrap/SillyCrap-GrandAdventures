extends SceneTree
var MANAGER
class Hero extends Node3D:
	var roster_dormant:=false
class Host extends Node3D:
	var players:Array=[]
	var pets:Array=[]
	func all_pets()->Array:return pets
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if not ok:fails+=1
	print("ADAPTIVE NPC ","PASS " if ok else "FAIL ",msg)
func run():
	MANAGER=load("res://scripts/visual_stream.gd")
	var min_mem:int=MANAGER.REQUEST_AVAILABLE_BYTES
	check(MANAGER.request_budget(7,min_mem,false)==1,"fewer than eight logical CPUs remain bounded one")
	check(MANAGER.request_budget(8,min_mem-1,false)==1 and MANAGER.request_budget(32,0,false)==1,"low/unknown available memory stays one")
	check(MANAGER.request_budget(32,min_mem*4,true)==1,"mobile/handheld/low profile stays one despite abundant resources")
	check(MANAGER.request_budget(8,min_mem,false)==2 and MANAGER.request_budget(64,min_mem*4,false)==2,"cap two even on high-core desktop")
	check(MANAGER.MOUNTS==2 and MANAGER.RELEASES==4,"actual mount/release budgets unchanged")
	var host:=Host.new();root.add_child(host);var folk=load("res://scripts/folk.gd").new();folk.main=host
	var actors:Array=[]
	for i in 5:
		var model:String=["rat","rat","rat","ram","gomez"][i]
		var n=load("res://scripts/npc.gd").new().setup({"name":"Audit %s:%d"%[model,i],"role":"local","model":model,"height":1.,"at":Vector3(i*.2,0.,0.),"voice":"","stream_visual":true,"vary":false},folk)
		host.add_child(n);n.set_physics_process(false);actors.append(n)
	var p:=Hero.new();host.add_child(p);p.position=Vector3.ZERO;host.pets=[p];host.players=[{"pet":p}]
	var manager=MANAGER.new()
	# Only fixture overrides the deterministic resource decision, keeping
	# actual path admission/loader API and mount implementation unchanged.
	manager._budget_left=INF;manager.request_limit=2
	manager.tick(host,1./60.,true)
	var rat:String=actors[0].visual_path();var ram:String=actors[3].visual_path()
	check(manager.requests.size()==2 and manager.requests.has(rat) and manager.requests.has(ram),"three rats share one pending path; second independent path admitted")
	for i in 600:
		if ResourceLoader.load_threaded_get_status(rat)==ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get_status(ram)==ResourceLoader.THREAD_LOAD_LOADED:break
		await create_timer(.01).timeout
	check(ResourceLoader.load_threaded_get_status(rat)==ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get_status(ram)==ResourceLoader.THREAD_LOAD_LOADED,"both authentic native requests finish asynchronously")
	manager.request_limit=1
	manager.tick(host,1./60.,true)
	check(manager.mounted==2 and manager.requests.has(ram) and ResourceLoader.load_threaded_get_status(ram)==ResourceLoader.THREAD_LOAD_LOADED,"ready second resource retained when first uses mount allowance; downgrade drains")
	var max_delta:=0;var previous:int=manager.mounted;var exceeded:=false
	for i in 1200:
		manager.tick(host,1./60.,true)
		max_delta=maxi(max_delta,manager.mounted-previous);previous=manager.mounted
		if manager.requests.size()>1:exceeded=true
		if manager.mounted==5 and manager.requests.is_empty():break
		await process_frame
	check(not exceeded and max_delta<=2,"downgrade prevents new extra requests while preserving max two mounts")
	check(actors.all(func(a):return a.has_visual() and a.model.scene_file_path==a.visual_path() and a.anim!=null and a.anim.has_animation("idle")),"all five actual imported rigs/idle mounted")
	check(manager.requests.is_empty() and manager.mounted==5,"drained all ready paths without remounting")
	var old_id:int=actors[0].get_instance_id();var old:WeakRef=weakref(actors[0].model)
	actors[0].extra["owner_note"]="persist"
	p.position=Vector3(1000.,0.,1000.)
	for i in 60:
		manager.tick(host,.2,true);await process_frame
		if actors.all(func(a):return not a.has_visual()):break
	check(actors.all(func(a):return not a.has_visual()) and old.get_ref()==null,"complete visual release after all players leave")
	p.position=Vector3.ZERO;manager.request_limit=2
	for i in 1200:
		manager.tick(host,1./60.,true)
		if actors.all(func(a):return a.has_visual()):break
		await process_frame
	check(actors[0].has_visual() and actors[0].get_instance_id()==old_id and actors[0].extra.owner_note=="persist","same logical NPC remounts original source without recreating identity")
	check(manager.requests.is_empty() and manager.report(host).resident==5,"return consumes no orphan requests")
	print("ADAPTIVE NPC QA ",checks-fails,"/",checks)
	host.free();folk.free();quit(0 if fails==0 else 1)
