extends SceneTree
## Real Godot 4.8 native scene/body/collision + inert visit-state tests.
## No actual map/dungeon asset, no fake reward or scene creation, no LAN
## wire/device claim. Fixture host/remote admission matches NetCoop shape.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const PORTAL:=preload("res://scripts/dungeons/shadow_portal.gd")
const LEDGER:=preload("res://scripts/dungeons/dungeon_visit_ledger.gd")
const CONTROLLER:=preload("res://scripts/dungeons/dungeon_portal_controller.gd")
var checks:=0
var failures:=0
class Hero extends CharacterBody3D:
	var controlled:=true
	var puppet:=false
	var fainted:=false
	var death_active:=false
	var roster_dormant:=false
	var dozing:=false
	var bubble_visit:=false
	var frozen:=false
	var menu_input_blocked:=false
	var last_interact_t:=1.0
	func can_return_to_checkpoint()->bool:return true
	func _on_ride_surface(_pet)->bool:return false
	func _physics_process(_dt:float)->void:
		velocity=Vector3(0.,-2.,0.)
		move_and_slide()
class Seat extends RefCounted:
	var remote:=false
	var leaving:=false
	var pet:Hero
class Net extends Node:
	var mode:=1
	var guests:Dictionary={}
	var accepted_actor:Node
	func quest_remote_owner(slot:int,actor:Node)->bool:
		if actor!=accepted_actor:return false
		for entry in guests.values():
			if int(entry.slot)==slot:return true
		return false
class Board extends Node3D:
	var guest:=false
	var in_cutscene:=false
	var menu_slot:=0
	var seats:Dictionary={}
	var net:Net
	func is_playing()->bool:return true
	func player(slot:int):return seats.get(slot)
	func menu_for(slot:int):return self if menu_slot==slot else null
class Wallet extends Node:
	var pads:Dictionary={}
	func checkpoint_for(slot:int)->Vector3:return pads.get(slot,Vector3.INF)
	func checkpoint_spawn_for(slot:int)->Vector3:return checkpoint_for(slot)+Vector3(.5,0.,0.)

func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("HIDDEN DUNGEON ", "PASS " if ok else "FAIL ",label)
func ticks(count:int)->void:
	for i in count:await physics_frame
func floor_box(parent:Node3D,at:Vector3,size:Vector3)->StaticBody3D:
	var b:=StaticBody3D.new();parent.add_child(b);b.position=at
	b.collision_layer=1;b.collision_mask=0
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new();shape.size=size;collider.shape=shape;b.add_child(collider)
	return b
func marker(parent:Node3D,at:Vector3)->Marker3D:
	var m:=Marker3D.new();parent.add_child(m);m.position=at;return m
func hero(parent:Node3D,at:Vector3)->Hero:
	var p:=Hero.new();parent.add_child(p);p.position=at
	p.collision_layer=8;p.collision_mask=1
	var body:=CollisionShape3D.new();var shape:=CapsuleShape3D.new()
	shape.radius=.32;shape.height=1.25;body.shape=shape;body.position.y=.64;p.add_child(body)
	return p
func seat(board:Board,slot:int,at:Vector3,remote:=false)->Seat:
	var p:=hero(board,at);var s:=Seat.new();s.pet=p;s.remote=remote;board.seats[slot]=s;return s

