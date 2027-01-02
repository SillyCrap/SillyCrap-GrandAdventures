extends SceneTree
class Ground extends Node:
	func ground_y(_x:float,_z:float)->float:return -31.
class Site extends Node3D:
	var terrain:=Ground.new()
	func _exit_tree():terrain.free()
class FakePet extends Node3D:
	var controlled:=true;var puppet:=false;var fainted:=false;var frozen:=false;var menu_input_blocked:=false
	var velocity:=Vector3.ZERO;var power_t:=10.;var last_interact_t:=-10.;var speech=null;var forced:Dictionary={}
	func is_on_floor()->bool:return true
	func can_return_to_checkpoint()->bool:return not frozen
class RidgeLane extends Node3D:
	var active:=true
	var running:=false
	var wait:=8.
	var approach:=PackedVector3Array([Vector3(10,4,10)])
	var wagon_root:=Node3D.new()
	func _ready():add_child(wagon_root);wagon_root.position=Vector3(10,4,13)
class Seat extends RefCounted:
	var pet:Node3D;var remote:=false;var leaving:=false;var slot:=1
class Peer extends Node:
	var ready_seats:Dictionary={}
	func snow_remote_ready(slot:int)->bool:return bool(ready_seats.get(slot,false))
class Host extends Node:
	var guest:=false;var players:Array=[];var net:Peer
	func _ready():net=Peer.new();add_child(net)
	func is_playing()->bool:return true
