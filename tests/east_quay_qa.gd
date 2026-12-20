extends "res://tests/summit_ferry_qa.gd"
## godot --headless --fixed-fps 60 --script tests/east_quay_qa.gd
## Reuse the ferry fixture's two-seat movement and stall reporting.
## Sample the render triangles too. The icicles have no collision.

func run() -> void:
	seed(49)
	game = load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene = game
	while not game.is_processing():
		await process_frame
	game.call("start",1)
	for i in 8:
		await physics_frame
	var quay = load("res://scripts/cloud_long_quay.gd")
	var shoulder := game.find_child("EastQuayRockShoulder",true,false)
	if not shoulder or not _clear(shoulder,quay):
		push_error("Rock or ice intrudes on the quay")
		quit(1)
		return
	var headwall := game.find_child("CloudDockFracturedHeadwall", true, false) as MeshInstance3D
	var trestle := game.find_child("PinnedEastFreightTrestles", true, false)
	var batch := (trestle.find_child("BatchedDockFittings",false,false) if trestle else null) as MeshInstance3D
	if not _check_live_stone(headwall,batch):
		push_error("Cloud Dock material bindings missing or unscoped")
		quit(5)
		return
	var seats := [game.get("stiffles"),game.get("larry")]
	for i in 2:
		var pet: CharacterBody3D = seats[i]
		place(seats[1-i],Vector3(59.7,32.2,-65.0))
		place(pet, Vector3(77.0,quay.HEIGHT+.12,-69.8))
		for frame in 8:
			await physics_frame
		for target in [quay.PATH[1],quay.PATH[2],quay.PATH[3],quay.PATH[4],quay.PATH[5],
				quay.PATH[4],quay.PATH[3],quay.PATH[2],quay.PATH[1]]:
			if not await walk(pet,target,pet.get("char_name")) or absf(pet.position.y-quay.HEIGHT)>.25:
				push_error("Walk failed at %s"%target)
				quit(2)
				return
	print("EAST QUAY PASS")
	game.queue_free()
	await process_frame
	quit()


func _clear(shoulder: Node3D, quay) -> bool:
	var samples := 0
	var nearest := INF
	for id in ["FracturedCantileverRock","RootedRimeAndIceTeeth","LedgeRibsBelowQuay"]:
		var art := shoulder.get_node(id) as MeshInstance3D
		var tris := art.mesh.get_faces()
		for i in range(0,tris.size(),3):
			var a: Vector3 = art.global_transform*tris[i]
			var b: Vector3 = art.global_transform*tris[i+1]
			var c: Vector3 = art.global_transform*tris[i+2]
			if minf(a.x,minf(b.x,c.x)) > 96. or maxf(a.y,maxf(b.y,c.y)) < quay.HEIGHT:
				continue
			if (b-a).cross(c-a).length_squared()<.0000001:
				return false
			for n in 17:
				for k in 17-n:
					var p := a+(b-a)*(n/16.)+(c-a)*(k/16.)
					for j in range(1,5):
						if p.x < quay.PATH[j].x or p.x > quay.PATH[j+1].x:
							continue
						var t := inverse_lerp(quay.PATH[j].x,quay.PATH[j+1].x,p.x)
						var north: Vector3 = quay._edge(j,true).lerp(quay._edge(j+1,true),t)
						var south: Vector3 = quay._edge(j,false).lerp(quay._edge(j+1,false),t)
						if p.z >= north.z and p.z <= south.z and p.y >= quay.HEIGHT-.05:
							nearest = minf(nearest,p.y-quay.HEIGHT)
							samples += 1
	print("Above-deck samples ",samples," min clearance ",nearest)
	return samples > 0 and nearest > 2.9



func _check_live_stone(headwall: MeshInstance3D, batch: MeshInstance3D) -> bool:
	if not headwall or not batch:
		return false
	var finish := headwall.material_override as ShaderMaterial
	if finish == null:
		return false
	var rocky := [finish.get_shader_parameter("scan_albedo"), finish.get_shader_parameter("scan_relief")]
	var sockets: Array[ShaderMaterial] = []
	for i in batch.mesh.get_surface_count():
		var mat := batch.mesh.surface_get_material(i) as ShaderMaterial
		if mat and mat.resource_name == "East Freight dressed stone":
			sockets.append(mat)
	if sockets.size() != 1 or batch.mesh.get_surface_count() != 7:
		return false
	var socket := sockets[0]
	var texture: Texture2D = socket.get_shader_parameter("tex")
	var normal: Texture2D = socket.get_shader_parameter("detail_normal")
	if not socket.get_shader_parameter("has_normal_map"):
		return false
	for map:Texture2D in rocky + [texture, normal]:
		if not map or map.get_size() != Vector2(512,512) or not map.get_image().has_mipmaps():
			return false
	print("DOCK STONE PASS 4 mipmapped maps, exactly one of 7 footing surfaces changed")
	return true
