extends SceneTree
## Native authored-mesh test. Uses the real imported station, actual Bog floor,
## normal station installer and its real wall collision, not proxy art placement.
const BOG := preload("res://scripts/world/bog_land.gd")
class Ground extends Node3D:
	func ground_y(x: float,z: float) -> float:
		return BOG.ground_y(x,z)
var count := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	count += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",label)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var ground := Ground.new()
	world.add_child(ground)
	var station := load("res://scripts/two_spoons_station.gd").install(world,ground) as Node3D
	if station == null:
		check(false,"real station installs")
		quit(1)
		return
	station.set_process(false)
	var model := station.get_node("SuppliedHoneyGasStation/StationInterim") as MeshInstance3D
	var mesh_points := model.mesh.get_faces()
	var faces := PackedVector3Array()
	for p in mesh_points:
		faces.append(station.to_local(model.to_global(p)))
	var thief := station.get_node("ThiefCatWantedNotice") as Node3D
	var karlson := station.get_node("TornWhereIsKarlson") as Node3D
	check(thief != null and karlson != null,"both original rear notices installed")
	check(thief.get_meta("source_art") == "res://assets/scenery/two_spoons/thief_cat_wanted.jpg","authentic original notice intact")
	check(karlson.find_children("*","Label3D",true,false)[0].text.contains("Where is Karlson"),"Karlson original lettering intact")
	check(station.has_node("TwoSpoonsPosterBoard/ThiefCatWantedNotice") and station.has_node("TwoSpoonsPosterBoard/OriginalPosterArt"),"roadside advertising and wanted notice untouched")
	check(thief.transform.basis.z.z < -.4 and karlson.transform.basis.z.z < -.45,"rear papers face the walking player, not billboard")
	for notice: Node3D in [thief,karlson]:
		var board := notice.get_child(0) as MeshInstance3D
		var aabb := board.get_aabb()
		var lo := notice.position + Vector3(-aabb.size.x*.5*notice.scale.x,-aabb.size.y*.5*notice.scale.y,0)
		var hi := notice.position + Vector3(aabb.size.x*.5*notice.scale.x,aabb.size.y*.5*notice.scale.y,0)
		check(hi.y < .60 and lo.y > .05 and aabb.size.x*notice.scale.x < .37 and aabb.size.y*notice.scale.y < .46,"%s paper fits lower plaster bay without beams or windows"%notice.name)
		var world_at := notice.global_position
		var height := world_at.y - ground.ground_y(world_at.x,world_at.z)
		check(height > .85 and height < 1.30,"%s is near hero eye level (%.3fm above actual Bog ground)"%[notice.name,height])
		var supported := 0
		var clear := 0
		var max_gap := 0.
		# Back face of the timber mounting, in station-local coordinates.
		var back_local := station.to_local(board.to_global(Vector3(0,0,aabb.position.z)))
		for i in 9:
			for j in 9:
				var ray_origin := Vector3(lerpf(lo.x,hi.x,float(i)/8.),lerpf(lo.y,hi.y,float(j)/8.),-3.0)
				var nearest := INF
				for k in range(0,faces.size(),3):
					var a := faces[k]; var b := faces[k+1]; var c := faces[k+2]
					if ray_origin.x < minf(a.x,minf(b.x,c.x)) or ray_origin.x > maxf(a.x,maxf(b.x,c.x)): continue
					if ray_origin.y < minf(a.y,minf(b.y,c.y)) or ray_origin.y > maxf(a.y,maxf(b.y,c.y)): continue
					var hit = Geometry3D.ray_intersects_triangle(ray_origin,Vector3.BACK,a,b,c)
					if hit != null: nearest = minf(nearest,hit.z)
				if nearest > back_local.z-.005: clear += 1
				var gap := nearest-back_local.z
				if gap >= -.005 and gap < .05:
					supported += 1
					max_gap = maxf(max_gap, gap)
		check(clear==81,"%s all 81 samples clear of actual shop geometry"%notice.name)
		check(supported>=78,"%s mesh backing %d/81 close facade contacts, gap max %.3fm"%[notice.name,supported,max_gap])
		check(notice.find_children("*","CollisionShape3D",true,false).is_empty(),"%s no path obstruction"%notice.name)
	await physics_frame
	var ray := PhysicsRayQueryParameters3D.create(station.to_global(Vector3(0,.32,-2.5)),station.to_global(Vector3(0,.32,-1.0)),1)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and hit.collider.name=="ShopWalls","station rear wall remains physically solid behind paper")
	print("REAR WALL POSTERS RESULT ",count-failures,"/",count)
	world.free()
	quit(1 if failures else 0)
