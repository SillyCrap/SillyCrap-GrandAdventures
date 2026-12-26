extends SceneTree
## Actual production mine and Cliffworks shuttle. No mid-route teleports;
## a level deck carries the real character on its native moving collider.
class Stage extends Node3D:
	var high
var fails:=0
var checks:=0
func _initialize():
	create_timer(240.).timeout.connect(quit.bind(2))
	call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:fails+=1
	print("APERTURE RIDE ", "PASS " if ok else "FAIL ",what)
func quiet(n:Node)->void:
	n.set_process(false);n.set_physics_process(false)
	for c in n.get_children():quiet(c)
func run():
	var stage:=Stage.new();root.add_child(stage)
	var high=load("res://scripts/high_mountain.gd").new()
	stage.high=high;stage.add_child(high)
	var rock=load(OS.get_cmdline_user_args()[0])
	rock.ours();rock.press(load("res://scripts/world/mountain_rock.gd").bee_lantis())
	high.rock=rock;high.fine=rock.h;high.fine_x=roundi((high.X0-rock.from.x)/rock.step);high.fine_z=roundi((high.Z0-rock.from.y)/rock.step)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:high.heights[j*high.w+i]=rock.h[(high.fine_z+j*2)*rock.w+high.fine_x+i*2]
	var mine=load("res://scripts/jade_mine.gd").new().build(stage);stage.add_child(mine)
	await process_frame
	var plan=load("res://scripts/jade_secret_plan.gd")
	var track=load("res://scripts/jade_long_line.gd").new().build(plan.WEST,Color.GOLD,0,false,true);mine.line_hub.add_child(track);mine.line_hub._shuttle(track.track,mine.line_hub.shuttles.size())
	var route_index:=int(OS.get_cmdline_user_args()[1]);var cart=mine.line_hub.shuttles[route_index]
	check(cart._level_deck and cart._len>200.,"actual %d route %.2fm"%[route_index,cart._len])
	var landbody:=StaticBody3D.new()
	landbody.name="ActualHighCells"
	high.add_child(landbody)
	var extract=load("res://scripts/land/collision_faces.gd")
	var added:=0
	for pair in rock.cells:
		var bounds:AABB=pair[0].get_aabb().grow(4.)
		if not Array(cart._path).any(func(at):return bounds.has_point(at)):continue
		var shape:=ConcavePolygonShape3D.new()
		shape.set_faces(extract.extract(pair[0]));shape.backface_collision=true
		var cs:=CollisionShape3D.new();cs.shape=shape;landbody.add_child(cs);added+=1
	var mouth_shape:=ConcavePolygonShape3D.new()
	mouth_shape.set_faces(extract.extract(rock.notes.mouths));mouth_shape.backface_collision=true
	var mouth_cs:=CollisionShape3D.new();mouth_cs.shape=mouth_shape;landbody.add_child(mouth_cs)
	print("APERTURE RIDE actual terrain collision cells ",added)
	quiet(stage);cart.set_physics_process(true)
	var p=load("res://scripts/pet.gd").new()
	var def=load("res://scripts/characters.gd").STARTERS.filter(func(d):return d.name=="Stiffles")[0]
	p.setup(def,"p1_");stage.add_child(p);p.controlled=true;p.frozen=false;p.forced={"move":Vector3.ZERO}
	p.revive(cart._cart.global_position+Vector3.UP*.81);p.global_position=cart._cart.global_position+Vector3.UP*.81;p.velocity=Vector3.ZERO
	var max_lift:=0.
	var max_wheel_error:=0.
	var max_offset:=0.
	var completed:=false
	var rides:=0
	for tick in 14000:
		await physics_frame
		if cart.trips!=rides:
			print("APERTURE RIDE trip ",cart.trips," tick ",tick," rider ",p.global_position)
			rides=cart.trips
		var at:Vector3=cart._sample(cart._distance)
		var tangent:Vector3=(cart._sample(minf(cart._len,cart._distance+.44))-cart._sample(maxf(0.,cart._distance-.44))).normalized()
		var lift:float=cart.clearance_lift(cart._distance,at,tangent)
		max_lift=maxf(max_lift,lift)
		for wheel in cart._wheels:
			var rail:Vector3=cart._sample(clampf(cart._distance+wheel.position.z/maxf(.45,tangent.slide(Vector3.UP).length()),0.,cart._len))
			var expected:=rail.y+.31
			max_wheel_error=maxf(max_wheel_error,absf(wheel.global_position.y-expected))
		# Real current platform coordinates; allow ordinary settling like existing route QA.
		var seat:Vector3=cart._cart.to_local(p.global_position)
		max_offset=maxf(max_offset,Vector2(seat.x,seat.z).length())
		if tick>12 and (absf(seat.x)>1.15 or absf(seat.z)>1.9 or absf(seat.y-.68)>.65 or p.fainted):
			print("LOST RIDER ",tick," at ",cart._distance," seat ",seat," lift ",lift)
			break
		if cart.trips==1 and cart._locked_at_arrival:
			cart._locked_at_arrival=false
		if cart.trips==2:
			completed=true;break
	check(completed,"physical Stiffles rode full round-trip without teleport or loss")
	check(max_offset<1.95,"rider maximum horizontal basin drift %.3fm"%max_offset)
	check(cart._cart.global_basis.y.dot(Vector3.UP)>.9999,"wagon floor remains horizontal")
	print("APERTURE RIDE RIDE QA ",checks-fails,"/",checks)
	stage.queue_free();await process_frame;quit(1 if fails else 0)
