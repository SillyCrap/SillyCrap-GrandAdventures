extends SceneTree
## Exact native character asset leases, varied pool outstanding paths only.
## Each run is separate process; headless frame intervals, not GPU timing.
class Hero extends Node3D:
	var roster_dormant:=false
class Host extends Node3D:
	var players:Array=[]
	var pets:Array=[]
	func all_pets()->Array:return pets
func _initialize():run.call_deferred()
func percentile(v:Array[float],q:float)->float:
	return v[clampi(ceili(v.size()*q)-1,0,v.size()-1)] if not v.is_empty() else 0.
func run():
	var which:=OS.get_environment("AUDIT_QUEUE_VARIANT")
	var manager=load("res://tests/visual_stream_candidate_"+which+".gd").new() if which in ["2","4"] else load("res://scripts/visual_stream.gd").new()
	var host:=Host.new();root.add_child(host)
	var folk=load("res://scripts/folk.gd").new();folk.main=host
	var models:=["rat","ram","gomez","badger","carl","ralph","alf","casey","queenbee","cheeks"]
	var actors:Array=[]
	for i in models.size():
		var n=load("res://scripts/npc.gd").new().setup({"name":"Audit %s"%models[i],"role":"local","model":models[i],"height":1.,"at":Vector3((i%5)*2.,0.,(i/5)*2.),"voice":"","stream_visual":true,"vary":false},folk)
		host.add_child(n);n.set_physics_process(false);actors.append(n)
	var p:=Hero.new();host.add_child(p);p.position=Vector3(5.,0.,2.);host.pets=[p];host.players=[{"pet":p}]
	var start:=Time.get_ticks_usec()
	var last:=start;var ready_at:=0.;var intervals:Array[float]=[];var tick_cost:Array[float]=[]
	var max_pending:=0;var peak_mem:=0.
	var complete:=false
	for i in 20000:
		if Time.get_ticks_usec()-start>15000000:break
		var now:=Time.get_ticks_usec()
		intervals.append(float(now-last)/1000.);last=now
		var t:=Time.get_ticks_usec();manager.tick(host,1./60.);tick_cost.append(float(Time.get_ticks_usec()-t)/1000.)
		max_pending=maxi(max_pending,manager.requests.size());peak_mem=maxf(peak_mem,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.)
		var mounted:int=actors.filter(func(a):return a.has_visual()).size()
		if mounted>0 and ready_at==0.:ready_at=float(Time.get_ticks_usec()-start)/1000.
		if mounted==models.size():complete=true;break
		await process_frame
	intervals.sort();tick_cost.sort()
	var result:Dictionary=manager.report(host)
	print("VISUAL_QUEUE ",which," result ",result," complete=",complete," elapsed_ms=",float(Time.get_ticks_usec()-start)/1000.," first_ms=",ready_at," max_pending=",max_pending," peak_engine_mib=",peak_mem," frame_n=",intervals.size()," frame p50/p95/p99/max ",[percentile(intervals,.5),percentile(intervals,.95),percentile(intervals,.99),intervals[-1]]," manager p50/p95/p99/max ",[percentile(tick_cost,.5),percentile(tick_cost,.95),percentile(tick_cost,.99),tick_cost[-1]])
	var exact:=actors.all(func(a):return a.has_visual() and a.model.scene_file_path==a.visual_path() and a.anim!=null and a.anim.has_animation("idle"))
	print("VISUAL_QUEUE authentic_all ",exact)
	host.free();folk.free();quit(0 if complete and exact else 1)
