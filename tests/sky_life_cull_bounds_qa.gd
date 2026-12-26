extends SceneTree
const SKY:=preload("res://scripts/sky_life.gd")
const REF:=preload("res://tests/sky_life_cull_reference.gd")
const OLD_BOX:=AABB(Vector3(-400,-50,-400),Vector3(800,200,800))
class WindFixture extends Node:
	var stress_wind:=Vector3(3.8,0,-2.1)
	var gust:=0.0
	func at(_p:Vector3)->Vector3:return stress_wind
	func strength()->float:return stress_wind.length()
var count:=0
var failures:=0
func check(ok:bool,message:String)->void:
	count+=1
	if not ok:
		failures+=1
		push_error("FAIL: "+message)
func _initialize()->void:call_deferred("_run")
func encloses(box:AABB,p:Vector3)->bool:
	# Native AABB.has_point includes min but not max on some axes; shader
	# sweep is conservative by .1m and slack 12m, so no tolerance needed.
	return box.has_point(p)
func meshes_inside(sky:Node)->bool:
	var i:=0
	var bird_arrays: Array = sky.penguins.multimesh.mesh.surface_get_arrays(0)
	var bird_verts:PackedVector3Array=bird_arrays[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=bird_arrays[Mesh.ARRAY_TEX_UV]
	var box:AABB=sky.penguins.custom_aabb
	for f in sky.flocks:
		var lead:Vector3=sky._loop(f,f.a)
		var ahead:Vector3=sky._loop(f,f.a+signf(f.speed)*.02)
		var fwd:Vector3=(ahead-lead).normalized()
		var basis:=Basis.looking_at(fwd,Vector3.UP).rotated(fwd,-signf(f.speed)*.25)
		for _row in f.n:
			var scale_:=0.0 if i==sky.out_k else 2.2
			var xf:=Transform3D(basis.scaled(Vector3.ONE*scale_),sky.birds[i])
			for j in bird_verts.size():
				for sign_ in [-1.0,1.0]:
					var v: Vector3 = bird_verts[j]+Vector3.UP*uv[j].x*.5*sign_
					if not encloses(box,xf*v): return false
			i+=1
	var lamp_arrays: Array = sky.lanterns.multimesh.mesh.surface_get_arrays(0)
	var lamp_verts:PackedVector3Array=lamp_arrays[Mesh.ARRAY_VERTEX]
	box=sky.lanterns.custom_aabb
	for l:Dictionary in sky.lights:
		var sway:=Vector3(sin(sky.t*.9+l.phase)*.35,0,cos(sky.t*.7+l.phase)*.35)
		var xf:=Transform3D(Basis(Vector3(0,0,1),sin(sky.t+l.phase)*.08).scaled(Vector3.ONE*1.6),l.pos+sway)
		for v in lamp_verts:
			if not encloses(box,xf*v): return false
	return true
func box_can_be_visible(cam:Camera3D,box:AABB)->bool:
	# Native Camera3D frustum planes; a conservative all-corners rejection.
	for plane:Plane in cam.get_frustum():
		var outside:=true
		for n in 8:
			if not plane.is_point_over(box.get_endpoint(n)):
				outside=false
				break
		if outside:return false
	return true
func _run()->void:
	var live_wind:=root.get_node_or_null("Wind")
	if is_instance_valid(live_wind):live_wind.name="OriginalWindForQA"
	var wind:=WindFixture.new();wind.name="Wind";root.add_child(wind)
	check(root.get_node("Wind")==wind,"both source and reference actually sample deterministic stress wind")
	var old:=REF.new().build()
	var new:=SKY.new().build()
	root.add_child(old);root.add_child(new)
	old.set_process(false);new.set_process(false)
	old.next_straggle=1000000;new.next_straggle=1000000
	check(old.birds==new.birds and old.lights==new.lights and old.flocks==new.flocks,"Build seeded formations and lanterns unchanged")
	check(meshes_inside(new),"Initial exact mesh vertices and shader extremes enclosed")
	var bird_initial:float=new.penguins.custom_aabb.get_volume()
	var lamp_initial:float=new.lanterns.custom_aabb.get_volume()
	check(bird_initial<OLD_BOX.get_volume() and lamp_initial<OLD_BOX.get_volume(),"Initial authored batch bounds are materially tighter")
	var states_ok:=true
	var vertices_ok:=true
	var drift_outside_old:=false
	for i in 360:
		var dt:=.023+float(i%11)*.055
		# Deliberately push the lanterns across far corners with varying,
		# deterministic wind (including a stress case beyond old bounds).
		wind.stress_wind=Vector3(3.0+sin(i*.018)*5.0,0,-1.7)
		if i>150:wind.stress_wind=Vector3(40.0,0,8.0)
		if i==11:old.out_k=7;new.out_k=7
		if i==44:old.out_k=-1;new.out_k=-1
		old._step(dt);new._step(dt)
		states_ok=states_ok and old.birds==new.birds and old.lights==new.lights and old.flocks==new.flocks and old.released==new.released and old.t==new.t
		if i%8==0 or i==359:vertices_ok=vertices_ok and meshes_inside(new)
		for lamp:Dictionary in new.lights:
			drift_outside_old=drift_outside_old or not OLD_BOX.has_point(lamp.pos)
	check(states_ok,"All 360 native ticks preserve seeded movement, release order, and out slot")
	check(vertices_ok,"All sampled explicit mesh and shader-deformed vertices enclosed")
	check(new.released==old.released and new.released>60,"Actual lantern relaunch sequence preserved")
	check(drift_outside_old,"Stress wind reaches beyond the legacy bound without losing mesh enclosure")
	check(new.bounds_refreshes<360*2/3,"Slack avoids refreshing two boxes every tick")
	# Engine camera planes across authored-like positions. This counts only
	# conservative broad-phase eligibility, not measured rendered draw calls.
	var camera:=Camera3D.new();root.add_child(camera);camera.far=500.0;camera.fov=70.0
	camera.position=Vector3(0,20,0);camera.look_at(Vector3(0,20,-10))
	check(camera.is_position_in_frustum(Vector3(0,20,-10)) and box_can_be_visible(camera,AABB(Vector3(-1,19,-11),Vector3(2,2,2))),"Native camera plane sign verified")
	check(not box_can_be_visible(camera,AABB(Vector3(-1,19,10),Vector3(2,2,2))),"Native frustum rejects behind camera")
	# Recreate the first scenic setup for representative camera view sampling.
	var scenic:=SKY.new().build();root.add_child(scenic);scenic.set_process(false)
	var old_count:=0;var new_count:=0;var removed:=0;var views:=0
	for px in [-240,-100,0,120,250]:
		for pz in [-350,-160,0,180,350]:
			camera.position=Vector3(px,40,pz)
			for face in 8:
				var dir:=Vector3(sin(TAU*face/8.0),-.10,cos(TAU*face/8.0))
				camera.look_at(camera.position+dir)
				views+=1
				for b in [scenic.penguins.custom_aabb,scenic.lanterns.custom_aabb]:
					var old_vis:=box_can_be_visible(camera,OLD_BOX)
					var new_vis:=box_can_be_visible(camera,b)
					old_count+=1 if old_vis else 0
					new_count+=1 if new_vis else 0
					if old_vis and not new_vis:removed+=1
	check(removed>0 and new_count<old_count,"Tighter real camera eligibility removes empty-view batch candidates")
	print("SkyLife native cull-bound QA %d/%d; 360 deterministic ticks, %d AABB updates (720 possible)."%[count-failures,count,new.bounds_refreshes])
	print("Initial bird AABB %.1f%% of original, lantern AABB %.1f%%. Conservative camera candidates %d -> %d over %d views, %d removed; no rendered-FPS claim."%[100*bird_initial/OLD_BOX.get_volume(),100*lamp_initial/OLD_BOX.get_volume(),old_count,new_count,views,removed])
	# CPU headless cost check including the actual SkyLife _step functions.
	# Dummy renderer timings are not graphical frame/FPS measurements.
	wind.stress_wind=Vector3(3.8,0,-2.1)
	var old_us:Array[int]=[];var new_us:Array[int]=[]
	for pass_i in 5:
		var start:=Time.get_ticks_usec()
		if pass_i%2==0:
			for _j in 240:old._step(1.0/60.0)
			old_us.append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec()
			for _j in 240:new._step(1.0/60.0)
			new_us.append(Time.get_ticks_usec()-start)
		else:
			for _j in 240:new._step(1.0/60.0)
			new_us.append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec()
			for _j in 240:old._step(1.0/60.0)
			old_us.append(Time.get_ticks_usec()-start)
	old_us.sort();new_us.sort()
	print("Headless _step median %.3f ms old, %.3f ms new per tick."%[old_us[2]/240000.0,new_us[2]/240000.0])
	quit(1 if failures else 0)
