extends SceneTree
const PORTAL=preload("res://scripts/ambient/portal_soundscape.gd")
class Body:
	extends Node3D
	var bubble_visit:=false
	var roster_dormant:=false
class Rig:
	extends Node3D
	var cam:Camera3D
class Host:
	extends Node3D
	var players:Array=[]
	var guest:=false
	var in_cutscene:=false
	var playing:=true
	var blocked:=false
	var dungeon:=false
	func is_playing()->bool:return playing
	func menu_for(_slot:int):return self if blocked else null
	func dungeon_has_visit(_slot:int)->bool:return dungeon
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func seat(host:Host,remote:bool,slot:int)->Dictionary:
	var vp:=SubViewport.new();host.add_child(vp);vp.audio_listener_enable_3d=not remote
	var cam:=Rig.new();vp.add_child(cam)
	cam.cam=Camera3D.new();cam.add_child(cam.cam);cam.cam.current=true
	var pet:=Body.new();host.add_child(pet)
	return {"remote":remote,"leaving":false,"slot":slot,"pet":pet,"cam":cam,"vp":vp}
func anchor(host:Host,at:Vector3)->Node3D:
	var n:=Node3D.new();host.add_child(n);n.position=at;return n
func _run()->void:
	var host:=Host.new();root.add_child(host)
	var remote:=seat(host,true,1)
	var local:=seat(host,false,2)
	host.players=[remote,local]
	var a:=anchor(host,Vector3(3,0,0))
	var b:=anchor(host,Vector3(8,0,0))
	var closed:=anchor(host,Vector3(2,0,0))
	var hidden:=anchor(host,Vector3(1,0,0))
	var far:=anchor(host,Vector3(50,0,0))
	var allow:=func(_slot:int,_pet:Node3D)->bool:return true
	var deny:=func(_slot:int,_pet:Node3D)->bool:return false
	var inside:=func(_slot:int,_pet:Node3D)->bool:return host.dungeon
	PORTAL.track(host,a,Vector3.UP,true,allow)
	PORTAL.track(host,b,Vector3.UP,true,allow)
	PORTAL.track(host,closed,Vector3.UP,true,deny)
	PORTAL.track(host,hidden,Vector3.UP,false,inside)
	PORTAL.track(host,far,Vector3.UP,true,allow)
	PORTAL.track(host,a,Vector3.UP,true,allow)
	var director:=host.get_node("PortalSoundscape")
	director.set_physics_process(false)
	await process_frame
	var ear:=PORTAL.listener(host)
	check(ear.pet==local.pet and ear.slot==2,"actual selected local device listener, not remote")
	check(director.sources.size()==5,"single shared director and deduped approved anchors")
	var wanted:Dictionary=director.wanted(ear)
	check(wanted.id==a.get_instance_id(),"nearest eligible anchor; denied/private/distant portal ignored")
	director._physics_process(.25)
	check(director._bed.playing and director._bed.stream is AudioStreamOggVorbis and director._bed.stream.loop,"real OGG bed loops on native 3D emitter")
	check(director._bed.global_position==Vector3(3,1,0) and director._bed.bus==&"Ambience" and director._bed.max_distance==20.0 and director._bed.unit_size==3.5,"position exactly mounted portal + aperture offset, local distance")
	check(director.get_child_count()==2,"bounded one bed/one sparse crackle player")
	director._crackle()
	check(director._detail.playing and director._detail.global_position==Vector3(3,1,0) and director._detail.volume_db==-13.0,"actual original crackle plays locally at source")
	var detail=director._detail.stream
	director._crackle()
	check(director._detail.stream==detail,"already playing detail cannot double")
	host.dungeon=true
	director._physics_process(.25)
	check(director._lease==0 and not director._bed.playing and not director._detail.playing,"ordinary lease stops on private realm transition")
	director._physics_process(.25)
	check(director._lease==hidden.get_instance_id() and director._bed.global_position==Vector3(1,1,0),"only allowed real private exit source")
	hidden.queue_free()
	director._physics_process(.01)
	check(director._lease==0 and not director._bed.playing,"queued portal retirement immediate silence")
	host.dungeon=false
	director._physics_process(.25)
	check(director._lease==a.get_instance_id(),"ordinary portal resumes only after leaving private realm")
	host.in_cutscene=true
	director._physics_process(.01)
	check(not director._bed.playing and PORTAL.listener(host).is_empty(),"cutscene gate stops portal field")
	host.in_cutscene=false;host.blocked=true
	director._physics_process(.01)
	check(director._lease==0,"menu gate")
	host.blocked=false;local.pet.bubble_visit=true
	check(PORTAL.listener(host).is_empty(),"Bubble World isolation")
	local.pet.bubble_visit=false;local.pet.set_meta("niu_mirror_review",true)
	check(director.wanted(PORTAL.listener(host)).is_empty(),"ordinary anchors never leak to dimensional realm")
	local.pet.remove_meta("niu_mirror_review")
	host.guest=true;check(PORTAL.listener(host).is_empty(),"no invented guest audio lease")
	check(not PORTAL.crossing(host,local.pet),"guest cannot play unreplicated crossing cue")
	host.guest=false
	var sfx:=root.get_node("Sfx")
	var old:int=sfx.next
	check(not PORTAL.crossing(host,remote.pet) and sfx.next==old,"non-listening remote seat cannot emit crossing")
	local.pet.global_position=Vector3(5,0,1)
	check(PORTAL.crossing(host,local.pet),"committed local arrival hook plays actual crossing clip")
	var p:AudioStreamPlayer3D=sfx.pool[old]
	check(p.playing and p.global_position==Vector3(5,.65,1) and p.stream is AudioStreamOggVorbis and p.volume_db==-9.0,"crossing anchored to destination; no global bass/UI cue")
	local.pet.global_position=Vector3(200,0,200)
	check(director.wanted(PORTAL.listener(host)).is_empty(),"far portal does not lease")
	var primary:=seat(host,false,3);host.players=[primary,remote,local]
	primary.pet.global_position=Vector3(300,0,0);primary.cam.cam.global_position=primary.pet.global_position
	local.pet.global_position=Vector3.ZERO;local.cam.cam.global_position=Vector3.ZERO
	director._stop();director._physics_process(.25)
	check(director._lease==a.get_instance_id() and director.get_child_count()==2,"P2-near eligible portal selected with P1 distant, one bed/detail only")
	check(PORTAL.crossing(host,local.pet),"second eligible local actor can play its actual committed crossing cue")
	primary.pet.global_position=Vector3.ZERO;primary.cam.cam.global_position=Vector3.ZERO
	director._physics_process(.25)
	check(director._lease==a.get_instance_id() and director.get_child_count()==2,"duplicate local portal approach cannot duplicate lease")
	host.players=[remote,local]
	host.queue_free()
	await process_frame
	for voice in sfx.pool:voice.stop();voice.stream=null
	await create_timer(.2).timeout
	print("PORTAL_SOUNDSCAPE_NATIVE ",checks-failures,"/",checks)
	quit(failures)
