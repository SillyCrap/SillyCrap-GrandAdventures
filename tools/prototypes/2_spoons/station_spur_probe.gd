extends SceneTree
const MAP := [Vector2(-152.0,-41.5),Vector2(-154.1,-41.85),Vector2(-156.5,-41.54),Vector2(-158.15,-41.30),Vector2(-159.03,-41.03)]
var game: Node
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	for i in 5: await physics_frame
	game.start(1)
	for i in 5: await physics_frame
	var level:Node3D=game.get("level")
	var g = level.get("terrain")
	var start_y: float = g.ground_y(MAP[0].x,MAP[0].y)
	var end_y: float = g.ground_y(MAP[-1].x,MAP[-1].y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.0
	for i in MAP.size()-1:
		length += MAP[i].distance_to(MAP[i+1])
	var run_length := 0.0
	var last := PackedVector3Array()
	for i in MAP.size()-1:
		var a:Vector2 = MAP[i]
		var b:Vector2 = MAP[i+1]
		var span:=a.distance_to(b)
		var s:=maxi(1,ceili(span/0.27))
		for j in s+1:
			if i>0 and j==0: continue
			var p:=a.lerp(b,float(j)/s)
			var t:float=(run_length+span*j/s)/length
			var h:=lerpf(start_y,end_y,t)
			var ground:float=g.ground_y(p.x,p.y)
			h=maxf(ground,h)+0.04
			var cross:=Vector2(0.0,1.45)
			var next:=PackedVector3Array([Vector3(p.x,h,p.y-cross.y),Vector3(p.x,h,p.y+cross.y)])
			if not last.is_empty():
				for v in [last[0],last[1],next[1],last[0],next[1],next[0]]: st.add_vertex(v)
			last=next
		run_length+=span
	st.generate_normals()
	var mesh:=st.commit()
	var track:=MeshInstance3D.new()
	track.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#81817a")
	track.material_override=mat
	level.add_child(track)
	var b:=StaticBody3D.new()
	b.collision_mask=0
	b.collision_layer=1
	track.add_child(b)
	var cs:=CollisionShape3D.new()
	var sh:=mesh.create_trimesh_shape()
	sh.backface_collision=true
	cs.shape=sh
	b.add_child(cs)
	for i in 4: await physics_frame
	var passed:=true
	for i in [1,2]:
		var p:CharacterBody3D=game.player(i).pet
		var q:CharacterBody3D=game.player(3-i).pet
		q.global_position=Vector3(-138,-31,-25)
		var r:=PhysicsRayQueryParameters3D.create(Vector3(MAP[0].x,-22,MAP[0].y),Vector3(MAP[0].x,-40,MAP[0].y),1)
		var hit:=level.get_world_3d().direct_space_state.intersect_ray(r)
		if hit.is_empty():
			quit(3)
			return
		p.global_position=hit.position+Vector3.UP*0.07
		p.velocity=Vector3.ZERO
		p.set("forced",{"move":Vector3.ZERO})
		for j in 8: await physics_frame
		var back:=MAP.duplicate()
		back.reverse()
		for goal in MAP.slice(1)+back.slice(1):
			if not await walk(p,goal):
				print("STATION_SPUR_P",i," FAIL ",goal," at ",p.global_position)
				passed=false
				break
		if passed: print("STATION_SPUR_P",i," PASS no jumps")
	quit(0 if passed else 1)
func walk(p:CharacterBody3D, dest:Vector2)->bool:
	var best:=INF
	var when:=0
	for i in 800:
		await physics_frame
		var d:=dest-Vector2(p.position.x,p.position.z)
		if d.length()<0.21:
			p.set("forced",{"move":Vector3.ZERO})
			return p.is_on_floor()
		var aim:=d.normalized()*clampf(d.length()*0.53,0.28,0.72)
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-0.015:
			best=d.length()
			when=i
		if i-when>100:
			for j in p.get_slide_collision_count():
				print("SPUR CONTACT ",p.get_slide_collision(j).get_collider())
			break
	p.set("forced",{"move":Vector3.ZERO})
	return false
