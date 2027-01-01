extends SceneTree
## Isolated repeatable CPU probe. Use --headless --max-fps 300 -s
## res://tests/world_hitch_route_qa.gd. No simulated mount delays. Synthetic
## scenes exercise the real threaded loader, scene tree, surveys and release.
## Absolute times are diagnostic only. Never infer device FPS from this.
const STOPS:=6
const SAMPLES:=90
const GROUP_SIZE:=18
class Host extends Node3D:
	var players:=[]
	var folk
	func all_pets():return [players[0].pet]
class Eye extends Node3D:
	var roster_dormant:=false
class Community extends Node:
	var all:=[]

func _initialize():run.call_deferred()

func _make_scene(path:String)->bool:
	var scene:=PackedScene.new()
	var top:=Node3D.new()
	var mesh:=BoxMesh.new()
	for i in 200:
		var branch:=Node3D.new()
		top.add_child(branch)
		branch.owner=top
		if i%4==0:
			var part:=MeshInstance3D.new()
			part.mesh=mesh
			branch.add_child(part)
			part.owner=top
	var result:=scene.pack(top)
	top.free()
	return result==OK and ResourceSaver.save(scene,path)==OK

func run():
	var path:="user://world_hitch_probe_%d_%d.scn"%[OS.get_process_id(),Time.get_ticks_usec()]
	if not _make_scene(path):
		push_error("Cannot save temporary load fixture")
		quit(1)
		return
	var stream=load("res://scripts/visual_stream.gd").new()
	var rest=load("res://scripts/far_rest.gd").new()
	var actor_script=load("res://tests/world_stream_probe_actor.gd")
	var host:=Host.new()
	root.add_child(host)
	var pet:=Eye.new()
	host.add_child(pet)
	var cam:=Camera3D.new()
	host.add_child(cam)
	cam.make_current()
	host.players=[{"pet":pet,"cam":cam,"vp":root}]
	host.folk=Community.new()
	host.add_child(host.folk)
	var level:=Node3D.new()
	host.add_child(level)
	rest.gather(level)
	for j in 360:
		var actor=actor_script.new()
		actor.stream_visual=true
		actor.fixture_path=path
		actor.position=Vector3(360.*floori(float(j)/GROUP_SIZE)+(j%6)*2.,0.,-4.-float(j%12))
		actor.add_to_group(stream.GROUP)
		host.folk.add_child(actor)
		host.folk.all.append(actor)
	var times:=[]
	var settled:=[]
	var cuts:=[]
	var completed:=[]
	for i in STOPS*SAMPLES:
		var site:=floori(float(i)/SAMPLES)
		var f:=i%SAMPLES
		pet.position=Vector3(site*360.,0,0)
		cam.position=pet.position+Vector3(0,4,3)
		cam.rotation.y=.5*sin(float(f)*.08)
		var start:=Time.get_ticks_usec()
		stream.tick(host,1./60.,i==0)
		var middle:=Time.get_ticks_usec()
		rest.tick(host,1./60.,i==0)
		var end:=Time.get_ticks_usec()
		times.append(end-start)
		if f>=60:settled.append(end-start)
		if f==0 and i>0:cuts.append(end-middle)
		if f==SAMPLES-1:
			var correct:=true
			for j in host.folk.all.size():
				var here:=floori(float(j)/GROUP_SIZE)==site
				if host.folk.all[j].has_visual()!=here:
					correct=false
					break
			completed.append(correct)
		await process_frame
	times.sort()
	settled.sort()
	print("WORLD ROUTE CPU ",JSON.stringify({"samples":times.size(),"mounted":stream.mounted,
		"released":stream.released,"correct_residents":completed,"cut_rest_us":cuts,
		"p95_us":times[floori(.95*times.size())],"p99_us":times[floori(.99*times.size())],
		"pool_batches":stream.worker_batches,"last_threads":stream.worker_threads,"fallbacks":stream.worker_fallbacks,"max_us":times.back(),"settled_max_us":settled.back()}))
	var ok:bool=not completed.has(false) and stream.mounted==GROUP_SIZE*STOPS and stream.released==GROUP_SIZE*(STOPS-1)
	rest.wake_all()
	host.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(int(not ok))
