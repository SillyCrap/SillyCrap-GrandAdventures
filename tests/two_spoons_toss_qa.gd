extends "res://tests/police_counter_service_fixture_qa.gd"
## Godot 4.8 --headless --fixed-fps 60 -s tests/two_spoons_toss_qa.gd
## Mount the actual station and imported cast with two collision stand-ins on
## a flat spur. Real Main traversal and ENet are covered by separate suites.
const Toss := preload("res://scripts/visual/police_toss.gd")
class Flat extends Node:
	func ground_y(_x:float,_z:float)->float:return -31.9

class Buyer extends CharacterBody3D:
	var controlled := true
	var frozen := false
	var puppet := false
	var fainted := false
	var menu_input_blocked := false
	var power_t := 0.
	var last_interact_t := -10.
	var forced := {}
	var speech = null
	var col := CollisionShape3D.new()
	var player: AnimationPlayer
	func can_return_to_checkpoint()->bool:return not frozen
	func mount(key:String,width:float):
		var art := (load("res://assets/models/"+key+".glb") as PackedScene).instantiate() as Node3D
		add_child(art)
		var bounds: AABB = load("res://scripts/kit.gd")._bounds(art)
		art.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
		player = art.find_child("AnimationPlayer",true,false)
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var box:=BoxShape3D.new()
		box.size = Vector3(width,bounds.size.y*.9,width)
		col.shape=box
		col.position.y=box.size.y*.5
		add_child(col)
	func order():
		power_t+=2.
		last_interact_t=power_t
		forced={"interact":true}

var failed := 0
var passed := 0
var wrist := Vector3.ZERO
var right := Vector3.ZERO

