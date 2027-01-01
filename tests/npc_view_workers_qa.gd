extends SceneTree
## Headless parity and lifetime checks for the production pool path.
const BATCH=preload("res://scripts/world/npc_view_batch.gd")
class Host extends Node3D:
	var players:=[]
	var limited:=false
	func all_pets():return [players[0].pet]
	func _mobile_mode():return limited
class Eye extends Node3D:
	var roster_dormant:=false

var passed:=0
var fail:=0
var ids:={}
func check(ok:bool,label:String)->void:
	if ok:passed+=1
	else:
		fail+=1
		push_error(label)
func _initialize():run.call_deferred()

func run():
	var host=Host.new()
	root.add_child(host)
	var eye=Eye.new()
	host.add_child(eye)
	var cam:=Camera3D.new()
	host.add_child(cam)
	cam.make_current()
	var vp:=SubViewport.new()
	vp.size=Vector2i(700,410)
	host.add_child(vp)
	var second:=Camera3D.new()
	vp.add_child(second)
	second.position=Vector3(-130.,6.,60.)
	second.rotation.y=-1.1
	second.make_current()
	host.players=[{"pet":eye,"cam":cam,"vp":root}]
	var stream=load("res://scripts/visual_stream.gd").new()
	var actor_script=load("res://tests/world_stream_probe_actor.gd")
	var actors:=[]
	for i in 384:
		var n=actor_script.new()
		n.stream_visual=true
		n.height=1.+float(i%6)*.5
		n.position=Vector3((i%31-15)*13.,(i%7)*5.,(floori(i/31.)-7)*26.)
		n.add_to_group(stream.GROUP)
		host.add_child(n)
		actors.append(n)
	check(BATCH.parts_for(1000,2)==0 and BATCH.parts_for(20,64)==0,"small budgets stay serial")
	check(BATCH.parts_for(384,8)==4 and BATCH.parts_for(128,4)==2,"bounded parts")
	host.limited=true
	stream._refresh_budget(host,0.)
	check(stream._survey_cores==0,"mobile guard")
	host.limited=false
	stream._survey_cores=8
	stream._budget_left=100.
	var pets:=PackedVector3Array([eye.global_position,Vector3(130,0,-52)])
	var eyes:=PackedVector3Array([eye.global_position,cam.global_position,second.global_position])
	var views:Array[Camera3D]=[cam,second]
	for mode in [Camera3D.PROJECTION_PERSPECTIVE,Camera3D.PROJECTION_ORTHOGONAL,Camera3D.PROJECTION_FRUSTUM]:
		cam.projection=mode
		cam.frustum_offset=Vector2(.02,.01)
		check(stream._dispatch(actors,eyes,pets,views),"submit")
		var batch=stream._job
		for frame in 240:
			if stream._collect_batch():break
			await process_frame
		check(stream._job==null,"completion")
		for part in batch.results:
			ids[part[0]]=true
			check(part[0]!=OS.get_main_thread_id(),"thread ID differs from main")
		var found:={}
		for row in stream.survey:found[row[0]]=row[1]
		for n in actors:
			var wanted:bool=stream.wanted(n,pets,views,false)
			check(found.has(n)==wanted,"worker visibility matches live path")
			if wanted:check(is_equal_approx(found[n],stream.distance_at(n,eyes)),"distance parity")
		stream.survey.clear()
	check(stream.worker_batches==3,"batch count")
	# Use a real tick. Destroy, hide or move candidates after dispatch.
	# Make all other actors distant to keep mount counts unambiguous.
	for n in actors:n.position=Vector3(600.,0.,0.)
	for i in 4:actors[i].position=Vector3(float(i),0.,0.)
	stream.tick(host,.001)
	check(stream._job!=null,"production pool path")
	actors[0].free()
	actors[1].hidden_for_player=true
	actors[2].position=Vector3(600.,0.,0.)
	for frame in 240:
		await process_frame
		stream.tick(host,.0001)
		if stream._job==null:break
	check(stream.mounted==1 and actors[3].has_visual(),"live recheck before publication")
	# Force a different selection while a previous task is still owned.
	actors[4].position=Vector3(3.,0.,0.)
	stream.until=0.
	stream.tick(host,.001)
	actors[4].position=Vector3(600.,0.,0.)
	actors[5].position=Vector3(4.,0.,0.)
	stream.tick(host,0.,true)
	check(actors[5].has_visual() and not actors[4].has_visual(),"forced refresh takes priority")
	for frame in 240:
		await process_frame
		stream.tick(host,.0001)
		if stream._job==null:break
	check(stream._job==null and stream._actors.is_empty() and stream._special.is_empty(),"stale mapping discarded")
	stream.until=0.
	stream.tick(host,.001)
	check(stream._job!=null,"task active at scene change")
	host.free()
	for frame in 240:
		if stream._abandoned.is_empty():break
		await process_frame
	check(stream._closed and stream._abandoned.is_empty() and stream._actors.is_empty(),"retire detached host without leaking work")
	print("NPC WORKERS ",passed,"/",passed+fail," distinct worker IDs ",ids.keys()," main ",OS.get_main_thread_id())
	quit(int(fail!=0))