# What it does to the place it's in (scripts/dungeons/portal_pull.gd): smoke, lightning, stones; and nothing at all to anybody standing there.
func _the_pull(board:Node3D)->void:
	var place:=Node3D.new();board.add_child(place);place.position=Vector3(400.,0.,0.)
	floor_box(place,Vector3(0.,-.5,0.),Vector3(40.,1.,40.));floor_box(place,Vector3(-2.1,2.,0.),Vector3(1.,4.,1.));floor_box(place,Vector3(2.1,2.,0.),Vector3(1.,4.,1.));floor_box(place,Vector3(0.,3.6,0.),Vector3(5.,.8,1.))
	var visual:=PORTAL.new();place.add_child(visual);visual.configure("hall_of_mirrors",Vector2(2.25,2.40))
	await ticks(30)
	check(not visual.pull.looked,"nobody near: it hasn't even looked round")
	var one:=hero(place,Vector3(0.,.1,5.));one.add_to_group("pet");await ticks(30);var was:=one.global_position
	var pull:Node3D=visual.pull;var smoke:MultiMesh=pull._smoke.multimesh;var arcs:MultiMesh=pull._arcs.multimesh;var first:Array=[]
	check(pull.looked and smoke.visible_instance_count>=smoke.instance_count*.8 and pull._grit.multimesh.visible_instance_count>=pull._grit.multimesh.instance_count*.7,"smoke comes off what's round it (%d of %d)"%[smoke.visible_instance_count,smoke.instance_count])
	check(arcs.visible_instance_count>=arcs.instance_count*.7 and pull.hits.size()>6,"lightning finds the posts (%d) and the ground (%d)"%[arcs.visible_instance_count,pull.hits.size()])
	check(pull.stones.size()>=8,"stones lie about (%d)"%pull.stones.size())
	check(visual.surface.mesh.size.x>visual.aperture.x/.69-.01 and pull._half.x<1.6 and visual.aperture==Vector2(2.25,2.40),"it's drawn as big as its doorway (%.2f), and what counts as going through hasn't changed"%pull._half.x)
	for i in pull.stones.size():first.append(pull.stones[i].here)
	await ticks(480);var moved:=0;var under:=0
	for i in pull.stones.size():
		var now:Vector3=pull.stones[i].here;if now.distance_to(first[i])>.3:moved+=1
		if now.y<-.6 or not now.is_finite():under+=1
	check(moved>=pull.stones.size()/2 and under==0,"in eight seconds %d of %d have gone somewhere else, none through the ground"%[moved,pull.stones.size()])
	check(pull.strikes>=1,"and it's struck %d times"%pull.strikes)
	check(Vector2(one.global_position.x-was.x,one.global_position.z-was.z).length()<.02,"it doesn't move who's standing there")
	var way:Vector3=pull.draught(place.to_global(Vector3(0.,1.,4.)));check(way.z<-.5 and pull.draught(place.to_global(Vector3(0.,1.,14.)))==Vector3.ZERO,"a scarf is pulled towards it, near by")
	PORTAL.PULL.surge_at(self,place.global_position);check(pull._surge>.9,"somebody goes through: it all comes back out for a moment")
	place.queue_free();await ticks(2)