func check(ok: bool, note: String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",note)

func capture(sk:Skeleton3D):
	wrist = sk.to_global(sk.get_bone_global_pose(sk.find_bone("paw_digits.L")).origin)
	right = sk.to_global(sk.get_bone_global_pose(sk.find_bone("paw_digits.R")).origin)

func run():
	var host:=Host.new()
	host.add_to_group("game_graphics_host")
	root.add_child(host)
	var game=root.get_node("Game")
	var level:=Node3D.new()
	root.add_child(level)
	var ground:=Flat.new()
	level.add_child(ground)
	var site=load("res://scripts/two_spoons_station.gd").install(level,ground)
	var service=site.get_node("LocalHoneyCounterService")
	service.set_physics_process(false)
	site.set_process(false)
	var first:=Buyer.new()
	var second:=Buyer.new()
	var a:=Seat.new()
	var b:=Seat.new()
	a.pet=first
	b.pet=second
	b.slot=2
	host.players=[a,b]
	game.gold=3
	game.add_gold(3,2)
	for p:Buyer in [first,second]:
		level.add_child(p)
		p.add_to_group("pet")
		p.position=Vector3(-130.,-31.8,-25.)
		if p==first:p.mount("stiffles",.9)
		else:p.mount("larry",1.1)
	site._process(.5)
	var officer=site.get_node("StationAttendant")
	var draft=site.get_node("PatrolWagon/WagonDraft")
	var kit=site.get_node("PatrolWagon/AuthoredHoneyPatrolWagon")
	var sk:Skeleton3D=officer.find_children("*","Skeleton3D",true,false)[0]
	var cop:AnimationPlayer=officer.find_child("AnimationPlayer",true,false)
	cop.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.skeleton_updated.connect(capture.bind(sk))
	var tip:Vector3=kit.get_child(0).to_global(Vector3(.824,.25,.10))
	check(tip.distance_to(draft.global_position)<1.75,"shaft aims at draft")
	check(kit.get_node("CustodyStep").get_child_count()==3,"walnut, brackets and fittings")
	check(draft.find_child("StationShift",true,false)!=null,"leased yak shift")
	check(sk.has_node("StationShift"),"leased officer shift")
	var rig=draft.find_child("ResidentDetails",true,false)
	check(is_instance_valid(rig),"draft jaw and ribbons mounted")
	if not rig:
		quit(1)
		return
	await physics_frame
	await physics_frame
	for pl:Seat in [a,b]:
		var p:=pl.pet as Buyer
		var other:=second if p==first else first
		other.position=Vector3(-130.,-31.8,-25.)
		await physics_frame
		await physics_frame
		p.position=service.counter_point()+Vector3(.206,.065,-.057)
		p.velocity=Vector3.DOWN*5.
		p.move_and_slide()
		var start:=p.global_position
		var cash:int=game.gold_for(pl.slot)
		var other_gold:int=game.gold_for(3-pl.slot)
		check(p.is_on_floor() and absf(start.y-ground.ground_y(0,0)-.035)<.01,"starts on spur at ground height")
		site._process(.5)
		check(sk.get_node("StationShift").visitor==p,"officer notices the new buyer")
		p.order()
		service._physics_process(.017)
		check(p.frozen and p.global_position==start and p.forced.is_empty(),"anticipate in place")
		if not p.frozen:
			printerr("Blocked ",start," to ",service._seat()," ",service.dialogue.text)
			quit(1)
			return
		var previous:=start
		var high:=start.y
		var poses:={}
		var seat_ticks:=0
		var rest:Vector3=service._seat()
		var compression:=0.
		var sip:=0.
		var ribbons:=0.
		var gap:=INF
		var low:=INF
		var up:=-INF
		var delta:=0.
		var frames:=0
		var released:=false
		var dt:=1./60.
		while p.frozen and frames<240:
			frames+=1
			var key:String=p.get_meta(Toss.POSE)
			if p.player.current_animation!=key:p.player.play(key,.08)
			p.player.advance(dt)
			poses[key]=p.player.has_animation(key)
			cop.advance(dt)
			sk.advance(dt)
			await process_frame
			var now:float=service.throw_time()
			if now>=Toss.LAND and now<Toss.LEAVE:
				sip=maxf(sip,rig._opening)
				ribbons=maxf(ribbons,rig._angle.length())
			if now>=.46 and now<.63:
				var center:=(wrist+right)*.5
				gap=minf(gap,Vector2(center.x-p.position.x,center.z-p.position.z).length())
				low=minf(low,center.y)
			if now>=.68 and now<.82:up=maxf(up,(wrist.y+right.y)*.5)
			if p.position.distance_to(service._seat())<.001 and now<Toss.LEAVE:
				seat_ticks+=1
				compression=maxf(compression,rest.y-p.global_position.y)
			if service.dialogue.text=="Time's up!" and now>=Toss.LEAVE:released=true
			delta=maxf(delta,previous.distance_to(p.position))
			previous=p.position
			high=maxf(high,p.position.y)
			service._physics_process(dt)
		print("P",pl.slot," width=",p.col.shape.size.x," frames=",frames," seated=",seat_ticks," paw gap=",gap," lift=",up-low," biggest step=",delta)
		check(sip>.3 and rig._opening<.015,"draft drinks and closes jaw")
		check(ribbons>.002 and ribbons<=.251,"draft ribbon response is bounded")
		check(compression>.04 and compression<.08 and rest.is_equal_approx(service._seat()),"board catches rider and springs back")
		check(abs(frames-228)<=1 and abs(seat_ticks-120)<=1,"two seconds aboard independent of travel")
		check(gap<.26 and up-low>.27 and is_finite(up-low),"scoop contact and upward follow-through")
		check(poses.size()==5 and not poses.values().has(false),"all five imported reaction poses")
		check(high>service._seat().y+.3 and delta<.19,"continuous arc clears deck")
		check(released and not p.has_meta(Toss.POSE) and not p.has_meta(service.META) and not p.frozen,"release and cleanup")
		check(p.position.distance_to(start)<.10 and not other.frozen,"returns only the rider")
		check(game.gold_for(pl.slot)==cash-1 and game.gold_for(3-pl.slot)==other_gold,"one personal debit")
		service._physics_process(.7)
		check(not p.frozen and game.gold_for(pl.slot)==cash-1,"no replay")
	# Enclose the destination. All curves must reject before charging.
	var wall:StaticBody3D=site._solid(site.to_local(service._seat())+Vector3.UP*.4,Vector3.ONE,"TestBlock")
	second.velocity=Vector3.DOWN*8.
	second.move_and_slide()
	await physics_frame
	await physics_frame
	var balance:int=game.gold_for(2)
	second.order()
	service._physics_process(.017)
	check(second.is_on_floor() and service.dialogue.text.contains("clear") and not second.frozen and game.gold_for(2)==balance,"blocked route costs nothing")
	wall.free()
	await physics_frame
	await physics_frame
	second.order()
	service._physics_process(.7)
	service._physics_process(.89)
	check(second.frozen and second.has_meta(Toss.POSE),"mid-flight teardown setup")
	service.free()
	check(not second.frozen and not second.has_meta(Toss.POSE) and not second.has_meta(&"two_spoons_custody"),"mid-flight teardown")
	second.position=Vector3.ZERO
	first.position=Vector3.ZERO
	site._process(.5)
	check(draft.get_child_count()==0 and officer.get_child_count()==0,"release distant actor leases")
	print("TWO SPOONS TOSS ",passed," passed, ",failed," failed")
	quit(0 if failed==0 and passed>=37 else 1)
