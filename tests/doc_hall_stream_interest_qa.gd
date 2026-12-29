extends SceneTree
const SEATS=preload("res://scripts/world/lan_stream_seats.gd")
const OWNER=preload("res://scripts/dungeons/dungeon_surface_owner.gd")
class PetBody extends CharacterBody3D:
	var puppet:=false
	var roster_dormant:=false
class Seat extends RefCounted:
	var slot:=1
	var remote:=false
	var leaving:=false
	var pet:CharacterBody3D
	var cam:Node3D
class Host extends Node3D:
	var players:Array=[]
	var guest:=false
	var surface:=Vector3.INF
	var world_stream_decision:Dictionary={}
	var world_stream_host:Node
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func dungeon_surface_interest(slot:int)->Vector3:return surface if slot==1 else Vector3.INF
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:fails+=1;push_error("FAIL "+label)
func run()->void:
	var host:=Host.new();root.add_child(host)
	var p:=PetBody.new();host.add_child(p);p.global_position=Vector3(100,10,200);p.velocity=Vector3(2,0,0)
	var cam:=Node3D.new();host.add_child(cam);cam.global_position=Vector3(101,12,202)
	var seat:=Seat.new();seat.pet=p;seat.cam=cam;host.players.append(seat)
	var ordinary:=SEATS.collect(host)
	check(ordinary.points.has(p.global_position) and ordinary.points.has(p.global_position+p.velocity*4.),"unchanged ordinary native actor and predicted interest")
	check(ordinary.cameras.has(cam.global_position) and ordinary.slots.get(1)==p.get_instance_id(),"ordinary camera and actual seat identity")
	host.surface=Vector3(3,0,4)
	var chamber:=SEATS.collect(host)
	check(chamber.points.size()==1 and chamber.points.has(host.surface),"trusted ordinary surface return interest replaces actual interior position")
	check(chamber.cameras.is_empty() and not chamber.points.has(p.global_position),"interior camera/body cannot issue mountain terrain requests")
	check(chamber.slots.get(1)==p.get_instance_id(),"actual canonical seat identity remains")
	seat.leaving=true
	check(SEATS.collect(host).points.is_empty(),"departed seat no longer contributes fake interest")
	seat.leaving=false;host.surface=Vector3.INF
	var returned:=SEATS.collect(host)
	check(returned.points.has(p.global_position) and returned.cameras.has(cam.global_position),"ordinary surface actor/camera behavior resumes when lease clears")
	check(OWNER.deployment_allowed(host),"ordinary resident local owner remains available")
	host.world_stream_decision={"stream":true}
	check(not OWNER.deployment_allowed(host),"stream flag cannot claim physical provider or source-review permission")
	host.world_stream_decision={}
	host.guest=true
	check(SEATS.collect(host).points.is_empty(),"guest cannot supply host streaming interest")
	check(not OWNER.deployment_allowed(host),"guest cannot mount local Hall")
	print("PRODUCTION STREAM INTEREST ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)