func _initialize():run.call_deferred()
func run():
	var host:=Host.new();host.add_to_group("game_graphics_host");root.add_child(host)
	var game=root.get_node("Game")
	var site:=Site.new();root.add_child(site)
	var wagon:=Node3D.new();wagon.name="PatrolWagon";site.add_child(wagon)
	wagon.position=Vector3(-161,-31,-44)
	var draft:=Node3D.new();draft.name="WagonDraft";wagon.add_child(draft);draft.position.z=2.
	var service=load("res://scripts/police_counter_service.gd").install(site)
	var grp=load("res://scripts/game_graphics.gd").HOST_GROUP;host.add_to_group(grp)
	service.set_physics_process(false)
	var a:=FakePet.new();var b:=FakePet.new()
	root.add_child(a);root.add_child(b);var sa:=Seat.new();sa.pet=a;var sb:=Seat.new();sb.pet=b;sb.slot=2; host.players=[sa,sb]
	a.global_position=service.counter_point();b.global_position=a.global_position+Vector3(.4,0,0)
	var offers=load("res://scripts/ui/context_interaction_offers.gd")
	service._physics_process(.017)
	assert(offers.choose(a).verb=="Order honey milk (1g)" and offers.choose(b).verb=="Order honey milk (1g)")
	assert(offers.choose(a).action=="interact" and not service.prompt.text.contains("G / B"))
	b.menu_input_blocked=true;service._physics_process(.017);assert(offers.choose(b).is_empty())
	b.menu_input_blocked=false;service._physics_process(.017);assert(offers.choose(b).action=="interact")
	game.gold=0;a.last_interact_t=a.power_t;service._physics_process(.017)
	assert(service.paid_count==0 and not a.frozen)
	game.gold=1;game.add_gold(1,2);a.power_t+=1.;a.last_interact_t=a.power_t;service._physics_process(.5)
	assert(service.paid_count==1 and game.gold_for(1)==0 and game.gold_for(2)==1 and a.frozen and not b.frozen)
	assert(offers.choose(a).is_empty() and offers.choose(b).is_empty())
	var original:Vector3=service.counter_point()
	assert(a.global_position.is_equal_approx(original) and a.get_meta(service.Toss.POSE)=="brace")
	service._physics_process(service.Toss.WINDUP+.5*service.Toss.FLIGHT)
	assert(a.frozen and a.global_position.y>service._seat().y and a.get_meta(service.Toss.POSE)=="air")
	service._physics_process(.5*service.Toss.FLIGHT+.00001)
	assert(a.global_position.is_equal_approx(service._seat()) and a.get_meta(service.Toss.POSE)=="crouch")
	for i in 119:
		service._physics_process(1./60.)
		assert(a.global_position.is_equal_approx(service._seat()) and a.frozen and not b.frozen)
	assert(service.release_count==0 and a.get_meta(service.Toss.POSE)=="sit")
	service._physics_process(1./60.)
	assert(service.dialogue.text=="Time's up!" and a.frozen)
	service._physics_process(service.Toss.TOTAL-service.Toss.LEAVE)
	assert(not a.has_meta(service.Toss.POSE))
	assert(not a.frozen and not b.frozen and service.release_count==1 and service.milk_refills==1 and a.global_position.distance_to(original)<.11)
	assert(service.dialogue.text=="Time's up!")
	b.power_t+=1.;b.last_interact_t=b.power_t;service._physics_process(.7)
	assert(b.frozen and not a.frozen and game.gold_for(1)==0 and game.gold_for(2)==0 and service.paid_count==2)
	var b_start:=b.global_position
	service._physics_process(service.Toss.WINDUP+.25)
	b.controlled=false;service._physics_process(.017)
	assert(b.global_position.distance_to(b_start)<.11 and not b.has_meta(service.Toss.POSE))
	assert(not b.frozen and not b.has_meta(service.META))
	# Detached ridge attachment (title worker can build before tree registration).
	var ridge:=Node3D.new();ridge.position=Vector3(4,0,3)
	var lane:=RidgeLane.new();ridge.add_child(lane)
	var other_service=load("res://scripts/police_counter_service.gd").install_ridge(ridge,lane)
	assert(not other_service.is_node_ready())
	root.add_child(ridge);other_service.set_physics_process(false)
	assert(other_service.is_node_ready() and other_service.prompt.global_position.is_equal_approx(lane.approach[-1]+Vector3.UP*1.8))
	assert(other_service.milk==null)
	a.global_position=other_service.counter_point();b.global_position=a.global_position+Vector3(.4,0,0);b.controlled=true
	game.add_gold(2,1);game.add_gold(2,2)
	a.power_t+=1.;b.power_t+=1. # fixture clocks do not tick automatically
	lane.running=true;other_service._physics_process(.017)
	assert(offers.choose(a).verb=="Wait for patrol to park" and offers.choose(a).action=="")
	assert(not other_service.prompt.text.contains("G / B"))
	a.power_t+=1.;a.last_interact_t=a.power_t;other_service._physics_process(.5)
	assert(not a.frozen and game.gold_for(1)==2 and other_service.paid_count==0)
	lane.running=false;lane.wait=1.;a.power_t+=1.;a.last_interact_t=a.power_t;other_service._physics_process(.5)
	assert(not a.frozen and game.gold_for(1)==2 and other_service.paid_count==0)
	lane.wait=8.;other_service._physics_process(.5)
	assert(offers.choose(a).verb=="Order honey milk (1g)" and offers.choose(b).action=="interact")
	a.power_t+=1.;a.last_interact_t=a.power_t;other_service._physics_process(.5)
	assert(a.frozen and not b.frozen and game.gold_for(1)==1 and game.gold_for(2)==2)
	assert(a.global_position.is_equal_approx(lane.wagon_root.to_global(Vector3(.55,.8,0))))
	for i in 119:other_service._physics_process(1./60.)
	assert(a.frozen and other_service.release_count==0)
	other_service._physics_process(1./60.+.0001)
	assert(not a.frozen and not b.frozen and other_service.release_count==1 and a.global_position.distance_to(other_service.counter_point())<.11)
	b.power_t+=1.;b.last_interact_t=b.power_t;other_service._physics_process(.7)
	assert(not a.frozen and b.frozen and game.gold_for(1)==1 and game.gold_for(2)==1)
	lane.running=true;other_service._physics_process(.017)
	assert(not b.frozen and not b.has_meta(other_service.META))
	assert(b.global_position.distance_to(other_service.counter_point())<.5)
	lane.running=false;other_service._physics_process(.7)
	# Duplicate input cannot charge another gold; stale remote seat cannot enter custody.
	assert(not b.frozen and game.gold_for(2)==1)
	sb.remote=true;b.power_t+=1.;b.last_interact_t=b.power_t;other_service._physics_process(.7)
	assert(not b.frozen and game.gold_for(2)==1)
	host.net.ready_seats[2]=true
	# Fresh *authenticated* host remote Pet interaction, same real parked
	# wagon seat and independent host wallet debit as a local player.
	var remote_origin:=b.global_position
	b.power_t+=1.;b.last_interact_t=b.power_t;b.forced={"interact":true,"action":true}
	other_service._physics_process(.7)
	assert(b.frozen and b.has_meta(other_service.META) and game.gold_for(2)==0)
	assert(game.gold_for(1)==1 and b.forced.is_empty())
	assert(b.global_position.is_equal_approx(lane.wagon_root.to_global(Vector3(.55,.8,0))))
	var row:Array=other_service.police_network_state()
	assert(row[0].contains("Bribing") and row[2]==other_service.HOLD)
	# Guest presentation never owns release, payment or physical actor.
	host.guest=true
	service.apply_police_network_state(row)
	assert(service.dialogue.visible and service.dialogue.text==row[0])
	assert(service.milk.global_position.is_equal_approx(service._pail_home))
	service._physics_process(.5)
	assert(service.milk.global_position.is_equal_approx(draft.to_global(Vector3(.105,.245,.91))))
	assert(b.frozen and b.has_meta(other_service.META) and game.gold_for(1)==1 and game.gold_for(2)==0)
	service.apply_police_network_state(["bogus",INF,INF])
	assert(service.dialogue.text==row[0])
	service.clear_police_network_state()
	assert(not service.dialogue.visible and b.frozen)
	host.guest=false
	b.forced={"interact":true,"action":true}
	for i in 120:other_service._physics_process(1./60.+.0001)
	assert(not b.frozen and not b.has_meta(other_service.META) and b.forced.is_empty())
	assert(b.global_position.distance_to(remote_origin)<.11 and other_service.release_count==2)
	# Remote leaving must not strand a frozen character.
	game.add_gold(1,2);b.power_t+=1.;b.last_interact_t=b.power_t;other_service._physics_process(.7)
	assert(b.frozen and game.gold_for(2)==0)
	sb.leaving=true;other_service._physics_process(.017)
	assert(not b.frozen and not b.has_meta(other_service.META))
	sb.leaving=false;sb.remote=false;game.add_gold(1,2)
	b.power_t+=1.;b.last_interact_t=b.power_t;other_service._physics_process(.7)
	assert(b.frozen and game.gold_for(2)==0)
	# Another gameplay system recovered the rider; don't move them back to custody.
	var respawn:=Vector3(45,8,12);b.frozen=false;b.global_position=respawn
	other_service._physics_process(.017)
	assert(not b.has_meta(other_service.META) and b.global_position.is_equal_approx(respawn))
	print("POLICE CONTEXT PASS: exact price and eligibility; P1/P2 prompts, menu suspension, immediate withdrawal, automatic park hint, actual parked interact")
	print("RIDGE COUNTER PASS: parked-time gate, separate wallet, physical cart rear, two-second release, reboarding protection, stale remote rejection, fresh remote custody, guest visuals, release, cancellation")
	print("COUNTER FIXTURE PASS: no-gold refusal, P1 paid, two-second release, P2 paid, other seat unaffected, control loss releases")
	quit()
