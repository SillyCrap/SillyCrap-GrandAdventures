extends SceneTree
## Checks visible upper motion, doorway and floor clearance at a full beat,
## and proves no physics or deck meshes were reparented into the roof art.
class Cliff extends Node:
	func land_face_y(_x: float, _z: float) -> float: return 54.15

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var level:=Node3D.new()
	root.add_child(level)
	var hillside:=Cliff.new()
	level.add_child(hillside)
	var hall: Node3D=load("res://scripts/boots_pants_club.gd").install(level,hillside)
	var art: Node3D=hall.get_node("StretchingUpperHall")
	art.set_process(false)
	assert(art.find_children("*","MeshInstance3D",true,false).size()>=2)
	assert(art.find_children("*","StaticBody3D",true,false).is_empty())
	assert(hall.get_node("DeckMusic") is AudioStreamPlayer)
	var stairs: Array=[]
	for body in hall.find_children("*","StaticBody3D",true,false):
		stairs.append([body,body.global_transform])
	for i in 2:
		await physics_frame
	var strong: Transform3D=art.beat_pose((9.*4.+.23)*art.SECONDS_PER_BEAT,1.,art.pivot)
	var quiet: Transform3D=art.beat_pose((17.*4.+.23)*art.SECONDS_PER_BEAT,1.,art.pivot)
	assert(strong.basis.y.y>1.145 and quiet.basis.y.y<1.030)
	assert((strong*art.pivot).is_equal_approx(art.pivot))
	assert(hall.get_node("StretchingUpperHall/RoofPowderWest").material_override == art.powder_material)
	assert(hall.get_node("StretchingUpperHall/RoofPowderEast").material_override == art.powder_material)
	assert(art.snow_puff((9.*4.+.19)*art.SECONDS_PER_BEAT,1.0)>.98)
	assert(art.snow_puff((9.*4.+.81)*art.SECONDS_PER_BEAT,1.0)<.01)
	assert(art.snow_puff((17.*4.+1.19)*art.SECONDS_PER_BEAT,1.0)==0.0)
	assert(art.snow_puff((17.*4.+.19)*art.SECONDS_PER_BEAT,1.0)<.4)
	assert(art.snow_puff((9.*4.+.19)*art.SECONDS_PER_BEAT,0.0)==0.0)
	art.powder_material.set_shader_parameter("puff",1.0)
	art.transform=strong
	await physics_frame
	for stored in stairs:
		assert(stored[0].global_transform==stored[1])
	var space:=hall.get_world_3d().direct_space_state
	for opening in [[Vector3(5,.71,13),Vector3(5,.71,9)],[Vector3(37.5,5.3,-9),Vector3(34.5,5.3,-9)],
			[Vector3(8,9.5,-11.5),Vector3(8,9.5,-8.5)],[Vector3(26.5,9.5,-.3),Vector3(23.5,9.5,-.3)]]:
		var ray:=PhysicsRayQueryParameters3D.create(hall.to_global(opening[0]),hall.to_global(opening[1]),1)
		assert(space.intersect_ray(ray).is_empty(),"Doorway no longer clear while the roof stretches")
	for p: Vector3 in [Vector3(15,0,0),Vector3(6.,4.60,-3.),Vector3(18.,8.8,2.)]:
		var cast:=PhysicsRayQueryParameters3D.create(hall.to_global(p+Vector3.UP*.12),hall.to_global(p-Vector3.UP*.17),1)
		assert(not space.intersect_ray(cast).is_empty(),"A walkable floor was lost")
	print("CLUB ROOF BEAT PASS: upper-only stretch, quiet breakdown, fixed bodies, and both doorways clear at full beat")
	level.free()
	quit()