func run()->void:
	var ids:=["hall_of_mirrors","mountain_of_knives","cauldron_of_reincarnation","dragon_kings_vault","weaver_maidens_loom"]
	check(CATALOG.IDS==ids and CATALOG.NAMES.size()==5,"exactly the five confirmed separate IDs")
	check(CATALOG.display_name_for("dragon_kings_vault")=="Dragon King's Vault" and CATALOG.display_name_for("weaver_maidens_loom")=="Weaver Maiden's Loom","owner names preserved")
	for unknown in ["diyu","niu_hu","tarot_01","honey_bog","golden_pagoda"]:
		check(not CATALOG.has_id(unknown) and CATALOG.identity_for(unknown).is_empty(),"no theme/ordinary/Tarot/capture alias: "+unknown)
	var board:=Board.new();root.add_child(board)
	var net:=Net.new();board.add_child(net);board.net=net
	var wallet:=Wallet.new();wallet.name="Game";root.add_child(wallet)
	wallet.pads={1:Vector3(-4.,0.,3.),2:Vector3(3.,0.,-4.)}
	var surface_root:=Node3D.new();board.add_child(surface_root)
	var interior_root:=Node3D.new();board.add_child(interior_root)
	var native_floor:=floor_box(surface_root,Vector3(0.,-.5,0.),Vector3(14.,1.,14.))
	var gate:=marker(surface_root,Vector3.ZERO)
	var a:=seat(board,1,Vector3(0.,.08,1.1))
	var b:=seat(board,2,Vector3(-3.,.08,3.),true)
	net.guests[42]={"slot":2,"blocked":false};net.accepted_actor=b.pet
	var controller:=CONTROLLER.new()
	var before:=surface_root.get_child_count()+interior_root.get_child_count()
	var seeds:Dictionary={}
	for id:String in ids:
		var identity:=CATALOG.identity_for(id)
		check(identity.theme=="Diyu" and identity.entrance=="shadow" and identity.hidden and identity.optional and not identity.has("power_kind"),"identity is hidden optional shadow portal, not assigned power: "+id)
		var approved:=CATALOG.approved_site(id)
		if id=="hall_of_mirrors":
			check(CATALOG.scene_ready(id) and approved.get("site_id")=="diyu_hall_lantern_pass_north_ledge" and approved.get("interior_scene")=="res://dungeons/hall_of_mirrors.tscn","authored Hall identity approved; exact physical mount still required")
		elif id=="mountain_of_knives":check(CATALOG.scene_ready(id) and approved.get("site_id")=="diyu_knives_frostbite_hollow" and approved.get("interior_scene")=="res://dungeons/mountain_of_knives.tscn","authored Knives identity approved; exact physical mount still required")
		else:check(CATALOG.scene_ready(id) and approved.get("interior_scene")=="res://dungeons/"+id+".tscn","authored identity approved; exact physical mount still required: "+id)
		check(not controller.mount_approved(board,id,surface_root,interior_root),"no actual activation by isolated mount: "+id)
		var visual:=PORTAL.new()
		check(visual.configure(id) and visual.dungeon_id==id,"actual render-only portal can be authored separately: "+id)
		var mat:=visual.surface.material_override as ShaderMaterial
		var seed:float=mat.get_shader_parameter("pattern_seed")
		seeds[seed]=true
		check(visual.get_child_count()==2 and visual.surface.mesh is QuadMesh and visual.surface.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and visual.surface.visibility_range_end==PORTAL.DRAW_DISTANCE and not visual.is_processing() and not visual.is_physics_processing(),"one local quad and what it drags in, no process of its own: "+id)
		check(visual.find_children("*","CollisionObject3D",true,false).is_empty() and visual.find_children("*","Label3D",true,false).is_empty(),"nothing solid, nothing written on it: "+id)
		check(mat.shader.resource_path=="res://shaders/dungeons/shadow_portal.gdshader" and mat.shader.code.contains("OUTPUT_IS_SRGB"),"real authored shader with renderer transfer: "+id)
		check(not visual.configure(id),"existing visual can't be silently replaced")
		visual.free()
	check(seeds.size()==5,"five stable distinct spark seeds")
	check(surface_root.get_child_count()+interior_root.get_child_count()==before,"failed mount leaves existing world untouched")
	await _the_pull(board)
	var invalid:=PORTAL.new()
	check(not invalid.configure("diyu") and not invalid.configure(ids[0],Vector2(0.3,1.)) and invalid.get_child_count()==0,"unknown/unsafe aperture rejected without mesh")
	invalid.free()
	await ticks(20)
	check(a.pet.is_on_floor() and b.pet.is_on_floor(),"both actual native fixture bodies have floor contact")
	check(POLICY.local_actor(board,1)==a.pet and POLICY.local_actor(board,2)==null,"local seat cannot impersonate remote")
	check(POLICY.authenticated_remote_slot(board,42)==2 and POLICY.actor_for_admitted_remote(board,42)==b.pet and POLICY.authenticated_remote_slot(board,7)==0,"host derives admitted remote seat from sender, unknown sender fails")
	net.guests[42].blocked=true
	check(POLICY.authenticated_remote_slot(board,42)==0,"remote blocked modal denied")
	net.guests[42].blocked=false;net.accepted_actor=a.pet
	check(POLICY.authenticated_remote_slot(board,42)==0,"remote actor ownership mismatch denied")
	net.accepted_actor=b.pet
	board.menu_slot=1
	check(POLICY.local_actor(board,1)==null,"local modal denies traversal")
	board.menu_slot=0;board.guest=true
	check(POLICY.local_actor(board,1)==null and POLICY.authenticated_remote_slot(board,42)==0,"guest cannot authorize local or peer travel")
	board.guest=false;board.in_cutscene=true
	check(POLICY.local_actor(board,1)==null,"cutscene denies traversal")
	board.in_cutscene=false;a.pet.set_meta("jade_cart_ride",true)
	check(POLICY.local_actor(board,1)==null,"individual ride lease denies traversal")
	a.pet.remove_meta("jade_cart_ride")
	check(controller.prepare_local(board,wallet,ids[0],1).is_empty() and controller.prepare_remote(board,wallet,ids[0],42).is_empty(),"even valid host/seat cannot prepare an unmounted dungeon")
	check(POLICY.in_front(gate,a.pet,PORTAL.DEFAULT_APERTURE),"grounded hero physically in front and clear")
	a.pet.position=Vector3(0.,.08,-1.1);await ticks(14)
	check(not POLICY.in_front(gate,a.pet,PORTAL.DEFAULT_APERTURE),"physical walk behind gate denies entry")
	a.pet.position=Vector3(0.,.08,3.1);await ticks(14)
	check(not POLICY.in_front(gate,a.pet,PORTAL.DEFAULT_APERTURE),"out-of-range hero denied")
	a.pet.position=Vector3(0.,.08,1.1);await ticks(14)
	var blocker:=floor_box(surface_root,Vector3(0.,.8,.54),Vector3(1.4,1.6,.10));await ticks(2)
	check(not POLICY.in_front(gate,a.pet,PORTAL.DEFAULT_APERTURE),"native solid wall blocks front interaction ray")
	blocker.queue_free();await ticks(3)
	check(POLICY.in_front(gate,a.pet,PORTAL.DEFAULT_APERTURE),"clear path restores gate approach")
	var return_marker:=marker(surface_root,Vector3(0.,0.,1.8))
	var return_pad:=POLICY.inspect_landing(return_marker,[a.pet.get_rid()])
	check(not return_pad.is_empty() and return_pad.support_samples==9,"actual nine support rays and clear standing capsule")
	check(POLICY.face_clear(gate,return_pad,PORTAL.DEFAULT_APERTURE,[a.pet.get_rid()]),"original safe positive-facing return pad")
	return_marker.position.z=-1.8
	var back_pad:=POLICY.inspect_landing(return_marker)
	check(not back_pad.is_empty() and not POLICY.face_clear(gate,back_pad,PORTAL.DEFAULT_APERTURE),"safe floor behind tear is not a valid surface return")
	return_marker.position=Vector3(6.82,0.,0.)
	check(POLICY.inspect_landing(return_marker).is_empty(),"edge with missing support rejected")
	return_marker.position=Vector3(2.,.85,0.)
	check(POLICY.inspect_landing(return_marker).is_empty(),"floating marker rejected")
	return_marker.position=Vector3(2.,0.,0.)
	var ceiling:=floor_box(surface_root,Vector3(2.,1.30,0.),Vector3(1.25,.14,1.25));await ticks(2)
	check(POLICY.inspect_landing(return_marker).is_empty(),"overhead collision rejects pad instead of spawning into prop")
	ceiling.queue_free();await ticks(3)
	check(not POLICY.inspect_landing(return_marker).is_empty(),"clear native floor available again")
	# The ledger is tested as isolated transaction bookkeeping only. No
	# actual unapproved portal is mounted, no world actor or reward moves.
	var ledger:=LEDGER.new()
	var e1:Dictionary={"floor":Vector3(70.,2.,3.),"yaw":.3}
	var out1:Dictionary={"floor":Vector3(0.,0.,1.8),"yaw":1.}
	var e2:Dictionary={"floor":Vector3(80.,3.,4.),"yaw":.7}
	var out2:Dictionary={"floor":Vector3(5.,0.,-1.),"yaw":-1.}
	var c1:Vector3=wallet.checkpoint_for(1);var c2:Vector3=wallet.checkpoint_for(2)
	check(ledger.enter_prepare(1,"diyu","scoped-test",11,e1,out1,c1).is_empty(),"ledger rejects invalid ID even without mount")
	check(ledger.enter_prepare(6,ids[0],"scoped-test",11,e1,out1,c1).is_empty() and ledger.enter_prepare(1,ids[0],"scoped-test",11,e1,out1,Vector3.INF).is_empty(),"invalid seat/non-finite checkpoint reject")
	var row1:=ledger.enter_prepare(1,ids[0],"scoped-test-A",11,e1,out1,c1)
	var row2:=ledger.enter_prepare(2,ids[1],"scoped-test-B",22,e2,out2,c2)
	check(not row1.is_empty() and not row2.is_empty() and row1.token!=row2.token and ledger.surface_checkpoint(1)==c1 and ledger.surface_checkpoint(2)==c2,"distinct seat transit leases with original checkpoints")
	check(ledger.discovered_ids(1).is_empty() and ledger.active_visit(1).is_empty(),"preparation is not discovery/arrival")
	check(ledger.enter_prepare(1,ids[1],"scoped-test-B",11,e2,out2,c1).is_empty(),"one pending visit per seat")
	check(not ledger.commit_arrival(2,row1.token,22,e2.floor,c2) and not ledger.commit_arrival(1,row1.token,99,e1.floor,c1),"foreign token or stale actor cannot commit")
	check(not ledger.commit_arrival(1,row1.token,11,e1.floor,c2) and not ledger.commit_arrival(1,row1.token,11,Vector3.ZERO,c1),"wrong checkpoint or physical position cannot commit")
	check(ledger.commit_arrival(1,row1.token,11,e1.floor+Vector3.UP*.15,c1) and ledger.commit_arrival(2,row2.token,22,e2.floor,c2),"actual arrival commits independent seats")
	check(ledger.discovered_ids(1)==[ids[0]] and ledger.discovered_ids(2)==[ids[1]] and ledger.active_visit(1).site=="scoped-test-A","private per-seat discovery only after confirmed arrival")
	var leaked:=ledger.active_visit(1);leaked.return_pad.floor=Vector3.INF
	check(ledger.active_visit(1).return_pad.floor==out1.floor,"caller cannot mutate recorded return")
	check(ledger.exit_prepare(1,ids[1],"scoped-test-B",33,out1,c1).is_empty() and ledger.exit_prepare(1,ids[0],"scoped-test-A",33,out2,c1).is_empty(),"wrong dungeon or arbitrary return position rejected")
	var exit_lease:=ledger.exit_prepare(1,ids[0],"scoped-test-A",33,out1,c1)
	check(not exit_lease.is_empty() and exit_lease.target.floor==out1.floor,"same seat may return after character switch from original verified pad")
	check(not ledger.commit_arrival(1,exit_lease.token,11,out1.floor,c1),"wrong actor can't confirm return")
	check(ledger.cancel_pending(1,exit_lease.token) and not ledger.active_visit(1).is_empty(),"cancelled return does not erase visit")
	exit_lease=ledger.exit_prepare(1,ids[0],"scoped-test-A",33,out1,c1)
	check(ledger.commit_arrival(1,exit_lease.token,33,out1.floor,c1) and ledger.active_visit(1).is_empty() and not ledger.active_visit(2).is_empty(),"return completes one seat only")
	check(not ledger.clear_after_native_recovery(2,c1) and ledger.clear_after_native_recovery(2,c2) and ledger.active_visit(2).is_empty(),"only original seat checkpoint permits recovery clear")
	row1=ledger.enter_prepare(1,ids[0],"scoped-test-A",44,e1,out1,c1)
	check(ledger.commit_arrival(1,row1.token,44,e1.floor,c1) and ledger.discovered_ids(1)==[ids[0]],"revisit keeps one discovery identity")
	check(wallet.checkpoint_for(1)==c1 and wallet.checkpoint_for(2)==c2,"fixture checkpoint values never mutated")
	board.queue_free();wallet.queue_free()
	await process_frame;await process_frame
	print("HIDDEN DUNGEON PORTAL QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
