extends SceneTree
const SOUND=preload("res://scripts/ambient/liquid_soundscape.gd")
class Body:
	extends Node3D
	var bubble_visit:=false
	var roster_dormant:=false
class CameraRig:
	extends Node3D
	var cam:Camera3D
class Host:
	extends Node3D
	var players:Array=[]
	var level:Node3D
	var playing:=true
	var in_cutscene:=false
	var blocked:=false
	var dungeon:=false
	func is_playing()->bool:return playing
	func menu_for(_slot:int):return self if blocked else null
	func dungeon_has_visit(_slot:int)->bool:return dungeon
var failures:=0
var checks:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
	else: print("PASS ",label)
func _initialize()->void:
	call_deferred("_run")
func seat(host:Host,remote:bool,slot:int)->Dictionary:
	var vp:=SubViewport.new()
	host.add_child(vp)
	vp.audio_listener_enable_3d=not remote
	var cam:=CameraRig.new()
	vp.add_child(cam)
	cam.cam=Camera3D.new()
	cam.add_child(cam.cam)
	cam.cam.current=true
	var pet:=Body.new()
	host.add_child(pet)
	return {"remote":remote,"leaving":false,"slot":slot,"vp":vp,"cam":cam,"pet":pet}
func surface(parent:Node3D,label:String,pos:Vector3,alpha:=1.0)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(0,0,0),Vector3(2,0,0),Vector3(0,0,2)]:
		st.set_normal(Vector3.UP);st.set_color(Color(1,1,1,alpha));st.add_vertex(p)
	var m:=MeshInstance3D.new()
	m.name=label
	m.mesh=st.commit()
	parent.add_child(m)
	m.position=pos
	return m
