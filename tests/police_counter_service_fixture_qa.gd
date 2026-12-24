extends SceneTree
class Ground extends Node:
	func ground_y(_x:float,_z:float)->float:return -31.
class Site extends Node3D:
	var terrain:=Ground.new()
	func _exit_tree():terrain.free()
class FakePet extends Node3D:
	var controlled:=true;var puppet:=false;var fainted:=false;var frozen:=false;var menu_input_blocked:=false
	var velocity:=Vector3.ZERO;var power_t:=10.;var last_interact_t:=-10.;var speech=null
	func is_on_floor()->bool:return true
	func can_return_to_checkpoint()->bool:return not frozen
class Seat extends RefCounted:
	var pet:Node3D;var remote:=false;var leaving:=false;var slot:=1
class Host extends Node:
	var guest:=false;var players:Array=[]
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
	root.add_child(a);root.add_child(b);var sa:=Seat.new();sa.pet=a;var sb:=Seat.new();sb.pet=b;host.players=[sa,sb]
	a.global_position=service.counter_point();b.global_position=a.global_position+Vector3(.4,0,0)
	game.gold=0;a.last_interact_t=a.power_t;service._physics_process(.017)
	assert(service.paid_count==0 and not a.frozen)
	game.gold=2;a.power_t+=1.;a.last_interact_t=a.power_t;service._physics_process(.5)
	assert(service.paid_count==1 and game.gold==1 and a.frozen and not b.frozen)
	var original:Vector3=service.counter_point()
	for i in 119:service._physics_process(1./60.)
	assert(a.frozen and service.release_count==0)
	service._physics_process(1./60.+.0001)
	assert(not a.frozen and not b.frozen and service.release_count==1 and service.milk_refills==1 and a.global_position.distance_to(original)<.11)
	assert(service.dialogue.text=="Time's up!")
	b.power_t+=1.;b.last_interact_t=b.power_t;service._physics_process(.7)
	assert(b.frozen and not a.frozen and game.gold==0 and service.paid_count==2)
	b.controlled=false;service._physics_process(.017)
	assert(not b.frozen and not b.has_meta(service.META))
	print("COUNTER FIXTURE PASS: no-gold refusal, P1 paid, two-second release, P2 paid, other seat unaffected, control loss releases")
	quit()
