extends SceneTree
## Both public approaches and both secret room thresholds, with native feet.
var game
var bad:=false
func _initialize()->void:call_deferred("run")
func quiet(n:Node)->void:
	n.set_process(false)
	n.set_physics_process(false)
	for c in n.get_children():quiet(c)

func run()->void:
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 1000:
		if game.pause!=null and game.is_processing():break
		await process_frame
	if game.pause==null:quit(1);return
	game.start(1,0)
	for i in 12:await physics_frame
	var route=game.level.get_node("GoldenHoneyRoute")
	quiet(game)
	var cliff=route.mine.line_hub.cliff
	var c_side:Vector3=cliff.outer[0]
	var c_base:Vector3=cliff.lower_board
	var g_face:Vector3=route.gloom.facing
	var g_side:=g_face.cross(Vector3.UP)
	var g_base:Vector3=route.gloom.arrive+g_face*14.
	var starts:=[c_base+c_side*1.1,g_base+g_side*1.15+Vector3.UP*.84]
	var tips:=[c_base+c_side*6.,g_base+g_side*3.60+Vector3.UP*.53]
	var rooms:=[Vector3(264,-216,-175.9),Vector3(301.8,-195.25,-333.65)]
	var corners:=[Vector3(264,-216,-174.64),Vector3(304.8,-194.5,-338.9)]
	for i in 2:
		var p=game.player(i+1).pet
		p.set_physics_process(true)
		var line=route.secret_lines[i]
		for end in 2:
			var from:Vector3=starts[i] if end==0 else rooms[i]
			var mid:Vector3=tips[i] if end==0 else corners[i]
			var to:Vector3=line.get_meta("boarding_a" if end==0 else "boarding_b")
			# Park carts away from the tested station so arcade auto-boarding
			# cannot interfere with the accessibility check.
			var cart=line.get_meta("wagon")
			var move_distance:float=cart._len if end==0 else 0.
			cart._distance=move_distance
			cart._pose(0.)
			p.global_position=from+Vector3.UP*.13
			p.velocity=Vector3.ZERO
			p.forced={"move":Vector3.ZERO}
			for t in 15:await physics_frame
			var first_ok:=await walk(p,mid)
			if not first_ok or not await walk(p,to):
				bad=true
				printerr("SECRET PLATFORM FAIL branch ",i," end ",end," at ",p.global_position," target ",mid if not first_ok else to)
				print("SECRET STATUS ",p.velocity," airborne ",not p.is_on_floor()," frozen ",p.frozen," fainted ",p.fainted," ragdoll ",p.rig.ragdolling," input ",p.forced)
				for j in p.get_slide_collision_count():
					var hit=p.get_slide_collision(j)
					print("SECRET CONTACT ",hit.get_collider().get_path()," at ",hit.get_position()," normal ",hit.get_normal())
			else:print("SECRET PLATFORM walk ",i," ",end," grounded ",p.is_on_floor())
		p.set_physics_process(false)
	if not bad:print("SECRET PLATFORM PASS: both world-to-platform and room-to-platform links")
	quit(1 if bad else 0)

func walk(p,target:Vector3)->bool:
	for i in 175:
		var delta:Vector3=(target-p.global_position).slide(Vector3.UP)
		if delta.length()<.26:
			p.forced={"move":Vector3.ZERO}
			return p.is_on_floor() and absf(p.global_position.y-target.y)<.56
		p.forced={"move":(delta*1.2).limit_length(.68)}
		await physics_frame
	return false
