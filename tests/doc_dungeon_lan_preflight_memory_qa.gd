extends SceneTree
## Genuine native Hall room and original exterior gate presentation are
## repeatedly prepared and cleared by the actual production wire. Small
## real ENet peers only carry preflight ACKs; no campaign or reward authority.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
class World extends Node3D:
	var guest:=true
	var level:Node3D
	var net:Node
	var world_stream_decision:Dictionary={"stream":false}
	var world_stream_host:Node
	func is_playing()->bool:return true
class Peer extends Node:
	var main:Node
	var mode:=2
	var acks:=0
	func is_guest()->bool:return mode==2
	func dungeon_lan_room_enabled(id:String)->bool:return load("res://scripts/dungeons/dungeon_lan_replication.gd").enabled(id)
	@rpc("any_peer","reliable")
	func _dungeon_ack(_id:String,_serial:int,_token:int,_rev:int)->void:
		if mode==1 and multiplayer.get_remote_sender_id()>1:acks+=1
var wire:RefCounted
var host:World
var client:World
var net:Peer
var pass_count:=0
var fail_count:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	pass_count+=int(ok);fail_count+=int(not ok)
	print("DUNGEON PREFLIGHT ","PASS " if ok else "FAIL ",label)
	return ok
func frames(n:int)->void:
	for i in n:await process_frame
func wait_for(pred:Callable,seconds:=8.)->bool:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while not pred.call() and Time.get_ticks_msec()<until:await process_frame
	return pred.call()
func world(name_:String,mode:int)->World:
	var w:=World.new();w.name=name_;root.add_child(w)
	w.level=Node3D.new();w.add_child(w.level)
	var n:=Peer.new();n.name="Peer";n.main=w;n.mode=mode;w.net=n;w.add_child(n)
	return w
func room_count()->int:
	var count:=0
	for child:Node in client.get_children():
		if child.scene_file_path==CATALOG.approved_site("hall_of_mirrors").interior_scene:count+=1
	return count
func gate_count()->int:
	if not is_instance_valid(wire.surface_owner):return 0
	var count:=0
	for child:Node in wire.surface_owner.get_children():
		if child.has_meta("dungeon_lan_surface_replica"):count+=1
	return count
func stats(label:String)->Dictionary:
	var rss:=0;var hwm:=0
	if OS.get_name()=="Linux":
		var status:Array=[]
		if OS.execute("cat",["/proc/%d/status"%OS.get_process_id()],status)==0 and not status.is_empty():
			for line:String in str(status[0]).split("\n"):
				var words:=line.replace("\t"," ").split(" ",false)
				if words.size()>1 and words[0]=="VmRSS:":rss=int(words[1])
				if words.size()>1 and words[0]=="VmHWM:":hwm=int(words[1])
	var row:={"rss":rss,"hwm":hwm,"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"rooms":room_count(),"gates":gate_count()}
	print("DUNGEON PREFLIGHT MEM ",label," ",row)
	return row
func run()->void:
	wire=load("res://scripts/dungeons/dungeon_lan_replication.gd").new()
	host=world("FixtureHost",1);host.guest=false
	client=world("FixtureGuest",2);net=client.net
	var hs:=SceneMultiplayer.new();var cs:=SceneMultiplayer.new()
	set_multiplayer(hs,host.get_path());set_multiplayer(cs,client.get_path())
	var hp:=ENetMultiplayerPeer.new();var cp:=ENetMultiplayerPeer.new()
	if not check(hp.create_server(47819,1)==OK and cp.create_client("127.0.0.1",47819)==OK,"real small ENet peers"):quit(2);return
	hs.multiplayer_peer=hp;cs.multiplayer_peer=cp
	if not check(await wait_for(func():return hs.get_peers().size()==1 and cs.get_peers().has(1)),"actual ENet connection for lifecycle ACKs"):quit(3);return
	var steady:Dictionary={}
	var latest:Dictionary={}
	for cycle:int in range(1,13):
		var n:=cycle*4
		check(wire.receive_surfaces(net,n,["hall_of_mirrors"]) and wire.receive_offer(net,"hall_of_mirrors",n+1),"valid Hall offer cycle "+str(cycle))
		await wire._guest_prepare(net);await frames(5)
		check(wire.prepared and is_instance_valid(wire.room) and not wire.room.visible and room_count()==1 and gate_count()==1,"single real hidden room and source gate cycle "+str(cycle))
		check(await wait_for(func():return int(host.net.acks)==cycle),"single actual native preparation ACK cycle "+str(cycle))
		stats("prepared_"+str(cycle))
		check(wire.receive_offer(net,"",n+2) and wire.receive_surfaces(net,n+3,[]),"reliable cancellation model cycle "+str(cycle))
		await wire._guest_prepare(net);await frames(12)
		check(not is_instance_valid(wire.room) and not wire.prepared and room_count()==0 and gate_count()==0 and wire.actors.is_empty(),"native room and gate cleared without duplicate cycle "+str(cycle))
		latest=stats("cleared_"+str(cycle))
		if cycle==4:steady=latest.duplicate()
	check(latest.nodes<=steady.nodes+4 and latest.objects<=steady.objects+12 and latest.resources<=steady.resources+8,"repeat native preflight object/resource counts remain bounded after warmup")
	if latest.rss>0 and steady.rss>0:check(latest.rss-steady.rss<=128*1024,"repeat native preflight resident memory remains bounded within 128MiB after warmup")
	wire.reset();await frames(12)
	check(not is_instance_valid(wire.surface_owner) and room_count()==0 and gate_count()==0,"full native wire reset leaves zero ambient source/room roots")
	stats("reset")
	hs.multiplayer_peer=null;cs.multiplayer_peer=null;hp.close();cp.close()
	set_multiplayer(null,host.get_path());set_multiplayer(null,client.get_path())
	host.queue_free();client.queue_free();await frames(10)
	wire=null;host=null;client=null;net=null
	print("DUNGEON PREFLIGHT RESULT ",pass_count,"/",pass_count+fail_count)
	finish.call_deferred(int(fail_count>0))

func finish(code:int)->void:
	var fx:=root.get_node_or_null("Sfx")
	if is_instance_valid(fx):
		for node in fx.get_children():
			if node is AudioStreamPlayer or node is AudioStreamPlayer3D:node.stop();node.stream=null
	await frames(20)
	quit(code)
