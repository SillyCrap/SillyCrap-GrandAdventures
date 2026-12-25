extends SceneTree
# Isolated spatial-equivalence/performance fixture. Calls the actual new
# helper and uses verbatim old broad-phase expression. No world or graphics
# downgrade, no physics/tread/snow setting changes.
const LIFE := preload("res://scripts/land/life.gd")
class Ground extends RefCounted:
	var rect: Rect2
	func box() -> Rect2: return rect
class Land extends RefCounted:
	var g: Ground
	var rivers: Array = []
	var lakes: Array = []
class Thing extends Node3D:
	var land: Land
class Actor extends CharacterBody3D:
	var body_h := 1.35
var checks := 0
var failures := 0
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error("FAIL: "+message)
func old_near(where:Vector3,things:Array)->bool:
	var near:=false
	for t in things: near = near or t.land.g.box().grow(2.0).has_point(Vector2(t.to_local(where).x, t.to_local(where).z))
	return near
func brute(things:Array,points:PackedVector3Array)->int:
	var tally:=0
	for at in points:
		if old_near(at,things):tally+=1
	return tally
func cached(things:Array,points:PackedVector3Array)->int:
	var tally:=0
	var entries:=LIFE._proximity_snapshot(things)
	for at in points:
		if LIFE._near_land(at,entries):tally+=1
	return tally
func compare(things:Array,points:PackedVector3Array)->int:
	var snapshot:=LIFE._proximity_snapshot(things)
	var different:=0
	for point in points:
		if old_near(point,things)!=LIFE._near_land(point,snapshot):
			different+=1
	return different
func _initialize()->void: call_deferred("_run")
func make_thing(parent:Node3D,trans:Transform3D,rect:Rect2)->Thing:
	var t:=Thing.new()
	t.land=Land.new()
	t.land.g=Ground.new()
	t.land.g.rect=rect
	parent.add_child(t)
	t.transform=trans
	return t
