extends SceneTree
## Run headless with -s res://tests/world_stream_pacing_qa.gd.
## Real file loading and engine cache. Only the NPC mounting cost is synthetic.
const SIGHT=preload("res://scripts/world/sky_point_interest.gd")
class Host extends Node3D:
	var players:=[]
	func all_pets():return [players[0].pet]
class Viewer extends Node3D:
	var roster_dormant:=false

var checks:=0
var failed:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(label)

func _initialize():run.call_deferred()

func add_actor(host,path:String,x:float):
	var n=load("res://tests/world_stream_probe_actor.gd").new()
	n.stream_visual=true
	n.fixture_path=path
	n.delay_usec=3500
	n.position.x=x
	n.add_to_group(&"streaming_npc_visual")
	host.add_child(n)
	return n

func run():
	var stream=load("res://scripts/visual_stream.gd").new()
	var host:=Host.new()
	root.add_child(host)
	var pet:=Viewer.new()
	host.add_child(pet)
	host.players=[{"pet":pet,"cam":null}]
	var cam:=Camera3D.new()
	host.add_child(cam)
	cam.make_current()
	for mode in [Camera3D.PROJECTION_PERSPECTIVE,Camera3D.PROJECTION_ORTHOGONAL,Camera3D.PROJECTION_FRUSTUM]:
		cam.projection=mode
		cam.frustum_offset=Vector2(.2,.1)
		for heading in [0.,1.,3.]:
			cam.rotation.y=heading
			var batch:={}
			for x in range(-120,120,5):
				var point:=Vector3(x,x*.25,-80.)
				check(SIGHT.sees(cam,point,5.,150.)==SIGHT.sees(cam,point,5.,150.,batch),"projection parity")
			check(batch.size()==1,"one camera per batch")
	cam.free()
	var paths:=[]
	for k in 4:
		var path:="user://stream_pacing_%d_%d.tscn"%[OS.get_process_id(),k]
		var scene:=PackedScene.new()
		var node:=Node3D.new()
		node.name="Loaded%d"%k
		scene.pack(node)
		node.free()
		check(ResourceSaver.save(scene,path)==OK,"save fixture")
		paths.append(path)
	# Hold one scene warm and drive two real, independent worker leases.
	var warm:=ResourceLoader.load(paths[0]) as PackedScene
	var a=add_actor(host,paths[0],1.)
	var b=add_actor(host,paths[1],2.)
	var c=add_actor(host,paths[2],3.)
	stream.request_limit=2
	stream._budget_left=10.
	stream.tick(host,.0,true)
	check(warm!=null and a.has_visual() and stream.mounted==1,"cache hit")
	check(stream.requests.size()==2,"worker refill after slow hit")
	for i in 240:
		if ResourceLoader.load_threaded_get_status(paths[1])==ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get_status(paths[2])==ResourceLoader.THREAD_LOAD_LOADED:break
		await process_frame
	stream.tick(host,.001)
	check(stream.mounted==2 and stream.requests.size()==1,"second ready result stays leased")
	stream.tick(host,.001)
	check(stream.mounted==3 and stream.requests.is_empty(),"both ready paths drained once")
	check(b.model.name=="Loaded1" and c.model.name=="Loaded2","correct scene per path")
	var d=add_actor(host,paths[0],4.)
	var e=add_actor(host,paths[0],5.)
	stream.tick(host,0.,true)
	check(d.has_visual() and not e.has_visual(),"defer second warm mount")
	stream.tick(host,.001)
	check(e.has_visual(),"deferred cache hit")
	pet.position.x=500.
	stream.tick(host,0.,true)
	check(stream.released==1 and stream._release_queue.size()==3,"pace expensive frees")
	pet.position.x=0.
	stream.tick(host,.001)
	stream.tick(host,.001)
	check(stream.released==1 and stream._release_queue.is_empty(),"cancel stale frees")
	stream.tick(host,.21)
	check(stream.mounted==6,"returning actor re-acquired")
	var f=add_actor(host,"",6.)
	var g=add_actor(host,"",7.)
	stream.tick(host,0.,true)
	check(f.has_visual() and not g.has_visual(),"fallback paced")
	g.free()
	stream.tick(host,.001)
	check(stream.survey.is_empty(),"invalidated entry cleared")
	check(stream._lease_owners.is_empty(),"no worker lease leak")
	host.free()
	# Instances can outlive the PackedScene itself. Eight paced mounts
	# should share one real request even on an otherwise cold path.
	host=Host.new()
	root.add_child(host)
	pet=Viewer.new()
	host.add_child(pet)
	host.players=[{"pet":pet,"cam":null}]
	stream=load("res://scripts/visual_stream.gd").new()
	for i in 8:add_actor(host,paths[3],float(i+1))
	stream.tick(host,.0,true)
	check(stream.requests.size()==1,"one request for eight identical paths")
	for i in 240:
		if ResourceLoader.load_threaded_get_status(paths[3])==ResourceLoader.THREAD_LOAD_LOADED:break
		await process_frame
	for i in 8:
		stream.tick(host,.005)
		check(stream.mounted==i+1 and stream.requests.is_empty(),"continue batch without another request")
		check(stream._batch.size()==int(i<7),"drop batch reference at last mount")
		await process_frame
	# Walk away while the scene is still queued. No idle scene retention.
	for i in 3:add_actor(host,paths[3],float(10+i))
	stream.tick(host,0.,true)
	for i in 240:
		if stream.mounted>8:break
		await process_frame
		stream.tick(host,.001)
	check(stream.mounted==9 and stream._batch.size()<=1,"second paced group")
	pet.position.x=500.
	stream.tick(host,.001)
	check(stream._batch.is_empty() and stream.mounted==9,"camera cut drops pending batch")
	host.free()
	check(stream._lease_owners.is_empty() and stream._batch.is_empty(),"host releases all paths")
	for path in paths:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("WORLD STREAM PACING ",checks-failed,"/",checks)
	quit(int(failed>0))
