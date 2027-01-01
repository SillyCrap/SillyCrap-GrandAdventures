extends SceneTree
## Scoped real native catalog rooms and physical landing fixtures. The
## actual production Runtime/Session/Controller await a real physics pair.
## Only the mode flips during frame creation; no receipt or visitor is faked.
## Full real ENet Main/Pet Hall travel lives in the companion world proof.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
class Host extends Node3D:
	var guest:=false
	var in_cutscene:=false
	var level:Node3D
	var players:Array=[]
	var stiffles
	var larry
	var net
	var world_stream_decision:Dictionary={"stream":false}
	var world_stream_host:Node
	func is_playing()->bool:return true
	func all_pets()->Array:return []
	func player(slot:int):
		for row in players:
			if row.slot==slot:return row
		return null
	func menu_for(_slot:int):return null
class HintHero extends CharacterBody3D:
	var prefix:="p1_"
	var controlled:=true
	var puppet:=false
	var fainted:=false
	var death_active:=false
	var roster_dormant:=false
	var dozing:=false
	var bubble_visit:=false
	var frozen:=false
	var menu_input_blocked:=false
	func can_return_to_checkpoint()->bool:return true
	func _on_ride_surface(_pet)->bool:return false
	func _physics_process(_dt:float):
		velocity=Vector3.DOWN*2.0;move_and_slide()

var host:Host
var runtime:Node
var net:Node
var switch_during_mount:=false
var stream_during_mount:=false
var mount_count:=0
var release_count:=0
var pass_count:=0
var fail_count:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	pass_count+=int(ok);fail_count+=int(not ok)
	print("DUNGEON LAN RACE ","PASS " if ok else "FAIL ",label)
	return ok
func floor_fixture(id:String)->Node3D:
	var data:=CATALOG.approved_site(id)
	var s:=Node3D.new();host.add_child(s);s.global_transform=data.surface_world_transform
	var gate:=Marker3D.new();gate.name="Threshold";s.add_child(gate);gate.position=Vector3(0,.51000232,0)
	var marker:=Marker3D.new();marker.name="ReturnPad";s.add_child(marker);marker.position=Vector3(0,.20,2.5)
	var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;s.add_child(body);body.position=marker.position-Vector3.UP*.25
	var shape:=BoxShape3D.new();shape.size=Vector3(3.2,.5,2.0)
	var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)
	return s
func frame(room:Node3D)->bool:
	if switch_during_mount:net.mode=1
	if stream_during_mount:host.world_stream_decision.stream=true
	return is_instance_valid(room) and room.scene_file_path!=""

func resident(phase:String,_actor:Variant,_at:Vector3)->bool:
	if phase=="mount":mount_count+=1
	elif phase=="unmount":release_count+=1
	return true

func view(_slot:int,_room:Node3D)->Dictionary:return {}

