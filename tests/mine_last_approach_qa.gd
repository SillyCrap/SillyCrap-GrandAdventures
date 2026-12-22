extends SceneTree
## Actual terrain carve, Falls tunnel/cart, Cliffworks footway, mine entrance
## and production Pet bodies, without launching a second complete Main.
var failures:=0

func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print("MINE APPROACH ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func quiet(n:Node)->void:
	n.set_process(false);n.set_physics_process(false)
	for c in n.get_children():quiet(c)

func ground(high,heights:PackedFloat32Array)->void:
	var body:=StaticBody3D.new();body.name="Ground"
	var shape:=HeightMapShape3D.new();shape.map_width=high.w;shape.map_depth=high.d;shape.map_data=heights
	var cs:=CollisionShape3D.new();cs.shape=shape;cs.scale=Vector3(high.STEP,1,high.STEP)
	body.position=Vector3((high.X0+high.X1)*.5,0.,(high.Z0+high.Z1)*.5)
	body.add_child(cs);high.add_child(body)

func walk(p,pts:PackedVector3Array,word:String,place:=true)->bool:
	if place:
		p.revive(pts[0]+Vector3.UP*.14)
		p.forced={"move":Vector3.ZERO}
		for i in 10:await physics_frame
	for goal in pts:
		var reached:=false
		for t in 260:
			var d:Vector3=(goal-p.global_position).slide(Vector3.UP)
			if d.length()<.32 and absf(p.global_position.y-goal.y)<.95:
				reached=true
				break
			if p.fainted:break
			p.forced={"move":d.normalized()*.8}
			await physics_frame
		if not reached:
			print("STALL ",word," at ",p.global_position," toward ",goal," grounded=",p.is_on_floor()," velocity=",p.velocity)
			for j in p.get_slide_collision_count():
				var hit=p.get_slide_collision(j)
				print("CONTACT ",hit.get_collider().get_path()," normal=",hit.get_normal())
			check(false,word);return false
	p.forced={"move":Vector3.ZERO}
	check(true,word);return true

func run()->void:
	var high_script=load("res://scripts/high_mountain.gd")
	var bores=load("res://scripts/jade_bores.gd")
	var high=high_script.new()
	root.add_child(high)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:
			high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
	var surface:Array=high._mesh()
	var cut:PackedFloat32Array=bores.carve(high,surface)
	ground(high,cut)
	var rail=load("res://scripts/high_lake_rail_crossing.gd").new().build(high)
	root.add_child(rail)
	quiet(rail)
	var cliff=load("res://scripts/jade_cliff_line.gd").new().build(high)
	root.add_child(cliff)
	quiet(cliff)
	# Real descent floor and actual public sheltered mouth.
	var bore=load("res://scripts/jade_long_line.gd").new().build(bores.DESCENT,Color("#6af4bf"),3)
	root.add_child(bore)
	var level:=Node3D.new()
	level.set_script(_stub())
	level.high=high
	root.add_child(level)
	var mine=load("res://scripts/jade_mine.gd").new()
	mine._mouth(level)
	root.add_child(mine)
	await physics_frame;await physics_frame
	var space:=root.get_world_3d().direct_space_state
	var path:PackedVector3Array=rail.path
	var blocked:=0
	var rays:=0
	for i in range(2,path.size()-2,2):
		var a:=path[i]
		var b:=path[i+2]
		var forward:=(b-a).slide(Vector3.UP).normalized()
		if forward.length_squared()<.1:continue
		var right:=forward.cross(Vector3.UP)
		for off:float in [-.52,0.,.52]:
			for y:float in [.8,1.79,2.35]:
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a+right*off+Vector3.UP*y,b+right*off+Vector3.UP*y,1))
				rays+=1
				if not hit.is_empty():
					blocked+=1
					if blocked<12:print("RAIL BLOCK ",a," ",hit.collider.get_path()," ",hit.position)
	check(blocked==0,"%d official Falls wagon envelope rays remain clear"%rays)
	var threshold=mine.gate.get_node("BeveledMineThreshold")
	var threshold_top:float=-INF
	for p:Vector3 in threshold.get_child(0).shape.points:
		threshold_top=maxf(threshold_top,threshold.to_global(p).y)
	check(threshold_top < bore.track[0].y+.065-.010,
		"beveled mouth tread stays below the ordinary incline cart rolling plane")
	var pts:=PackedVector3Array()
	var route:Array=high.MINE_SPUR
	for i in range(5,route.size()-1):
		var a:Vector3=route[i]
		var b:Vector3=route[i+1]
		var from:=Vector2(a.x,a.y);var to:=Vector2(b.x,b.y)
		var pieces:=maxi(1,ceili(from.distance_to(to)/2.5))
		for j in pieces:
			var p:=from.lerp(to,float(j)/pieces)
			pts.append(Vector3(p.x,high.land_face_y(p.x,p.y),p.y))
	pts.append(mine.MOUTH)
	pts.append(mine.MOUTH+Vector3(-1.5,.02,1.70))
	pts.append(mine.MOUTH+Vector3(-4.2,.02,1.70))
	var reversed:=pts.duplicate();reversed.reverse()
	for i in 2:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup("stiffles" if i==0 else "larry","p%d_"%(i+1))
		root.add_child(pet)
		if await walk(pet,pts,pet.char_name+" rounded roof route to public mouth"):
			await walk(pet,reversed,pet.char_name+" continuous walk back",false)
		pet.queue_free();await process_frame
	print("MINE APPROACH FAILURES=",failures)
	quit(int(failures>0))

func _stub()->GDScript:
	var s:=GDScript.new()
	s.source_code="extends Node3D\nvar high\n"
	s.reload()
	return s
