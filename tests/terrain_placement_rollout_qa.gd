extends SceneTree
## Diagnostic: use a fresh XDG_DATA_HOME and set BOG_VIEW_DIR to an existing output folder.
## godot --rendering-method gl_compatibility --fixed-fps 60 --script tests/bog_return_view_qa.gd
## Check the captured terrain visually; a positive draw count alone does not prove terrain rendered.
var game:Node
const BOG := [Vector2(-171,-114),Vector2(-172,-121),Vector2(-176,-127),Vector2(-178.7,-131),Vector2(-181,-134.8)]
func _initialize()->void:
	call_deferred("run")
func walk(p:CharacterBody3D,dest:Vector2,label_:String)->bool:
	var best:=INF
	var when:=0
	for i in 1900:
		await physics_frame
		var d:=dest-Vector2(p.position.x,p.position.z)
		if d.length()<.17:
			p.set("forced",{"move":Vector3.ZERO})
			print(label_, " reached ", dest, " y=",p.position.y)
			return true
		var stride:=clampf(d.length()*.52,.22,.92)
		var aim:=d.normalized()*stride
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-.02:
			best=d.length()
			when=i
		if i-when>65:
			var cs:Array[String]=[]
			for j in p.get_slide_collision_count():
				var obj:=p.get_slide_collision(j).get_collider() as Node
				if obj:cs.append(str(obj.get_path()))
			print(label_," STALL target=",dest," at=",p.position," floor=",p.is_on_floor()," contacts=",cs)
			return false
	return false
func place(p:CharacterBody3D,at:Vector3)->void:
	p.position=at
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})
func ground(xz:Vector2,height:float,mask:int=1)->Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,height+3.2,xz.y),Vector3(xz.x,height-4.0,xz.y),mask)
	return game.get_world_3d().direct_space_state.intersect_ray(ray)

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing():
		await process_frame
	game.start(0)
	game.join(2,0)
	for i in 10:await physics_frame
	var mat:ShaderMaterial=load("res://scripts/terrain.gd").land_material()
	var active:float=mat.get_shader_parameter("biome_map_strength")
	var tex:Texture2D=mat.get_shader_parameter("biome_placement_map")
	if not is_instance_valid(tex) or active!=1.0 or game.player(2)==null:
		push_error("Placement map did not load into every local seat")
		quit(2)
		return
	var goat:CharacterBody3D=game.player(1).pet
	var llama:CharacterBody3D=game.player(2).pet
	for hero in [goat]:
		var other:CharacterBody3D=goat if hero==llama else llama
		place(other,Vector3(0,.35,5))
		for frame in 12:await physics_frame
		var ray:=PhysicsRayQueryParameters3D.create(Vector3(BOG[0].x,-28.0,BOG[0].y),Vector3(BOG[0].x,-36.0,BOG[0].y),1,[goat.get_rid(),llama.get_rid()])
		var initial: Dictionary=game.get_world_3d().direct_space_state.intersect_ray(ray)
		if initial.is_empty():
			quit(3)
			return
		place(hero,initial.position+Vector3.UP*.11)
		for frame in 11:await physics_frame
		print("BOG BEGIN ",hero.get("char_name")," ",hero.position)
		for target:Vector2 in BOG.slice(1):
			if not await walk(hero,target,"Bog "+hero.get("char_name")):
				quit(4)
				return
		var back:=BOG.duplicate()
		back.reverse()
		for target:Vector2 in back.slice(1):
			if not await walk(hero,target,"Bog return "+hero.get("char_name")):
				quit(5)
				return
		print("BOG ROLLOUT WALK PASS ",hero.get("char_name"))
	# Sample the authored Alpine centerline from the existing pad route.
	for point:Vector2 in [Vector2(-120,-552),Vector2(-119,-552),Vector2(-120.5,-551)]:
		var hit:=ground(point,95.5)
		if hit.is_empty() or absf(hit.position.y-95.5)>1.6:
			push_error("Alpine terrain is not supported at the survey anchor")
			quit(6)
			return
	print("ROLLOUT SMOKE PASS map on, Bog round trip, alpine floor present")
	game.queue_free()
	await process_frame
	quit()