func run()->void:
	host=Host.new();host.name="Main";root.add_child(host)
	host.level=Node3D.new();host.add_child(host.level)
	net=load("res://scripts/net_coop.gd").new().setup(host);host.net=net
	runtime=load("res://scripts/dungeons/dungeon_campaign_runtime.gd").install(host)
	if not check(is_instance_valid(runtime),"actual production runtime and native session constructed"):quit(2);return
	runtime.set_physics_process(false)
	for id:String in CATALOG.IDS:check(runtime.network_ready(id),"ordinary local existing room remains supported: "+id)
	net.mode=1
	for id:String in CATALOG.IDS:check(runtime.network_ready(id),"resident host admits all five native authored rooms: "+id)
	check(not runtime.network_ready("unknown_room"),"unapproved arbitrary room still fails closed")
	host.world_stream_decision.stream=true
	for id:String in CATALOG.IDS:check(not runtime.network_ready(id),"streamed host remains fail closed: "+id)
	host.world_stream_decision.stream=false
	host.guest=true;check(not runtime.network_ready("hall_of_mirrors"),"guest cannot register host room");host.guest=false
	var s:=floor_fixture("weaver_maidens_loom")
	await physics_frame;await physics_frame
	host.world_stream_decision.stream=true
	check(not await runtime.register_site("weaver_maidens_loom",s,host,frame,resident,view,false) and mount_count==0,"already-streaming unsupported mount never starts")
	host.world_stream_decision.stream=false
	net.mode=0
	switch_during_mount=true;stream_during_mount=true
	check(not await runtime.register_site("weaver_maidens_loom",s,host,frame,resident,view,false),"real local-to-streamed-network mode flip during asynchronous native room creation remains unsupported")
	check(net.mode==1 and mount_count==1 and release_count==1 and runtime.sites.is_empty() and not is_instance_valid(runtime.session.room_for("weaver_maidens_loom")),"post-await real native session released, no unsupported streamed room retained")
	switch_during_mount=false;stream_during_mount=false;host.world_stream_decision.stream=false;net.mode=0
	check(await runtime.register_site("weaver_maidens_loom",s,host,frame,resident,view,false),"same exact native Weaver fixture still mounts offline")
	check(runtime.unmount("weaver_maidens_loom"),"local Weaver unmount preserves existing path")
	switch_during_mount=true
	check(await runtime.register_site("weaver_maidens_loom",s,host,frame,resident,view,false),"ordinary resident local-to-network asynchronous native Weaver now remains admitted")
	check(runtime.unmount("weaver_maidens_loom"),"actual enabled Weaver unmount")
	switch_during_mount=false
	var hall:=floor_fixture("hall_of_mirrors")
	await physics_frame;await physics_frame;net.mode=1
	check(await runtime.register_site("hall_of_mirrors",hall,host,frame,resident,view,false),"enabled Hall still registers under resident host policy")
	var hero:=HintHero.new();host.add_child(hero)
	var collider:=CollisionShape3D.new();var capsule:=CapsuleShape3D.new()
	capsule.radius=.32;capsule.height=1.25;collider.position.y=.63;collider.shape=capsule;hero.add_child(collider)
	hero.collision_layer=8;hero.collision_mask=1
	var gate:Node3D=hall.get_node("Threshold")
	hero.global_position=gate.to_global(Vector3(0.,-.25,1.7))
	host.players.append({"slot":1,"remote":false,"leaving":false,"pet":hero,"vp":null,"cam":null})
	for i in 12:await physics_frame
	var offers:=preload("res://scripts/ui/context_interaction_offers.gd")
	for i in 7:
		runtime.route_input(hero,{"interact":false})
		await physics_frame
	check(hero.is_on_floor() and offers.choose(hero).get("verb","")=="Enter dungeon","actual local grounded audited Hall aperture publishes real B entrance cue through runtime idle input")
	hero.global_position=gate.to_global(Vector3(0.,-.25,2.5))
	for i in 14:
		runtime.route_input(hero,{"interact":false})
		await physics_frame
	check(offers.choose(hero).is_empty(),"leaving real gate range expires cue")
	host.players.clear();hero.queue_free()
	check(runtime.unmount("hall_of_mirrors"),"enabled Hall actual native unmount")
	var knives:=floor_fixture("mountain_of_knives")
	await physics_frame;await physics_frame
	check(await runtime.register_site("mountain_of_knives",knives,host,frame,resident,view,false),"new enabled Knives registers under resident host policy")
	check(runtime.unmount("mountain_of_knives"),"new enabled Knives actual native unmount")
	var cauldron:=floor_fixture("cauldron_of_reincarnation")
	await physics_frame;await physics_frame
	check(await runtime.register_site("cauldron_of_reincarnation",cauldron,host,frame,resident,view,false),"new enabled Cauldron registers under resident host policy")
	check(runtime.unmount("cauldron_of_reincarnation"),"new enabled Cauldron actual native unmount")
	var dragon:=floor_fixture("dragon_kings_vault")
	await physics_frame;await physics_frame
	check(await runtime.register_site("dragon_kings_vault",dragon,host,frame,resident,view,false),"new enabled Dragon registers under resident host policy")
	check(runtime.unmount("dragon_kings_vault"),"new enabled Dragon actual native unmount")
	check(await runtime.register_site("weaver_maidens_loom",s,host,frame,resident,view,false),"new enabled Weaver registers under resident host policy")
	check(runtime.unmount("weaver_maidens_loom"),"new enabled Weaver actual native unmount")
	var owner=load("res://scripts/dungeons/dungeon_surface_owner.gd").new()
	owner.main=host;host.add_child(owner);owner.set_physics_process(false)
	owner.gates["weaver_maidens_loom"]=s;owner._attempted_near["weaver_maidens_loom"]=true
	check(owner._residency("unmount",null,s.global_position,"weaver_maidens_loom") and not owner.gates.has("weaver_maidens_loom") and not owner._attempted_near.has("weaver_maidens_loom"),"native owner released mounted gate permits ordinary re-discovery")
	print("DUNGEON LAN RACE RESULT ",pass_count,"/",pass_count+fail_count)
	net.free();host.queue_free();await process_frame;quit(int(fail_count>0))
