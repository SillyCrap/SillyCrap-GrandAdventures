extends SceneTree
const ACTOR := preload("res://scripts/snow_enemy.gd")
const FX := preload("res://scripts/dimension_anime_fx.gd")
class Controller extends Node3D:
	var playing := true
	var player: Node3D
	var strikes := 0
	func _playing()->bool:return playing
	func _ground(at:Vector3,_rise:float,_walk:bool)->Dictionary:return {"position":Vector3(at.x,0.,at.z)}
	func closest_target(_zone:String,_at:Vector3)->Node3D:return player
	func safe_movement(_actor:Node3D,_aim:Vector3)->bool:return true
	func accept_enemy_strike(_actor:Node3D,_target:Node3D,_dir:Vector3,_force:float)->bool:
		strikes+=1
		return true
var ok:=0
var bad:=0
func check(v:bool,n:String):
	if v:ok+=1
	else:bad+=1;push_error(n)
func _initialize():run.call_deferred()
func exercise(c:Controller,commander:bool,at:Vector3)->Node3D:
	var a=ACTOR.new().build(c,"snow_east_approach",at,commander,1)
	var fx=a.dimensional_fx
	check(fx!=null and fx.phase=="buried" and not fx.active,"build starts buried before tree")
	check(fx.anchors.all(func(v):return not v.visible),"all bone anchored visuals initially hidden")
	check(a.collision_layer==0 and a.life==(3 if commander else 2),"original actor life and emergence collision unchanged")
	c.add_child(a);a.set_physics_process(false);fx.set_process(false)
	check(FX.install(a.mesh_root,commander)==fx,"no duplicate FX install")
	var previous:=0
	var seen_hidden:=false
	var seen_partial:=false
	var seen_any:=false
	var bad_visibility:=false
	var duration:float=a.emerge_duration
	var elapsed:=0.0
	while a.emerge_left>0.:
		a._physics_process(.05)
		fx.advance(.05)
		elapsed+=.05
		if a.emerge_left<=0.:break
		var visible:=0
		for anchor in fx.anchors:
			var plane=anchor.get_node("AnatomicalInkPlane")
			if anchor.visible:
				visible+=1
				if plane.global_position.y < a.global_position.y+.034:bad_visibility=true
		if visible==0:seen_hidden=true
		if visible>0 and visible<fx.anchors.size():seen_partial=true
		if visible>0:seen_any=true
		previous=visible
	check(seen_hidden,"actual embedded emergence hidden while buried")
	check(seen_partial and seen_any,"actual source rise reveals individual fitted effects")
	check(not bad_visibility,"no effect plane origin below snow emerges incorrectly")
	check(fx.phase=="idle" and fx.anchors.all(func(v):return v.visible),"all anchors visible only on completed rise")
	check(a.collision_layer==1 and absf(elapsed-duration)<.06,"original emerge timing and collision preserved")
	print("FX_ACTOR_EMERGE commander=",commander," seconds=",duration," partial=",seen_partial," below_hidden=",seen_hidden)
	c.player.global_position=a.global_position+Vector3(0,0,.72)
	a.clock=a.ready_at+.01
	a._physics_process(.016)
	check(a.windup_until>a.clock and fx.phase=="attack","actual target-driven attack windup sets local FX")
	var before:float=fx.pulse_age
	fx.advance(.2)
	a._play("attack");check(fx.pulse_age>before,"repeated attack clip does not restart pulse")
	var strike_before:=c.strikes
	a.clock=a.windup_until-.016
	a._physics_process(.017)
	check(c.strikes==strike_before+1 and absf(fx.pulse_strength-.65)<.001,"accepted actual single strike pulses visual without extra attack")
	a._play("idle")
	check(fx.phase=="idle","ordinary cooldown returns idle visual")
	var life:int=a.life
	check(a.take_ram(c.player,Vector3.FORWARD,1) and a.life==life-1 and fx.phase=="impact","accepted actual ram reduces original life and triggers impact")
	check(not a.take_ram(c.player,Vector3.FORWARD,1) and a.life==life-1,"duplicate gesture rejected unchanged")
	for hit in range(2,life+1):a.take_ram(c.player,Vector3.FORWARD,hit)
	check(a.life==0 and fx.phase=="defeat" and not fx.active and fx.anchors.all(func(v):return not v.visible),"defeat hides actor-local FX immediately")
	return a
func run():
	var c:=Controller.new();root.add_child(c)
	var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(100,1,100);col.shape=box;floor.add_child(col);floor.position.y=-.5;c.add_child(floor)
	c.player=Node3D.new();c.add_child(c.player)
	await physics_frame
	var eye:=exercise(c,false,Vector3(-2,0,0))
	var general:=exercise(c,true,Vector3(2,0,0))
	var eye_fx=eye.dimensional_fx
	var general_fx=general.dimensional_fx
	var eye_mount=eye_fx.anchors[0]
	var general_mount=general_fx.anchors[0]
	eye.hide()
	check(not eye_mount.is_visible_in_tree() and is_instance_valid(general_mount),"actor hide/reset only its own FX visible state")
	eye.queue_free()
	await process_frame
	await process_frame
	check(not is_instance_valid(eye_fx) and not is_instance_valid(eye_mount) and is_instance_valid(general_fx),"partial reset no leaked bone attachments")
	c.playing=false
	general._physics_process(.016)
	await process_frame
	await process_frame
	check(not is_instance_valid(general_fx) and not is_instance_valid(general_mount),"host/local-only cleanup retires actor and all FX")
	print("DIMENSION_ACTOR_HOOK QA ",ok," PASS / ",bad," FAIL")
	quit(0 if bad==0 else 1)