func _run()->void:
	var host:=Host.new();root.add_child(host)
	host.level=Node3D.new();host.add_child(host.level)
	var remote:=seat(host,true,1)
	var local:=seat(host,false,2)
	host.players=[remote,local]
	var sound:=SOUND.new().setup(host)
	host.add_child(sound)
	sound.set_physics_process(false)
	var lake:=surface(host.level,"Lake",Vector3(6,0,-4));lake.add_to_group("land_water")
	var river:=surface(host.level,"River",Vector3(-6,0,-4));river.add_to_group("land_water")
	var third:=surface(host.level,"RiverThird",Vector3(0,0,10));third.add_to_group("land_water")
	var fourth:=surface(host.level,"LakeFourth",Vector3(14,0,0));fourth.add_to_group("land_water")
	var transparent:=surface(host.level,"LakeTransparent",Vector3(0,0,-3),.01);transparent.add_to_group("land_water")
	var frozen:=surface(host.level,"LakeFrozen",Vector3(0,0,-7));frozen.add_to_group("land_water")
	var cold:=ShaderMaterial.new();cold.shader=Shader.new();cold.shader.code="shader_type spatial; uniform float cold = 1.0;";cold.set_shader_parameter("cold",1.0);frozen.material_override=cold
	var bog:=Node3D.new();bog.name="HoneyBog";host.level.add_child(bog)
	var honey:=surface(bog,"Honey",Vector3(3,0,-3))
	await process_frame
	check(sound.listener()==local.cam.cam,"listener follows first local, not remote seat")
	host.blocked=true;check(sound.listener()==null,"menu suppresses local liquid leases");host.blocked=false
	host.in_cutscene=true;check(sound.listener()==null,"scene gate suppresses new ambience");host.in_cutscene=false
	local.pet.bubble_visit=true;check(sound.listener()==null,"bubble does not wake ordinary-world sources");local.pet.bubble_visit=false
	host.dungeon=true;check(sound.listener()==null,"actual dungeon lease excludes ordinary-world sources");host.dungeon=false
	for key in ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice"]:
		local.pet.set_meta(key,true)
		check(sound.listener()==null,"native private-realm actor lease excludes ordinary-world sources: "+key)
		local.pet.remove_meta(key)
	sound._discover()
	check(sound.anchors.size()==5,"native water + honey surfaces; invisible-alpha and frozen water rejected")
	var found:Dictionary=sound.wanted(Vector3.ZERO)
	check(found.size()==3,"strict cap of three nearest physical surfaces")
	check(found.has(honey.get_instance_id()),"honey mesh audible from genuine transformed vertex")
	check((found[honey.get_instance_id()].at as Vector3).distance_to(Vector3(3,.35,-3))<.01,"honey source exact transformed vertex")
	check(sound.wanted(Vector3(1000,5,1000)).is_empty(),"distant seat has no sources")
	sound._tick_sources(Vector3.ZERO)
	check(sound.leases.size()==3,"three real imported looping AudioStreamPlayer3D voices")
	for id in sound.leases:
		var row:Dictionary=sound.leases[id]
		var p:AudioStreamPlayer3D=row.player
		check(p.stream is AudioStreamOggVorbis and p.stream.loop and p.playing,"native OGG player is looping")
		check(p.global_position==row.at and p.bus==&"Ambience" and p.max_distance==34.0 and p.unit_size==5.5,"physical emitter, distance, bus routing")
		check(p.doppler_tracking==AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED,"stationary ambient source not Doppler")
	var wall:=StaticBody3D.new();host.level.add_child(wall)
	wall.position=Vector3(2,.35,0)
	var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.6,3.,3.);col.shape=shape;wall.add_child(col)
	await physics_frame
	await physics_frame
	check(sound._occluded(Vector3(0,.35,0),Vector3(4,.35,0)),"actual static wall occludes line of sound")
	check(not sound._occluded(Vector3(0,.35,0),Vector3(-4,.35,0)),"clear route does not muffle")
	var primary:=seat(host,false,3);host.players=[primary,remote,local]
	primary.cam.cam.global_position=Vector3(1000,0,1000)
	local.cam.cam.global_position=Vector3.ZERO
	var all_ears:Array=sound.listeners().map(func(cam):return cam.global_position)
	check(all_ears.size()==2 and sound.wanted_ears(all_ears).has(honey.get_instance_id()),"P2-near honey selected while first local view distant")
	sound._clear();sound._tick_ears(all_ears)
	check(sound.leases.size()==3 and sound.leases.has(honey.get_instance_id()),"P2-near real liquid leases share original device cap")
	primary.cam.cam.global_position=Vector3.ZERO
	sound._tick_ears(sound.listeners().map(func(cam):return cam.global_position))
	check(sound.leases.size()==3,"overlapping local ears cannot multiply liquid source leases")
	host.players=[remote,local]
	var sfx:=root.get_node("Sfx")
	check(sfx.pool.size()==32,"existing bounded SFX pool")
	var old:int=sfx.next
	check(sfx.play_contact("gravel",Vector3(2,0,1),-9.0,1.0),"recorded gravel contact plays")
	var p:AudioStreamPlayer3D=sfx.pool[old]
	check(p.playing and p.global_position==Vector3(2,0,1) and p.max_distance==16.0 and p.unit_size==1.5 and p.bus==&"SFX","gravel native local placement")
	check(sfx.play_contact("snow",Vector3(1,0,0),-10.0,1.0),"recorded snow contact plays")
	check(not sfx.play_contact("not-a-material",Vector3.ZERO),"missing tactile clip fails safely for fallback")
	check(not sfx.play_contact("snow",Vector3.INF),"invalid source rejected")
	host.in_cutscene=true
	sound._physics_process(.5)
	check(sound.leases.is_empty(),"immediate scene teardown stops liquid voices")
	await process_frame
	check(sound.get_child_count()==0,"no leaked or duplicate 3D emitters")
	for voice in sfx.pool:
		voice.stop()
		voice.stream=null
	sfx.contact_streams.clear()
	host.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("LIQUID_SOUNDSCAPE_NATIVE ",checks-failures,"/",checks)
	quit(failures)
