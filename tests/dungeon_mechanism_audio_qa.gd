extends SceneTree
## Native local mechanism voices and exact existing replica receive methods.
## Minimal room/encounter presenters, no campaign art/route/combat startup.
const AUDIO=preload("res://scripts/dungeons/dungeon_mechanism_audio.gd")
const HALL=preload("res://scripts/dungeons/hall_dungeon_replication.gd")
const DRAGON=preload("res://scripts/dungeons/dragon_replication.gd")
const WEAVER=preload("res://scripts/dungeons/dungeon_replication.gd")
class Room extends Node3D:
	var _angles: Array[int]=[1,0,3,0]
	var _lit: Array[bool]=[false,false]
	var _open:=false
	var _mirrors:Array[Node3D]=[]
	var _door:=Node3D.new()
	var _tool:=Node3D.new()
	var _beams:Array[MeshInstance3D]=[]
	var intake:=false
	var spillway:=false
	var water_height:=-2.75
	var float_height:=-2.75
	var bridge_height:=4.3
	var rotors:Array[Node3D]=[]
	var notices:Array[Label3D]=[]
	var pearl:=Node3D.new()
	var pearl_light:=Node3D.new()
	var pearl_globe:=Node3D.new()
	var _deployed:Array[bool]=[false,false,false,false]
	var _amount:Array[float]=[0.,0.,0.,0.]
	var _shuttle:=Node3D.new()
	var calls:Array[String]=[]
	func _ready()->void:
		for node in [_door,_tool,pearl,pearl_light,pearl_globe,_shuttle]:add_child(node)
		for i in 4:
			var n:=Node3D.new();add_child(n);_mirrors.append(n)
		for i in 2:
			var n:=Node3D.new();add_child(n);rotors.append(n)
			var l:=Label3D.new();add_child(l);notices.append(l)
	func set_dungeon_breath(_a,_b)->void:pass
	func _draw_segment(_a,_b,_c)->void:pass
	func _present()->void:pass
	func _physics_process(_dt)->void:pass
	func play_mirror_audio(i:int)->void:
		calls.append("mirror%d"%i);AUDIO.play(self,"mirror",i,Vector3(i,1,0))
	func play_valve_audio(i:int)->void:
		calls.append("valve%d"%i);AUDIO.play(self,"valve",i,Vector3(i,1,0));AUDIO.play(self,"sluice",i,Vector3(i,.25,0))
	func play_strand_audio(i:int,_on:bool)->void:
		calls.append("loom%d"%i);AUDIO.play(self,"loom",i,Vector3(i,1,0))
class Guard extends Node3D:
	var authority:=false
	var spawn_slots:Array=[]
	var accept:=true
	func apply_host_snapshot(_snapshot:Dictionary)->bool:return accept
	func end_visit()->void:pass
var passed:=0
var failed:=0
func _initialize()->void:_run.call_deferred()
func check(ok:bool,what:String)->void:
	if ok:passed+=1;print("PASS ",what)
	else:failed+=1;push_error("FAIL "+what)
func _bind(codec, room:Room, guard:Guard)->void:
	# Exact receive/validation path; bind substitutes only missing production art
	# and native combat encounter construction, not packet validation.
	codec._room=room;codec._encounter=guard;codec._seat=2;codec._key="visit";codec._token=5;codec._visual=true
func base(id:String)->Dictionary:
	return {"v":1,"room":id,"group":"visit","seat":2,"token":5,"rev":1,"guardians":[],"complete":false,"receipt":false,"eligible":true,"hp":3,"breath":0.,"exhaling":0.}