func _run()->void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var rng:=RandomNumberGenerator.new()
	rng.seed=197510
	var things:Array=[]
	for i in 24:
		# A varied mix of small/large and overlapping land patches. Test
		# non-uniform scaled and rotated parents as well as plain ones.
		var axis:=Basis.from_euler(Vector3(rng.randf_range(-.12,.12),rng.randf_range(-PI,PI),rng.randf_range(-.18,.18)))
		axis=axis.scaled(Vector3(rng.randf_range(.7,1.6),rng.randf_range(.8,1.3),rng.randf_range(.7,1.4)))
		var base:=Transform3D(axis,Vector3(float(i%6)*65.0,0.0,float(i/6)*90.0))
		var t:=make_thing(scene,base,Rect2(-21.5,-29.5,43.0,59.0))
		things.append(t)
	var points:=PackedVector3Array()
	for i in 10000:
		points.append(Vector3(rng.randf_range(-100,460),rng.randf_range(-15,30),rng.randf_range(-100,470)))
	# Include exact boundary/corner positions under identity and transformed land.
	var ident:=make_thing(scene,Transform3D.IDENTITY,Rect2(-500,-500,25,35))
	things.append(ident)
	for local in [Vector3(-502,0,-502),Vector3(-477,0,-467),Vector3(-473,0,-463),Vector3(-474,0,-467),Vector3(-500,300,-500),Vector3(-502.001,0,-500)]:
		points.append(local)
	for t in things:
		for local in [Vector3(-23.5,0,-31.5),Vector3(23.5,0,31.5),Vector3(0,0,0),Vector3(0,15,31.5),Vector3(23.49,0,31.49),Vector3(23.51,0,31.51)]:
			points.append(t.to_global(local))
	check(compare(things,points)==0,"All random/transformed/exact-boundary probes agree")
	check(compare([],points)==0,"Empty region set never hits")
		# Simulate a moving/reparented/added patch between physics ticks.
	things[4].position+=Vector3(40,3,20)
	things[8].rotation.y+=.72
	things[9].scale*=Vector3(.8,1.2,1.4)
	var nested:=Node3D.new()
	scene.add_child(nested); nested.transform=Transform3D(Basis(Vector3.UP,.4),Vector3(68,0,-48))
	things[3].reparent(nested,false)
	things.remove_at(11)
	things.append(make_thing(scene,Transform3D(Basis.IDENTITY,Vector3(445,0,455)),Rect2(-20,-20,40,40)))
	check(compare(things,points)==0,"Fresh snapshots after patch moves, rotation, scale, reparent, removal and addition agree")
	var old_count:=brute(things,points)
	check(cached(things,points)==old_count,"Full batch tally identical")
	# Native integration: actual LandLife physics tick consumes the new helper.
	# Use a ground-bound region with no river/lake; airborne fixture actors
	# cannot generate footprints or collision/particle effects while testing.
	for t in things: t.add_to_group("land_things")
	var life:=LIFE.new()
	root.add_child(life)
	life.set_physics_process(false)
	var close:=Actor.new()
	var far:=Actor.new()
	var hidden:=Actor.new()
	for a in [close,far,hidden]:
		scene.add_child(a)
		a.add_to_group("folk")
		a.set_meta(&"underfoot", .81)
	close.position=things[0].to_global(Vector3(0,0,0))
	far.position=Vector3(-5000,.1,-5000)
	hidden.position=far.position
	hidden.visible=false
	life._physics_process(1.0/60.0)
	check(close.has_meta(&"underfoot") and close.get_meta(&"underfoot")==.81,"Nearby airborne actor keeps existing underfoot state")
	check(not far.has_meta(&"underfoot") and hidden.has_meta(&"underfoot"),"Far visible actor clears underfoot; hidden actor untouched")
	var want:=Vector4(close.global_position.x,close.global_position.y+close.body_h*.35,close.global_position.z,close.body_h*.40)
	check(life.movers[0].is_equal_approx(want) and life.movers[1]==Vector4.ZERO,"Actual shader mover records preserve actor priority and geometry")
	check(life.steps.has(close) and not life.steps.has(far) and not life.steps.has(hidden),"Actual tread dispatch still exactly scoped to nearby visible actor")
	life.queue_free()
	close.queue_free();far.queue_free();hidden.queue_free()
	# Native benchmark: no sleeps, same branch outcomes. 230 positions stand
	# for up to five seats plus ~225 folk, not a claim of actual frame or FPS.
	var actors:=PackedVector3Array()
	for i in 230:
		actors.append(points[i])
	for _i in 20:
		brute(things,actors)
		cached(things,actors)
	var old_us:Array[int]=[]
	var new_us:Array[int]=[]
	var old_total:=0
	var new_total:=0
	const FRAMES:=240
	for pass_i in 7:
		var start:=Time.get_ticks_usec()
		if pass_i%2==0:
			for _j in FRAMES:old_total+=brute(things,actors)
			old_us.append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec()
			for _j in FRAMES:new_total+=cached(things,actors)
			new_us.append(Time.get_ticks_usec()-start)
		else:
			for _j in FRAMES:new_total+=cached(things,actors)
			new_us.append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec()
			for _j in FRAMES:old_total+=brute(things,actors)
			old_us.append(Time.get_ticks_usec()-start)
	old_us.sort();new_us.sort()
	check(old_total==new_total,"All measured frame batches exact hit tally")
	var median_old:float=float(old_us[3])/FRAMES
	var median_new:float=float(new_us[3])/FRAMES
	print("LandLife near-region broadphase native: %d/%d correctness checks. %d probes, %d actors, %d regions, %d x %d benchmark ticks."%[checks-failures,checks,points.size(),actors.size(),things.size(),7,FRAMES])
	print("Median old %.3f ms / tick, cached %.3f ms / tick, %.2fx speedup; exact hit count %d."%[median_old/1000.0,median_new/1000.0,median_old/maxf(1.0,median_new),old_total])
	quit(1 if failures else 0)
