extends SceneTree
const HW:=preload("res://scripts/performance/hardware_worker_budget.gd")
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:
		failed+=1
		push_error(message)
func run():
	var DRESS=load("res://scripts/land/dress.gd")
	var SKIN=load("res://scripts/land/skin.gd")
	var NPC=load("res://scripts/world/npc_view_batch.gd")
	var STREAM=load("res://scripts/visual_stream.gd")
	for threads:int in range(1,129):
		for work:int in [0,1,2,64,300]:
			var original:=0 if work==0 else mini(work,maxi(1,threads-maxi(2,ceili(threads*.125))))
			check(HW.build_workers(work,threads)==original and DRESS.critical_worker_budget(work,threads)==original,"scatter compatibility")
			for handheld:bool in [true,false]:
				var expected=mini(original,2 if handheld else (24 if threads>=32 else 12))
				check(HW.terrain_workers(work,threads,handheld)==expected and SKIN.cell_worker_budget(work,threads,handheld)==expected,"terrain compatibility")
		for ram:int in [0,HW.GIB*2,HW.GIB*4,HW.GIB*128]:
			for handheld:bool in [true,false]:
				var expected:=2 if not handheld and threads>=8 and ram>=4*HW.GIB else 1
				check(STREAM.request_budget(threads,ram,handheld)==expected,"loader compatibility")
		for actors:int in [0,127,128,193,500,3000]:
			var expected:=0 if threads<4 or actors<128 else mini(mini(threads-2,4),ceili(float(actors)/96.))
			check(NPC.parts_for(actors,threads)==expected,"NPC workload sizing")
	var report:=HW.report()
	check(report.logical_processors==OS.get_processor_count(),"native logical CPU count")
	check(report.engine_pool_max==ProjectSettings.get_setting("threading/worker_pool/max_threads",-1),"native pool setting")
	print("HARDWARE WORKER BUDGET ",report)
	print("HARDWARE QA ",checks-failed,"/",checks)
	quit(int(failed>0))