func _run()->void:
	if AudioServer.get_bus_index("SFX")<0:
		AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,"SFX")
	var view:=SubViewport.new();view.own_world_3d=true;view.audio_listener_enable_3d=true;root.add_child(view)
	var room:=Room.new();view.add_child(room);room.position=Vector3(13,5,-2);room.rotation.y=.4
	var guard:=Guard.new();room.add_child(guard)
	await process_frame
	check(AUDIO.play(room,"mirror",0,Vector3(1,2,3)),"real bronze recording plays")
	var local:=room.get_node("PuzzleMechanismAudio/mirror_0") as AudioStreamPlayer3D
	check(local.get_world_3d()==room.get_world_3d() and local.get_world_3d()!=root.world_3d and local.global_position.distance_to(room.to_global(Vector3(1,2,3)))<.01,"voice in own realm at exact local mechanism")
	check(local.bus=="SFX" and local.max_distance==12. and local.volume_db==-14.,"quiet spatial SFX bus")
	for i in 8:AUDIO.play(room,"mirror",0,Vector3(1,2,3))
	check(room.get_node("PuzzleMechanismAudio").get_child_count()==1,"repeated accepted action reuses fixed player")
	check(not AUDIO.play(room,"mirror",4,Vector3.ZERO) and not AUDIO.play(room,"fake",0,Vector3.ZERO) and not AUDIO.play(room,"mirror",1,Vector3.INF),"invalid profile/index/position no audio allocation")
	room.hide();check(not AUDIO.play(room,"mirror",1,Vector3.ZERO),"hidden realm refuses sound");room.show()
	paused=true;check(not AUDIO.play(room,"mirror",1,Vector3.ZERO),"global pause refuses sound");paused=false
	AUDIO.stop(room);check(not local.playing,"reset stops old visit")
	# Hall exact validated packet receive.
	var hall=HALL.new();_bind(hall,room,guard)
	var h:=base(HALL.ROOM);h.merge({"angles":[2,0,3,0],"lit":[false,false],"open":false,"door":0.,"beams":[],"tool":true})
	check(hall.receive_host(h,1) and room.calls.is_empty(),"Hall first snapshot silent even already turned")
	h.rev=2;h.angles[0]=3
	check(not hall.receive_host(h,2) and room.calls.is_empty(),"Hall rejects nonhost")
	check(hall.receive_host(h,1) and room.calls==["mirror0"],"Hall established valid next detent emits once")
	check(not hall.receive_host(h,1) and room.calls.size()==1,"Hall duplicate no cue")
	h.rev=4;h.angles[0]=0
	check(hall.receive_host(h,1) and room.calls.size()==1,"Hall packet gap catchup silent")
	h.rev=5;h.angles[0]=1;guard.accept=false
	check(not hall.receive_host(h,1) and room.calls.size()==1,"encounter rejection no cue")
	guard.accept=true;hall.clear_guest();check(not local.playing,"Hall guest clear stops pool");room.show()
	# Dragon established intake and spillway.
	room.calls.clear();var dragon=DRAGON.new();_bind(dragon,room,guard)
	var d:=base(DRAGON.ROOM);d.merge({"intake":false,"spillway":false,"water":-2.75,"raft":-2.75,"bridge":4.3,"rotors":[0.,0.],"pearl":true,"pearl_angle":0.})
	check(dragon.receive_host(d,1) and room.calls.is_empty(),"Dragon baseline silent")
	d.rev=2;d.intake=true
	check(dragon.receive_host(d,1) and room.calls==["valve0"],"Dragon accepted intake transition")
	var water=room.get_node_or_null("PuzzleMechanismAudio/sluice_0")
	check(is_instance_valid(water) and water.stream.resource_path==AUDIO.PROFILE.sluice[0] and water.max_distance==14. and water.volume_db==-15.,"actual recorded rushing water at intake")
	d.rev=3;d.spillway=true;d.water=-2.;d.raft=-1.68
	check(not dragon.receive_host(d,1) and room.calls.size()==1,"invalid early spillway rejected")
	d.water=-.32;d.raft=0.;d.bridge=4.1
	check(dragon.receive_host(d,1) and room.calls==["valve0","valve1"],"Dragon valid spillway emits once")
	check(not dragon.receive_host(d,1) and room.calls.size()==2,"Dragon duplicate no cue");dragon.clear_guest()
	# Weaver established strand transitions, not visual bridge motion.
	room.calls.clear();var loom=WEAVER.new();_bind(loom,room,guard)
	var w:=base(WEAVER.ROOM);w.merge({"deployed":[false,false,false,false],"amount":[0.,0.,0.,0.],"shuttle":true,"safe":0})
	check(loom.receive_host(w,1) and room.calls.is_empty(),"Loom first snapshot silent")
	w.rev=2;w.deployed[1]=true
	check(not loom.receive_host(w,1) and room.calls.is_empty(),"Loom rejects blocked downstream strand")
	w.deployed=[true,false,false,false]
	check(loom.receive_host(w,1) and room.calls==["loom0"],"Loom accepted first strand detent")
	w.rev=3;w.amount[0]=1.
	check(loom.receive_host(w,1) and room.calls.size()==1,"Loom moving deck fraction not a new cue")
	w.rev=4;w.deployed[1]=true
	check(loom.receive_host(w,1) and room.calls==["loom0","loom1"],"Loom accepted next strand")
	w.rev=6;w.amount[1]=1.;w.deployed[2]=true
	check(loom.receive_host(w,1) and room.calls.size()==2,"Loom missed snapshot catchup silent")
	loom.clear_guest()
	var g=room.get_node("PuzzleMechanismAudio")
	var none_playing:=true
	for player in g.get_children():none_playing=none_playing and not player.playing
	check(none_playing and g.get_child_count()<=AUDIO.PROFILE.mirror[1]+AUDIO.PROFILE.valve[1]+AUDIO.PROFILE.sluice[1]+AUDIO.PROFILE.loom[1],"realm teardown stops bounded pool")
	await create_timer(.4).timeout
	for player in g.get_children():player.stream=null
	view.queue_free();await process_frame;await create_timer(.3).timeout
	check(not is_instance_valid(room),"room owns and releases all mechanism listeners")
	print("DUNGEON MECHANISM AUDIO SUMMARY ",passed,"/",passed+failed)
	quit(1 if failed else 0)
