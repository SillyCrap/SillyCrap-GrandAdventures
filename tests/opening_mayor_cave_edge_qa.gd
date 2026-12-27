extends SceneTree
class Scene extends Node3D:
	var folk
	var players:Array=[]
	var level
	var guest:=false
	var net
func _initialize():run.call_deferred()
func run():
	var m:=Scene.new();root.add_child(m)
	load("res://tests/opening_cinematics_source_cave.gd").install(m,false)
	var f=load("res://scripts/folk.gd").new()
	m.folk=f
	var a=f._add_jade_mayor(Vector3(-123,0,-99.4))
	f.remove_child(a);m.add_child(a);a.set_process(false);a.set_physics_process(false)
	var cast=load("res://scripts/opening_story_cast.gd").new();cast.main=m;m.add_child(cast);cast.set_physics_process(false)
	await physics_frame
	a.global_position=Vector3(-181.8115,-49.0262,-174.4938);a.home=a.global_position;a.velocity=Vector3.ZERO
	var support:Vector3=cast._local_support(a,a.global_position)
	var central:Vector3=cast._floor(a,a.global_position,false)
	print("CAVE EDGE central=",central," adjacent actual=",support)
	if central.is_finite() or not support.is_finite():quit(1);return
	# Opposed footprint support cannot be supplied by one isolated side.
	# Real baked rock has irregular floor edges near this exact descent.
	var one_side:=0
	var unsafe_accepted:=0
	var radius:=float(a.height)*.23
	for x in range(81):
		for z in range(41):
			var at:=Vector3(-186.+x*.1,-49.1,-176.+z*.1)
			if cast._floor(a,at,false).is_finite():continue
			var pairs:=0;var singles:=0
			for axis in [Vector3.RIGHT,Vector3.FORWARD]:
				var left:Vector3=cast._floor(a,at+axis*radius,false)
				var right:Vector3=cast._floor(a,at-axis*radius,false)
				if left.is_finite() and right.is_finite():pairs+=1
				elif left.is_finite() or right.is_finite():singles+=1
			if pairs==0 and singles>0:
				one_side+=1
				if cast._local_support(a,at).is_finite():unsafe_accepted+=1
	print("CAVE EDGE SAFE single-side-only rejection ",one_side," accepted=",unsafe_accepted)
	if one_side<1 or unsafe_accepted>0:quit(1);return
	var path:Array=[Vector3(-181.6,-49.45,-176.5),Vector3(-179.5,-49.45,-181.7)]
	cast._add_job(a,path,0,false)
	a.set_physics_process(true)
	var start:Vector3=a.global_position
	var prior:Vector3=start
	var max_step:=0.
	for i in 720:
		cast._step_job(cast._jobs[a.get_instance_id()],null,1./60.)
		await physics_frame
		max_step=maxf(max_step,a.global_position.distance_to(prior));prior=a.global_position
		if cast._jobs[a.get_instance_id()].done:break
	var good:bool=cast._jobs[a.get_instance_id()].done and a.global_position.distance_to(path[-1])<1.65 and max_step<.25
	print("CAVE EDGE WALK ",good," pos=",a.global_position," max_step=",max_step," job=",cast._jobs)
	a.set_physics_process(false);m.queue_free();f.free();await process_frame
	quit(0 if good else 1)
